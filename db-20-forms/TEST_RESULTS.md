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

SQL: -- Сырой SELECT: дубли id/name и технические поля
DROP VIEW IF EXISTS v_rent_card;

SQL: DROP VIEW IF EXISTS v_price_list;

SQL: DROP VIEW IF EXISTS v_client_summary;

SQL: SELECT * FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
id | client_id | tool_id | rent_date | return_date | deposit | id | name | phone | id | name | category | price_per_day
1 | 1 | 1 | 2026-10-05 | 2026-10-09 | 1000.0 | 1 | Иванов Пётр | +7 912 000-11-22 | 1 | Дрель ударная | Электроинструмент | 350.0
2 | 2 | 4 | 2026-10-12 | 2026-10-14 | 300.0 | 2 | Смирнова Анна | NULL | 4 | Молоток | Ручной инструмент | 90.0
3 | 3 | 3 | 2026-10-18 | 2026-10-25 | 1200.0 | 3 | Кузнецов Пётр | +7 913 111-22-33 | 3 | Перфоратор | Электроинструмент | 420.0
4 | 1 | 6 | 2026-10-20 | 2026-10-27 | 400.0 | 1 | Иванов Пётр | +7 912 000-11-22 | 6 | Рубанок | Ручной инструмент | 120.0
5 | 4 | 2 | 2026-11-02 | NULL | 800.0 | 4 | Орлова Мария | +7 914 222-33-44 | 2 | Шуруповёрт | Электроинструмент | 280.0
6 | 5 | 7 | 2026-11-05 | NULL | 600.0 | 5 | Волков Игорь | NULL | 7 | Уровень лазерный | Измерение | 240.0
7 | 2 | 8 | 2026-11-08 | 2026-11-10 | 150.0 | 2 | Смирнова Анна | NULL | 8 | Рулетка | Измерение | 40.0
8 | 3 | 1 | 2026-11-12 | NULL | 1000.0 | 3 | Кузнецов Пётр | +7 913 111-22-33 | 1 | Дрель ударная | Электроинструмент | 350.0

SQL: -- Человекочитаемая форма: порядок и состав задаются списком SELECT
CREATE VIEW v_rent_card AS SELECT c.name AS "Клиент",t.name AS "Инструмент",r.rent_date AS "Выдано",r.deposit AS "Залог" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;

SQL: SELECT * FROM v_rent_card ORDER BY "Залог" DESC;
Клиент | Инструмент | Выдано | Залог
Кузнецов Пётр | Перфоратор | 2026-10-18 | 1200.0
Иванов Пётр | Дрель ударная | 2026-10-05 | 1000.0
Кузнецов Пётр | Дрель ударная | 2026-11-12 | 1000.0
Орлова Мария | Шуруповёрт | 2026-11-02 | 800.0
Волков Игорь | Уровень лазерный | 2026-11-05 | 600.0
Иванов Пётр | Рубанок | 2026-10-20 | 400.0
Смирнова Анна | Молоток | 2026-10-12 | 300.0
Смирнова Анна | Рулетка | 2026-11-08 | 150.0

SQL: -- Перестановка: дата в начало, что меняет позиции вывода, но не данные
DROP VIEW v_rent_card;

SQL: CREATE VIEW v_rent_card AS SELECT r.rent_date AS "Выдано",c.name AS "Клиент",t.name AS "Инструмент",r.deposit AS "Залог" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;

SQL: SELECT * FROM v_rent_card;
Выдано | Клиент | Инструмент | Залог
2026-10-05 | Иванов Пётр | Дрель ударная | 1000.0
2026-10-12 | Смирнова Анна | Молоток | 300.0
2026-10-18 | Кузнецов Пётр | Перфоратор | 1200.0
2026-10-20 | Иванов Пётр | Рубанок | 400.0
2026-11-02 | Орлова Мария | Шуруповёрт | 800.0
2026-11-05 | Волков Игорь | Уровень лазерный | 600.0
2026-11-08 | Смирнова Анна | Рулетка | 150.0
2026-11-12 | Кузнецов Пётр | Дрель ударная | 1000.0

