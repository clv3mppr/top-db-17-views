from pathlib import Path
import sqlite3,csv
db=sqlite3.connect(':memory:',isolation_level=None)
db.executescript((Path(__file__).parent/'seed.sql').read_text(encoding='utf-8'))
def expected_error(sql):
    try:db.execute(sql)
    except sqlite3.Error as e: print(type(e).__name__+': '+str(e))
    else: raise AssertionError('Expected an error')

db.execute('CREATE VIEW v_price AS SELECT name,price_per_day FROM tools')
expected_error('ALTER VIEW v_price AS SELECT name FROM tools')
expected_error('CREATE OR REPLACE VIEW v_price AS SELECT name FROM tools')
db.execute('DROP VIEW v_price')
expected_error('DROP VIEW v_price')
db.execute('DROP VIEW IF EXISTS v_price')
print('Tools after DROP VIEW:',db.execute('SELECT COUNT(*) FROM tools').fetchone()[0])
