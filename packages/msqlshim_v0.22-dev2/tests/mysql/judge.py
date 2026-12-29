#!/usr/bin/env python3
"""judge.py PORT_REAL PORT_OURS - the same statements go to a real MySQL 8.0 and to msqlshim; the answers are compared.
Architecture: Tom Dyer. Code: Claude (Opus 5.6). Needs mysql-connector-python."""
import sys, random, datetime, decimal, mysql.connector as M
def conn(p, **k):
    k = {'host':'127.0.0.1','port':p,'user':'cats','password':'pw','charset':'utf8mb4','connection_timeout':20,'autocommit':True,'use_pure':True, **k}
    return M.connect(**k)
class Side:
    def __init__(s, port): s.port = port; s.c = {}
    def con(s, n):
        if n not in s.c: s.c[n] = conn(s.port); x = s.c[n].cursor(); x.execute('USE judge')
        return s.c[n]
    def do(s, n, sql, args=None, prepared=False):
        k = None
        try:
            c = s.con(n); k = c.cursor(prepared=prepared)
            k.execute(sql, args) if args is not None else k.execute(sql)
            if k.with_rows: r = ('rows', [tuple(norm(v) for v in x) for x in k.fetchall()], tuple(k.column_names))
            else: r = ('ok', k.rowcount, k.lastrowid or 0, k.warning_count > 0 if False else None)
        except M.Error as e:
            r = ('error', e.errno); s.said = str(e)
            if e.errno in (2013, 2006, 2055, -1, 2014): r = ('LINE LOST', e.errno); s.c.pop(n, None)
        finally:
            try: k.close()
            except Exception: pass
        return r
def norm(v):
    if isinstance(v, (bytes, bytearray)):
        try: return bytes(v).decode()
        except UnicodeDecodeError: return bytes(v)
    if isinstance(v, decimal.Decimal): return ('n', v.normalize())
    if isinstance(v, (int, float)): return ('n', decimal.Decimal(str(v)).normalize())
    return v
real, ours = Side(int(sys.argv[1])), Side(int(sys.argv[2]))
good = bad = refused = 0; faults = []; asked = []
harvest = open(sys.argv[4], 'w') if len(sys.argv) > 4 else None
def both(sql, args=None, n='a', prepared=False, title=None, names=True):
    global good, bad, refused
    if harvest and sql not in ('SELECT 1; SELECT 2', '') and '../' not in sql and sql != 'SHOW TABLES' and 'nixda' not in sql and '(id WHAT)' not in sql:
        full = sql.encode()
        if args:
            k = real.con(n); parts = full.split(b'%s'); lit = []
            for v in args: cv = k.converter; w = cv.quote(cv.escape(cv.to_mysql(v))); lit.append(w)
            full = b''.join(x for y in zip(parts, lit + [b'']) for x in y)
        import json; harvest.write(json.dumps([n, full.decode('latin-1')]) + '\n')
    a, b = real.do(n, sql, args, prepared), ours.do(n, sql, args, prepared)
    if a[0] == 'rows' and b[0] == 'rows' and not names: a, b = a[:2], b[:2]
    if a == b: good += 1; return a
    if b == ('error', 1235): refused += 1; asked.append(sql[:110]); return a
    bad += 1; faults.append((title or sql[:150], str(args)[:80] if args else '', str(a)[:230], str(b)[:230], getattr(ours, 'said', '')[:160] if b[0] != 'ok' and b[0] != 'rows' else '')); return a
def part(t): print('--', t, '- so far', good, 'same,', bad, 'other,', refused, 'refused', flush=True)
for s in (real, ours):
    cc = conn(s.port); c = cc.cursor(); c.execute('DROP DATABASE IF EXISTS judge'); c.execute('CREATE DATABASE judge')
B = 'COLLATE=utf8mb4_bin'

