from pathlib import Path
import sqlite3,csv,sys
root=Path(__file__).parent
db=sqlite3.connect(':memory:',isolation_level=None)
once=None
def run(path):
    global once
    buffer=''
    for line in path.read_text(encoding='utf-8-sig').splitlines():
        if line.startswith('.'):
            parts=line.split()
            if parts[0]=='.read': run(root/parts[1])
            elif parts[0]=='.once': once=root/parts[1]
            elif parts[0]=='.import':
                filename,table=parts[-2:]
                with (root/filename).open(encoding='utf-8',newline='') as f:
                    rows=list(csv.reader(f))[1:]
                columns=db.execute('SELECT * FROM '+table+' LIMIT 0').description
                if any(len(row)!=len(columns) for row in rows): raise ValueError('CSV column count mismatch')
                db.executemany('INSERT INTO '+table+' VALUES ('+','.join('?'*len(columns))+')',rows)
            elif parts[0] not in ('.headers','.mode'): raise ValueError(line)
            continue
        buffer+=line+'\n'
        if sqlite3.complete_statement(buffer):
            cur=db.execute(buffer)
            if cur.description:
                rows=cur.fetchall()
                if once:
                    with once.open('w',encoding='utf-8',newline='') as f:
                        writer=csv.writer(f);writer.writerow([c[0] for c in cur.description]);writer.writerows(rows)
                    once=None
                else:
                    print(' | '.join(c[0] for c in cur.description))
                    for row in rows: print(' | '.join('NULL' if x is None else str(x) for x in row))
            buffer=''
run(root/sys.argv[1])
