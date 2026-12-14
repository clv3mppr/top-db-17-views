# Фактические прогоны SQLite

```text

## Полная сборка 1

SQL: PRAGMA foreign_keys=ON;

SQL: DROP TABLE IF EXISTS payments_archive;

SQL: DROP TABLE IF EXISTS payments;

SQL: DROP TABLE IF EXISTS rentals_archive;

SQL: DROP TABLE IF EXISTS tools_import;

SQL: DROP TABLE IF EXISTS rentals;

SQL: DROP TABLE IF EXISTS tools;

SQL: DROP TABLE IF EXISTS clients;

SQL: CREATE TABLE clients (
  id      INTEGER PRIMARY KEY,
  name    TEXT NOT NULL,
  phone   TEXT
);

SQL: CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  category      TEXT NOT NULL,
  price_per_day REAL NOT NULL
);

SQL: CREATE TABLE rentals (
  id          INTEGER PRIMARY KEY,
  client_id   INTEGER NOT NULL REFERENCES clients(id),
  tool_id     INTEGER NOT NULL REFERENCES tools(id),
  rent_date   TEXT NOT NULL,
  return_date TEXT,
  deposit     REAL NOT NULL
);

SQL: INSERT INTO clients (id, name, phone) VALUES
  (1, 'Иванов Пётр',   '+7 912 000-11-22'),
  (2, 'Смирнова Анна', NULL),
  (3, 'Кузнецов Пётр', '+7 913 111-22-33'),
  (4, 'Орлова Мария',  '+7 914 222-33-44'),
  (5, 'Волков Игорь',  NULL);
affected: 5

SQL: INSERT INTO tools (id, name, category, price_per_day) VALUES
  (1, 'Дрель ударная',    'Электроинструмент', 350),
  (2, 'Шуруповёрт',       'Электроинструмент', 280),
  (3, 'Перфоратор',       'Электроинструмент', 420),
  (4, 'Молоток',          'Ручной инструмент', 90),
  (5, 'Стамеска',         'Ручной инструмент', 60),
  (6, 'Рубанок',          'Ручной инструмент', 120),
  (7, 'Уровень лазерный', 'Измерение', 240),
  (8, 'Рулетка',          'Измерение', 40);
affected: 8

SQL: INSERT INTO rentals (id, client_id, tool_id, rent_date, return_date, deposit) VALUES
  (1, 1, 1, '2026-10-05', '2026-10-09', 1000),
  (2, 2, 4, '2026-10-12', '2026-10-14', 300),
  (3, 3, 3, '2026-10-18', '2026-10-25', 1200),
  (4, 1, 6, '2026-10-20', '2026-10-27', 400),
  (5, 4, 2, '2026-11-02', NULL,         800),
  (6, 5, 7, '2026-11-05', NULL,         600),
  (7, 2, 8, '2026-11-08', '2026-11-10', 150),
  (8, 3, 1, '2026-11-12', NULL,         1000);
affected: 8

SQL: CREATE TABLE payments (
 id INTEGER PRIMARY KEY,
 rental_id INTEGER NOT NULL REFERENCES rentals(id),
 amount REAL NOT NULL CHECK (amount>0), -- положительная сумма
 method TEXT NOT NULL CHECK (method IN ('наличные','карта','перевод')), -- закрытый список
 receipt TEXT UNIQUE, -- непустые чеки не повторяются
 paid_at TEXT NOT NULL DEFAULT (date('now')) -- дата при отсутствии поля
);

SQL: INSERT INTO payments(rental_id,amount,method,receipt) VALUES(1,500,'карта','ЧК-0001');
affected: 1

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(3,100,'наличные');
affected: 1

SQL: INSERT INTO payments(rental_id,amount,method,receipt) VALUES(5,400,'карта',NULL);
affected: 1

SQL: SELECT * FROM payments;
id | rental_id | amount | method | receipt | paid_at
1 | 1 | 500.0 | карта | ЧК-0001 | 2026-12-14
2 | 3 | 100.0 | наличные | NULL | 2026-12-14
3 | 5 | 400.0 | карта | NULL | 2026-12-14

SQL: INSERT INTO payments(rental_id,method) VALUES(5,'наличные');
IntegrityError: NOT NULL constraint failed: payments.amount

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,NULL,'наличные');
IntegrityError: NOT NULL constraint failed: payments.amount

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,-400,'наличные');
IntegrityError: CHECK constraint failed: amount>0

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,300,'бартер');
IntegrityError: CHECK constraint failed: method IN ('наличные','карта','перевод')

SQL: INSERT INTO payments(rental_id,amount,method,receipt) VALUES(5,300,'карта','ЧК-0001');
IntegrityError: UNIQUE constraint failed: payments.receipt

SQL: UPDATE payments SET method='бартер' WHERE id=1;
IntegrityError: CHECK constraint failed: method IN ('наличные','карта','перевод')

SQL: UPDATE payments SET amount=0 WHERE id=1;
IntegrityError: CHECK constraint failed: amount>0

SQL: SELECT COUNT(*) AS unchanged,COUNT(receipt) AS non_null_receipts FROM payments;
unchanged | non_null_receipts
3 | 1

SQL: -- Добавление колонки с правилом и снятие колонки: исходные суммы остаются
ALTER TABLE payments ADD COLUMN tip REAL NOT NULL DEFAULT 0 CHECK(tip>=0);
CASE WHEN quick_check GLOB 'CHECK*' THEN raise(ABORT,'CHECK constraint failed') WHEN quick_check GLOB 'non-* value in*' THEN raise(ABORT,'type mismatch on DEFAULT') ELSE raise(ABORT,'NOT NULL constraint failed') END

SQL: SELECT id,amount,tip FROM payments;
id | amount | tip
1 | 500.0 | 0.0
2 | 100.0 | 0.0
3 | 400.0 | 0.0

SQL: ALTER TABLE payments DROP COLUMN tip;

SQL: -- На установленной SQLite 3.53.1 ADD CONSTRAINT успешно поддерживается.
ALTER TABLE payments ADD CONSTRAINT chk_amount CHECK(amount<=100000);
sqlite_fail('constraint chk_amount already exists', 1)

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,100001,'карта');
IntegrityError: CHECK constraint failed: chk_amount

SQL: -- Родной путь SQLite: пересоздание. Снимаем CHECK диапазона, сохраняя остальные правила
BEGIN;

SQL: CREATE TABLE payments_new(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL REFERENCES rentals(id),amount REAL NOT NULL,method TEXT NOT NULL CHECK(method IN ('наличные','карта','перевод')),receipt TEXT UNIQUE,paid_at TEXT NOT NULL DEFAULT(date('now')));

SQL: INSERT INTO payments_new SELECT * FROM payments;
affected: 3

SQL: DROP TABLE payments;

SQL: ALTER TABLE payments_new RENAME TO payments;

SQL: COMMIT;

SQL: -- Отрицательная сумма теперь разрешена; проверка и удаление экспериментальной строки
INSERT INTO payments(id,rental_id,amount,method) VALUES(99,5,-50,'наличные');
affected: 1

SQL: SELECT * FROM payments WHERE id=99;
id | rental_id | amount | method | receipt | paid_at
99 | 5 | -50.0 | наличные | NULL | 2026-12-14

SQL: DELETE FROM payments WHERE id=99;
affected: 1

SQL: -- Добавляем именованное ограничение тем же родным путём и проверяем
BEGIN;

SQL: CREATE TABLE payments_new(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL REFERENCES rentals(id),amount REAL NOT NULL CONSTRAINT chk_amount CHECK(amount>0 AND amount<=100000),method TEXT NOT NULL CHECK(method IN ('наличные','карта','перевод')),receipt TEXT UNIQUE,paid_at TEXT NOT NULL DEFAULT(date('now')));

SQL: INSERT INTO payments_new SELECT * FROM payments;
affected: 3

SQL: DROP TABLE payments;

SQL: ALTER TABLE payments_new RENAME TO payments;

SQL: COMMIT;

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,100001,'карта');
IntegrityError: CHECK constraint failed: chk_amount

SQL: SELECT 10/3 AS integer_division,10.0/3 AS real_division;
integer_division | real_division
3 | 3.3333333333333335

SQL: SELECT AVG(amount),SUM(amount),ROUND(AVG(amount),2),ROUND(SUM(amount),2) FROM payments;
AVG(amount) | SUM(amount) | ROUND(AVG(amount),2) | ROUND(SUM(amount),2)
333.3333333333333 | 1000.0 | 333.33 | 1000.0

SQL: SELECT CAST(400.9 AS INTEGER),ROUND(400.456,2),printf('%.2f',400.0);
CAST(400.9 AS INTEGER) | ROUND(400.456,2) | printf('%.2f',400.0)
400 | 400.46 | 400.00

SQL: SELECT id,rent_date,strftime('%d.%m.%Y',rent_date),date(rent_date,'+14 days') FROM rentals ORDER BY id;
id | rent_date | strftime('%d.%m.%Y',rent_date) | date(rent_date,'+14 days')
1 | 2026-10-05 | 05.10.2026 | 2026-10-19
2 | 2026-10-12 | 12.10.2026 | 2026-10-26
3 | 2026-10-18 | 18.10.2026 | 2026-11-01
4 | 2026-10-20 | 20.10.2026 | 2026-11-03
5 | 2026-11-02 | 02.11.2026 | 2026-11-16
6 | 2026-11-05 | 05.11.2026 | 2026-11-19
7 | 2026-11-08 | 08.11.2026 | 2026-11-22
8 | 2026-11-12 | 12.11.2026 | 2026-11-26

SQL: SELECT id,julianday(return_date)-julianday(rent_date) AS days FROM rentals WHERE return_date IS NOT NULL;
id | days
1 | 4.0
2 | 2.0
3 | 7.0
4 | 7.0
7 | 2.0

SQL: SELECT COUNT(*) AS correct_iso FROM rentals WHERE rent_date>='2026-11-05';
correct_iso
3

SQL: SELECT COUNT(*) AS wrong_ru FROM rentals WHERE rent_date>='05.11.2026';
wrong_ru
8

SQL: PRAGMA foreign_key_check;
table | rowid | parent | fkid

## Полная сборка 2

SQL: PRAGMA foreign_keys=ON;

SQL: DROP TABLE IF EXISTS payments_archive;

SQL: DROP TABLE IF EXISTS payments;

SQL: DROP TABLE IF EXISTS rentals_archive;

SQL: DROP TABLE IF EXISTS tools_import;

SQL: DROP TABLE IF EXISTS rentals;

SQL: DROP TABLE IF EXISTS tools;

SQL: DROP TABLE IF EXISTS clients;

SQL: CREATE TABLE clients (
  id      INTEGER PRIMARY KEY,
  name    TEXT NOT NULL,
  phone   TEXT
);

SQL: CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  category      TEXT NOT NULL,
  price_per_day REAL NOT NULL
);

SQL: CREATE TABLE rentals (
  id          INTEGER PRIMARY KEY,
  client_id   INTEGER NOT NULL REFERENCES clients(id),
  tool_id     INTEGER NOT NULL REFERENCES tools(id),
  rent_date   TEXT NOT NULL,
  return_date TEXT,
  deposit     REAL NOT NULL
);

SQL: INSERT INTO clients (id, name, phone) VALUES
  (1, 'Иванов Пётр',   '+7 912 000-11-22'),
  (2, 'Смирнова Анна', NULL),
  (3, 'Кузнецов Пётр', '+7 913 111-22-33'),
  (4, 'Орлова Мария',  '+7 914 222-33-44'),
  (5, 'Волков Игорь',  NULL);
affected: 5

SQL: INSERT INTO tools (id, name, category, price_per_day) VALUES
  (1, 'Дрель ударная',    'Электроинструмент', 350),
  (2, 'Шуруповёрт',       'Электроинструмент', 280),
  (3, 'Перфоратор',       'Электроинструмент', 420),
  (4, 'Молоток',          'Ручной инструмент', 90),
  (5, 'Стамеска',         'Ручной инструмент', 60),
  (6, 'Рубанок',          'Ручной инструмент', 120),
  (7, 'Уровень лазерный', 'Измерение', 240),
  (8, 'Рулетка',          'Измерение', 40);
affected: 8

SQL: INSERT INTO rentals (id, client_id, tool_id, rent_date, return_date, deposit) VALUES
  (1, 1, 1, '2026-10-05', '2026-10-09', 1000),
  (2, 2, 4, '2026-10-12', '2026-10-14', 300),
  (3, 3, 3, '2026-10-18', '2026-10-25', 1200),
  (4, 1, 6, '2026-10-20', '2026-10-27', 400),
  (5, 4, 2, '2026-11-02', NULL,         800),
  (6, 5, 7, '2026-11-05', NULL,         600),
  (7, 2, 8, '2026-11-08', '2026-11-10', 150),
  (8, 3, 1, '2026-11-12', NULL,         1000);
affected: 8

SQL: CREATE TABLE payments (
 id INTEGER PRIMARY KEY,
 rental_id INTEGER NOT NULL REFERENCES rentals(id),
 amount REAL NOT NULL CHECK (amount>0), -- положительная сумма
 method TEXT NOT NULL CHECK (method IN ('наличные','карта','перевод')), -- закрытый список
 receipt TEXT UNIQUE, -- непустые чеки не повторяются
 paid_at TEXT NOT NULL DEFAULT (date('now')) -- дата при отсутствии поля
);

SQL: INSERT INTO payments(rental_id,amount,method,receipt) VALUES(1,500,'карта','ЧК-0001');
affected: 1

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(3,100,'наличные');
affected: 1

SQL: INSERT INTO payments(rental_id,amount,method,receipt) VALUES(5,400,'карта',NULL);
affected: 1

SQL: SELECT * FROM payments;
id | rental_id | amount | method | receipt | paid_at
1 | 1 | 500.0 | карта | ЧК-0001 | 2026-12-14
2 | 3 | 100.0 | наличные | NULL | 2026-12-14
3 | 5 | 400.0 | карта | NULL | 2026-12-14

SQL: INSERT INTO payments(rental_id,method) VALUES(5,'наличные');
IntegrityError: NOT NULL constraint failed: payments.amount

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,NULL,'наличные');
IntegrityError: NOT NULL constraint failed: payments.amount

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,-400,'наличные');
IntegrityError: CHECK constraint failed: amount>0

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,300,'бартер');
IntegrityError: CHECK constraint failed: method IN ('наличные','карта','перевод')

SQL: INSERT INTO payments(rental_id,amount,method,receipt) VALUES(5,300,'карта','ЧК-0001');
IntegrityError: UNIQUE constraint failed: payments.receipt

SQL: UPDATE payments SET method='бартер' WHERE id=1;
IntegrityError: CHECK constraint failed: method IN ('наличные','карта','перевод')

SQL: UPDATE payments SET amount=0 WHERE id=1;
IntegrityError: CHECK constraint failed: amount>0

SQL: SELECT COUNT(*) AS unchanged,COUNT(receipt) AS non_null_receipts FROM payments;
unchanged | non_null_receipts
3 | 1

SQL: -- Добавление колонки с правилом и снятие колонки: исходные суммы остаются
ALTER TABLE payments ADD COLUMN tip REAL NOT NULL DEFAULT 0 CHECK(tip>=0);
CASE WHEN quick_check GLOB 'CHECK*' THEN raise(ABORT,'CHECK constraint failed') WHEN quick_check GLOB 'non-* value in*' THEN raise(ABORT,'type mismatch on DEFAULT') ELSE raise(ABORT,'NOT NULL constraint failed') END

SQL: SELECT id,amount,tip FROM payments;
id | amount | tip
1 | 500.0 | 0.0
2 | 100.0 | 0.0
3 | 400.0 | 0.0

SQL: ALTER TABLE payments DROP COLUMN tip;

SQL: -- На установленной SQLite 3.53.1 ADD CONSTRAINT успешно поддерживается.
ALTER TABLE payments ADD CONSTRAINT chk_amount CHECK(amount<=100000);
sqlite_fail('constraint chk_amount already exists', 1)

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,100001,'карта');
IntegrityError: CHECK constraint failed: chk_amount

SQL: -- Родной путь SQLite: пересоздание. Снимаем CHECK диапазона, сохраняя остальные правила
BEGIN;

SQL: CREATE TABLE payments_new(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL REFERENCES rentals(id),amount REAL NOT NULL,method TEXT NOT NULL CHECK(method IN ('наличные','карта','перевод')),receipt TEXT UNIQUE,paid_at TEXT NOT NULL DEFAULT(date('now')));

SQL: INSERT INTO payments_new SELECT * FROM payments;
affected: 3

SQL: DROP TABLE payments;

SQL: ALTER TABLE payments_new RENAME TO payments;

SQL: COMMIT;

SQL: -- Отрицательная сумма теперь разрешена; проверка и удаление экспериментальной строки
INSERT INTO payments(id,rental_id,amount,method) VALUES(99,5,-50,'наличные');
affected: 1

SQL: SELECT * FROM payments WHERE id=99;
id | rental_id | amount | method | receipt | paid_at
99 | 5 | -50.0 | наличные | NULL | 2026-12-14

SQL: DELETE FROM payments WHERE id=99;
affected: 1

SQL: -- Добавляем именованное ограничение тем же родным путём и проверяем
BEGIN;

SQL: CREATE TABLE payments_new(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL REFERENCES rentals(id),amount REAL NOT NULL CONSTRAINT chk_amount CHECK(amount>0 AND amount<=100000),method TEXT NOT NULL CHECK(method IN ('наличные','карта','перевод')),receipt TEXT UNIQUE,paid_at TEXT NOT NULL DEFAULT(date('now')));

SQL: INSERT INTO payments_new SELECT * FROM payments;
affected: 3

SQL: DROP TABLE payments;

SQL: ALTER TABLE payments_new RENAME TO payments;

SQL: COMMIT;

SQL: INSERT INTO payments(rental_id,amount,method) VALUES(5,100001,'карта');
IntegrityError: CHECK constraint failed: chk_amount

SQL: SELECT 10/3 AS integer_division,10.0/3 AS real_division;
integer_division | real_division
3 | 3.3333333333333335

SQL: SELECT AVG(amount),SUM(amount),ROUND(AVG(amount),2),ROUND(SUM(amount),2) FROM payments;
AVG(amount) | SUM(amount) | ROUND(AVG(amount),2) | ROUND(SUM(amount),2)
333.3333333333333 | 1000.0 | 333.33 | 1000.0

SQL: SELECT CAST(400.9 AS INTEGER),ROUND(400.456,2),printf('%.2f',400.0);
CAST(400.9 AS INTEGER) | ROUND(400.456,2) | printf('%.2f',400.0)
400 | 400.46 | 400.00

SQL: SELECT id,rent_date,strftime('%d.%m.%Y',rent_date),date(rent_date,'+14 days') FROM rentals ORDER BY id;
id | rent_date | strftime('%d.%m.%Y',rent_date) | date(rent_date,'+14 days')
1 | 2026-10-05 | 05.10.2026 | 2026-10-19
2 | 2026-10-12 | 12.10.2026 | 2026-10-26
3 | 2026-10-18 | 18.10.2026 | 2026-11-01
4 | 2026-10-20 | 20.10.2026 | 2026-11-03
5 | 2026-11-02 | 02.11.2026 | 2026-11-16
6 | 2026-11-05 | 05.11.2026 | 2026-11-19
7 | 2026-11-08 | 08.11.2026 | 2026-11-22
8 | 2026-11-12 | 12.11.2026 | 2026-11-26

SQL: SELECT id,julianday(return_date)-julianday(rent_date) AS days FROM rentals WHERE return_date IS NOT NULL;
id | days
1 | 4.0
2 | 2.0
3 | 7.0
4 | 7.0
7 | 2.0

SQL: SELECT COUNT(*) AS correct_iso FROM rentals WHERE rent_date>='2026-11-05';
correct_iso
3

SQL: SELECT COUNT(*) AS wrong_ru FROM rentals WHERE rent_date>='05.11.2026';
wrong_ru
8

SQL: PRAGMA foreign_key_check;
table | rowid | parent | fkid
PASS: две полные сборки, ограничения, контрольные числа и отсутствие разорванных ссылок.

```
