# ДЗ 6: импорт, экспорт и индекс

Проверено на PostgreSQL 17. Все команды выполнять на тестовой базе, не на рабочей. CSV в UTF-8, разделитель запятая, первая строка — заголовки. Выполняйте команды из каталога с CSV, где доступен клиент `psql`; в примерах имя базы `boardgames6`.

## Подготовка и импорт

Создать новую базу и выполнить schema.sql и seed.sql из корня проекта:

```sh
createdb boardgames6
psql -X -v ON_ERROR_STOP=1 -d boardgames6 -f schema.sql
psql -X -v ON_ERROR_STOP=1 -d boardgames6 -f seed.sql
psql -X -d boardgames6
```

В одном сеансе psql (файлы должны лежать в текущем каталоге psql):

```sql
SELECT count(*) FROM suppliers;
\copy suppliers (name, phone, email) FROM 'suppliers.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
SELECT count(*) FROM suppliers;
\copy suppliers (name, phone, email) FROM 'invalid_supplier.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
SELECT count(*) FROM suppliers;
```

До — 20, успешный импорт — `COPY 3`, после — 23. Три строки без заголовка, поля указаны в порядке CSV; идентификаторы создаёт identity. Проверочный некорректный файл содержит одну запись с именем уже импортированного поставщика. Ошибка PostgreSQL:

```text
ERROR: duplicate key value violates unique constraint "suppliers_name_key"
DETAIL: Key (name)=(Поставщик «Новая полка») already exists.
CONTEXT: COPY suppliers, line 2
```

Причина — уникальное ограничение имени; после неудачного COPY число строк остаётся 23. Успешный импорт нужно запустить до проверки ошибки. Повторное использование той же базы без очистки не предусмотрено.

## Экспорт отчёта из ДЗ 4

В том же сеансе psql запустить эту команду одной строкой; она перезапишет локальный report.csv:

```sql
SET TIME ZONE 'UTC';
\copy (SELECT date_trunc('month', o.issued_at) AS month, e.id AS employee_id, e.full_name, count(*) AS issued_orders, sum(o.total_amount) AS total_amount FROM orders o JOIN employees e ON e.id = o.employee_id WHERE o.status = 'выдан' AND o.issued_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00' AND o.issued_at < TIMESTAMPTZ '2026-12-01 00:00:00+00' GROUP BY date_trunc('month', o.issued_at), e.id, e.full_name HAVING count(*) >= 3 ORDER BY month, e.id) TO 'report.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
```

Сверено с первым запросом reports.sql при часовом поясе UTC: 4 строки; столбцы в порядке `month,employee_id,full_name,issued_orders,total_amount`. Например: `2026-11-01 00:00:00+00,1,Алиса Зайцева,3,11475.00`. Это те же данные, что выводит SELECT; время и формат могут отличаться при изменении настроек сеанса.

## Сравнение планов

Используйте **другую свежую тестовую базу**, созданную теми же schema.sql и seed.sql. Скрипт index_test.sql выполняется один раз и добавляет 100 000 искусственных выданных заказов за 2025 год (без позиций; набор только для эксперимента). Сначала обновляет статистику `ANALYZE`, снимает EXPLAIN ANALYZE первого отчёта ДЗ 4, создаёт частичный индекс по `issued_at` для выданных заказов, обновляет статистику и повторяет тот же запрос с теми же значениями. В обеих фазах 100 020 заказов; условию ноября соответствуют 14.

```sh
createdb boardgames6_index
psql -X -v ON_ERROR_STOP=1 -d boardgames6_index -f schema.sql
psql -X -v ON_ERROR_STOP=1 -d boardgames6_index -f seed.sql
psql -X -v ON_ERROR_STOP=1 -d boardgames6_index -f index_test.sql
```

Полные планы тестового запуска сохранены в plans.txt. До индекса использовался `Seq Scan on orders`, после — `Index Scan using orders_issued_at_issued_idx`. Индекс помогает отобрать выданные заказы по диапазону дат; выбор индекса ожидаем при малой доле подходящих строк. В конкретном запуске время выполнения было примерно 7,424 мс и 0,107 мс соответственно; времена и даже выбранный план зависят от окружения и статистики. Сравнение выполнено без изменения настроек планировщика.
