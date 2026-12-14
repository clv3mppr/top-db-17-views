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

SQL: -- 1. Архив выдач: холодное хранение, return_date обязателен
CREATE TABLE rentals_archive(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL,tool_id INTEGER NOT NULL,rent_date TEXT NOT NULL,return_date TEXT NOT NULL,deposit REAL NOT NULL);

SQL: INSERT INTO rentals_archive(id,client_id,tool_id,rent_date,return_date,deposit) SELECT id,client_id,tool_id,rent_date,return_date,deposit FROM rentals WHERE return_date IS NOT NULL;
affected: 5

SQL: SELECT (SELECT COUNT(*) FROM rentals WHERE return_date IS NOT NULL) AS closed,(SELECT COUNT(*) FROM rentals_archive) AS archived; -- 5 и 5
closed | archived
5 | 5

SQL: -- 2. Колонка и правило двух шагов: пять инструментов >=150
ALTER TABLE tools ADD COLUMN qty INTEGER NOT NULL DEFAULT 1;

SQL: SELECT id,name,price_per_day,qty FROM tools ORDER BY id;
id | name | price_per_day | qty
1 | Дрель ударная | 350.0 | 1
2 | Шуруповёрт | 280.0 | 1
3 | Перфоратор | 420.0 | 1
4 | Молоток | 90.0 | 1
5 | Стамеска | 60.0 | 1
6 | Рубанок | 120.0 | 1
7 | Уровень лазерный | 240.0 | 1
8 | Рулетка | 40.0 | 1

SQL: SELECT id,name FROM tools WHERE price_per_day>=150;
id | name
1 | Дрель ударная
2 | Шуруповёрт
3 | Перфоратор
7 | Уровень лазерный

SQL: UPDATE tools SET qty=2 WHERE price_per_day>=150;
affected: 4

SQL: SELECT changes() AS updated; -- 5
updated
4

SQL: SELECT id,name,qty FROM tools ORDER BY id;
id | name | qty
1 | Дрель ударная | 2
2 | Шуруповёрт | 2
3 | Перфоратор | 2
4 | Молоток | 1
5 | Стамеска | 1
6 | Рубанок | 1
7 | Уровень лазерный | 2
8 | Рулетка | 1

SQL: -- 3. Отчёты до чистки
SELECT r.id,c.name AS client,t.name AS tool,r.rent_date FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id WHERE r.return_date IS NULL ORDER BY r.rent_date;
id | client | tool | rent_date
5 | Орлова Мария | Шуруповёрт | 2026-11-02
6 | Волков Игорь | Уровень лазерный | 2026-11-05
8 | Кузнецов Пётр | Дрель ударная | 2026-11-12

SQL: SELECT method,COUNT(*) AS payments,ROUND(SUM(amount),2) AS total FROM payments GROUP BY method ORDER BY total DESC;
method | payments | total
карта | 2 | 900.0
наличные | 1 | 100.0

SQL: SELECT t.name,r.deposit FROM rentals r JOIN tools t ON r.tool_id=t.id ORDER BY r.deposit DESC,r.id LIMIT 3;
name | deposit
Перфоратор | 1200.0
Дрель ударная | 1000.0
Дрель ударная | 1000.0

SQL: SELECT name FROM clients WHERE phone IS NULL; -- 2 клиента
name
Смирнова Анна
Волков Игорь

SQL: SELECT t.name,COUNT(*) AS rents FROM rentals r JOIN tools t ON r.tool_id=t.id GROUP BY t.id,t.name HAVING COUNT(*)>1;
name | rents
Дрель ударная | 2

SQL: -- 4. Репетиция: FK препятствует потере платежей, откатываем
BEGIN;

SQL: DELETE FROM rentals WHERE return_date IS NOT NULL;
IntegrityError: FOREIGN KEY constraint failed

SQL: SELECT COUNT(*) FROM rentals; -- 8, ни одна не удалена
COUNT(*)
8

SQL: ROLLBACK;

SQL: -- Единственная транзакция маршрута: архив детей → удалить детей → удалить родителей
BEGIN;

