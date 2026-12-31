#!/usr/bin/env python3
"""hard.py PORT [ROUNDS] - two who write, a line that breaks, kill -9 in the middle, a restart. The server is started from here.
Architecture: Tom Dyer. Code: Claude (Opus 5.6). Needs REXX_PATH as run_tests.sh sets it."""
import sys, os, time, signal, subprocess, tempfile, threading, random, shutil
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
from tiny import Tiny, Lost
port = int(sys.argv[1]); rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 25; top = tempfile.mkdtemp(prefix='ringer-'); root = top + '/home'
ok = no = 0
def check(what, good, more=''):
    global ok, no
    if good: ok += 1
    else: no += 1
    print('   ', 'ok   ' if good else 'BAD  ', what, '' if good else str(more)[:400], flush=True)
def start():
    log = open(top + '/log', 'a'); p = subprocess.Popen(['rexx', here + '/../../mysql_wire_server.rex', root, str(port), '127.0.0.1'], stdout=log, stderr=log, start_new_session=True)
    for _ in range(200):
        try: Tiny(port).ask(b'SELECT 1'); return p
        except (OSError, Lost): time.sleep(.05)
    raise SystemExit('no server: ' + open(top + '/log').read()[-900:])
def kill(p): os.killpg(p.pid, signal.SIGKILL); p.wait()
def con(): c = Tiny(port); c.ask(b'USE h'); return c
def one(c, q):
    r = c.ask(q)
    if r[0] != 'rows': raise SystemExit(f'BAD   {q} says {r}; the folder is kept: {top}\n' + open(top + '/log').read()[-1500:])
    return r[2][0][0]
