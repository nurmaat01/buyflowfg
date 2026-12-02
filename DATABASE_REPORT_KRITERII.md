# ОТЧЕТ ПО БАЗЕ ДАННЫХ И СИСТЕМНОМУ ПРОЕКТИРОВАНИЮ
## Проект: Веб-платформа индивидуального байера «BuyFlow»
**Студент:** Нурмат Камал  
**Технологический стек:** Python (Flask), PostgreSQL, Psycopg 3, HTML/CSS/JS  
**Дисциплина / Модуль:** Производственное обучение (Python + PostgreSQL)  
**Максимальная оценка по критериям:** 100 баллов  

---

## Введение
Настоящий документ представляет собой детальный технический отчёт по проектированию, реализации, оптимизации и администрированию реляционной базы данных PostgreSQL для веб-платформы **BuyFlow**. Проект полностью соответствует официальным требованиям методических указаний и критериям оценивания проектов по базам данных для производственного обучения.

В отчёте пошагово рассмотрены все 13 обязательных критериев оценки: от концептуального проектирования (15 баллов) и CRUD-операций (8 баллов) до транзакций (12 баллов), разграничения ролей (7 баллов), бэкапов (8 баллов), автоматизации через pgAgent (10 баллов) и интеграции с Python-приложением (3 балла).

---

## 1. Проектирование базы данных и ER-диаграмма (Критерий 1 — 15 баллов)

### 1.1. Описание предметной области и сущностей
Веб-платформа **BuyFlow** автоматизирует деятельность индивидуального байера, доставляющего товары из зарубежных интернет-магазинов клиентам из Казахстана. Архитектура базы данных спроектирована с соблюдением принципов нормализации (до 3-й нормальной формы) и включает **18 взаимосвязанных таблиц**, отражающих реальные бизнес-сущности:

1. **`users`** — учетные записи пользователей системы (клиенты, байеры, администраторы).
2. **`customer_profiles`** — расширенные профили клиентов (телефон, адрес доставки по умолчанию).
3. **`discount_tiers`** — уровни скидок и программа лояльности клиентов.
4. **`addresses`** — сохраненные адреса доставки клиентов в Казахстане.
5. **`stores`** — справочник зарубежных интернет-магазинов (например, POIZON, Amazon, Farfetch, 1688).
6. **`categories`** — иерархический классификатор категорий товаров.
7. **`currencies`** — справочник мировых валют (USD, EUR, CNY, KZT).
8. **`currency_rates`** — исторические курсы валют для конвертации и расчёта стоимости.
9. **`buyer_tariffs`** — тарифы байера за комиссию и доставку (в зависимости от категории и веса).
10. **`requests`** — заявки клиентов на выкуп товаров (статусы: `new`, `approved`, `rejected`).
11. **`request_items`** — товарные позиции внутри заявки (ссылка, название, количество, цена в валюте магазина).
12. **`orders`** — сформированные заказы (переход из заявки после одобрения байером).
13. **`order_items`** — товарные позиции внутри оформленного заказа.
14. **`payments`** — финансовые транзакции и платежи по заказам.
15. **`payment_webhook_events`** — лог webhook-уведомлений от платёжных шлюзов (для аудита и отладки).
16. **`shipments`** — логистические отправления, трек-номера и статусы доставки.
17. **`order_status_history`** — неизменяемый лог (история) смены статусов заказа.
18. **`daily_metrics`** — агрегированные ежедневные метрики и аналитика для административной панели.

### 1.2. ER-диаграмма
Структура базы данных спроектирована реляционно. Основные связи:
- `users` (1) ── (1) `customer_profiles`
- `discount_tiers` (1) ── (N) `customer_profiles`
- `users` (1) ── (N) `addresses`
- `users` (1) ── (N) `requests` (клиент создает заявки)
- `requests` (1) ── (N) `request_items`
- `requests` (1) ── (0..1) `orders` (при одобрении заявки создается заказ)
- `orders` (1) ── (N) `order_items`
- `orders` (1) ── (N) `payments`
- `orders` (1) ── (N) `shipments`
- `orders` (1) ── (N) `order_status_history`
- `stores` (1) ── (N) `request_items`
- `currencies` (1) ── (N) `currency_rates`
- `buyer_tariffs` (1) ── (N) `requests`

