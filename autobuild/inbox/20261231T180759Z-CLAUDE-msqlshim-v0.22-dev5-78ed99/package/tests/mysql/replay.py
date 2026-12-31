#!/usr/bin/env python3
"""replay.py record PORT FILE < statements   asks a real MySQL 8.0 and writes its answers down.
replay.py check PORT FILE                 asks msqlshim the same and compares.   Architecture: Tom Dyer. Code: Claude (Opus 5.6)."""
import sys, json, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tiny import Tiny
mode, port, name = sys.argv[1], int(sys.argv[2]), sys.argv[3]; c = {}
def ask(n, sql):
    if n not in c:
        c[n] = Tiny(port)
        if len(c) == 1: c[n].ask(b'DROP DATABASE IF EXISTS judge'); c[n].ask(b'CREATE DATABASE judge')
        c[n].ask(b'USE judge')
    return c[n].ask(sql.encode('latin-1'))
if mode == 'record':
    out = [[n, s, ask(n, s)] for n, s in map(json.loads, sys.stdin)]
    open(name, 'w').write('\n'.join(json.dumps(x) for x in out) + '\n'); print('recorded', len(out)); sys.exit()
same = bad = refused = 0
for line in open(name):
    n, s, want = json.loads(line); got = ask(n, s)
    if got == want: same += 1
    elif got == ['error', 1235]: refused += 1; print('refused ', s[:100])
    else: bad += 1; print('OTHER   ', repr(s[:150]), '\n   MySQL   ', str(want)[:250], '\n   msqlshim', str(got)[:250])
print(f'REPLAY same {same} other {bad} refused {refused}'); sys.exit(bad > 0 or refused > 1)
