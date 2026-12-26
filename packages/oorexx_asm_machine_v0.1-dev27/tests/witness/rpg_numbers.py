"""rpg_numbers.py - reads the lines of rpg_numbers.rex and works every calculation out again from the text of IBM's RPG/400 Reference.
Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Nothing here comes from the translator."""
import sys
from fractions import Fraction as F
from math import isqrt

def kind(t):
    p = t.split()
    return (p[0], int(p[1]), int(p[2]) if len(p) > 2 else 0)

def whole(x):                       # towards zero
    return int(x)

def fit(x, k, half):                # a number into a field: too many digits fall off at both ends
    x = F(x) * 10 ** k[2]
    if half:
        x = whole(x + F(1, 2)) if x >= 0 else whole(x - F(1, 2))
    x = whole(x)
    n = abs(x) % 10 ** k[1]
    return F(-n if x < 0 else n, 10 ** k[2])

def digits(x, k):                   # as zoned characters, and the sign
    return str(abs(int(F(x) * 10 ** k[2]))).rjust(k[1], '0'), x < 0

def zoned(x, k):                    # as somebody sees them: the sign lies in the last place
    d, minus = digits(x, k)
    return d[:-1] + ('}JKLMNOPQR'[int(d[-1])] if minus else d[-1])

def low(c):                         # the digit half of a character of EBCDIC, and whether the other half is D
    b = c.encode('cp037')[0]
    return str(b & 15), b >> 4 == 13

def move(op, pad, a, ka, r, kr):
    right, n = op == 'MOVE', kr[1]
    if kr[0] == 'C':
        s = zoned(a, ka) if ka[0] == 'N' else a.ljust(ka[1])
        old = ' ' * n if pad else r.ljust(n)
        if len(s) >= n:
            return s[-n:] if right else s[:n]
        return old[:n - len(s)] + s if right else s + old[len(s):]
    if ka[0] == 'N':
        s, minus = digits(a, ka)
    else:
        z = [low(c) for c in a.ljust(ka[1])]
        s, minus = ''.join(x[0] for x in z), z[-1][1]
    old, was = ('0' * n, False) if pad else digits(r, kr)
    if len(s) >= n:
        d = s[-n:] if right else s[:n]
    elif right:
        d = old[:n - len(s)] + s
    else:
        d, minus = s + old[len(s):], was        # the sign of the result stays
    v = F(int(d), 10 ** kr[2])
    return -v if minus else v

n = bad = 0
for line in sys.stdin:
    line = line.rstrip('\n')
    if line.startswith('FAULT'):
        print(line); print(sys.stdin.read()); sys.exit(1)
    head, a, b, r, got, q = line.split('|')
    o, ka, kb, kr, kq = head.split(',')
    op, h = (o.split() + [''])[:2]
    ka, kb, kr = kind(ka), kind(kb), kind(kr)
    A = F(a); H = h == 'H'
    B = F(b) if kb[0] == 'N' else b
    R = F(r) if kr[0] == 'N' else r
    if op == 'COMP':
        want = '100' if A > B else '010' if A < B else '001'
    elif op == 'MVR':
        quotient = fit(A / B, kind(kq), False)
        want = fit(A - quotient * B, kr, False)
        if F(q) != quotient: want = None
    elif op == 'SQRT':
        z = 10 ** 24
        want = fit(F(isqrt(whole(B * z)), 10 ** 12), kr, H)
    elif op in ('MOVE', 'MOVEL'):
        want = move(op, h == 'P', B, kb, R, kr)
    else:
        x = {'ADD': lambda: A + B, 'SUB': lambda: A - B, 'MULT': lambda: A * B, 'DIV': lambda: A / B, 'Z-ADD': lambda: B, 'Z-SUB': lambda: -B}[op]()
        want = fit(x, kr, H)
    n += 1
    if op == 'COMP': same = got == want
    elif kr[0] == 'C': same = got == "'" + want + "'"
    else: same = want is not None and F(got) == want
    if not same:
        bad += 1
        if bad < 12: print('differs:', line, ' wanted', want if kr[0] == 'C' or want is None or op == 'COMP' else float(want))
print(n, 'calculations of RPG III,', bad, 'differ')
sys.exit(bad > 0)
