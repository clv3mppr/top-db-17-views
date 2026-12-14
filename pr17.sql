.read seed.sql
-- ================== МЕНЮ БАЗЫ ПРОКАТА ==================
-- 1 СОЗДАТЬ: пять видов. 2 ПОКАЗАТЬ. 3 НАЙТИ. 4 ИЗМЕНИТЬ. 5 УДАЛИТЬ.
-- 1. СОЗДАТЬ
DROP VIEW IF EXISTS v_open_full;
DROP VIEW IF EXISTS v_rentals_full;
DROP VIEW IF EXISTS v_client_totals;
DROP VIEW IF EXISTS v_open;
DROP VIEW IF EXISTS v_price;
-- Прайс: какие инструменты и цены доступны?
CREATE VIEW v_price AS SELECT name,price_per_day FROM tools;
-- На руках: какие выдачи ещё не возвращены?
CREATE VIEW v_open AS SELECT id,client_id,tool_id,rent_date,deposit FROM rentals WHERE return_date IS NULL;
-- Карточка выдачи: кто, что и когда взял?
CREATE VIEW v_rentals_full AS SELECT r.id,c.name AS client,t.name AS tool,r.rent_date,r.return_date,r.deposit FROM rentals r JOIN clients c ON c.id=r.client_id JOIN tools t ON t.id=r.tool_id;
-- Сводка: сколько выдач и залога у каждого клиента, включая клиентов без выдач?
CREATE VIEW v_client_totals AS SELECT c.id,c.name,COUNT(r.id) AS rentals_count,COALESCE(SUM(r.deposit),0) AS deposits_total FROM clients c LEFT JOIN rentals r ON r.client_id=c.id GROUP BY c.id,c.name;
-- Вид поверх вида: невозвращённые выдачи с именами.
CREATE VIEW v_open_full AS SELECT id,client,tool,rent_date,return_date,deposit FROM v_rentals_full WHERE return_date IS NULL;
-- 2. ПОКАЗАТЬ
SELECT * FROM v_price;
SELECT * FROM v_open;
SELECT * FROM v_rentals_full;
SELECT * FROM v_client_totals;
SELECT * FROM v_open_full;
SELECT name,type FROM sqlite_master WHERE type='view' ORDER BY name; -- 5 видов
-- 3. НАЙТИ: уточняющие запросы по каждому пункту.
SELECT * FROM v_price WHERE price_per_day>=120 ORDER BY price_per_day DESC;
SELECT * FROM v_open WHERE deposit>=800 ORDER BY id;
SELECT * FROM v_rentals_full WHERE client='Иванов Пётр' ORDER BY rent_date;
SELECT * FROM v_client_totals WHERE rentals_count>=2 ORDER BY deposits_total DESC;
SELECT client,tool FROM v_open_full ORDER BY client;
INSERT INTO rentals VALUES(9,1,4,'2026-11-25',NULL,250);
SELECT COUNT(*) FROM v_open; -- Вид сразу видит новую строку: 3 -> 4.
-- 4. ИЗМЕНИТЬ: родной путь SQLite — DROP и CREATE.
-- ALTER VIEW и CREATE OR REPLACE VIEW здесь не поддерживаются; реальные ошибки в experiments.py.
DROP VIEW v_price;
CREATE VIEW v_price AS SELECT name,price_per_day,category FROM tools;
SELECT * FROM v_price ORDER BY name;
-- 5. УДАЛИТЬ: снимаем надстройку, проверяем таблицу, восстанавливаем.
DROP VIEW v_open_full;
SELECT COUNT(*) FROM tools; -- 8, таблица не пострадала.
SELECT COUNT(*) FROM v_rentals_full; -- 9, остальные виды живы.
CREATE VIEW v_open_full AS SELECT id,client,tool,rent_date,return_date,deposit FROM v_rentals_full WHERE return_date IS NULL;
CREATE VIEW v_temporary_menu AS SELECT name FROM tools;
DROP VIEW IF EXISTS v_temporary_menu;
DROP VIEW IF EXISTS v_temporary_menu; -- Повторное удаление не падает.
SELECT COUNT(*) FROM sqlite_master WHERE type='view'; -- Итог: 5 видов.
