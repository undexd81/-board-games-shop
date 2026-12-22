-- Выполнять один раз после schema.sql на пустых таблицах.
BEGIN;
INSERT INTO customers (full_name, phone, email, created_at)
SELECT names[n], '+7999000' || lpad(n::text, 4, '0'),
       CASE WHEN n % 4 = 0 THEN NULL ELSE 'customer' || n || '@example.org' END,
       '2026-10-01 10:00+00'::timestamptz + n * interval '1 hour'
FROM generate_series(1, 20) AS s(n)
CROSS JOIN (SELECT ARRAY['Анна Смирнова','Иван Волков','Мария Орлова','Алексей Морозов','Елена Соколова','Дмитрий Лебедев','Ольга Новикова','Павел Кузнецов','Наталья Попова','Андрей Васильев','Ирина Петрова','Максим Федоров','Светлана Михайлова','Сергей Егоров','Юлия Павлова','Николай Козлов','Вера Степанова','Роман Никитин','Татьяна Белова','Кирилл Громов'] AS names) a;
INSERT INTO employees (full_name, role, phone)
SELECT names[n], CASE WHEN n <= 10 THEN 'менеджер' ELSE 'кладовщик' END,
 '+7999111' || lpad(n::text,4,'0')
FROM generate_series(1,20) s(n)
CROSS JOIN (SELECT ARRAY['Алиса Зайцева','Борис Фомин','Виктория Тарасова','Глеб Романов','Дарья Сидорова','Егор Антонов','Жанна Титова','Захар Крылов','Инна Максимова','Лев Данилов','Майя Воронова','Никита Афанасьев','Оксана Гусева','Пётр Баранов','Регина Фролова','Семён Белов','Ульяна Фролова','Фёдор Кудрявцев','Элина Власова','Ярослав Савин'] AS names) a;
INSERT INTO suppliers (name, phone, email)
SELECT 'Поставщик «' || names[n] || '»', '+7999222' || lpad(n::text,4,'0'), 'supplier' || n || '@example.org'
FROM generate_series(1,20) s(n)
CROSS JOIN (SELECT ARRAY['Кубик','Фишка','Карточка','Мипл','Игровой дом','Пешка','Стратег','Круг игроков','Синий дракон','Полка игр','Два кубика','Лис и гусь','Картонный мир','Игромания','Час игры','Ход конём','Шесть граней','Клуб игроков','Семейный вечер','Мир приключений'] AS names) a;
INSERT INTO games (title,publisher,genre,age_limit,players_from,players_to,price,sku)
SELECT titles[n], publishers[(n-1)%4+1], genres[(n-1)%4+1],
 CASE WHEN n%3=0 THEN 8 ELSE 12 END, 2, 4 + (n%3), 800 + n*125,
 'GAME-' || lpad(n::text,3,'0')
FROM generate_series(1,20) s(n)
CROSS JOIN (SELECT ARRAY['Остров сокровищ','Лесные тропы','Космический рейс','Замок мастеров','Морские торговцы','Тайна маяка','Город гильдий','Долина драконов','Поезд на север','Карта королевства','Подземелье героев','Сад чудес','Башня алхимика','Охота за кометой','Тайные агенты','Затерянный храм','Портовые города','Гонки по пустыне','Кафе на углу','Зимняя экспедиция'] titles,
 ARRAY['Игры и мир','Картонный лис','Семейный круг','Мир приключений'] publishers,
 ARRAY['стратегия','семейная','приключения','карточная'] genres) a;
-- Двадцать принятых поставок, каждая для отдельной игры; игры 1–19 поступили по 30, игра 20 не продавалась.
INSERT INTO deliveries (supplier_id,employee_id,status,received_at,invoice_number)
SELECT n, 11 + (n-1)%10, 'принята', '2026-10-15 09:00+00'::timestamptz + n*interval '1 hour', 'INV-' || lpad(n::text,3,'0')
FROM generate_series(1,20) s(n);
INSERT INTO delivery_items (delivery_id,game_id,quantity,unit_cost)
SELECT n,n,30,500+n*50 FROM generate_series(1,20) s(n);
UPDATE games g SET stock_quantity = x.qty
FROM (SELECT game_id, sum(quantity)::integer qty FROM delivery_items GROUP BY game_id) x WHERE x.game_id=g.id;
-- Заказы 1–15 выданы, 16–17 оплачены, 18–19 созданы, 20 отменён.
-- Первый выдан 1 ноября ровно в 00:00 UTC, второй — 1 декабря ровно в 00:00 UTC.
INSERT INTO orders (customer_id,employee_id,status,created_at,paid_at,issued_at)
SELECT CASE WHEN n=20 THEN NULL ELSE n END, 1+(n-1)%5,
 CASE WHEN n<=15 THEN 'выдан' WHEN n<=17 THEN 'оплачен' WHEN n<=19 THEN 'создан' ELSE 'отменён' END,
 CASE WHEN n=1 THEN '2026-10-31 22:00+00'::timestamptz WHEN n=2 THEN '2026-11-30 22:00+00'::timestamptz ELSE '2026-11-02 10:00+00'::timestamptz + n*interval '1 hour' END,
 CASE WHEN n=1 THEN '2026-10-31 23:00+00'::timestamptz WHEN n=2 THEN '2026-11-30 23:00+00'::timestamptz WHEN n<=17 THEN '2026-11-02 11:00+00'::timestamptz + n*interval '1 hour' END,
 CASE WHEN n=1 THEN '2026-11-01 00:00+00'::timestamptz WHEN n=2 THEN '2026-12-01 00:00+00'::timestamptz WHEN n<=15 THEN '2026-11-02 12:00+00'::timestamptz + n*interval '1 hour' END
FROM generate_series(1,20) s(n);
-- Двадцать заказов, несколько включают две разные игры; цена фиксируется в позиции.
INSERT INTO order_items (order_id,game_id,quantity,unit_price)
SELECT n, 1+(n-1)%19, 1+(n%3), g.price FROM generate_series(1,20) s(n) JOIN games g ON g.id=1+(n-1)%19;
INSERT INTO order_items (order_id,game_id,quantity,unit_price)
SELECT n, n+5, 1, g.price FROM generate_series(1,5) s(n) JOIN games g ON g.id=n+5;
UPDATE orders o SET total_amount=x.total FROM (SELECT order_id,sum(quantity*unit_price) total FROM order_items GROUP BY order_id) x WHERE x.order_id=o.id;
-- Приводим склад к состоянию после поставок, выдач и действующих резервов.
UPDATE games g SET stock_quantity = g.stock_quantity - COALESCE(x.sold,0), reserved_quantity = COALESCE(x.reserved,0)
FROM (SELECT i.game_id, sum(i.quantity) FILTER (WHERE o.status='выдан')::integer AS sold,
 sum(i.quantity) FILTER (WHERE o.status IN ('создан','оплачен'))::integer AS reserved
 FROM order_items i JOIN orders o ON o.id=i.order_id GROUP BY i.game_id) x WHERE g.id=x.game_id;
COMMIT;
