-- Сырой SELECT: дубли id/name и технические поля
DROP VIEW IF EXISTS v_rent_card;
DROP VIEW IF EXISTS v_price_list;
DROP VIEW IF EXISTS v_client_summary;
SELECT * FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
-- Человекочитаемая форма: порядок и состав задаются списком SELECT
CREATE VIEW v_rent_card AS SELECT c.name AS "Клиент",t.name AS "Инструмент",r.rent_date AS "Выдано",r.deposit AS "Залог" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
SELECT * FROM v_rent_card ORDER BY "Залог" DESC;
-- Перестановка: дата в начало, что меняет позиции вывода, но не данные
DROP VIEW v_rent_card;
CREATE VIEW v_rent_card AS SELECT r.rent_date AS "Выдано",c.name AS "Клиент",t.name AS "Инструмент",r.deposit AS "Залог" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
SELECT * FROM v_rent_card;
-- Три ступени округления, сырой показатель сохраняется числом
SELECT r.id,r.deposit*100.0/t.price_per_day AS raw,ROUND(r.deposit*100.0/t.price_per_day,1) AS pct,CAST(ROUND(r.deposit*100.0/t.price_per_day) AS INTEGER) AS pct_int,printf('%.2f',r.deposit) AS money FROM rentals r JOIN tools t ON r.tool_id=t.id;
SELECT id,rent_date,substr(rent_date,1,7) AS month,strftime('%d.%m.%Y',rent_date) AS ru FROM rentals;
SELECT c.name||' — '||t.name AS who FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
SELECT id,'вернул '||return_date AS unsafe,CASE WHEN return_date IS NULL THEN 'на руках' ELSE 'вернул '||return_date END AS safe FROM rentals;
-- Изменение формы: статус посередине, дата в конце
DROP VIEW v_rent_card;
CREATE VIEW v_rent_card AS SELECT c.name AS "Клиент",t.name AS "Инструмент",CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул '||r.return_date END AS "Статус",r.deposit AS "Залог",strftime('%d.%m.%Y',r.rent_date) AS "Выдано" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id ORDER BY r.deposit ASC;
SELECT * FROM v_rent_card ORDER BY "Залог" DESC;
-- Внешний ORDER BY перекрывает внутренний; запрос ниже даёт 1200,1000,1000...
SELECT "Клиент","Статус","Залог" FROM v_rent_card ORDER BY "Залог" DESC;
CREATE VIEW v_price_list AS SELECT category AS "Категория",name AS "Название",ROUND(price_per_day,2) AS "Цена" FROM tools;
CREATE VIEW v_client_summary AS SELECT c.name AS "Клиент",COALESCE(c.phone,'не указан') AS "Телефон",COUNT(r.id) AS "Выдач",COALESCE(SUM(r.deposit),0) AS "Залоги" FROM clients c LEFT JOIN rentals r ON r.client_id=c.id GROUP BY c.id,c.name,c.phone;
SELECT * FROM v_price_list ORDER BY "Категория","Название";
SELECT * FROM v_client_summary ORDER BY "Клиент";
