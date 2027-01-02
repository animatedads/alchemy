# v094_make_index_db.py - a random SQLite file and random WHERE clauses, for v094_sqlite_index_path.rex.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. usage: python3 ... <seed> <file.sqlite> <where.txt>
# Python because the file must come from SQLite itself, not from the engine that is tested.
import random, sqlite3, sys
seed, path, wheres = int(sys.argv[1]), sys.argv[2], sys.argv[3]
R = random.Random(seed); c = sqlite3.connect(path)
c.execute('PRAGMA page_size=%d' % R.choice([512, 512, 1024, 4096]))
types = {'I': ['INTEGER', 'INT', 'BIGINT'], 'D': ['REAL', 'DECIMAL(9,2)', 'NUMERIC'], 'T': ['TEXT', 'VARCHAR(40)', 'VARCHAR(40)', '', 'DATE', 'STRING']}
def number(kind):
    x = R.random()
    if kind == 'I': return R.choice([R.randint(-30, 30), R.randint(-30, 30), R.randint(-10**6, 10**6), 2**63-1, -2**63, 0, 1, 255, 256, 32768, 2**31, 2**47])
    return R.choice([R.randint(-20, 20), round(R.uniform(-20, 20), 2), 0.1, 1.0000000001, 1, 1e-300, -1e200, 123456789.12, 123456789.14, 0.30000000000000004])
words = ['a', 'ab', 'abc', 'b', 'B', 'ba', 'name', 'name1', 'name10', 'name2', '10', '9', '010', '1.0', '1E1', 'AB12', '', ' ', 'x y', 'x  y', "o'neil", '\u00e9t\u00e9', 'zz', '2026-12-29', '2026-12-30', '2026-1-3', '~', 'na%me', 'na_me']
def text():
    t = R.choice(words)
    if R.random() < .5: t += str(R.randint(0, 40))
    if R.random() < .08: t = R.choice([' ', '\t', '  ']) + t
    if R.random() < .08: t += R.choice([' ', '  ', '\t', '\x01', '\n', ' \x02'])
    if R.random() < .04: t += 'q' * R.choice([60, 200, 700, 1500])
    return t
def value(kind, clean):
    x = R.random()
    if x < .06: return None
    if clean: return number(kind) if kind != 'T' else text()
    if kind == 'T' and x < .16: return number(R.choice('ID'))
    if kind == 'T' and x < .20: return bytes(R.randrange(256) for _ in range(R.randint(0, 3)))
    return number(kind) if kind != 'T' else text()
ws = []
for n in range(3):
    kinds = [R.choice('IDTT') for _ in range(R.randint(2, 5))]
    names = ['C%d' % i for i in range(len(kinds))]
    cols = []; uniq = R.random() < .4
    for name, k in zip(names, kinds): cols.append(name + ' ' + R.choice(types[k]) + (' COLLATE NOCASE' if R.random() < .12 else ''))
    if uniq: cols[-1] += ' UNIQUE'
    head = R.choice(['ID INTEGER PRIMARY KEY, ', 'ID INTEGER, ', 'ID INTEGER PRIMARY KEY, ', 'ID INTEGER, ID2 INTEGER, '])
    tail = ', PRIMARY KEY (ID, ID2)' if 'ID2' in head else R.choice(['', '', ', UNIQUE (C0, C1)', ', CONSTRAINT "K (1" UNIQUE ("C1", C0), UNIQUE (C1)'])
    c.execute('CREATE TABLE T%d (%s%s%s)' % (n, head, ', '.join(cols), tail))
    for i in range(R.randint(2, 6)):
        a, b = R.choice(names), R.choice(names)
        c.execute(R.choice(['CREATE INDEX X%d_%d ON T%d (%s)', 'CREATE INDEX X%d_%d ON T%d (%s)', 'create index "x (%d_%d" on T%d ("%s")', 'CREATE INDEX X%d_%d ON T%d (%s DESC)', 'CREATE INDEX X%d_%d ON T%d (%s COLLATE NOCASE)', 'CREATE INDEX X%d_%d ON T%d (%s) WHERE ' + b + ' IS NOT NULL', 'CREATE INDEX X%d_%d ON T%d (lower(%s))']) % (n, i, n, a) if R.random() < .7 else 'CREATE INDEX Y%d_%d ON T%d (%s, %s)' % (n, i, n, a, b) if a != b else 'SELECT 1')
    clean = R.random() < .5
    for i in range(R.choice([30, 90, 250, 500])):
        row = [value(k, clean) for k in kinds]
        ids = [R.choice([None, i * 3, -i - 1])] + ([i % 7] if 'ID2' in head else [])
        if 'ID2' in head and ids[0] is None: ids[0] = i
        try: c.execute('INSERT INTO T%d VALUES (%s)' % (n, ','.join('?' * (len(ids) + len(row)))), ids + row)
        except sqlite3.IntegrityError: pass
    if R.random() < .5: c.execute('DELETE FROM T%d WHERE rowid %% 3 = 1' % n)
    def lit(k):
        if k == 'T' and R.random() < .8:
            t = text()
            while '\n' in t: t = text()
            return "'" + t.replace("'", "''") + "'"
        return repr(number('I' if k == 'I' else R.choice('ID')))
    def pred(depth):
        if depth and R.random() < .35: return '(%s %s %s)' % (pred(depth - 1), R.choice(['AND', 'AND', 'OR']), pred(depth - 1))
        i = R.randrange(len(names) + 1)
        name, k = ('ID', 'I') if i == len(names) else (names[i], kinds[i])
        form = R.choice(['=', '=', '=', '<', '<=', '>', '>=', 'IN', 'BETWEEN', 'LIKE', '<>', 'NOT'])
        if form == 'IN': return '%s IN (%s)' % (name, ', '.join(lit(k) if R.random() < .95 else 'NULL' for _ in range(R.randint(1, 4))))
        if form == 'BETWEEN': return '%s BETWEEN %s AND %s' % (name, lit(k), lit(k))
        if form == 'LIKE': return "%s LIKE '%s%s'" % (name, R.choice(words).replace("'", "''"), R.choice(['%', '%', '_', '%1', '']))
        if form == 'NOT': return 'NOT %s = %s' % (name, lit(k))
        return '%s %s %s' % (name, form, lit(k))
    ws += ['T%d %s' % (n, pred(2)) for _ in range(60)]
c.commit(); c.close()
open(wheres, 'w', encoding='utf-8', newline='').write('\n'.join(ws) + '\n')