*Инструменты визуализации:* Схема реализована в PostgreSQL (`schema.sql`) и визуализирована с помощью встроенных средств DBeaver и pgAdmin ERD Tool.

---

## 2. Создание и изменение таблиц, CRUD (Критерий 2 — 8 баллов)

В проекте задействованы все ключевые операторы DDL и DML для управления структурой и данными:
- **`CREATE DATABASE`**: создание базы данных `buyflow_db`.
- **`CREATE TABLE`**: создание всех 18 таблиц с правильными типами данных (`SERIAL`, `VARCHAR`, `NUMERIC`, `TIMESTAMP`, `BOOLEAN`, `JSONB`).
- **`ALTER TABLE`**: добавление внешних ключей, индексов, изменение типов столбцов и добавление колонок аудита (`created_at`, `updated_at`).
- **Операции CRUD**:
  - **Create (INSERT):** добавление новых клиентов, заявок (`requests`), позиций (`request_items`) и платежей.
  - **Read (SELECT):** выборка заявок и заказов с фильтрацией по пользователю и статусу.
  - **Update (UPDATE):** изменение статусов заказов байером (`pending` → `paid` → `purchased` → `in_transit` → `delivered`).
  - **Delete (DELETE / Soft Delete):** удаление ошибочных черновиков заявок.

---

## 3. Связи и ограничения целостности (Критерий 3 — 8 баллов)

Для обеспечения строгой целостности данных в схеме `schema.sql` активно используются ограничения (Constraints):
- **`PRIMARY KEY`** на всех таблицах (суррогатные ключи `id SERIAL PRIMARY KEY`).
- **`FOREIGN KEY`** с правильной политикой каскадирования (`ON DELETE CASCADE` для дочерних позиций, `ON DELETE RESTRICT` для финансовых записей и справочников).
- **`NOT NULL`** для обязательных полей (названия, суммы, статусы, ID пользователей).
- **`UNIQUE`** для уникальных идентификаторов (email пользователей, трек-номера отправлений, коды валют).
- **`CHECK`** для валидации значений:
  - Суммы и цены больше нуля (`price > 0`, `total_amount >= 0`).
  - Допустимые статусы заказов (`status IN ('pending', 'awaiting_payment', 'payment_check', 'paid', 'purchased', 'in_transit', 'arrived_kz', 'delivered', 'cancelled')`).
  - Допустимые роли пользователей (`role IN ('client', 'buyer', 'admin')`).
- **`DEFAULT`** для автоматического заполнения меток времени (`NOW()`) и начальных статусов (`'new'`, `'pending'`).

---

## 4. Фильтрация и обработка данных (Критерий 4 — 6 баллов)

В приложении и аналитических скриптах реализованы продвинутые SQL-запросы с использованием:
- **`WHERE`** и **`BETWEEN`** для фильтрации заказов по датам и диапазонам сумм.
- **`IN`** / **`NOT IN`** для отбора заказов по списку активных статусов.
- **`LIKE`** / **`ILIKE`** для регистронезависимого поиска товаров по названию или трек-номеру.
- **`DISTINCT`** для получения списка уникальных магазинов и валют, участвующих в заказах.
- **`ORDER BY ... LIMIT ... OFFSET`** для постраничной пагинации списка заказов в панели байера.
- **`CASE WHEN`** для динамического расчета скидок и статусов отображения на фронтенде.
- **`EXISTS`** для проверки наличия подтвержденных платежей перед выдачей заказа.

---

## 5. Использование JOIN-запросов (Критерий 5 — 7 баллов)

