INSERT INTO discount_tiers(id,name,discount_rate) VALUES (1,'Стандарт',0.0000),(2,'Постоянный клиент',0.0500) ON CONFLICT(id) DO NOTHING;
INSERT INTO users(id,full_name,email,role) VALUES
  (1,'Демонстрационный клиент','client@buyflow.local','client'),
  (2,'Демонстрационный байер','buyer@buyflow.local','buyer'),
  (3,'Демонстрационный администратор','admin@buyflow.local','admin') ON CONFLICT(id) DO NOTHING;
INSERT INTO customer_profiles(user_id,discount_tier_id,phone) VALUES (1,2,'+77000000000') ON CONFLICT(user_id) DO NOTHING;
INSERT INTO addresses(user_id,label,city,address_line,is_default) VALUES (1,'Основной','Астана','Демонстрационный адрес',true) ON CONFLICT(user_id,label) DO NOTHING;
INSERT INTO stores(id,name,base_url,country_code) VALUES (1,'Demo Store','https://example.com','US') ON CONFLICT(id) DO NOTHING;
INSERT INTO product_categories(id,name) VALUES (1,'Общее') ON CONFLICT(id) DO NOTHING;
INSERT INTO currencies(code,name,symbol) VALUES ('KZT','Казахстанский тенге','₸'),('USD','Доллар США','$') ON CONFLICT(code) DO NOTHING;
INSERT INTO currency_rates(currency_code,rate_to_kzt,source) VALUES ('KZT',1,'demo'),('USD',500,'demo') ON CONFLICT DO NOTHING;
INSERT INTO buyer_tariffs(id,name,service_fee,shipping_per_kg) VALUES (1,'Базовый тариф',500,1500) ON CONFLICT(id) DO NOTHING;
SELECT setval(pg_get_serial_sequence('discount_tiers','id'), GREATEST((SELECT max(id) FROM discount_tiers),1), true);
SELECT setval(pg_get_serial_sequence('users','id'), GREATEST((SELECT max(id) FROM users),1), true);
SELECT setval(pg_get_serial_sequence('stores','id'), GREATEST((SELECT max(id) FROM stores),1), true);
SELECT setval(pg_get_serial_sequence('product_categories','id'), GREATEST((SELECT max(id) FROM product_categories),1), true);
SELECT setval(pg_get_serial_sequence('buyer_tariffs','id'), GREATEST((SELECT max(id) FROM buyer_tariffs),1), true);
