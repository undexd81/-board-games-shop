-- ДЗ 3. Магазин настольных игр. PostgreSQL.
-- Перед запуском создать пустую базу и выполнить schema.sql, затем seed.sql.

-- 1. Список для менеджера: первые 10 выданных заказов с именем сотрудника.
-- Вход: статус «выдан», LIMIT 10. Ожидается 10 строк из 15 выданных;
-- порядок — сначала последние выдачи, при совпадении времени — больший ID.
-- Этот результат планируется использовать для страницы списка заказов в ДЗ 7.
SELECT o.id AS order_id, e.full_name AS employee, o.issued_at,
       o.total_amount
FROM orders AS o
JOIN employees AS e ON e.id = o.employee_id
WHERE o.status = 'выдан'
ORDER BY o.issued_at DESC, o.id DESC
LIMIT 10;

-- 2. Поиск игр для менеджера: фрагмент названия и наличие на складе.
-- Вход: «остров» и доступный остаток больше 0. Ожидается 1 строка:
-- «Остров сокровищ». Для второй проверки в ЭТОМ запросе замените
-- «остров» на «дракон»: ожидается «Долина драконов». Верните значение
-- обратно после проверки. Доступный остаток = весь остаток минус резерв.
SELECT id, title, price, stock_quantity - reserved_quantity AS available
FROM games
WHERE title ILIKE '%остров%'
  AND stock_quantity - reserved_quantity > 0
ORDER BY title, id;

-- 3. Список операций для менеджера: дата выдачи, понятный статус и время.
-- Вход: контрольный момент 2026-12-02 00:00 UTC, заказы 1, 16, 20.
-- Для заказов без выдачи считаем часы до контрольного момента; иначе —
-- до выдачи. Ожидаются соответственно статусы «Выдан», «Оплачен, не выдан»,
-- «Отменён»; у заказов 16 и 20 issued_at IS NULL, у 1 дата присутствует.
-- Для анонимного заказа 20 COALESCE покажет «Покупатель не указан».
-- Продолжительность — фактические часы между моментами, без округления до дней.
SELECT o.id AS order_id,
       COALESCE(c.full_name, 'Покупатель не указан') AS customer,
       o.created_at, o.issued_at,
       CASE
         WHEN o.status = 'отменён' THEN 'Отменён'
         WHEN o.issued_at IS NULL AND o.status = 'оплачен' THEN 'Оплачен, не выдан'
         WHEN o.issued_at IS NULL THEN 'Создан, не выдан'
         ELSE 'Выдан'
       END AS display_status,
       EXTRACT(EPOCH FROM (COALESCE(o.issued_at, TIMESTAMPTZ '2026-12-02 00:00:00+00') - o.created_at)) / 3600 AS elapsed_hours
FROM orders AS o
LEFT JOIN customers AS c ON c.id = o.customer_id
WHERE o.id IN (1, 16, 20)
ORDER BY o.id;