SQL: -- Три ступени округления, сырой показатель сохраняется числом
SELECT r.id,r.deposit*100.0/t.price_per_day AS raw,ROUND(r.deposit*100.0/t.price_per_day,1) AS pct,CAST(ROUND(r.deposit*100.0/t.price_per_day) AS INTEGER) AS pct_int,printf('%.2f',r.deposit) AS money FROM rentals r JOIN tools t ON r.tool_id=t.id;
id | raw | pct | pct_int | money
1 | 285.7142857142857 | 285.7 | 286 | 1000.00
2 | 333.3333333333333 | 333.3 | 333 | 300.00
3 | 285.7142857142857 | 285.7 | 286 | 1200.00
4 | 333.3333333333333 | 333.3 | 333 | 400.00
5 | 285.7142857142857 | 285.7 | 286 | 800.00
6 | 250.0 | 250.0 | 250 | 600.00
7 | 375.0 | 375.0 | 375 | 150.00
8 | 285.7142857142857 | 285.7 | 286 | 1000.00

SQL: SELECT id,rent_date,substr(rent_date,1,7) AS month,strftime('%d.%m.%Y',rent_date) AS ru FROM rentals;
id | rent_date | month | ru
1 | 2026-10-05 | 2026-10 | 05.10.2026
2 | 2026-10-12 | 2026-10 | 12.10.2026
3 | 2026-10-18 | 2026-10 | 18.10.2026
4 | 2026-10-20 | 2026-10 | 20.10.2026
5 | 2026-11-02 | 2026-11 | 02.11.2026
6 | 2026-11-05 | 2026-11 | 05.11.2026
7 | 2026-11-08 | 2026-11 | 08.11.2026
8 | 2026-11-12 | 2026-11 | 12.11.2026

SQL: SELECT c.name||' — '||t.name AS who FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
who
Иванов Пётр — Дрель ударная
Смирнова Анна — Молоток
Кузнецов Пётр — Перфоратор
Иванов Пётр — Рубанок
Орлова Мария — Шуруповёрт
Волков Игорь — Уровень лазерный
Смирнова Анна — Рулетка
Кузнецов Пётр — Дрель ударная

SQL: SELECT id,'вернул '||return_date AS unsafe,CASE WHEN return_date IS NULL THEN 'на руках' ELSE 'вернул '||return_date END AS safe FROM rentals;
id | unsafe | safe
1 | вернул 2026-10-09 | вернул 2026-10-09
2 | вернул 2026-10-14 | вернул 2026-10-14
3 | вернул 2026-10-25 | вернул 2026-10-25
4 | вернул 2026-10-27 | вернул 2026-10-27
5 | NULL | на руках
6 | NULL | на руках
7 | вернул 2026-11-10 | вернул 2026-11-10
8 | NULL | на руках

SQL: -- Изменение формы: статус посередине, дата в конце
DROP VIEW v_rent_card;

SQL: CREATE VIEW v_rent_card AS SELECT c.name AS "Клиент",t.name AS "Инструмент",CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул '||r.return_date END AS "Статус",r.deposit AS "Залог",strftime('%d.%m.%Y',r.rent_date) AS "Выдано" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id ORDER BY r.deposit ASC;

SQL: SELECT * FROM v_rent_card ORDER BY "Залог" DESC;
Клиент | Инструмент | Статус | Залог | Выдано
Кузнецов Пётр | Перфоратор | вернул 2026-10-25 | 1200.0 | 18.10.2026
Иванов Пётр | Дрель ударная | вернул 2026-10-09 | 1000.0 | 05.10.2026
Кузнецов Пётр | Дрель ударная | на руках | 1000.0 | 12.11.2026
Орлова Мария | Шуруповёрт | на руках | 800.0 | 02.11.2026
Волков Игорь | Уровень лазерный | на руках | 600.0 | 05.11.2026
Иванов Пётр | Рубанок | вернул 2026-10-27 | 400.0 | 20.10.2026
Смирнова Анна | Молоток | вернул 2026-10-14 | 300.0 | 12.10.2026
Смирнова Анна | Рулетка | вернул 2026-11-10 | 150.0 | 08.11.2026

