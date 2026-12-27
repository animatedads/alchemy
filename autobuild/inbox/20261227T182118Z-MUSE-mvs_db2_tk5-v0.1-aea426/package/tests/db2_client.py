#!/usr/bin/env python3
"""Reference client + host-side test for DB2 personality. Port arg."""
import struct, sys
sys.path.insert(0, '/home/hatch/workspace/mvs-mq/mq/tests')
from mq_client import Client, char, bytesv, handle

def sint(v):
    if isinstance(v, int): return v - 4294967296 if v > 2147483647 else v
    n = struct.unpack('>I', v)[0]
    return n - 4294967296 if n > 2147483647 else n

port = int(sys.argv[1]) if len(sys.argv) > 1 else 37076
c = Client(port)
fails = []
def check(name, cond, extra=''):
    print(('PASS' if cond else 'FAIL'), name, extra)
    if not cond: fails.append(name)

op, st, rs, v = c.call(1, char('NAME', 'DB2TEST'))
check('HELLO', st == 0)
op, st, rs, v = c.call(4368, char('NAME', 'ALCH'))
check('CONNECT', st == 0 and sint(v['SQLCODE']) == 0, str(v))
conn = v['HANDLE']
def execsql(sql):
    return c.call(4369, handle('HANDLE', conn) + bytesv('SQL', sql.encode()))
for sql in ["DROP TABLE SHOP",
            "CREATE TABLE SHOP (ID INTEGER NOT NULL, NAME VARCHAR(20), QTY INTEGER, PRIMARY KEY (ID))",
            "INSERT INTO SHOP VALUES (1,'APPLES',10)",
            "INSERT INTO SHOP VALUES (2,'PEARS',5)",
            "INSERT INTO SHOP VALUES (3,'PLUMS',7)"]:
    op, st, rs, v = execsql(sql)
    print(sql, '->', sint(v['SQLCODE']), v.get('AFFECTED'), v.get('MESSAGE', b''))
op, st, rs, v = execsql("SELECT ID, NAME, QTY FROM SHOP WHERE QTY > 6 ORDER BY ID")
check('SELECT WHERE', sint(v['SQLCODE']) == 0 and v['ROWDATA'] == b'1\x1fAPPLES\x1f10\x1d3\x1fPLUMS\x1f7', repr(v.get('ROWDATA')))
op, st, rs, v = execsql("UPDATE SHOP SET QTY = 7 WHERE ID = 2")
check('UPDATE', sint(v['SQLCODE']) == 0 and v['AFFECTED'] == 1)
op, st, rs, v = c.call(4370, handle('HANDLE', conn) + bytesv('SQL', b"SELECT ID, NAME, QTY FROM SHOP ORDER BY ID"))
stmt = v['HANDLE']
op, st, rs, v = c.call(4371, handle('HANDLE', stmt))
check('CURSOR OPEN', sint(v['SQLCODE']) == 0)
rows = []
for i in range(5):
    op, st, rs, v = c.call(4372, handle('HANDLE', stmt))
    print('FETCH', sint(v['SQLCODE']), v.get('ROWDATA'))
    if sint(v['SQLCODE']) == 100: break
    rows.append(v['ROWDATA'])
check('FETCH rows', rows == [b'1\x1fAPPLES\x1f10', b'2\x1fPEARS\x1f7', b'3\x1fPLUMS\x1f7'], repr(rows))
check('FETCH +100', sint(v['SQLCODE']) == 100 and v['SQLSTATE'] == b'02000')
op, st, rs, v = c.call(4373, handle('HANDLE', stmt))
check('CURSOR CLOSE', sint(v['SQLCODE']) == 0)
op, st, rs, v = execsql("DELETE FROM SHOP WHERE ID = 1")
check('DELETE', sint(v['SQLCODE']) == 0 and v['AFFECTED'] == 1)
op, st, rs, v = execsql("SELECT * FROM NOPE")
check('UNKNOWN TABLE -204', sint(v['SQLCODE']) == -204 and v['SQLSTATE'] == b'42704', str(v))
# MQ still alive on same gateway
op, st, rs, v = c.call(4112, char('NAME', 'ALCH'))
check('MQCONN still works', st == 0)
op, st, rs, v = c.call(4374, handle('HANDLE', conn))
check('COMMIT', sint(v['SQLCODE']) == 0)
op, st, rs, v = c.call(4376, handle('HANDLE', conn))
check('DISCONNECT', sint(v['SQLCODE']) == 0)
c.call(19)
c.close()
print('FAILURES', fails)
sys.exit(1 if fails else 0)