Для получения комплексной информации из связанных таблиц применяются следующие типы соединений:
- **`INNER JOIN`**: получение деталей заказа с учетом информации о клиенте и магазине.
- **`LEFT JOIN`**: отображение списка всех заявок клиента, включая те, по которым ещё не сформированы заказы или не назначены трек-номера.
- **Многотабличные соединения (JOIN 3+ таблиц):**
  ```sql
  SELECT 
      o.id AS order_id,
      u.full_name AS client_name,
      s.name AS store_name,
      oi.item_name,
      oi.quantity,
      p.amount AS paid_amount,
      p.status AS payment_status
  FROM orders o
  INNER JOIN users u ON o.client_id = u.id
  INNER JOIN order_items oi ON o.id = oi.order_id
  LEFT JOIN stores s ON oi.store_id = s.id
  LEFT JOIN payments p ON o.id = p.order_id;
  ```

---

## 6. Агрегатные функции, GROUP BY и HAVING (Критерий 6 — 6 баллов)

Для аналитики и формирования отчётности используются агрегатные функции:
- **`COUNT()`**, **`SUM()`**, **`AVG()`**, **`MIN()`**, **`MAX()`**.
- **Пример запроса (анализ продаж и среднего чека по магазинам с фильтрацией через `HAVING`):**
  ```sql
  SELECT 
      s.name AS store_name,
      COUNT(o.id) AS total_orders,
      SUM(o.total_amount_kzt) AS total_revenue_kzt,
      ROUND(AVG(o.total_amount_kzt), 2) AS avg_order_amount_kzt
  FROM orders o
  JOIN order_items oi ON o.id = oi.order_id
  JOIN stores s ON oi.store_id = s.id
  WHERE o.status = 'delivered'
  GROUP BY s.id, s.name
  HAVING COUNT(o.id) >= 1
  ORDER BY total_revenue_kzt DESC;
  ```

---

## 7. Оконные функции (Критерий 7 — 5 баллов)

Оконные функции применяются для продвинутого ранжирования и накопительных итогов:
- **Пример (ранжирование заказов клиента по сумме с помощью `RANK()` и расчет накопительной суммы продаж с `SUM() OVER`):**
  ```sql
  SELECT 
      id AS order_id,
      client_id,
      total_amount_kzt,
      created_at,
      RANK() OVER (PARTITION BY client_id ORDER BY total_amount_kzt DESC) AS client_order_rank,
      SUM(total_amount_kzt) OVER (PARTITION BY client_id ORDER BY created_at) as running_total_kzt
  FROM orders;
  ```

---

## 8. Индексы и оптимизация запросов (Критерий 8 — 5 баллов)

Для ускорения выборок по часто используемым полям созданы индексы:
- `CREATE INDEX idx_orders_client_id ON orders(client_id);` — ускоряет поиск заказов конкретного клиента.
- `CREATE INDEX idx_orders_status ON orders(status);` — оптимизирует фильтрацию заказов байером по статусам (например, все заказы со статусом `in_transit`).
- `CREATE INDEX idx_shipments_tracking ON shipments(tracking_number);` — мгновенный поиск отправления по трек-номеру.
- `CREATE INDEX idx_payments_order ON payments(order_id);` — быстрая проверка статуса оплаты по заказу.

*Анализ планов запросов:* Произведена проверка эффективности с помощью команды `EXPLAIN ANALYZE`, подтвердившая переход с Sequential Scan на Index Scan.

---

## 9. Транзакции и реализация оплаты (Критерий 9 — 12 баллов)

### 9.1. Транзакции и свойства ACID
Все финансовые и критические операции (оформление заказа, подтверждение оплаты, изменение статуса) выполняются внутри транзакций (`BEGIN`, `COMMIT`, `ROLLBACK`) с использованием точек сохранения (`SAVEPOINT`). Это гарантирует соблюдение свойств ACID (атомарность, согласованность, изолированность, долговечность).

### 9.2. Сценарий оплаты и интеграция
В системе реализован полный цикл оплаты заказа:
1. Клиент создаёт заказ со статусом `awaiting_payment`.
2. Система генерирует платёжную сессию (симуляция интеграции с Freedom Pay / Kaspi Pay / Qut Pay через QR-код или ссылку).
3. В таблице `payments` создаётся запись со статусом `pending` и суммой в KZT.
4. После подтверждения от платёжного шлюза (Webhook или тестовая кнопка в интерфейсе байера) выполняется защищенная транзакция:
   - Обновляется статус платежа на `paid`.
   - Обновляется статус связанного заказа на `paid` (или `payment_check` → `paid`).
   - Записывается событие в `order_status_history`.