SQL: -- Внешний ORDER BY перекрывает внутренний; запрос ниже даёт 1200,1000,1000...
SELECT "Клиент","Статус","Залог" FROM v_rent_card ORDER BY "Залог" DESC;
Клиент | Статус | Залог
Кузнецов Пётр | вернул 2026-10-25 | 1200.0
Иванов Пётр | вернул 2026-10-09 | 1000.0
Кузнецов Пётр | на руках | 1000.0
Орлова Мария | на руках | 800.0
Волков Игорь | на руках | 600.0
Иванов Пётр | вернул 2026-10-27 | 400.0
Смирнова Анна | вернул 2026-10-14 | 300.0
Смирнова Анна | вернул 2026-11-10 | 150.0

SQL: CREATE VIEW v_price_list AS SELECT category AS "Категория",name AS "Название",ROUND(price_per_day,2) AS "Цена" FROM tools;

SQL: CREATE VIEW v_client_summary AS SELECT c.name AS "Клиент",COALESCE(c.phone,'не указан') AS "Телефон",COUNT(r.id) AS "Выдач",COALESCE(SUM(r.deposit),0) AS "Залоги" FROM clients c LEFT JOIN rentals r ON r.client_id=c.id GROUP BY c.id,c.name,c.phone;

SQL: SELECT * FROM v_price_list ORDER BY "Категория","Название";
Категория | Название | Цена
Измерение | Рулетка | 40.0
Измерение | Уровень лазерный | 240.0
Ручной инструмент | Молоток | 90.0
Ручной инструмент | Рубанок | 120.0
Ручной инструмент | Стамеска | 60.0
Электроинструмент | Дрель ударная | 350.0
Электроинструмент | Перфоратор | 420.0
Электроинструмент | Шуруповёрт | 280.0

SQL: SELECT * FROM v_client_summary ORDER BY "Клиент";
Клиент | Телефон | Выдач | Залоги
Волков Игорь | не указан | 1 | 600.0
Иванов Пётр | +7 912 000-11-22 | 2 | 1400.0
Кузнецов Пётр | +7 913 111-22-33 | 2 | 2200.0
Орлова Мария | +7 914 222-33-44 | 1 | 800.0
Смирнова Анна | не указан | 2 | 450.0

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

SQL: -- Сырой SELECT: дубли id/name и технические поля
DROP VIEW IF EXISTS v_rent_card;

SQL: DROP VIEW IF EXISTS v_price_list;

SQL: DROP VIEW IF EXISTS v_client_summary;

SQL: SELECT * FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
id | client_id | tool_id | rent_date | return_date | deposit | id | name | phone | id | name | category | price_per_day
1 | 1 | 1 | 2026-10-05 | 2026-10-09 | 1000.0 | 1 | Иванов Пётр | +7 912 000-11-22 | 1 | Дрель ударная | Электроинструмент | 350.0
2 | 2 | 4 | 2026-10-12 | 2026-10-14 | 300.0 | 2 | Смирнова Анна | NULL | 4 | Молоток | Ручной инструмент | 90.0
3 | 3 | 3 | 2026-10-18 | 2026-10-25 | 1200.0 | 3 | Кузнецов Пётр | +7 913 111-22-33 | 3 | Перфоратор | Электроинструмент | 420.0
4 | 1 | 6 | 2026-10-20 | 2026-10-27 | 400.0 | 1 | Иванов Пётр | +7 912 000-11-22 | 6 | Рубанок | Ручной инструмент | 120.0
5 | 4 | 2 | 2026-11-02 | NULL | 800.0 | 4 | Орлова Мария | +7 914 222-33-44 | 2 | Шуруповёрт | Электроинструмент | 280.0
6 | 5 | 7 | 2026-11-05 | NULL | 600.0 | 5 | Волков Игорь | NULL | 7 | Уровень лазерный | Измерение | 240.0
7 | 2 | 8 | 2026-11-08 | 2026-11-10 | 150.0 | 2 | Смирнова Анна | NULL | 8 | Рулетка | Измерение | 40.0
8 | 3 | 1 | 2026-11-12 | NULL | 1000.0 | 3 | Кузнецов Пётр | +7 913 111-22-33 | 1 | Дрель ударная | Электроинструмент | 350.0

SQL: -- Человекочитаемая форма: порядок и состав задаются списком SELECT
CREATE VIEW v_rent_card AS SELECT c.name AS "Клиент",t.name AS "Инструмент",r.rent_date AS "Выдано",r.deposit AS "Залог" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;

