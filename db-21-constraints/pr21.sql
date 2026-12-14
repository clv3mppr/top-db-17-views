CREATE TABLE payments (
 id INTEGER PRIMARY KEY,
 rental_id INTEGER NOT NULL REFERENCES rentals(id),
 amount REAL NOT NULL CHECK (amount>0), -- положительная сумма
 method TEXT NOT NULL CHECK (method IN ('наличные','карта','перевод')), -- закрытый список
 receipt TEXT UNIQUE, -- непустые чеки не повторяются
 paid_at TEXT NOT NULL DEFAULT (date('now')) -- дата при отсутствии поля
);
INSERT INTO payments(rental_id,amount,method,receipt) VALUES(1,500,'карта','ЧК-0001');
INSERT INTO payments(rental_id,amount,method) VALUES(3,100,'наличные');
INSERT INTO payments(rental_id,amount,method,receipt) VALUES(5,400,'карта',NULL);
SELECT * FROM payments;
-- EXPECT_ERROR
INSERT INTO payments(rental_id,method) VALUES(5,'наличные');
-- EXPECT_ERROR
INSERT INTO payments(rental_id,amount,method) VALUES(5,NULL,'наличные');
-- EXPECT_ERROR
INSERT INTO payments(rental_id,amount,method) VALUES(5,-400,'наличные');
-- EXPECT_ERROR
INSERT INTO payments(rental_id,amount,method) VALUES(5,300,'бартер');
-- EXPECT_ERROR
INSERT INTO payments(rental_id,amount,method,receipt) VALUES(5,300,'карта','ЧК-0001');
-- EXPECT_ERROR
UPDATE payments SET method='бартер' WHERE id=1;
-- EXPECT_ERROR
UPDATE payments SET amount=0 WHERE id=1;
SELECT COUNT(*) AS unchanged,COUNT(receipt) AS non_null_receipts FROM payments;

-- Добавление колонки с правилом и снятие колонки: исходные суммы остаются
ALTER TABLE payments ADD COLUMN tip REAL NOT NULL DEFAULT 0 CHECK(tip>=0);
SELECT id,amount,tip FROM payments;
ALTER TABLE payments DROP COLUMN tip;
-- На установленной SQLite 3.53.1 ADD CONSTRAINT успешно поддерживается.
ALTER TABLE payments ADD CONSTRAINT chk_amount CHECK(amount<=100000);
-- EXPECT_ERROR
INSERT INTO payments(rental_id,amount,method) VALUES(5,100001,'карта');
-- Родной путь SQLite: пересоздание. Снимаем CHECK диапазона, сохраняя остальные правила
BEGIN;
CREATE TABLE payments_new(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL REFERENCES rentals(id),amount REAL NOT NULL,method TEXT NOT NULL CHECK(method IN ('наличные','карта','перевод')),receipt TEXT UNIQUE,paid_at TEXT NOT NULL DEFAULT(date('now')));
INSERT INTO payments_new SELECT * FROM payments;
DROP TABLE payments;
ALTER TABLE payments_new RENAME TO payments;
COMMIT;
-- Отрицательная сумма теперь разрешена; проверка и удаление экспериментальной строки
INSERT INTO payments(id,rental_id,amount,method) VALUES(99,5,-50,'наличные');
SELECT * FROM payments WHERE id=99;
DELETE FROM payments WHERE id=99;
-- Добавляем именованное ограничение тем же родным путём и проверяем
BEGIN;
CREATE TABLE payments_new(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL REFERENCES rentals(id),amount REAL NOT NULL CONSTRAINT chk_amount CHECK(amount>0 AND amount<=100000),method TEXT NOT NULL CHECK(method IN ('наличные','карта','перевод')),receipt TEXT UNIQUE,paid_at TEXT NOT NULL DEFAULT(date('now')));
INSERT INTO payments_new SELECT * FROM payments;
DROP TABLE payments;
ALTER TABLE payments_new RENAME TO payments;
COMMIT;
-- EXPECT_ERROR
INSERT INTO payments(rental_id,amount,method) VALUES(5,100001,'карта');
SELECT 10/3 AS integer_division,10.0/3 AS real_division;
SELECT AVG(amount),SUM(amount),ROUND(AVG(amount),2),ROUND(SUM(amount),2) FROM payments;
SELECT CAST(400.9 AS INTEGER),ROUND(400.456,2),printf('%.2f',400.0);
SELECT id,rent_date,strftime('%d.%m.%Y',rent_date),date(rent_date,'+14 days') FROM rentals ORDER BY id;
SELECT id,julianday(return_date)-julianday(rent_date) AS days FROM rentals WHERE return_date IS NOT NULL;
SELECT COUNT(*) AS correct_iso FROM rentals WHERE rent_date>='2026-11-05';
SELECT COUNT(*) AS wrong_ru FROM rentals WHERE rent_date>='05.11.2026';
PRAGMA foreign_key_check;
