-- Выполнять владельцем БД. Роли-пользователи создаются без паролей;
-- секреты задавайте отдельно в pgAdmin/psql и храните безопасно.
DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='buyflow_admin') THEN CREATE ROLE buyflow_admin NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='buyflow_manager') THEN CREATE ROLE buyflow_manager NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='buyflow_user') THEN CREATE ROLE buyflow_user NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='buyflow_app') THEN CREATE ROLE buyflow_app LOGIN; END IF;
END $$;

GRANT USAGE ON SCHEMA public TO buyflow_admin,buyflow_manager,buyflow_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO buyflow_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO buyflow_admin;
GRANT SELECT,INSERT,UPDATE,DELETE ON inquiries,inquiry_items,orders,order_items,payments,shipments,order_status_history TO buyflow_manager;
GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA public TO buyflow_manager;
GRANT SELECT ON stores,product_categories,currencies,currency_rates,buyer_tariffs,discount_tiers TO buyflow_user;
GRANT SELECT,INSERT ON inquiries,inquiry_items TO buyflow_user;
GRANT SELECT ON orders,order_items,payments,shipments,order_status_history TO buyflow_user;
GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA public TO buyflow_user;
GRANT USAGE ON SCHEMA public TO buyflow_app;
GRANT SELECT,INSERT,UPDATE ON users,customer_profiles,addresses,stores,product_categories,currencies,discount_tiers,currency_rates,buyer_tariffs,inquiries,inquiry_items,orders,order_items,payments,payment_events,shipments,order_status_history TO buyflow_app;
GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA public TO buyflow_app;
REVOKE CREATE ON SCHEMA public FROM buyflow_manager,buyflow_user;

-- Row-level security limits the user role to the customer id selected for the demo.
ALTER TABLE inquiries ENABLE ROW LEVEL SECURITY;
ALTER TABLE inquiry_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE shipments ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_status_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS own_inquiries ON inquiries;
CREATE POLICY own_inquiries ON inquiries TO buyflow_user
  USING (client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint)
  WITH CHECK (client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint);
DROP POLICY IF EXISTS own_inquiry_items ON inquiry_items;
CREATE POLICY own_inquiry_items ON inquiry_items TO buyflow_user
  USING (EXISTS (SELECT 1 FROM inquiries i WHERE i.id=inquiry_id AND i.client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint))
  WITH CHECK (EXISTS (SELECT 1 FROM inquiries i WHERE i.id=inquiry_id AND i.client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint));
DROP POLICY IF EXISTS own_orders ON orders;
CREATE POLICY own_orders ON orders TO buyflow_user
  USING (client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint);
DROP POLICY IF EXISTS own_order_items ON order_items;
CREATE POLICY own_order_items ON order_items TO buyflow_user
  USING (EXISTS (SELECT 1 FROM orders o WHERE o.id=order_id AND o.client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint));
DROP POLICY IF EXISTS own_payments ON payments;
CREATE POLICY own_payments ON payments TO buyflow_user
  USING (EXISTS (SELECT 1 FROM orders o WHERE o.id=order_id AND o.client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint));
DROP POLICY IF EXISTS own_shipments ON shipments;
CREATE POLICY own_shipments ON shipments TO buyflow_user
  USING (EXISTS (SELECT 1 FROM orders o WHERE o.id=order_id AND o.client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint));
DROP POLICY IF EXISTS own_order_history ON order_status_history;
CREATE POLICY own_order_history ON order_status_history TO buyflow_user
  USING (EXISTS (SELECT 1 FROM orders o WHERE o.id=order_id AND o.client_id=NULLIF(current_setting('buyflow.user_id',true),'')::bigint));
-- The service and manager roles need scoped workflow access; the demonstration admin can manage all rows.
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['inquiries','inquiry_items','orders','order_items','payments','shipments','order_status_history'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS workflow_staff ON %I',t);
    EXECUTE format('CREATE POLICY workflow_staff ON %I TO buyflow_admin,buyflow_manager,buyflow_app USING (true) WITH CHECK (true)',t);
  END LOOP;
END $$;

-- Проверки для защиты (запустить отдельно после SET ROLE):
-- SET ROLE buyflow_user; SET buyflow.user_id='1'; SELECT * FROM orders; RESET ROLE;
-- SET ROLE buyflow_manager; UPDATE orders SET status=status WHERE id=1; RESET ROLE;
-- SET ROLE buyflow_user; CREATE TABLE forbidden_demo(id integer); RESET ROLE; -- ожидается отказ
