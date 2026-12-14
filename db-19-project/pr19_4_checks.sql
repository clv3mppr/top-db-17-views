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