SQL: SELECT * FROM v_rent_card ORDER BY "Залог" DESC;
Клиент | Инструмент | Выдано | Залог
Кузнецов Пётр | Перфоратор | 2026-10-18 | 1200.0
Иванов Пётр | Дрель ударная | 2026-10-05 | 1000.0
Кузнецов Пётр | Дрель ударная | 2026-11-12 | 1000.0
Орлова Мария | Шуруповёрт | 2026-11-02 | 800.0
Волков Игорь | Уровень лазерный | 2026-11-05 | 600.0
Иванов Пётр | Рубанок | 2026-10-20 | 400.0
Смирнова Анна | Молоток | 2026-10-12 | 300.0
Смирнова Анна | Рулетка | 2026-11-08 | 150.0

SQL: -- Перестановка: дата в начало, что меняет позиции вывода, но не данные
DROP VIEW v_rent_card;

SQL: CREATE VIEW v_rent_card AS SELECT r.rent_date AS "Выдано",c.name AS "Клиент",t.name AS "Инструмент",r.deposit AS "Залог" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;

SQL: SELECT * FROM v_rent_card;
Выдано | Клиент | Инструмент | Залог
2026-10-05 | Иванов Пётр | Дрель ударная | 1000.0
2026-10-12 | Смирнова Анна | Молоток | 300.0
2026-10-18 | Кузнецов Пётр | Перфоратор | 1200.0
2026-10-20 | Иванов Пётр | Рубанок | 400.0
2026-11-02 | Орлова Мария | Шуруповёрт | 800.0
2026-11-05 | Волков Игорь | Уровень лазерный | 600.0
2026-11-08 | Смирнова Анна | Рулетка | 150.0
2026-11-12 | Кузнецов Пётр | Дрель ударная | 1000.0

SQL: -- Три ступени округления, сырой показатель сохраняется числом
SELECT r.id,r.deposit*100.0/t.price_per_day AS raw,ROUND(r.deposit*100.0/t.price_per_day,1) AS pct,CAST(ROUND(r.deposit*100.0/t.price_per_day) AS INTEGER) AS pct_int,printf('%.2f',r.deposit) AS money FROM rentals r JOIN tools t ON r.tool_id=t.id;
id | raw | pct | pct_int | money
1 | 285.7142857142857 | 285.7 | 286 | 1000.00
2 | 333.3333333333333 | 333.3 | 333 | 300.00
3 | 285.7142857142857 | 285.7 | 286 | 1200.00
4 | 333.3333333333333 | 333.3 | 333 | 400.00
5 | 285.7142857142857 | 285.7 | 286 | 800.00
6 | 250.0 | 250.0 | 250 | 600.00
7 | 375.0 | 375.0 | 375 | 150.00
8 | 285.7142857142857 | 285.7 | 286 | 1000.00

SQL: SELECT id,rent_date,substr(rent_date,1,7) AS month,strftime('%d.%m.%Y',rent_date) AS ru FROM rentals;
id | rent_date | month | ru
1 | 2026-10-05 | 2026-10 | 05.10.2026
2 | 2026-10-12 | 2026-10 | 12.10.2026
3 | 2026-10-18 | 2026-10 | 18.10.2026
4 | 2026-10-20 | 2026-10 | 20.10.2026
5 | 2026-11-02 | 2026-11 | 02.11.2026
6 | 2026-11-05 | 2026-11 | 05.11.2026
7 | 2026-11-08 | 2026-11 | 08.11.2026
8 | 2026-11-12 | 2026-11 | 12.11.2026

SQL: SELECT c.name||' — '||t.name AS who FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id;
who
Иванов Пётр — Дрель ударная
Смирнова Анна — Молоток
Кузнецов Пётр — Перфоратор
Иванов Пётр — Рубанок
Орлова Мария — Шуруповёрт
Волков Игорь — Уровень лазерный
Смирнова Анна — Рулетка
Кузнецов Пётр — Дрель ударная

