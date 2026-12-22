-- ДЗ 5. Добавление игры в созданный заказ (PostgreSQL).
-- Тест: новая пустая база, затем schema.sql и seed.sql из ДЗ 2.
-- Выполнять последовательно в одной вкладке / одном подключении.
-- Сценарий Б выполняйте ПО КОМАНДАМ: ошибка запланирована, после неё
-- отдельной командой отправьте ROLLBACK. В psql использовать обычный режим
-- ON_ERROR_STOP=off; при ON_ERROR_STOP=on клиент завершится на ошибке.
-- Данные повторного запуска следует восстановить из seed.sql в новой базе.
-- В приложении нужно также блокировать строку заказа, проверять его статус,
-- наличие товара и обрабатывать ошибки в транзакции. Данные здесь фиксированы.

-- СЦЕНАРИЙ А: заказ 18, игра 20, количество 1, цена 3300.
-- До: заказ создан, сумма 3050; игра 20: остаток 30, резерв 0;
-- позиции (18,20) нет. После: сумма 6350; резерв 1; позиция есть.
SELECT o.id, o.status, o.total_amount, g.id AS game_id, g.stock_quantity,
       g.reserved_quantity, i.quantity, i.unit_price
FROM orders o CROSS JOIN games g
LEFT JOIN order_items i ON i.order_id = 18 AND i.game_id = g.id
WHERE o.id = 18 AND g.id = 20;

BEGIN;
-- Сначала резервируем 1 экземпляр, затем добавляем позицию и обновляем сумму.
UPDATE games SET reserved_quantity = reserved_quantity + 1 WHERE id = 20;
INSERT INTO order_items (order_id, game_id, quantity, unit_price)
VALUES (18, 20, 1, 3300.00);
UPDATE orders SET total_amount = (
    SELECT sum(quantity * unit_price) FROM order_items WHERE order_id = 18
) WHERE id = 18;
COMMIT;

SELECT o.id, o.status, o.total_amount, g.id AS game_id, g.stock_quantity,
       g.reserved_quantity, i.quantity, i.unit_price
FROM orders o CROSS JOIN games g
LEFT JOIN order_items i ON i.order_id = 18 AND i.game_id = g.id
WHERE o.id = 18 AND g.id = 20;

-- СЦЕНАРИЙ Б: заказ 19 и игра 18, отдельно от сценария А.
-- До: заказ создан, сумма 6350; игра 18: остаток 30, резерв 1;
-- позиции (19,18) нет. После первого UPDATE резерв станет 2.
SELECT o.id, o.status, o.total_amount, g.id AS game_id, g.stock_quantity,
       g.reserved_quantity, i.quantity, i.unit_price
FROM orders o CROSS JOIN games g
LEFT JOIN order_items i ON i.order_id = 19 AND i.game_id = g.id
WHERE o.id = 19 AND g.id = 18;

BEGIN;
UPDATE games SET reserved_quantity = reserved_quantity + 1 WHERE id = 18;
-- Запустить и сохранить этот результат ДО намеренной ошибки: резерв = 2.
SELECT o.id, o.total_amount, g.id AS game_id, g.stock_quantity,
       g.reserved_quantity, i.quantity, i.unit_price
FROM orders o CROSS JOIN games g
LEFT JOIN order_items i ON i.order_id = 19 AND i.game_id = g.id
WHERE o.id = 19 AND g.id = 18;

-- Намеренная ошибка на втором шаге: игры 999999 нет (FK game_id).
INSERT INTO order_items (order_id, game_id, quantity, unit_price)
VALUES (19, 999999, 1, 3050.00);
-- PostgreSQL: ERROR: insert or update on table "order_items" violates foreign
-- key constraint "order_items_game_id_fkey"; Key (game_id)=(999999) is not
-- present in table "games". Теперь отдельно выполнить ROLLBACK в том же сеансе.
ROLLBACK;

-- После отката состояние совпадает с исходным: сумма 6350, резерв 1,
-- позиции (19,18) нет; попытка вставки (19,999999) тоже не сохранилась.
SELECT o.id, o.status, o.total_amount, g.id AS game_id, g.stock_quantity,
       g.reserved_quantity, i.quantity, i.unit_price
FROM orders o CROSS JOIN games g
LEFT JOIN order_items i ON i.order_id = 19 AND i.game_id = g.id
WHERE o.id = 19 AND g.id = 18;
SELECT count(*) AS invalid_positions FROM order_items
WHERE order_id = 19 AND game_id = 999999; -- 0