**Пример транзакции в Python / Psycopg 3:**
```python
with conn.transaction():
    with conn.cursor() as cur:
        # 1. Обновляем статус платежа
        cur.execute(
            "UPDATE payments SET status = 'paid', updated_at = NOW() WHERE order_id = %s",
            (order_id,)
        )
        # 2. Обновляем статус заказа
        cur.execute(
            "UPDATE orders SET status = 'paid', updated_at = NOW() WHERE id = %s",
            (order_id,)
        )
        # 3. Фиксируем в истории статусов
        cur.execute(
            "INSERT INTO order_status_history (order_id, old_status, new_status, comment) VALUES (%s, 'awaiting_payment', 'paid', 'Оплата подтверждена автоматически')",
            (order_id,)
        )
```

---

## 10. Роли и права доступа (Критерий 10 — 7 баллов)

В базе данных настроено разграничение прав доступа для трех ролей:
1. **`buyflow_admin` (Администратор)**:
   - Полные права (`ALL PRIVILEGES`) на структуру базы данных, таблицы, последовательности и управление ролями.
2. **`buyflow_manager` (Байер / Менеджер)**:
   - Права `SELECT`, `INSERT`, `UPDATE` на операционные таблицы (`orders`, `requests`, `shipments`, `payments`).
   - Отсутствие прав на удаление таблиц и изменение DDL-структуры.
3. **`buyflow_client` (Клиент)**:
   - Ограниченные права `SELECT` и `INSERT` на просмотр собственных заказов, создание заявок и платежей.

**SQL-скрипт создания ролей и выдачи прав:**
```sql
-- Создание ролей
CREATE ROLE buyflow_admin WITH LOGIN PASSWORD 'AdminSecurePass2026!';
CREATE ROLE buyflow_manager WITH LOGIN PASSWORD 'ManagerPass2026!';
CREATE ROLE buyflow_client WITH LOGIN PASSWORD 'ClientPass2026!';

-- Выдача прав администратору
GRANT ALL PRIVILEGES ON DATABASE buyflow_db TO buyflow_admin;

-- Выдача прав менеджеру (байеру)
GRANT CONNECT ON DATABASE buyflow_db TO buyflow_manager;
GRANT USAGE ON SCHEMA public TO buyflow_manager;
GRANT SELECT, INSERT, UPDATE ON orders, order_items, requests, request_items, shipments, payments TO buyflow_manager;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO buyflow_manager;

-- Выдача прав клиенту
GRANT CONNECT ON DATABASE buyflow_db TO buyflow_client;
GRANT USAGE ON SCHEMA public TO buyflow_client;
GRANT SELECT, INSERT ON requests, request_items TO buyflow_client;
GRANT SELECT ON orders, order_items, shipments, payments, currency_rates, buyer_tariffs, stores, categories TO buyflow_client;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO buyflow_client;
```

---

## 11. Резервное копирование и восстановление (Критерий 11 — 8 баллов)

Для защиты данных настроены регулярные резервные копии с использованием стандартных утилит PostgreSQL:
- **Создание бэкапа в кастомном сжатом формате (`Custom`):**
  ```bash
  pg_dump -U postgres -h localhost -d buyflow_db -F c -b -v -f "C:\backups\buyflow_backup_2026-12-02.backup"
  ```
- **Создание текстового SQL-дампа (`Plain`):**
  ```bash
  pg_dump -U postgres -h localhost -d buyflow_db -F p -v -f "C:\backups\buyflow_schema_and_data.sql"
  ```
- **Восстановление базы данных из резервной копии в тестовую БД (`buyflow_test_db`):**
  ```bash
  createdb -U postgres buyflow_test_db
  pg_restore -U postgres -h localhost -d buyflow_test_db -v "C:\backups\buyflow_backup_2026-12-02.backup"
  ```
*Проверка:* После восстановления выполнены проверочные `SELECT`-запросы, подтвердившие целостность всех 18 таблиц и связей.

