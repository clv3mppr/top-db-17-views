-- 1. Архив выдач: холодное хранение, return_date обязателен
CREATE TABLE rentals_archive(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL,tool_id INTEGER NOT NULL,rent_date TEXT NOT NULL,return_date TEXT NOT NULL,deposit REAL NOT NULL);
INSERT INTO rentals_archive(id,client_id,tool_id,rent_date,return_date,deposit) SELECT id,client_id,tool_id,rent_date,return_date,deposit FROM rentals WHERE return_date IS NOT NULL;
SELECT (SELECT COUNT(*) FROM rentals WHERE return_date IS NOT NULL) AS closed,(SELECT COUNT(*) FROM rentals_archive) AS archived; -- 5 и 5
-- 2. Колонка и правило двух шагов: четыре инструмента >=150
ALTER TABLE tools ADD COLUMN qty INTEGER NOT NULL DEFAULT 1;
SELECT id,name,price_per_day,qty FROM tools ORDER BY id;
SELECT id,name FROM tools WHERE price_per_day>=150;
UPDATE tools SET qty=2 WHERE price_per_day>=150;
SELECT changes() AS updated; -- 4
SELECT id,name,qty FROM tools ORDER BY id;
-- 3. Отчёты до чистки
SELECT r.id,c.name AS client,t.name AS tool,r.rent_date FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id WHERE r.return_date IS NULL ORDER BY r.rent_date;
SELECT method,COUNT(*) AS payments,ROUND(SUM(amount),2) AS total FROM payments GROUP BY method ORDER BY total DESC;
SELECT t.name,r.deposit FROM rentals r JOIN tools t ON r.tool_id=t.id ORDER BY r.deposit DESC,r.id LIMIT 3;
SELECT name FROM clients WHERE phone IS NULL; -- 2 клиента
SELECT t.name,COUNT(*) AS rents FROM rentals r JOIN tools t ON r.tool_id=t.id GROUP BY t.id,t.name HAVING COUNT(*)>1;
-- 4. Репетиция: FK препятствует потере платежей, откатываем
BEGIN;
-- EXPECT_ERROR
DELETE FROM rentals WHERE return_date IS NOT NULL;
SELECT COUNT(*) FROM rentals; -- 8, ни одна не удалена
ROLLBACK;
-- Единственная транзакция маршрута: архив детей → удалить детей → удалить родителей
BEGIN;
CREATE TABLE payments_archive(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,receipt TEXT,paid_at TEXT NOT NULL);
INSERT INTO payments_archive(id,rental_id,amount,method,receipt,paid_at) SELECT p.id,p.rental_id,p.amount,p.method,p.receipt,p.paid_at FROM payments p JOIN rentals r ON r.id=p.rental_id WHERE r.return_date IS NOT NULL;
DELETE FROM payments WHERE rental_id IN (SELECT id FROM rentals_archive);
SELECT changes() AS payments_deleted; -- 2
DELETE FROM rentals WHERE return_date IS NOT NULL;
SELECT changes() AS rentals_deleted; -- 5
COMMIT;
-- Живой клиент с выдачей: отказ FOREIGN KEY constraint failed
-- EXPECT_ERROR
DELETE FROM clients WHERE id=3;
-- Клиент 2 после архива не имеет рабочих выдач: можно удалить
DELETE FROM clients WHERE id=2;
SELECT changes() AS clients_deleted; -- 1
-- 5. Секция проверок: 3,5,1,2; 1+2=3 платежа сохранены
SELECT COUNT(*) AS active FROM rentals;
SELECT COUNT(*) AS archived FROM rentals_archive;
SELECT COUNT(*) AS active_payments FROM payments;
SELECT COUNT(*) AS archived_payments FROM payments_archive;
SELECT (SELECT COUNT(*) FROM payments)+(SELECT COUNT(*) FROM payments_archive) AS conserved_payments;
SELECT COUNT(*) AS clients_left FROM clients;
PRAGMA foreign_key_check;