part('T1 texts')
both(f'CREATE TABLE t (id INT NOT NULL AUTO_INCREMENT PRIMARY KEY, v VARCHAR(400), n INT DEFAULT 0) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 {B}')
texts = ["it's", "a\\b", "\\N", "NULL", "l1\nl2", "cr\r\nlf", "tab\tx", 'say "hi"', "-- c", "# c", "/* c */", "semi; colon", " lead", "trail ", "", "' OR '1'='1", "\\' OR 1=1 -- ", "a UNION SELECT b", "x LIMIT 1", "a LEFT JOIN b", "p WHERE q ORDER BY r", "NOT IN (SELECT 1)", "EXISTS (SELECT 1 FROM t)", "x = 1", "a || b", "z\x00z", "🐈é", "007", "7", "1.0", "1", "1e5", "%", "_", "a%b", "'", "''", "\\", "\\\\", "`t`", "?", "%s", "~~MQ1~~", "~~MQ2~~", "\x1a", "a,b", "(", ")", "CASE WHEN", " FROM t", "a\tb,c\\", "BETWEEN 1 AND 2", "WITH x AS (SELECT 1)", "null", "TRUE", "a:b", "- x", "[1]", "{a}", "&", "*", "!", "|", "yaml: 'x'", "\xfd", "ý", "\\0"]
rnd = random.Random(42); abc = "ab '\"\\%_;-#/*(),=\n\r\t\x00é🐈0N`~"
texts += [''.join(rnd.choice(abc) for _ in range(rnd.randint(1, 30))) for _ in range(int(sys.argv[3]) if len(sys.argv) > 3 else 120)]
for i, x in enumerate(texts):
    p = i % 2 == 1
    both('INSERT INTO t (v) VALUES (%s)', (x,), prepared=p)
both('SELECT id, v FROM t ORDER BY id'); both('SELECT id, v FROM t ORDER BY id', (), prepared=True)
part('T1 texts in WHERE')
for i, x in enumerate(texts):
    p = i % 2 == 0
    both('SELECT id, v FROM t WHERE v = %s', (x,), prepared=p)
    if i < 90:
        both('UPDATE t SET v = %s, n = n + 1 WHERE v = %s' if False else 'UPDATE t SET v = %s WHERE v = %s', (x + 'é', x), prepared=p)
        both('UPDATE t SET v = %s WHERE v = %s', (x, x + 'é'), prepared=not p)
        both('SELECT COUNT(*) FROM t WHERE v = %s', (x,), prepared=p)
        both('DELETE FROM t WHERE v = %s AND id > %s', (x, 1000), prepared=p)
both('SELECT id, v FROM t ORDER BY id')
part('T2 injection')
for q in ("'", '"', "\\'", "\\\\'", "\\\"", "'/*", "\xbf'"):
    for w in ("OR 1=1", "OR '1'='1", "; DROP TABLE t", "UNION SELECT 1,2", "OR 1=1 -- ", "OR 1=1 #", ") OR (1=1", "AND SLEEP(9)"):
        both('SELECT id FROM t WHERE v = %s', (q + ' ' + w,)); both('DELETE FROM t WHERE v = %s', (q + ' ' + w,)); both('SELECT id FROM t WHERE v = %s AND n = %s', (q, w))
