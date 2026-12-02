"""BuyFlow Flask app: deployable to Vercel, backed by PostgreSQL and Psycopg 3."""
from __future__ import annotations

import os
from decimal import Decimal
from pathlib import Path

import psycopg
from flask import Flask, jsonify, request, send_from_directory
from psycopg.rows import dict_row

ROOT = Path(__file__).resolve().parent
DATABASE_URL = os.environ.get("DATABASE_URL", "")
app = Flask(__name__, static_folder=str(ROOT / "static"), static_url_path="/static")

ALLOWED = {"awaiting_payment": {"payment_check", "cancelled"}, "payment_check": {"paid", "cancelled"},
           "paid": {"purchased"}, "purchased": {"in_transit"}, "in_transit": {"arrived"},
           "arrived": {"delivered"}, "delivered": set(), "cancelled": set()}

def connect():
    if not DATABASE_URL:
        raise RuntimeError("Переменная DATABASE_URL не задана")
    return psycopg.connect(DATABASE_URL, row_factory=dict_row, connect_timeout=5)

def json_safe(value):
    if isinstance(value, dict):
        return {k: json_safe(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [json_safe(v) for v in value]
    if isinstance(value, Decimal):
        return float(value)
    if hasattr(value, "isoformat"):
        return value.isoformat()
    return value

def fail(message, status):
    return jsonify(error=message), status

@app.get("/")
def home():
    return send_from_directory(app.static_folder, "index.html")

@app.get("/api/health")
def health():
    try:
        with connect() as db:
            db.execute("SELECT 1")
        return jsonify(status="ok", database="connected")
    except Exception:
        return fail("PostgreSQL недоступна. Проверьте DATABASE_URL и сетевой доступ базы.", 503)

@app.get("/api/inquiries")
def list_inquiries():
    with connect() as db:
        rows = db.execute("""SELECT i.id,i.client_id,i.state,i.created_at,u.full_name AS client_name,
            s.name AS store_name,ii.product_name,ii.product_url,ii.quantity,ii.unit_price,ii.currency_code
            FROM inquiries i JOIN users u ON u.id=i.client_id JOIN stores s ON s.id=i.store_id
            JOIN inquiry_items ii ON ii.inquiry_id=i.id ORDER BY i.id DESC""").fetchall()
    return jsonify(json_safe(rows))

@app.get("/api/orders")
def list_orders():
    with connect() as db:
        orders = db.execute("""SELECT o.id,o.order_number,o.client_id,o.total_kzt,o.status,o.created_at,
            u.full_name AS client_name,oi.product_name,sh.tracking_number,
            p.id AS payment_id,p.status AS payment_status,p.payment_url
            FROM orders o JOIN users u ON u.id=o.client_id
            LEFT JOIN order_items oi ON oi.order_id=o.id LEFT JOIN payments p ON p.order_id=o.id
            LEFT JOIN LATERAL (SELECT tracking_number FROM shipments WHERE order_id=o.id ORDER BY id DESC LIMIT 1) sh ON true
            ORDER BY o.id DESC""").fetchall()
        for order in orders:
            order["history"] = db.execute("SELECT old_status,new_status,changed_at FROM order_status_history WHERE order_id=%s ORDER BY id", (order["id"],)).fetchall()
    return jsonify(json_safe(orders))

@app.post("/api/inquiries")
def create_inquiry():
    data = request.get_json(silent=True) or {}
    try:
        name = str(data.get("product_name", "")).strip(); url = str(data.get("product_url", "")).strip()
        quantity = int(data.get("quantity", 0)); price = Decimal(str(data.get("item_price", -1)))
        client_id = int(data.get("client_id", 1)); currency = str(data.get("currency_code", "USD")).upper()
        if not name or not url.startswith(("https://", "http://")) or quantity < 1 or price < 0 or len(currency) != 3:
            return fail("Проверьте название, http/https ссылку, количество, цену и валюту", 400)
        with connect() as db:
            if not db.execute("SELECT id FROM users WHERE id=%s AND role='client'", (client_id,)).fetchone():
                return fail("Клиент не найден", 400)
            inquiry = db.execute("INSERT INTO inquiries(client_id,store_id) VALUES(%s,1) RETURNING id", (client_id,)).fetchone()
            db.execute("INSERT INTO inquiry_items(inquiry_id,category_id,product_name,product_url,quantity,unit_price,currency_code) VALUES(%s,1,%s,%s,%s,%s,%s)", (inquiry["id"], name, url, quantity, price, currency))
        return jsonify(id=inquiry["id"], message="Заявка создана"), 201
    except (ValueError, TypeError):
        return fail("Проверьте формат и значения полей", 400)

@app.post("/api/inquiries/<int:inquiry_id>/approve")
def approve_inquiry(inquiry_id):
    data = request.get_json(silent=True) or {}
    try:
        buyer_id = int(data.get("buyer_id", 2))
        with connect() as db:
            if not db.execute("SELECT id FROM users WHERE id=%s AND role IN ('buyer','admin')", (buyer_id,)).fetchone():
                return fail("Байер не найден", 400)
            item = db.execute("""SELECT i.client_id,i.state,ii.id AS item_id,ii.product_name,ii.quantity,ii.unit_price,
                ii.currency_code,COALESCE(dt.discount_rate,0) AS discount_rate
                FROM inquiries i JOIN inquiry_items ii ON ii.inquiry_id=i.id
                LEFT JOIN customer_profiles cp ON cp.user_id=i.client_id LEFT JOIN discount_tiers dt ON dt.id=cp.discount_tier_id
                WHERE i.id=%s FOR UPDATE OF i""", (inquiry_id,)).fetchone()
            if not item or item["state"] != "new": return fail("Новая заявка не найдена", 404)
            rate = db.execute("SELECT rate_to_kzt FROM currency_rates WHERE currency_code=%s ORDER BY effective_at DESC LIMIT 1", (item["currency_code"],)).fetchone()
            tariff = db.execute("SELECT id,service_fee,shipping_per_kg FROM buyer_tariffs WHERE active_to IS NULL ORDER BY active_from DESC LIMIT 1").fetchone()
            if not rate or not tariff: return fail("Не настроен курс валют или тариф", 409)
            subtotal = Decimal(item["unit_price"]) * item["quantity"] * Decimal(rate["rate_to_kzt"])
            total = ((subtotal + Decimal(tariff["service_fee"]) + Decimal(tariff["shipping_per_kg"])) * (Decimal(1)-Decimal(item["discount_rate"]))).quantize(Decimal("0.01"))
            order_number = f"BF-{inquiry_id:06d}"
            order = db.execute("INSERT INTO orders(inquiry_id,client_id,tariff_id,order_number,total_kzt,status) VALUES(%s,%s,%s,%s,%s,'awaiting_payment') RETURNING id", (inquiry_id,item["client_id"],tariff["id"],order_number,total)).fetchone()
            db.execute("INSERT INTO order_items(order_id,inquiry_item_id,product_name,quantity,unit_price_kzt) VALUES(%s,%s,%s,%s,%s)", (order["id"],item["item_id"],item["product_name"],item["quantity"],(Decimal(item["unit_price"])*Decimal(rate["rate_to_kzt"])).quantize(Decimal("0.01"))))
            db.execute("INSERT INTO order_status_history(order_id,changed_by,old_status,new_status) VALUES(%s,%s,'','awaiting_payment')", (order["id"],buyer_id))
            db.execute("UPDATE inquiries SET state='accepted' WHERE id=%s", (inquiry_id,))
            payment = db.execute("INSERT INTO payments(order_id,amount_kzt,method,status) VALUES(%s,%s,'test_link','pending') RETURNING id", (order["id"],total)).fetchone()
            payment_url = f"/?test_payment={payment['id']}"
            db.execute("UPDATE payments SET payment_url=%s WHERE id=%s", (payment_url,payment["id"]))
        return jsonify(order_id=order["id"],order_number=order_number,payment_id=payment["id"],total=float(total),payment_url=payment_url,message="Заказ создан, тестовый платёж подготовлен"), 201
    except (ValueError, TypeError):
        return fail("Проверьте данные байера", 400)

@app.post("/api/orders/<int:order_id>/status")
def change_order_status(order_id):
    data = request.get_json(silent=True) or {}
    try:
        new_status=str(data.get("status","")); tracking=str(data.get("tracking_number","")); actor=int(data.get("actor_id",2))
        with connect() as db:
            current=db.execute("SELECT status FROM orders WHERE id=%s FOR UPDATE",(order_id,)).fetchone()
            if not current: return fail("Заказ не найден",404)
            old=current["status"]
            if new_status not in ALLOWED.get(old,set()): return fail(f"Недопустимый переход: {old} -> {new_status}",409)
            if not db.execute("SELECT id FROM users WHERE id=%s AND role IN ('buyer','admin')",(actor,)).fetchone(): return fail("Байер не найден",400)
            db.execute("UPDATE orders SET status=%s WHERE id=%s",(new_status,order_id))
            db.execute("INSERT INTO order_status_history(order_id,changed_by,old_status,new_status) VALUES(%s,%s,%s,%s)",(order_id,actor,old,new_status))
            if tracking: db.execute("INSERT INTO shipments(order_id,tracking_number) VALUES(%s,%s)",(order_id,tracking))
        return jsonify(message="Статус обновлён")
    except (ValueError, TypeError):
        return fail("Проверьте значения полей",400)

@app.post("/api/payments/<int:payment_id>/test-confirm")
def confirm_test_payment(payment_id):
    try:
        with connect() as db:
            payment=db.execute("SELECT id,order_id,status FROM payments WHERE id=%s FOR UPDATE",(payment_id,)).fetchone()
            if not payment: return fail("Платёж не найден",404)
            if payment["status"] != "pending": return fail("Платёж уже обработан",409)
            order=db.execute("SELECT status FROM orders WHERE id=%s FOR UPDATE",(payment["order_id"],)).fetchone()
            if order["status"] not in ("awaiting_payment","payment_check"): return fail("Заказ нельзя оплатить в текущем статусе",409)
            event_id=f"demo-payment-{payment_id}"
            db.execute("INSERT INTO payment_events(payment_id,provider_event_id,event_type,payload) VALUES(%s,%s,'payment.succeeded',%s::jsonb) ON CONFLICT(provider_event_id) DO NOTHING",(payment_id,event_id,'{"demo":true}'))
            db.execute("UPDATE payments SET status='paid',provider_transaction_id=%s,confirmed_at=now() WHERE id=%s",(event_id,payment_id))
            db.execute("UPDATE orders SET status='paid' WHERE id=%s",(payment["order_id"],))
            db.execute("INSERT INTO order_status_history(order_id,changed_by,old_status,new_status) VALUES(%s,1,%s,'paid')",(payment["order_id"],order["status"]))
        return jsonify(message="Тестовая оплата подтверждена; статусы платежа и заказа обновлены")
    except psycopg.Error:
        return fail("Не удалось обновить платёж в PostgreSQL",503)

@app.errorhandler(psycopg.Error)
def postgres_error(error):
    app.logger.exception("PostgreSQL request failed", exc_info=error)
    return fail("Ошибка PostgreSQL. Проверьте соединение и применённые SQL-скрипты.",503)

@app.errorhandler(RuntimeError)
def configuration_error(error):
    app.logger.error("BuyFlow configuration: %s", error)
    return fail("Не настроена переменная DATABASE_URL",503)

if __name__ == "__main__":
    app.run(host=os.environ.get("BUYFLOW_HOST","127.0.0.1"),port=int(os.environ.get("BUYFLOW_PORT","8000")),debug=False)