SQL: SELECT id,'вернул '||return_date AS unsafe,CASE WHEN return_date IS NULL THEN 'на руках' ELSE 'вернул '||return_date END AS safe FROM rentals;
id | unsafe | safe
1 | вернул 2026-10-09 | вернул 2026-10-09
2 | вернул 2026-10-14 | вернул 2026-10-14
3 | вернул 2026-10-25 | вернул 2026-10-25
4 | вернул 2026-10-27 | вернул 2026-10-27
5 | NULL | на руках
6 | NULL | на руках
7 | вернул 2026-11-10 | вернул 2026-11-10
8 | NULL | на руках

SQL: -- Изменение формы: статус посередине, дата в конце
DROP VIEW v_rent_card;

SQL: CREATE VIEW v_rent_card AS SELECT c.name AS "Клиент",t.name AS "Инструмент",CASE WHEN r.return_date IS NULL THEN 'на руках' ELSE 'вернул '||r.return_date END AS "Статус",r.deposit AS "Залог",strftime('%d.%m.%Y',r.rent_date) AS "Выдано" FROM rentals r JOIN clients c ON r.client_id=c.id JOIN tools t ON r.tool_id=t.id ORDER BY r.deposit ASC;

SQL: SELECT * FROM v_rent_card ORDER BY "Залог" DESC;
Клиент | Инструмент | Статус | Залог | Выдано
Кузнецов Пётр | Перфоратор | вернул 2026-10-25 | 1200.0 | 18.10.2026
Иванов Пётр | Дрель ударная | вернул 2026-10-09 | 1000.0 | 05.10.2026
Кузнецов Пётр | Дрель ударная | на руках | 1000.0 | 12.11.2026
Орлова Мария | Шуруповёрт | на руках | 800.0 | 02.11.2026
Волков Игорь | Уровень лазерный | на руках | 600.0 | 05.11.2026
Иванов Пётр | Рубанок | вернул 2026-10-27 | 400.0 | 20.10.2026
Смирнова Анна | Молоток | вернул 2026-10-14 | 300.0 | 12.10.2026
Смирнова Анна | Рулетка | вернул 2026-11-10 | 150.0 | 08.11.2026

SQL: -- Внешний ORDER BY перекрывает внутренний; запрос ниже даёт 1200,1000,1000...
SELECT "Клиент","Статус","Залог" FROM v_rent_card ORDER BY "Залог" DESC;
Клиент | Статус | Залог
Кузнецов Пётр | вернул 2026-10-25 | 1200.0
Иванов Пётр | вернул 2026-10-09 | 1000.0
Кузнецов Пётр | на руках | 1000.0
Орлова Мария | на руках | 800.0
Волков Игорь | на руках | 600.0
Иванов Пётр | вернул 2026-10-27 | 400.0
Смирнова Анна | вернул 2026-10-14 | 300.0
Смирнова Анна | вернул 2026-11-10 | 150.0

SQL: CREATE VIEW v_price_list AS SELECT category AS "Категория",name AS "Название",ROUND(price_per_day,2) AS "Цена" FROM tools;

SQL: CREATE VIEW v_client_summary AS SELECT c.name AS "Клиент",COALESCE(c.phone,'не указан') AS "Телефон",COUNT(r.id) AS "Выдач",COALESCE(SUM(r.deposit),0) AS "Залоги" FROM clients c LEFT JOIN rentals r ON r.client_id=c.id GROUP BY c.id,c.name,c.phone;

SQL: SELECT * FROM v_price_list ORDER BY "Категория","Название";
Категория | Название | Цена
Измерение | Рулетка | 40.0
Измерение | Уровень лазерный | 240.0
Ручной инструмент | Молоток | 90.0
Ручной инструмент | Рубанок | 120.0
Ручной инструмент | Стамеска | 60.0
Электроинструмент | Дрель ударная | 350.0
Электроинструмент | Перфоратор | 420.0
Электроинструмент | Шуруповёрт | 280.0

SQL: SELECT * FROM v_client_summary ORDER BY "Клиент";
Клиент | Телефон | Выдач | Залоги
Волков Игорь | не указан | 1 | 600.0
Иванов Пётр | +7 912 000-11-22 | 2 | 1400.0
Кузнецов Пётр | +7 913 111-22-33 | 2 | 2200.0
Орлова Мария | +7 914 222-33-44 | 1 | 800.0
Смирнова Анна | не указан | 2 | 450.0
PASS: две полные сборки, ограничения, контрольные числа и отсутствие разорванных ссылок.

```