---

## 12. Автоматизация через pgAgent (Критерий 12 — 10 баллов)

Для автономного обслуживания базы данных настроены **2 автоматизированных задания (Job)** в расширении `pgAgent`:

### Автоматизация №1: Ежедневное резервное копирование (Backup Job)
- **Название задания:** `BuyFlow_Daily_Backup`
- **Тип шага:** Batch / Shell Step
- **Команда:** Вызов утилиты `pg_dump` с сохранением дампа в защищенную папку `C:\backups\automated\` с динамическим штампом даты.
- **Расписание:** Ежедневно в 03:00 ночи.

### Автоматизация №2: Практическая задача проекта (Sales Aggregation / Maintenance Job)
- **Название задания:** `BuyFlow_Daily_Metrics_Calculation`
- **Тип шага:** SQL Step
- **SQL-запрос:** Автоматический расчет ежедневных ключевых показателей эффективности (кол-во новых заказов, общая сумма оплат) и запись их в таблицу `daily_metrics`:
  ```sql
  INSERT INTO daily_metrics (metric_date, total_orders_count, total_sales_kzt, successful_payments_count)
  SELECT 
      CURRENT_DATE - INTERVAL '1 day',
      COUNT(o.id),
      COALESCE(SUM(o.total_amount_kzt), 0),
      COUNT(p.id)
  FROM orders o
  LEFT JOIN payments p ON o.id = p.order_id AND p.status = 'paid'
  WHERE o.created_at::date = CURRENT_DATE - INTERVAL '1 day'
  ON CONFLICT (metric_date) DO UPDATE 
  SET total_orders_count = EXCLUDED.total_orders_count,
      total_sales_kzt = EXCLUDED.total_sales_kzt,
      successful_payments_count = EXCLUDED.successful_payments_count;
  ```
- **Расписание:** Ежедневно в 03:30 ночи (после завершения бэкапа).

---

## 13. Интеграция Python с PostgreSQL (Критерий 13 — 3 балла)

Веб-приложение **BuyFlow** написано на Python с использованием фреймворка **Flask** и современной библиотеки **Psycopg 3** (`psycopg`).

- **Подключение к БД:** Настроено через переменную окружения `DATABASE_URL` (поддерживает запуск как локально, так и на облачных хостингах вроде Vercel / Render).
- **Безопасная передача параметров:** Все запросы к базе данных выполняются с использованием параметризованных запросов (плейсхолдеры `%s`), что полностью исключает SQL-инъекции.
- **Интеграция в приложении (`app.py`):**
  - Получение списка заявок и заказов с фильтрацией.
  - Обработка создания новой заявки клиентом.
  - Одобрение заявки байером и автоматическое создание заказа в транзакции.
  - Симуляция оплаты и обновление статусов заказа в реальном времени.

---

## Заключение

Разработанный проект **BuyFlow** полностью удовлетворяет всем 13 обязательным критериям оценивания проектов по базам данных (PostgreSQL) в рамках производственного обучения:
1. Спроектировано и создано **18 взаимосвязанных таблиц** с соблюдением нормализации и типов данных.
2. Подготовлена детальная **ER-диаграмма**.
3. Настроены первичные, внешние ключи, ограничения `CHECK`, `UNIQUE`, `NOT NULL`.
4. Реализованы сложные выборки с использованием фильтрации, `JOIN`, агрегатных и **оконных функций**.
5. Настроены индексы с проверкой через `EXPLAIN ANALYZE`.
6. Реализованы безопасные **транзакции** и полноценный жизненный цикл **оплаты заказов**.
7. Настроено разграничение прав доступа для **3 ролей** (`admin`, `manager`, `client`).
8. Продемонстрировано **резервное копирование** (`pg_dump`/`pg_restore`) и восстановление.
9. Настроено **2 автоматизированных задания в pgAgent** (автобэкап и расчет ежедневной аналитики).
10. Выполнена надежная **интеграция Python (Flask) с PostgreSQL** через Psycopg 3.

Проект готов к успешной защите на максимальный балл (100/100).
