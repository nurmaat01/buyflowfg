# Операции базы данных для защиты

`queries.sql` содержит примеры CRUD, изменения схемы, фильтрации, JOIN, агрегатных и оконных функций, `EXPLAIN`, транзакции и платежного сценария. Примеры с `:parameter` оставлены шаблонами для разбора; заменяйте параметры реальными ID перед выполнением.

## Роли

Выполнить `database_roles.sql` владельцем базы. Оно создаёт три демонстрационные роли (`buyflow_admin`, `buyflow_manager`, `buyflow_user`) с разным доступом и отдельную login-роль `buyflow_app` для Python. Задайте пароль `buyflow_app` отдельно в pgAdmin или через `psql` (`\password buyflow_app`), затем используйте его только в `DATABASE_URL`. Роль приложения получает права на таблицы, нужные текущему сценарию, без права изменять схему.

## Резервная копия и восстановление

Команды выполнять из терминала с установленными PostgreSQL `pg_dump`, `createdb`, `pg_restore`:

```powershell
pg_dump -h localhost -U postgres -Fc -f buyflow_backup.dump buyflow
createdb -h localhost -U postgres buyflow_restore_check
pg_restore -h localhost -U postgres -d buyflow_restore_check buyflow_backup.dump
psql -h localhost -U postgres -d buyflow_restore_check -c "SELECT count(*) FROM information_schema.tables WHERE table_schema='public'"
psql -h localhost -U postgres -d buyflow_restore_check -c "SELECT count(*) FROM users"
```

Формат `-Fc` — custom архив для `pg_restore`; plain SQL — текстовый дамп, восстанавливаемый через `psql -f`.

## Два задания pgAgent

Сначала установите/подключите расширение pgAgent и запустите службу pgAgent для той же PostgreSQL-инсталляции. В pgAdmin создайте два расписания и сохраните скриншоты настроек и истории выполнения.

1. `BuyFlow backup`: Batch step с командой `pg_dump -h localhost -U postgres -Fc -f <путь>/buyflow_backup.dump buyflow`; расписание ежедневно. Создайте папку заранее, задайте подходящий полный путь, настройте ротацию/уникальное имя файлов и используйте защищённый `.pgpass`/служебный аккаунт. Не вставляйте пароль в команду.
2. `BuyFlow daily metrics`: SQL step в базе `buyflow`, расписание ежедневно:

```sql
INSERT INTO daily_order_metrics(report_date,orders_count,paid_revenue_kzt)
SELECT CURRENT_DATE,COUNT(*),COALESCE(SUM(total_kzt) FILTER (WHERE status IN ('paid','purchased','in_transit','arrived','delivered')),0)
FROM orders
ON CONFLICT(report_date) DO UPDATE SET orders_count=EXCLUDED.orders_count,
paid_revenue_kzt=EXCLUDED.paid_revenue_kzt,generated_at=now();
```

Проверьте, что в pgAgent видны успешные запуски обоих заданий и что обновилась строка сегодняшней даты в `daily_order_metrics`.
