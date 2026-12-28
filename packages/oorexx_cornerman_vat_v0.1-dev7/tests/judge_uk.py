# judge_uk.py -- the UK methods worked out with fractions, by a program that shares no code with VatUk.cls. Python on purpose.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. python3 -I judge_uk.py SETS SEED
import json, random, sys
from fractions import Fraction as F
from math import floor
R = random.Random(int(sys.argv[2])); P = F(1, 100)
near = lambda x, u: (floor(abs(x) / u + F(1, 2)) * u) * (-1 if x < 0 else 1)
cut = lambda x, u: floor(abs(x) / u) * u * (-1 if x < 0 else 1)
def tax(a, r, gross): return a * r / (100 + r) if gross else a * r / 100
def units(u): return lambda x: near(x, u) or (0 if x == 0 else (u if x > 0 else -u))
LINE = {'LINE_TENTH_DOWN': lambda x: cut(x, F(1, 1000)), 'LINE_HALF': lambda x: near(x, F(1, 200)), 'LINE_PENNY': lambda x: near(x, P), 'LINE_FOUR': lambda x: near(x, F(1, 10**4)),
        'LINE_SIX_CUT': lambda x: cut(x, F(1, 10**6)), 'TOTAL_DOWN': lambda x: x, 'TOTAL_NEAREST': lambda x: x, 'LINE_PENNY_DOWN': lambda x: cut(x, P)}
UNIT = {'UNIT_THREE': lambda x: near(near(x, F(1, 10**4)), F(1, 1000)), 'UNIT_HALF': units(F(1, 200)), 'UNIT_PENNY': units(P)}
def totals(m, lines, seller, gross):
    if m in UNIT: t = sum(UNIT[m](tax(p, r, gross)) * q for p, q, r in lines)
    else: t = sum(LINE[m](tax(near(p * q, P), r, gross)) for p, q, r in lines)
    if m == 'TOTAL_DOWN': return [cut(t, P)]
    if m == 'TOTAL_NEAREST' or seller == 'RETAILER' or cut(t, P) == near(t, P): return [near(t, P)]
    return [cut(t, P), near(t, P)]
def s(x, d=2): n = int(x * 10**d); assert n == x * 10**d; return '%s%d.%0*d' % ('-' if n < 0 else '', abs(n) // 10**d, d, abs(n) % 10**d)
ms = {'INVOICE_TRADER': ['TOTAL_DOWN', 'TOTAL_NEAREST', 'LINE_TENTH_DOWN', 'LINE_HALF', 'LINE_PENNY', 'UNIT_THREE', 'UNIT_HALF', 'UNIT_PENNY'], 'RETAILER': ['TOTAL_NEAREST', 'LINE_PENNY', 'LINE_FOUR', 'LINE_SIX_CUT']}
for i in range(int(sys.argv[1])):
    seller = R.choice(list(ms)); gross = seller == 'RETAILER' or R.random() < .2; sg = -1 if R.random() < .1 else 1
    lines = [(F(R.choice([R.randint(1, 60), R.randint(1, 9999)]), 100), sg * F(R.choice([1, 1, 2, 3, 10, 144])), F(R.choice([20, 20, 5, 0]))) for _ in range(R.randint(1, 12))]
    want = {m: totals(m, lines, seller, gross) for m in ms[seller]}; made = R.choice(['good', 'good', 'floor', 'linefloor', 'off']); name = ''
    down = totals('TOTAL_DOWN', lines, seller, gross)[0]; lf = totals('LINE_PENNY_DOWN', lines, 'RETAILER', gross)[0]
    v = R.choice(R.choice(list(want.values()))) if made == 'good' else down if made == 'floor' else lf if made == 'linefloor' else R.choice(want[ms[seller][0]]) + 7
    fits = sorted(m for m, t in want.items() if v in t)
    if not fits: name = 'RETAILER_ROUNDED_DOWN' if seller == 'RETAILER' and v == down else 'LINE_DOWN_TO_PENNY' if v == lf else ''
    row = ','.join('{"price":%s,"quantity":%d,"rate":%d}' % (s(p), q, r) for p, q, r in lines)
    print('{"country":"GB","seller":"%s","prices":"%s","lines":[%s],"stated":{"vat":%s},"want":%s,"fits":"%s","name":"%s"}' % (seller, 'GROSS' if gross else 'NET', row, s(v), json.dumps({m: ' '.join(map(s, t)) for m, t in want.items()}), ' '.join(fits), name))
