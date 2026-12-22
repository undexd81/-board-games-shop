-- ДЗ 4. Отчёты магазина настольных игр; PostgreSQL.
-- Запустить после schema.sql и seed.sql из ДЗ 2 на заполненной базе.
-- Для воспроизводимого разбиения по месяцам используем UTC.
SET TIME ZONE 'UTC';

-- 1. Сколько заказов выдал каждый сотрудник в ноябре 2026 года?
-- Выводим только группы с не менее чем тремя выдачами. Период [1 ноября,
-- 1 декабря): заказ 1, выданный 1 ноября в 00:00 UTC, включён; заказ 2,
-- выданный 1 декабря в 00:00 UTC, исключён. Сумма — стоимость заказов.
-- Контроль: сотрудники 1, 3, 4, 5 — по 3 выдачи; сотрудник 2 — 2,
-- поэтому HAVING его исключает. Заказ 1 входит, заказ 2 — нет.
-- Этот отчёт выбран для страницы отчётов в ДЗ 7.
SELECT date_trunc('month', o.issued_at) AS month,
       e.id AS employee_id, e.full_name,
       count(*) AS issued_orders, sum(o.total_amount) AS total_amount
FROM orders o
JOIN employees e ON e.id = o.employee_id
WHERE o.status = 'выдан'
  AND o.issued_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
  AND o.issued_at <  TIMESTAMPTZ '2026-12-01 00:00:00+00'
GROUP BY date_trunc('month', o.issued_at), e.id, e.full_name
HAVING count(*) >= 3
ORDER BY month, e.id;

-- 2. Какие заказы к контрольному моменту ожидали выдачи дольше среднего?
-- Контрольный момент: 2026-12-02 00:00 UTC. Рассматриваем созданные к
-- этому моменту заказы, которые ещё не выданы и не отменены. Возраст считаем
-- от created_at до контрольного момента. Среднее в подзапросе — по той же
-- выборке. Это срок ожидания, не просрочка: срок выдачи в схеме не задан.
-- Для исторической реконструкции отменённых заказов нужна дата отмены;
-- в этом тестовом наборе выбран контрольный момент после всех событий.
-- Контроль: среднее по заказам 16–19 — 28 дней 20 часов 30 минут.
-- Заказ 16 создан 3 ноября в 02:00 UTC: ожидание 28 дней 22 часа;
-- он выше среднего, как и заказ 17 (28 дней 21 час).
WITH waiting AS (
    SELECT id, created_at,
           TIMESTAMPTZ '2026-12-02 00:00:00+00' - created_at AS waiting_time
    FROM orders
    WHERE created_at <= TIMESTAMPTZ '2026-12-02 00:00:00+00'
      AND status IN ('создан', 'оплачен')
      AND (issued_at IS NULL OR issued_at > TIMESTAMPTZ '2026-12-02 00:00:00+00')
)
SELECT id AS order_id, created_at, waiting_time
FROM waiting
WHERE waiting_time > (SELECT avg(waiting_time) FROM waiting)
ORDER BY waiting_time DESC, id;

-- 3. Какие события выдачи заказов и приёмки поставок были в октябре и ноябре?
-- Обе части возвращают время события (timestamptz), тип (text), ID (bigint).
-- UNION ALL сохраняет все события, даже совпадающие по времени.
-- Контроль: 20 приёмок поставок и 14 выдач заказов, всего 34 события;
-- например, приёмка 1 — 15 октября 10:00 UTC, выдача 1 — 1 ноября 00:00 UTC.
SELECT o.issued_at AS event_time, 'выдача заказа'::text AS event_type,
       o.id AS entity_id
FROM orders o
WHERE o.issued_at >= TIMESTAMPTZ '2026-10-01 00:00:00+00'
  AND o.issued_at < TIMESTAMPTZ '2026-12-01 00:00:00+00'
UNION ALL
SELECT d.received_at AS event_time, 'приёмка поставки'::text AS event_type,
       d.id AS entity_id
FROM deliveries d
WHERE d.received_at >= TIMESTAMPTZ '2026-10-01 00:00:00+00'
  AND d.received_at < TIMESTAMPTZ '2026-12-01 00:00:00+00'
ORDER BY event_time, event_type, entity_id;
