#!/usr/bin/env python3
"""The precision of ILE RPG's expressions, against a second model.
Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
usage: python3 tests/witness/precision.py [cases [seed]]      (from the package's folder, with rexx on the PATH)
The model below is written from IBM's table "Precision of Intermediate Results" (ILE RPG Reference, 63 digits) and does not
look at the translator.  Each case is  result = a op b op c  with fields of random digits, by the default rules and by EVAL(R)."""
import random, subprocess, sys, os, tempfile
from fractions import Fraction as F
cases = int(sys.argv[1]) if len(sys.argv) > 1 else 200
random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)

def cut(v, d, half=False):
    n = abs(v) * 10**d
    n = (n + F(1, 2)) // 1 if half else n // 1
    return F(int(n) * (1 if v >= 0 else -1), 10**d)

def prec(op, l1, d1, l2, d2, least):
    i1, i2 = l1 - d1, l2 - d2
    if op in '+-':
        t = min(max(i1, i2) + 1, 63); nat = max(d1, d2); d = min(nat, 63 - t); l = t + d
    elif op == '*':
        l = min(l1 + l2, 63); nat = d1 + d2; d = min(nat, 63 - min(i1 + i2, 63)); t = min(i1 + i2, 63)
    else:
        l = 63; nat = 63; t = min(i1 + d2, 63); d = max(63 - (i1 + d2), 0)
    if least is not None:
        d = max(d, min(nat, least)); l = min(63, t + d)
    return l, d

def apply(op, x, y, least):
    (v, l1, d1), (w, l2, d2) = x, y
    l, d = prec(op, l1, d1, l2, d2, least)
    if op == '/':
        if w == 0: return None
        r = v / w
    else: r = {'+': v + w, '-': v - w, '*': v * w}[op]
    r = cut(r, d)
    if abs(r) >= 10**(63 - d): return None
    return r, l, d

def text(v, d):
    n = abs(v) * 10**d; assert n.denominator == 1
    s = str(n.numerator).rjust(d + 1, '0'); s = s[:len(s) - d] + ('.' + s[len(s) - d:] if d else '')
    return ('-' if v < 0 else '') + (s[1:] if s.startswith('0.') else s)

def number():
    l = random.choice([3, 5, 7, 9, 15, 21, 30, 31, 40]); d = random.randint(0, min(l, 20))
    k = random.randint(1, l); return F(random.randint(-10**k + 1, 10**k - 1), 10**d), l, d

lines, want = [], []
n = 0
while n < cases:
    a, b, c = number(), number(), number(); o1, o2 = random.choice('+-*/'), random.choice('+-*/'); paren = random.random() < .5
    rd = random.choice([0, 2, 5, 9, 20]); how = random.choice(['', '(r)', '(h)', '(rh)']); least = rd + ('h' in how) if 'r' in how else None
    left = not paren and not (o1 in '+-' and o2 in '*/')
    if left: t = apply(o1, a, b, least); v = t and apply(o2, t, c, least)
    else: t = apply(o2, b, c, least); v = t and apply(o1, a, t, least)
    if not v: continue
    r = cut(v[0], rd, 'h' in how)
    if abs(r) >= 10**(63 - rd): continue
    n += 1
    e = f"a {o1} (b {o2} c)" if paren else f"a {o1} b {o2} c"
    names = []
    for q, (val, l, d) in zip('abc', (a, b, c)):
        lines.append(f"dcl-s {q}{n} packed({l}:{d}) inz({text(val, d)});")
    lines.append(f"dcl-s r{n} packed(63:{rd});")
    e = e.replace('a', f'a{n}').replace('b', f'b{n}').replace('c', f'c{n}')
    s = text(r, rd); want.append((n, how, e, (a, b, c), s))
code = [f"eval{h} r{n} = {e};\nt = %char(r{n});\ndsply ('{n} ' + %subst(t:1:%min(40:%len(t))));\nif %len(t) > 40;\ndsply ('{n}+' + %subst(t:41));\nendif;" for n, h, e, _, _ in want]
src = "**FREE\ndcl-s t varchar(70);\n" + "\n".join(lines) + "\n" + "\n".join(code) + "\n*inlr = *on;\n"
with tempfile.TemporaryDirectory() as tmp:
    open(tmp + '/p.rpgle', 'w').write(src)
    open(tmp + '/p.rex', 'w').write('signal on syntax; m=.AsmMachines~build("ibm-rpgle",charin("%s/p.rpgle",1,chars("%s/p.rpgle"))); m~run(50000000); if m~fault\\==.nil then say "FAULT" m~fault~code m~fault~message; say m~environment~output; exit\nsyntax: f=faultFrom(condition("O")); say "FAULT" f~code f~message f~line; exit\n::requires "AsmMachines.cls"\n' % (tmp, tmp))
    out = subprocess.run(['rexx', tmp + '/p.rex'], capture_output=True, text=True, env=dict(os.environ, REXX_PATH=os.path.abspath('src'))).stdout
got = {}
for l in out.splitlines():
    if l.startswith('FAULT'): print(l)
    if l.startswith('DSPLY  '):
        l = l[7:].rstrip()
        k = l.split('+')[0].split(' ')[0]
        if l[len(k)] == '+': got[int(k)] += l[len(k) + 1:]
        else: got[int(k)] = l[len(k) + 1:]
bad = 0
for n, h, e, v, s in want:
    if got.get(n) != s:
        bad += 1
        if bad < 6: print('DIFFERS', h, e, [(text(x, d), l, d) for x, l, d in v], 'here', got.get(n), 'model', s)
print(len(want), 'expressions compared,', bad, 'differ')
