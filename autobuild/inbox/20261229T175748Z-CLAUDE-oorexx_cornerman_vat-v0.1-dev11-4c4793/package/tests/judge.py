# judge.py -- random invoices worked out with whole numbers only, by a program that shares no code with VatMoney.cls.
# Python on purpose: a second, separate judge. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27.
# python3 -I judge.py SETS SEED DATA > cases.jsonl
import json, random, sys
from fractions import Fraction as F
sets, seed, data = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]; R = random.Random(seed)
rates, rule = {}, {}
for l in open(data + '/rates.txt'):
    if l[0] != '#': c, cur, std, more = l.rstrip('\n').split('|'); rates[c] = [F(x) for x in [std] + more.split()]
for l in open(data + '/rounding.txt'):
    if l[0] != '#':
        c, use, a, b, level, d, unit, ev, src = l.rstrip('\n').split('|')
        for s in (rates if c == '*' else [c]): rule[s, use] = (level, d, F(unit))
def rnd(x, u, how):
    s = -1 if x < 0 else 1; q = abs(x) / u; n, r = q.numerator // q.denominator, q - q.numerator // q.denominator; h = F(1, 2)
    if how in ('NEAREST', 'NOT_SAID'): n += r >= h
    elif how == 'EVEN': n += r > h or (r == h and n % 2 == 1)
    elif how == 'HALFDOWN': n += r > h
    elif how == 'UP': n += r > 0
    return s * n * u
def amounts(lines, level, u, how, prices):
    base, tax = {}, {}
    f = (lambda a, r: a * r / (100 + r)) if prices == 'GROSS' else (lambda a, r: a * r / 100)
    for p, q, r in lines:
        a = rnd(p * q, u, 'NEAREST'); base[r] = base.get(r, 0) + a; tax[r] = tax.get(r, 0) + (rnd(f(a, r), u, how) if level == 'LINE' else 0)
    if level == 'RATE': tax = {r: rnd(f(base[r], r), u, how) for r in base}
    vat = sum(tax.values()); net = sum(base.values()) - (vat if prices == 'GROSS' else 0)
    return net, vat, net + vat
num = lambda x: float(x) if x.denominator in (1, 2, 5, 10, 20, 50, 100, 25, 4, 1000, 500, 200, 250, 125, 40, 8) else None
def s(x):
    x = F(x); n = x * 1000; assert n.denominator == 1; n = int(n); t = '%s%d.%03d' % ('-' if n < 0 else '', abs(n) // 1000, abs(n) % 1000); return t.rstrip('0').rstrip('.')
class Raw(str): pass
def dump(d):
    if isinstance(d, Raw): return str(d)
    if isinstance(d, dict): return '{' + ','.join(json.dumps(k) + ':' + dump(v) for k, v in d.items()) + '}'
    if isinstance(d, list): return '[' + ','.join(map(dump, d)) + ']'
    return json.dumps(d)
states = sorted(rates)
for i in range(sets):
    c = states[i % len(states)]; use = R.choice(['INVOICE', 'INVOICE', 'EINVOICE']); level, how, u = rule[c, use]; prices = R.choice(['NET', 'GROSS']); sign = -1 if R.random() < .15 else 1
    few = R.sample(rates[c], min(len(rates[c]), R.randint(1, 3)))
    lines = []
    for _ in range(R.randint(1, 9)):
        p = F(R.choice([R.randint(1, 60), R.randint(1, 9999), 5 * R.randint(1, 400)]), 100)
        if u == 1: p = p * 100
        lines.append((p, sign * F(R.choice([1, 1, 1, 2, 3, 7, 10, F(1, 2), F(5, 4)])), R.choice(few)))
    right = amounts(lines, 'RATE', u, how, prices); ok = {right}
    if level != 'RATE': ok.add(amounts(lines, 'LINE', u, how, prices))
    bad = R.choice(['none', 'LINE', 'EVEN', 'HALFDOWN', 'DOWN', 'UP', 'WHOLE', 'MIXED'])
    st = {'none': lambda: right, 'LINE': lambda: amounts(lines, 'LINE', u, how, prices), 'WHOLE': lambda: amounts(lines, 'RATE', F(1), 'NEAREST', prices),
          'MIXED': lambda: amounts(lines, 'RATE', u, how, 'NET' if prices == 'GROSS' else 'GROSS')}.get(bad, lambda: amounts(lines, R.choice(['RATE', 'LINE']), u, bad, prices))()
    print(dump({'country': c, 'use': use, 'prices': prices, 'lines': [{'price': Raw(s(p)), 'quantity': Raw(s(q)), 'rate': Raw(s(r))} for p, q, r in lines],
        'stated': {'net': Raw(s(st[0])), 'vat': Raw(s(st[1])), 'gross': Raw(s(st[2]))}, 'want': {'net': s(right[0]), 'vat': s(right[1]), 'gross': s(right[2])}, 'right': st in ok, 'made': bad}))