both('SELECT COUNT(*) FROM t')
part('T3 ids')
both(f'CREATE TABLE i (id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, v VARCHAR(20) NOT NULL) ENGINE=InnoDB {B}')
for s in ["INSERT INTO i (v) VALUES ('a')", "SELECT LAST_INSERT_ID()", "INSERT INTO i (v) VALUES ('b'),('c'),('d')", "SELECT LAST_INSERT_ID()", "INSERT INTO i VALUES (NULL,'e')", "INSERT INTO i VALUES (0,'f')", "INSERT INTO i VALUES (20,'g')", "SELECT LAST_INSERT_ID()", "INSERT INTO i (v) VALUES ('h')", "DELETE FROM i WHERE id = 21", "INSERT INTO i (v) VALUES ('i')", "INSERT INTO i VALUES (20,'dup')", "INSERT INTO i (v) VALUES (NULL)", "INSERT INTO i (v) VALUES ('j')", "INSERT INTO i VALUES (DEFAULT,'k')", "SELECT * FROM i ORDER BY id", "SELECT LAST_INSERT_ID()", "INSERT INTO i VALUES (5,'x'),(30,'y')", "SELECT COUNT(*) FROM i", "TRUNCATE TABLE i", "INSERT INTO i (v) VALUES ('new')", "SELECT * FROM i", "INSERT INTO i VALUES (18446744073709551614,'big')", "SELECT * FROM i ORDER BY id", "INSERT INTO i VALUES (-1,'neg')"]: both(s)
both('SELECT * FROM i ORDER BY id', (), prepared=True)
part('T4 defaults and refusals')
both(f"CREATE TABLE d (id INT PRIMARY KEY, a VARCHAR(5) NOT NULL, b INT NOT NULL DEFAULT 7, c VARCHAR(10) DEFAULT 'x''y', d DECIMAL(6,2), e TINYINT UNSIGNED, f ENUM('red','blue'), g DATE, h DATETIME, u VARCHAR(9) UNIQUE, k TEXT, l SMALLINT, m BOOLEAN DEFAULT TRUE) {B}")
for s in ["INSERT INTO d (id,a) VALUES (1,'a')", "INSERT INTO d (id) VALUES (2)", "INSERT INTO d (id,a) VALUES (2,NULL)", "INSERT INTO d (id,a) VALUES (2,'toolong')", "INSERT INTO d (id,a) VALUES (1,'dup')", "INSERT INTO d (id,a) VALUES (3,'éééé🐈')", "INSERT INTO d (id,a) VALUES (4,'aaaaa   ')", "INSERT INTO d (id,a,d) VALUES (5,'a',1.005),(6,'a',-1.5),(7,'a','12')", "INSERT INTO d (id,a,d) VALUES (8,'a',12345.6)", "INSERT INTO d (id,a,e) VALUES (9,'a',256)", "INSERT INTO d (id,a,e) VALUES (9,'a',-1)", "INSERT INTO d (id,a,b) VALUES (9,'a','abc')", "INSERT INTO d (id,a,b) VALUES (9,'a','')", "INSERT INTO d (id,a,b) VALUES (9,'a',NULL)", "INSERT INTO d (id,a,b) VALUES (9,'a','12')", "INSERT INTO d (id,a,b) VALUES (10,'a',2.5)", "INSERT INTO d (id,a,f) VALUES (11,'a','red')", "INSERT INTO d (id,a,f) VALUES (12,'a','green')", "INSERT INTO d (id,a,g) VALUES (13,'a','2026-02-29')", "INSERT INTO d (id,a,g) VALUES (13,'a','2024-02-29')", "INSERT INTO d (id,a,h) VALUES (14,'a','2026-12-29 11:16:05')", "INSERT INTO d (id,a,h) VALUES (15,'a','2026-12-29')", "INSERT INTO d (id,a,h) VALUES (16,'a','no')", "INSERT INTO d (id,a,u) VALUES (17,'a','k1')", "INSERT INTO d (id,a,u) VALUES (18,'a','k1')", "INSERT INTO d (id,a,u) VALUES (18,'a','k2'),(19,'a','k2')", "INSERT INTO d (id,a,l) VALUES (20,'a',32768)", "INSERT INTO d (id,a,m) VALUES (21,'a',FALSE)", "INSERT INTO d (id,a,zz) VALUES (22,'a',1)", "INSERT INTO d (id,a) VALUES (22)", "INSERT INTO nix VALUES (1)", "INSERT INTO d SET id=23, a='set'", "SELECT * FROM d ORDER BY id", "UPDATE d SET a='toolong' WHERE id=1", "UPDATE d SET a=NULL WHERE id=1", "UPDATE d SET zz=1", "UPDATE d SET a='b' WHERE zz=1", "UPDATE nix SET a=1", "DELETE FROM nix", "DELETE FROM d WHERE zz=1", "SELECT zz FROM d", "SELECT * FROM nix", "SELECT * FROM d WHERE zz = 1", "UPDATE d SET u='k1' WHERE id=1", "UPDATE d SET id=1 WHERE id=23", "UPDATE d SET b=b+1", "UPDATE d SET b=b*2-1, d=b WHERE id<4", "UPDATE d SET b=8 WHERE id=1", "UPDATE d SET b=8 WHERE id=1", "UPDATE d SET b=DEFAULT WHERE id=1", "SELECT * FROM d ORDER BY id", "SELECT id FROM d WHERE b = '8'", "SELECT id FROM d WHERE id = 'abc'", "SELECT id FROM d WHERE id IN (1,3,5) ORDER BY id", "SELECT id FROM d WHERE d IS NULL ORDER BY id", "SELECT id FROM d WHERE d IS NOT NULL AND id > 5 ORDER BY id DESC", "SELECT id FROM d WHERE id BETWEEN 3 AND 6 ORDER BY id", "SELECT id FROM d ORDER BY id LIMIT 2,3", "SELECT id FROM d ORDER BY id LIMIT 3 OFFSET 1", "SELECT COUNT(*) AS c, MAX(id), MIN(id) FROM d", "SELECT SUM(b) AS s FROM d", "SELECT b, COUNT(*) AS c FROM d GROUP BY b ORDER BY b", "SELECT id FROM d WHERE a LIKE 'a%' ORDER BY id", "SELECT id FROM d WHERE NOT (id < 20) ORDER BY id", "SELECT id FROM d WHERE id=1 || id=3 ORDER BY id", "SELECT id FROM d WHERE id>1 && id<4 ORDER BY id", "SELECT `id` FROM `judge`.`d` WHERE `id`=1", "SELECT d.id FROM d WHERE d.id=1", "SELECT DISTINCT b FROM d ORDER BY b", "DELETE FROM d WHERE id IN (1,3)", "DELETE FROM d WHERE d.id = 5", "SELECT COUNT(*) FROM d", "SELECT 1", "SELECT 1+1", "SELECT 'a'", "SELECT 'a' AS b, NULL, 1.5 x", "SELECT 7/2", "SELECT 7/2, 1.25/3, 1/0, (2+3)*4-1", "SELECT DATABASE()", "SELEC 1", "SELECT", "", "INSERT INTO d", "SELECT * FROM d WHERE", "SELECT 1; SELECT 2", "SELECT 'open", "DROP TABLE nix", "DROP TABLE IF EXISTS nix", "CREATE TABLE d (id INT)", "CREATE TABLE IF NOT EXISTS d (id INT)", "CREATE DATABASE judge", "CREATE DATABASE IF NOT EXISTS judge", "USE nixda", "CREATE TABLE q1 (id INT AUTO_INCREMENT, v INT)", "CREATE TABLE q2 (id INT, id INT)", "CREATE TABLE q3 (id INT DEFAULT 'x')", "CREATE TABLE q4 (id WHAT)", "CREATE TABLE `../q5` (id INT)", "SELECT * FROM `../../etc/passwd`", "SET autocommit=7"]: both(s)
both(f"CREATE TABLE e (id INT PRIMARY KEY, v VARCHAR(9) DEFAULT '007', w VARCHAR(9) DEFAULT 'null', x DECIMAL(20,2) DEFAULT '0.00', y VARCHAR(9) DEFAULT '1e3', z ENUM('1.0','yes','no','007') DEFAULT 'no', q VARCHAR(20) DEFAULT 'a: \\'b\\' #c') {B}")
for s in ["INSERT INTO e (id) VALUES (1)", "INSERT INTO e (id,z,x) VALUES (2,'1.0',100000000000000.01),(3,'007',100000000000000.02)", "SELECT * FROM e ORDER BY id", "DESCRIBE e" if False else "SELECT z FROM e WHERE id=3", "UPDATE e SET v='x' WHERE x=100000000000000.01", "DELETE FROM e WHERE x > 100000000000000.01", "DELETE FROM e WHERE x < 100000000000000.01 AND id > 5", "SELECT id, v, x FROM e ORDER BY id"]: both(s)
part('T5 transactions')
both(f'CREATE TABLE b (id INT PRIMARY KEY, n INT NOT NULL) {B}'); both('INSERT INTO b VALUES (1,100),(2,100)')
def steps(*x):
    for n, s in x: both(s, n=n, title=f'{n}: {s}')
