-- ПР19. Оглавление: ЧИСТКА → СХЕМА → ДАННЫЕ → ПРОВЕРКИ

-- === pr19_1_clean.sql ===
PRAGMA foreign_keys=ON;
DROP TABLE IF EXISTS payments_archive;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS rentals_archive;
DROP TABLE IF EXISTS tools_import;
DROP TABLE IF EXISTS rentals;
DROP TABLE IF EXISTS tools;
DROP TABLE IF EXISTS clients;

-- === pr19_2_schema.sql ===
CREATE TABLE clients (
  id      INTEGER PRIMARY KEY,
  name    TEXT NOT NULL,
  phone   TEXT
);

CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  category      TEXT NOT NULL,
  price_per_day REAL NOT NULL
);

CREATE TABLE rentals (
  id          INTEGER PRIMARY KEY,
  client_id   INTEGER NOT NULL REFERENCES clients(id),
  tool_id     INTEGER NOT NULL REFERENCES tools(id),
  rent_date   TEXT NOT NULL,
  return_date TEXT,
  deposit     REAL NOT NULL
);

-- === pr19_3_data.sql ===
INSERT INTO clients (id, name, phone) VALUES
  (1, 'Иванов Пётр',   '+7 912 000-11-22'),
  (2, 'Смирнова Анна', NULL),
  (3, 'Кузнецов Пётр', '+7 913 111-22-33'),
  (4, 'Орлова Мария',  '+7 914 222-33-44'),
  (5, 'Волков Игорь',  NULL);

INSERT INTO tools (id, name, category, price_per_day) VALUES
  (1, 'Дрель ударная',    'Электроинструмент', 350),
  (2, 'Шуруповёрт',       'Электроинструмент', 280),
  (3, 'Перфоратор',       'Электроинструмент', 420),
  (4, 'Молоток',          'Ручной инструмент', 90),
  (5, 'Стамеска',         'Ручной инструмент', 60),
  (6, 'Рубанок',          'Ручной инструмент', 120),
  (7, 'Уровень лазерный', 'Измерение', 240),
  (8, 'Рулетка',          'Измерение', 40);
INSERT INTO rentals (id, client_id, tool_id, rent_date, return_date, deposit) VALUES
  (1, 1, 1, '2026-10-05', '2026-10-09', 1000),
  (2, 2, 4, '2026-10-12', '2026-10-14', 300),
  (3, 3, 3, '2026-10-18', '2026-10-25', 1200),
  (4, 1, 6, '2026-10-20', '2026-10-27', 400),
  (5, 4, 2, '2026-11-02', NULL,         800),
  (6, 5, 7, '2026-11-05', NULL,         600),
  (7, 2, 8, '2026-11-08', '2026-11-10', 150),
  (8, 3, 1, '2026-11-12', NULL,         1000);

-- === pr19_4_checks.sql ===
-- ПРОВЕРКИ: состав, таблицы и ссылки
SELECT 'clients' AS object,COUNT(*) AS rows FROM clients UNION ALL SELECT 'tools',COUNT(*) FROM tools UNION ALL SELECT 'rentals',COUNT(*) FROM rentals;
SELECT name,type FROM sqlite_master WHERE type='table' ORDER BY name;
PRAGMA foreign_key_check;
-- EXPECT_ERROR
INSERT INTO clients(id,name) VALUES(1,'Дубликат');
-- EXPECT_ERROR
INSERT INTO rentals VALUES(99,99,1,'2026-12-14',NULL,100);
-- EXPECT_ERROR
DROP TABLE clients;
SELECT COUNT(*) FROM clients;
