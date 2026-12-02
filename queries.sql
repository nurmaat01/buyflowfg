-- Учебные запросы по критериям PostgreSQL. Выполняйте отдельные разделы.

-- CREATE DATABASE: выполнять отдельно от подключенной базы.
-- CREATE DATABASE buyflow;

-- CRUD: создание/чтение/изменение/удаление собственной заявки.
-- INSERT INTO inquiries(client_id,store_id,note) VALUES (1,1,'Пример CRUD') RETURNING id;
SELECT i.id, i.state, ii.product_name, ii.quantity, ii.unit_price
FROM inquiries i JOIN inquiry_items ii ON ii.inquiry_id=i.id WHERE i.client_id=1 ORDER BY i.created_at DESC;
-- UPDATE inquiries SET note='Уточненная заявка' WHERE id=:inquiry_id;
-- DELETE FROM inquiries WHERE id=:inquiry_id AND state='new';

-- ALTER TABLE, добавить/переименовать/удалить поле и ограничение: запускайте отдельно.
-- ALTER TABLE stores ADD COLUMN support_email TEXT;
-- ALTER TABLE stores RENAME COLUMN support_email TO contact_email;
-- ALTER TABLE stores DROP COLUMN contact_email;
-- ALTER TABLE inquiry_items ADD CONSTRAINT chk_demo_price CHECK(unit_price >= 0);
-- ALTER TABLE inquiry_items DROP CONSTRAINT chk_demo_price;

-- Фильтры: BETWEEN, IN, NOT IN, LIKE/ILIKE, DISTINCT, ORDER BY, LIMIT/OFFSET.
SELECT DISTINCT currency_code FROM inquiry_items ORDER BY currency_code;
SELECT id,order_number,total_kzt FROM orders WHERE total_kzt BETWEEN 10000 AND 500000 ORDER BY total_kzt DESC LIMIT 20 OFFSET 0;
SELECT id,status FROM orders WHERE status IN ('paid','purchased','in_transit') AND status NOT IN ('cancelled') ORDER BY created_at DESC;
SELECT id,product_name FROM inquiry_items WHERE product_name ILIKE '%сумка%' ORDER BY id DESC;
SELECT id,order_number,CASE WHEN status='delivered' THEN 'Завершён' WHEN status='cancelled' THEN 'Отменён' ELSE 'В работе' END AS stage FROM orders;
SELECT u.id,u.full_name FROM users u WHERE u.role='client' AND EXISTS (SELECT 1 FROM orders o WHERE o.client_id=u.id);
SELECT u.id,u.full_name FROM users u WHERE u.role='client' AND NOT EXISTS (SELECT 1 FROM orders o WHERE o.client_id=u.id);

-- INNER JOIN по четырем сущностям.
SELECT o.order_number,u.full_name,ii.product_name,p.amount_kzt,p.status
FROM orders o JOIN users u ON u.id=o.client_id
JOIN order_items oi ON oi.order_id=o.id JOIN inquiry_items ii ON ii.id=oi.inquiry_item_id
LEFT JOIN payments p ON p.order_id=o.id ORDER BY o.created_at DESC;

-- RIGHT JOIN и FULL JOIN для демонстрации внешних соединений.
SELECT i.id,ii.product_name FROM inquiry_items ii RIGHT JOIN inquiries i ON i.id=ii.inquiry_id;
SELECT u.id,u.full_name,o.order_number FROM users u FULL JOIN orders o ON o.client_id=u.id;

-- Агрегаты, GROUP BY и HAVING: сумма заказов и средний чек по клиентам.
SELECT u.id,u.full_name,COUNT(o.id) AS order_count,COALESCE(SUM(o.total_kzt),0) AS total_spent,
       AVG(o.total_kzt) AS average_check,MIN(o.total_kzt) AS min_check,MAX(o.total_kzt) AS max_check
FROM users u LEFT JOIN orders o ON o.client_id=u.id WHERE u.role='client'
GROUP BY u.id,u.full_name HAVING COUNT(o.id)>=1 ORDER BY total_spent DESC;

-- Оконные функции: ранжирование и накопительная сумма покупок клиента.
SELECT client_id,order_number,total_kzt,
       ROW_NUMBER() OVER(PARTITION BY client_id ORDER BY created_at) AS order_number_for_client,
       RANK() OVER(PARTITION BY client_id ORDER BY total_kzt DESC) AS spend_rank,
       SUM(total_kzt) OVER(PARTITION BY client_id ORDER BY created_at ROWS UNBOUNDED PRECEDING) AS cumulative_spend
FROM orders;

-- Индексированное условие и план выполнения.
EXPLAIN (ANALYZE, BUFFERS) SELECT id,status,created_at FROM orders WHERE client_id=1 AND status='paid' ORDER BY created_at DESC;
-- DROP INDEX IF EXISTS idx_demo_product_name; -- пример удаления демонстрационного индекса

-- Транзакция с точкой сохранения: безопасная демонстрация без фиксации данных.
BEGIN;
SAVEPOINT before_demo;
UPDATE users SET full_name=full_name WHERE id=1;
ROLLBACK TO SAVEPOINT before_demo;
RELEASE SAVEPOINT before_demo;
ROLLBACK;

-- Шаблон платежной транзакции. Подставьте реальные ID и провайдерское событие.
-- BEGIN;
-- SELECT id,status FROM payments WHERE id=:payment_id FOR UPDATE;
-- INSERT INTO payment_events(payment_id,provider_event_id,event_type,payload)
-- VALUES (:payment_id,:unique_provider_event,'payment.succeeded','{}'::jsonb);
-- UPDATE payments SET status='paid',provider_transaction_id=:provider_tx,confirmed_at=now()
-- WHERE id=:payment_id AND status='pending';
-- UPDATE orders SET status='paid' WHERE id=:order_id AND status IN ('awaiting_payment','payment_check');
-- INSERT INTO order_status_history(order_id,changed_by,old_status,new_status)
-- VALUES (:order_id,:actor_id,:old_status,'paid');
-- COMMIT;