SQL: CREATE TABLE payments_archive(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,receipt TEXT,paid_at TEXT NOT NULL);

SQL: INSERT INTO payments_archive(id,rental_id,amount,method,receipt,paid_at) SELECT p.id,p.rental_id,p.amount,p.method,p.receipt,p.paid_at FROM payments p JOIN rentals r ON r.id=p.rental_id WHERE r.return_date IS NOT NULL;
affected: 2

SQL: DELETE FROM payments WHERE rental_id IN (SELECT id FROM rentals_archive);
affected: 2

SQL: SELECT changes() AS payments_deleted; -- 2
payments_deleted
2

SQL: DELETE FROM rentals WHERE return_date IS NOT NULL;
affected: 5

SQL: SELECT changes() AS rentals_deleted; -- 5
rentals_deleted
5

SQL: COMMIT;

SQL: -- Живой клиент с выдачей: отказ FOREIGN KEY constraint failed
DELETE FROM clients WHERE id=3;
IntegrityError: FOREIGN KEY constraint failed

SQL: -- Клиент 2 после архива не имеет рабочих выдач: можно удалить
DELETE FROM clients WHERE id=2;
affected: 1

SQL: SELECT changes() AS clients_deleted; -- 1
clients_deleted
1

SQL: -- 5. Секция проверок: 3,5,1,2; 1+2=3 платежа сохранены
SELECT COUNT(*) AS active FROM rentals;
active
3

SQL: SELECT COUNT(*) AS archived FROM rentals_archive;
archived
5

SQL: SELECT COUNT(*) AS active_payments FROM payments;
active_payments
1

SQL: SELECT COUNT(*) AS archived_payments FROM payments_archive;
archived_payments
2

SQL: SELECT (SELECT COUNT(*) FROM payments)+(SELECT COUNT(*) FROM payments_archive) AS conserved_payments;
conserved_payments
3

SQL: SELECT COUNT(*) AS clients_left FROM clients;
clients_left
4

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

SQL: -- 1. Архив выдач: холодное хранение, return_date обязателен
CREATE TABLE rentals_archive(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL,tool_id INTEGER NOT NULL,rent_date TEXT NOT NULL,return_date TEXT NOT NULL,deposit REAL NOT NULL);

SQL: INSERT INTO rentals_archive(id,client_id,tool_id,rent_date,return_date,deposit) SELECT id,client_id,tool_id,rent_date,return_date,deposit FROM rentals WHERE return_date IS NOT NULL;
affected: 5

SQL: SELECT (SELECT COUNT(*) FROM rentals WHERE return_date IS NOT NULL) AS closed,(SELECT COUNT(*) FROM rentals_archive) AS archived; -- 5 и 5
closed | archived
5 | 5

SQL: -- 2. Колонка и правило двух шагов: пять инструментов >=150
ALTER TABLE tools ADD COLUMN qty INTEGER NOT NULL DEFAULT 1;

SQL: SELECT id,name,price_per_day,qty FROM tools ORDER BY id;
id | name | price_per_day | qty
1 | Дрель ударная | 350.0 | 1
2 | Шуруповёрт | 280.0 | 1
3 | Перфоратор | 420.0 | 1
4 | Молоток | 90.0 | 1
5 | Стамеска | 60.0 | 1
6 | Рубанок | 120.0 | 1
7 | Уровень лазерный | 240.0 | 1
8 | Рулетка | 40.0 | 1

SQL: SELECT id,name FROM tools WHERE price_per_day>=150;
id | name
1 | Дрель ударная
2 | Шуруповёрт
3 | Перфоратор
7 | Уровень лазерный

SQL: UPDATE tools SET qty=2 WHERE price_per_day>=150;
affected: 4

SQL: SELECT changes() AS updated; -- 5
updated
4

SQL: SELECT id,name,qty FROM tools ORDER BY id;
id | name | qty
1 | Дрель ударная | 2
2 | Шуруповёрт | 2
3 | Перфоратор | 2
4 | Молоток | 1
5 | Стамеска | 1
6 | Рубанок | 1
7 | Уровень лазерный | 2
8 | Рулетка | 1

