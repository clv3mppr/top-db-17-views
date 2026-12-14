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
