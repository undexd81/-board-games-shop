-- Только на отдельной тестовой копии базы после schema.sql и seed.sql.
-- Выполнить один раз: добавляем 100000 выданных заказов с выдачей в 2025 году.
INSERT INTO orders (customer_id, employee_id, status, created_at, paid_at, issued_at, total_amount)
SELECT NULL, 1, 'выдан', '2025-01-01 00:00+00'::timestamptz,
       '2025-01-01 01:00+00'::timestamptz,
       '2025-01-01 02:00+00'::timestamptz + n * interval '1 second', 0
FROM generate_series(1, 100000) AS s(n);
ANALYZE orders;
-- Тот же фильтр и тот же отчёт №1 из reports.sql (UTC).
SET TIME ZONE 'UTC';
EXPLAIN (ANALYZE, BUFFERS)
SELECT date_trunc('month', o.issued_at) AS month,
       e.id AS employee_id, e.full_name,
       count(*) AS issued_orders, sum(o.total_amount) AS total_amount
FROM orders o JOIN employees e ON e.id = o.employee_id
WHERE o.status = 'выдан'
  AND o.issued_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
  AND o.issued_at < TIMESTAMPTZ '2026-12-01 00:00:00+00'
GROUP BY date_trunc('month', o.issued_at), e.id, e.full_name
HAVING count(*) >= 3 ORDER BY month, e.id;
CREATE INDEX orders_issued_at_issued_idx ON orders (issued_at) WHERE status = 'выдан';
ANALYZE orders;
EXPLAIN (ANALYZE, BUFFERS)
SELECT date_trunc('month', o.issued_at) AS month,
       e.id AS employee_id, e.full_name,
       count(*) AS issued_orders, sum(o.total_amount) AS total_amount
FROM orders o JOIN employees e ON e.id = o.employee_id
WHERE o.status = 'выдан'
  AND o.issued_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
  AND o.issued_at < TIMESTAMPTZ '2026-12-01 00:00:00+00'
GROUP BY date_trunc('month', o.issued_at), e.id, e.full_name
HAVING count(*) >= 3 ORDER BY month, e.id;