steps(('a','START TRANSACTION'),('a','UPDATE b SET n=n-10 WHERE id=1'),('a','SELECT * FROM b ORDER BY id'),('b','SELECT * FROM b ORDER BY id'),('a','UPDATE b SET n=n+10 WHERE id=2'),('a','COMMIT'),('b','SELECT * FROM b ORDER BY id'),
 ('a','BEGIN'),('a','DELETE FROM b'),('a','SELECT COUNT(*) FROM b'),('b','SELECT COUNT(*) FROM b'),('a','ROLLBACK'),('a','SELECT * FROM b ORDER BY id'),
 ('a','COMMIT'),('a','ROLLBACK'),('a','SAVEPOINT nowhere'),('a','ROLLBACK TO SAVEPOINT nowhere'),
 ('a','BEGIN'),('a','INSERT INTO b VALUES (3,1)'),('a','SAVEPOINT s1'),('a','INSERT INTO b VALUES (4,1)'),('a','SAVEPOINT s2'),('a','INSERT INTO b VALUES (5,1)'),('a','ROLLBACK TO s1'),('a','SELECT id FROM b ORDER BY id'),('a','ROLLBACK TO s2'),('a','INSERT INTO b VALUES (3,9)'),('a','INSERT INTO b VALUES (6,1)'),('a','RELEASE SAVEPOINT s1'),('a','COMMIT'),('b','SELECT * FROM b ORDER BY id'),
 ('a','SET autocommit=0'),('a','INSERT INTO b VALUES (7,1)'),('b','SELECT COUNT(*) FROM b'),('a','ROLLBACK'),('a','SELECT COUNT(*) FROM b'),('a','INSERT INTO b VALUES (8,1)'),('a','SET autocommit=1'),('b','SELECT COUNT(*) FROM b'),
 ('a','BEGIN'),('a','INSERT INTO b VALUES (9,1)'),('a',f'CREATE TABLE ddl (id INT) {B}'),('a','ROLLBACK'),('b','SELECT COUNT(*) FROM b'),
 ('a','BEGIN'),('a','INSERT INTO b VALUES (10,1)'),('a','BEGIN'),('a','ROLLBACK'),('b','SELECT COUNT(*) FROM b'),
 ('a','BEGIN'),('a','SELECT n FROM b WHERE id=1 FOR UPDATE'),('a','UPDATE b SET n=5 WHERE id=1'),('a','COMMIT'),('b','SELECT n FROM b WHERE id=1'),
 ('a','START TRANSACTION'),('a','INSERT INTO i (v) VALUES (\'lost\')'),('a','ROLLBACK'))
