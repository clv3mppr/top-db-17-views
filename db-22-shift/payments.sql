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
