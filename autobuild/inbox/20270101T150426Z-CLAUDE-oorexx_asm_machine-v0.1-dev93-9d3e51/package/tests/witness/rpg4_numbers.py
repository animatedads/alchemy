"""rpg4_numbers.py - reads the lines of rpg4_numbers.rex and works every expression out again.
Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  The precision of each result is IBM's table (Precision of Intermediate Results),
with 63 digits at most, as in IBM's table (30 before dev93); what does not fit behind the point is cut off.  Nothing here comes from the translator."""
import sys
from fractions import Fraction as F
M = 63

def cut(x, d):                       # towards zero
    y = x * 10 ** d
    return F(int(y), 10 ** d)

def parse(t, i):
    if t[i] == '(':
        op = t[i + 1]; a, i = parse(t, i + 3); b, i = parse(t, i + 1)
        return (op, a, b), i + 1
    j = i
    while j < len(t) and t[j] not in ' )': j += 1
    return t[i:j], j

def value(n, f):
    if isinstance(n, str):
        return f[n]
    op, a, b = n
    (x, l1, d1), (y, l2, d2) = value(a, f), value(b, f)
    i1, i2 = l1 - d1, l2 - d2
    if op in '+-':
        t = min(max(i1, i2) + 1, M); d = min(max(d1, d2), M - t); l = t + d
        r = x + y if op == '+' else x - y
    elif op == '*':
        l = min(l1 + l2, M); d = min(d1 + d2, M - min(i1 + i2, M)); r = x * y
    else:
        l = M; d = max(M - (i1 + d2), 0); r = x / y
    return cut(r, d), l, d

n = bad = 0
for line in sys.stdin:
    line = line.rstrip('\n')
    if line.startswith('FAULT'):
        print(line); print(sys.stdin.read()); sys.exit(1)
    head, tree, fields, got = line.split('|')
    q, h = (int(v) for v in head.split(','))
    w = fields.split(); f = {}
    for k in range(4):
        f['F%d' % (k + 1)] = (F(w[3 * k + 2]), int(w[3 * k]), int(w[3 * k + 1]))
    x, l, d = value(parse(tree, 0)[0], f)
    if h and d > q:
        y = x * 10 ** q; want = F(int(y + F(1, 2)) if y >= 0 else int(y - F(1, 2)), 10 ** q)
    else:
        want = cut(x, q)
    n += 1
    if F(got) != want:
        bad += 1
        if bad < 12: print('differs:', line, ' wanted', float(want))
print(n, 'expressions of RPG IV,', bad, 'differ')
sys.exit(bad > 0)