try:
    p = start(); c = Tiny(port); c.ask(b'CREATE DATABASE h'); c.ask(b'USE h')
    c.ask(b'CREATE TABLE a (id INT NOT NULL AUTO_INCREMENT PRIMARY KEY, n INT NOT NULL, w VARCHAR(9)) ENGINE=InnoDB'); c.ask(b'INSERT INTO a (n) VALUES (0),(1000),(1000)')
    print('two who write')
    got = []
    def add(i):
        x = con()
        for _ in range(8): got.append(x.ask(b'UPDATE a SET n = n + 1 WHERE id = 1')[0])
    def both(i):
        x = con()
        for _ in range(4): x.ask(b'BEGIN'); x.ask(b'UPDATE a SET n = n - 7 WHERE id = 2'); x.ask(b'UPDATE a SET n = n + 7 WHERE id = 3'); got.append(x.ask(b'COMMIT')[0])
    ts = [threading.Thread(target=f, args=(i,)) for i in range(4) for f in (add, both)]
    [t.start() for t in ts]; [t.join() for t in ts]
    check('32 single changes and 16 transactions, none lost', [r[0] for r in c.ask(b'SELECT n FROM a ORDER BY id')[2]] == ['32', '888', '1112'] and set(got) == {'ok'}, c.ask(b'SELECT * FROM a'))
    ids = []
    def put(i):
        x = con()
        for _ in range(8): ids.append(x.ask(b"INSERT INTO a (n) VALUES (5)")[2])
    ts = [threading.Thread(target=put, args=(i,)) for i in range(5)]; [t.start() for t in ts]; [t.join() for t in ts]
    check('40 ids from five at once, no double', len(set(ids)) == 40 and min(ids) == 4 and max(ids) == 43, sorted(ids))
    print('waiting')
    x = con(); y = con(); y.ask(b'SET innodb_lock_wait_timeout=1'); x.ask(b'BEGIN'); x.ask(b'UPDATE a SET n = 1 WHERE id = 1')
    t = time.time(); r = y.ask(b'UPDATE a SET n = 2 WHERE id = 1'); d = time.time() - t
    check('the second waits its second and gets 1205', r == ['error', 1205] and .9 < d < 4, (r, d))
    t = time.time(); r = y.ask(b'SELECT n FROM a WHERE id = 1'); check('reading does not wait, and sees the old value', r[2] == [['32']] and time.time() - t < 1, r)
    print('a line that breaks')
    x.k.close(); time.sleep(.5); r = y.ask(b'UPDATE a SET n = 3 WHERE id = 1')
    check('the open work is gone and the lock is free', r[0] == 'ok' and one(y, b'SELECT n FROM a WHERE id = 1') == '3', r)
    left = [f for f in os.listdir(top + '/home.databases') if f != 'h']; check('no copy is left behind', not left, left)
    print('ids and a restart')
    r = y.ask(b'INSERT INTO a (n) VALUES (6)'); last = r[2]; y.ask(b'DELETE FROM a WHERE id = %d' % last)
    kill(p); p = start(); c = con(); r = c.ask(b'INSERT INTO a (n) VALUES (7)'); check('a deleted last id is not given again', r[2] == last + 1, (last, r))
    c.ask(b'BEGIN'); r = c.ask(b'INSERT INTO a (n) VALUES (7)'); c.ask(b'ROLLBACK'); q = c.ask(b'INSERT INTO a (n) VALUES (7)'); check('nor one that was rolled back', q[2] == r[2] + 1, (r, q))
    print('KILL')
    x = con(); y = con(); z = con(); num = lambda c: int(one(c, b'SELECT CONNECTION_ID()')); ix, iy, iz = num(x), num(y), num(z)
    before = one(z, b'SELECT n FROM a WHERE id = 2'); x.ask(b'BEGIN'); x.ask(b'UPDATE a SET n = 77 WHERE id = 2'); res = []
    def later(c, q, w):
        try: res.append((w, c.ask(q)))
        except (OSError, Lost) as e: res.append((w, 'lost'))
    t = threading.Thread(target=later, args=(y, b'UPDATE a SET n = 78 WHERE id = 2', 'q')); t.start(); time.sleep(.4); r = z.ask(b'KILL QUERY %d' % iy); t.join(5)
    check('one who waits is stopped, and lives', r[0] == 'ok' and res == [('q', ['error', 1317])] and y.ask(b'SELECT 1')[0] == 'rows', (r, res))
    t = threading.Thread(target=later, args=(y, b'UPDATE a SET n = 78 WHERE id = 2', 'k')); t.start(); time.sleep(.4); r = z.ask(b'KILL %d' % iy); t.join(5)
    later(y, b'SELECT 1', 'after'); check('one who waits is ended', r[0] == 'ok' and res[1:] == [('k', ['error', 1317]), ('after', 'lost')], (r, res))
    r = z.ask(b'KILL CONNECTION %d' % ix); s = time.time(); q = z.ask(b'UPDATE a SET n = n + 1 WHERE id = 2')
    check('the lock of one who was killed is free at once, his work is gone', r[0] == q[0] == 'ok' and time.time() - s < 2 and one(z, b'SELECT n FROM a WHERE id = 2') == str(int(before) + 1), (r, q))
    later(x, b'COMMIT', 'x'); check('and he hears that the line is lost', res[-1] == ('x', 'lost'), res[-1]); time.sleep(.3)
    check('a number that is not there', z.ask(b'KILL 99999') == ['error', 1094] and z.ask(b'KILL %d' % ix) == ['error', 1094], '')
    print('a column that is not there, compared with a text')
    r = c.ask(b"SELECT n, w FROM nothing WHERE id = 1 AND w = 'x'"); q = c.ask(b"SELECT n FROM nothing WHERE w = 'x' ORDER BY n"); check('P3 no such table is 1146, and the line stays', r == q == ['error', 1146] and c.ask(b'SELECT 1')[0] == 'rows', (r, q))
    r = c.ask(b"SELECT n FROM a WHERE nosuch = 'x' AND n = 1"); check('P4 no such column is 1054, and the line stays', r == ['error', 1054] and c.ask(b'SELECT 1')[0] == 'rows', r)
    print('names')
    r = [c.ask(b'CREATE TABLE `%s` (id INT)' % x) for x in (b'../out', b'a/b', b'..', b'a.b', b'x\x01y')] + [c.ask(b'CREATE DATABASE `../out`'), c.ask(b'SELECT * FROM `../a`'), c.ask(b'USE `../x`')]
    check('no name leads out of its folder', all(x[0] == 'error' for x in r) and set(os.listdir(top)) <= {'home', 'home.databases', 'log'}, (r, os.listdir(top)))
    print('killed between the two renames of a commit')
    d = top + '/home.databases/'; c.ask(b'CREATE DATABASE k'); c.ask(b'USE k'); c.ask(b'CREATE TABLE z (id INT PRIMARY KEY)'); c.ask(b'INSERT INTO z VALUES (1)'); kill(p)
    shutil.copytree(d + 'k', d + 'k.mytxn-111111'); import re
    y = open(d + 'k/tables/z/table.yaml').read(); g = re.search(r'generation: (\d+)', y).group(1)
    os.rename(d + 'k', d + 'k.backup-222222'); open(d + 'k.txpublish.yaml', 'w').write(f'formatVersion: 1\nliveRoot: {d}k\nstageRoot: {d}k.mytxn-111111\nbackupRoot: {d}k.backup-222222\nexpectedSignature: format=1;z:{g}:1;\n')
    p = start(); c = Tiny(port); r = c.ask(b'USE k'); q = c.ask(b'SELECT id FROM z')
    check('the database is there again', r[0] == 'ok' and q[-1] == [['1']] and not [f for f in os.listdir(d) if '.' in f], (r, q, os.listdir(d)))
    c = con()
    print('kill -9 in the middle')
    c.ask(b'CREATE TABLE m (id INT PRIMARY KEY, n INT NOT NULL)'); c.ask(b'CREATE TABLE o (id INT PRIMARY KEY, n INT NOT NULL)'); c.ask(b'INSERT INTO m VALUES (1,1000)'); c.ask(b'INSERT INTO o VALUES (1,1000)')
    rnd = random.Random(7); told = 0; broken = []; seen = 0; lost = 0; when = [0, 0]
    for i in range(rounds):
        c = con(); state = {'n': told, 'asked': told}
        def work():
            try:
                while True:
                    c.ask(b'BEGIN'); c.ask(b'UPDATE m SET n = n - 1 WHERE id = 1'); c.ask(b'UPDATE o SET n = n + 1 WHERE id = 1'); c.ask(b'INSERT INTO m VALUES (%d,1)' % (100 + state['asked'] + 1)); state['asked'] += 1
                    if c.ask(b'COMMIT')[0] == 'ok': state['n'] = state['asked']
            except (OSError, Lost, IndexError): pass
        t = threading.Thread(target=work); t.start(); time.sleep(.15 + rnd.random() * .5); kill(p); t.join(); p = start(); c = con()
        a = int(one(c, b'SELECT n FROM m WHERE id = 1')); b = int(one(c, b'SELECT n FROM o WHERE id = 1')); k = int(one(c, b'SELECT COUNT(*) FROM m')) - 1
        if a + b != 2000 or 1000 - a != k: broken.append((i, a, b, k))
        if k < state['n']: lost += 1
        when[k > state['n']] += 1; told = k
    check(f'{rounds} kills, {told} transactions: each whole or not at all', not broken, broken)
    check('nothing that was confirmed is lost', lost == 0, lost)
    print('      after the kill the last one was there without an answer', when[1], 'times')
    left = [f for f in os.listdir(top + '/home.databases') if '.' in f]; check('no copy is left behind', not left, left)
    log = open(top + '/log').read(); check('no fault in the log', 'fault' not in log and 'failure' not in log, log[-1500:])
finally:
    try: kill(p)
    except Exception: pass
    if sys.exc_info()[0] is None: shutil.rmtree(top, ignore_errors=True)
print(f'HARD {ok} ok {no} bad'); sys.exit(no > 0)