SQL: -- 3. Отчёты до чистки
SELECT r.id,c.name AS client,t.name AS tool,r.rent_date FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id WHERE r.return_date IS NULL ORDER BY r.rent_date;
id | client | tool | rent_date
5 | Орлова Мария | Шуруповёрт | 2026-11-02
6 | Волков Игорь | Уровень лазерный | 2026-11-05
8 | Кузнецов Пётр | Дрель ударная | 2026-11-12

SQL: SELECT method,COUNT(*) AS payments,ROUND(SUM(amount),2) AS total FROM payments GROUP BY method ORDER BY total DESC;
method | payments | total
карта | 2 | 900.0
наличные | 1 | 100.0

SQL: SELECT t.name,r.deposit FROM rentals r JOIN tools t ON r.tool_id=t.id ORDER BY r.deposit DESC,r.id LIMIT 3;
name | deposit
Перфоратор | 1200.0
Дрель ударная | 1000.0
Дрель ударная | 1000.0

SQL: SELECT name FROM clients WHERE phone IS NULL; -- 2 клиента
name
Смирнова Анна
Волков Игорь

SQL: SELECT t.name,COUNT(*) AS rents FROM rentals r JOIN tools t ON r.tool_id=t.id GROUP BY t.id,t.name HAVING COUNT(*)>1;
name | rents
Дрель ударная | 2

SQL: -- 4. Репетиция: FK препятствует потере платежей, откатываем
BEGIN;

SQL: DELETE FROM rentals WHERE return_date IS NOT NULL;
IntegrityError: FOREIGN KEY constraint failed

SQL: SELECT COUNT(*) FROM rentals; -- 8, ни одна не удалена
COUNT(*)
8

SQL: ROLLBACK;

SQL: -- Единственная транзакция маршрута: архив детей → удалить детей → удалить родителей
BEGIN;

SQL: CREATE TABLE payments_archive(id INTEGER PRIMARY KEY,rental_id INTEGER NOT NULL,amount REAL NOT NULL,method TEXT NOT NULL,receipt TEXT,paid_at TEXT NOT NULL);

SQL: INSERT INTO payments_archive(id,rental_id,amount,method,receipt,paid_at) SELECT p.id,p.rental_id,p.amount,p.method,p.receipt,p.paid_at FROM payments p JOIN rentals r ON r.id=p.rental_id WHERE r.return_date IS NOT NULL;
affected: 2

SQL: DELETE FROM payments WHERE rental_id IN (SELECT id FROM rentals_archive);
affected: 2

SQL: SELECT changes() AS payments_deleted; -- 2
payments_deleted
2

SQL: DELETE FROM rentals WHERE return_date IS NOT NULL;
affected: 5

SQL: SELECT changes() AS rentals_deleted; -- 5
rentals_deleted
5

SQL: COMMIT;

SQL: -- Живой клиент с выдачей: отказ FOREIGN KEY constraint failed
DELETE FROM clients WHERE id=3;
IntegrityError: FOREIGN KEY constraint failed

SQL: -- Клиент 2 после архива не имеет рабочих выдач: можно удалить
DELETE FROM clients WHERE id=2;
affected: 1

SQL: SELECT changes() AS clients_deleted; -- 1
clients_deleted
1

SQL: -- 5. Секция проверок: 3,5,1,2; 1+2=3 платежа сохранены
SELECT COUNT(*) AS active FROM rentals;
active
3

SQL: SELECT COUNT(*) AS archived FROM rentals_archive;
archived
5

SQL: SELECT COUNT(*) AS active_payments FROM payments;
active_payments
1

SQL: SELECT COUNT(*) AS archived_payments FROM payments_archive;
archived_payments
2

SQL: SELECT (SELECT COUNT(*) FROM payments)+(SELECT COUNT(*) FROM payments_archive) AS conserved_payments;
conserved_payments
3

SQL: SELECT COUNT(*) AS clients_left FROM clients;
clients_left
4

SQL: PRAGMA foreign_key_check;
table | rowid | parent | fkid
PASS: две полные сборки, ограничения, контрольные числа и отсутствие разорванных ссылок.

```