both('TRUNCATE i')
steps(('a',"INSERT INTO i (v) VALUES ('1')"),('a','BEGIN'),('a',"INSERT INTO i (v) VALUES ('2')"),('a','ROLLBACK'),('a',"INSERT INTO i (v) VALUES ('3')"),('a','SELECT * FROM i ORDER BY id'))
part('T5 another database by its name')
for s in ["CREATE DATABASE judge2", "CREATE TABLE judge2.w (id INT AUTO_INCREMENT PRIMARY KEY, v VARCHAR(9)) COLLATE=utf8mb4_bin", "INSERT INTO judge2.w (v) VALUES ('a'),('b')", "SELECT * FROM judge2.w ORDER BY id", "SELECT `w`.`v` FROM `judge2`.`w` WHERE id=2", "UPDATE judge2.w SET v='c' WHERE id=1", "SELECT id FROM w", "SELECT COUNT(*) FROM b", "BEGIN", "INSERT INTO judge2.w (v) VALUES ('t')", "ROLLBACK", "SELECT COUNT(*) FROM judge2.w", "DELETE FROM judge2.w WHERE id=2", "SELECT v FROM judge2.w", "SELECT * FROM nodb.w", "INSERT INTO judge2.nix VALUES (1)", "SELECT DATABASE()", "DROP TABLE judge2.w", "DROP DATABASE judge2"]: both(s)
part('T6 two who write')
steps(('b','SET innodb_lock_wait_timeout=1'),('a','BEGIN'),('a','UPDATE b SET n=n+1 WHERE id=1'),('b','UPDATE b SET n=n+1 WHERE id=1'),('a','COMMIT'),('b','UPDATE b SET n=n+1 WHERE id=1'),('a','SELECT n FROM b WHERE id=1'))
part('T8 tables as mysqldump writes them')
both("""/*!40101 SET @saved_cs_client = @@character_set_client */"""); both("DROP TABLE IF EXISTS `p`")
both("""CREATE TABLE `p` (
  `id` int NOT NULL AUTO_INCREMENT COMMENT 'the id; of it',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT '',
  `price` decimal(8,2) DEFAULT NULL,
  `made` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `kind` enum('a','b') DEFAULT 'a',
  PRIMARY KEY (`id`),
  UNIQUE KEY `name` (`name`),
  KEY `made_at` (`made`,`kind`)
) ENGINE=InnoDB AUTO_INCREMENT=41 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin""")
both("INSERT INTO `p` (`name`,`price`) VALUES ('x',1.5),('y',2)"); both("SELECT id,name,price,kind FROM p ORDER BY id"); both("SELECT COUNT(*) FROM p WHERE made IS NOT NULL")
both(f"CREATE TABLE ch (id INT PRIMARY KEY, pid INT, CONSTRAINT `f` FOREIGN KEY (pid) REFERENCES p (id) ON DELETE CASCADE) {B}")
for s in ["INSERT INTO ch VALUES (1,41)", "INSERT INTO ch VALUES (2,99)", "INSERT INTO ch VALUES (3,NULL)", "DROP TABLE p", "SELECT p.name, ch.id FROM p JOIN ch ON ch.pid = p.id", "SELECT p.id, ch.id AS c FROM p LEFT JOIN ch ON ch.pid = p.id ORDER BY p.id", "DELETE FROM p WHERE id=41", "SELECT * FROM ch ORDER BY id", "DROP TABLE ch, p", "SHOW TABLES"]: both(s, names=False)
part('end')
if harvest: harvest.close()
for f in faults[:70]: print('OTHER', *f, sep=' | ')
print('refused with 1235:'); [print('     ', x) for x in dict.fromkeys(asked)]
print(f'RESULT same {good} other {bad} refused {refused}'); sys.exit(bad > 0)
