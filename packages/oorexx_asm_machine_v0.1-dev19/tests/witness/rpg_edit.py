"""rpg_edit.py - reads the lines of rpg_edit.rex and edits every number again by IBM's table of edit codes.
Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Nothing here comes from the translator."""
import sys
from decimal import Decimal

def edit(code, d, q, v):
    n = abs(int(Decimal(v).scaleb(q)))
    digits = str(n).rjust(d, '0')
    minus = Decimal(v) < 0
    if code == ' ':                                  # no edit code: zoned digits, the sign in the last one
        return digits[:-1] + ('}JKLMNOPQR'[int(digits[-1])] if minus else digits[-1])
    if code == 'Z':
        return (str(n) if n else '').rjust(d)
    k = '1234ABCDJKLM'.index(code)
    commas, zeros = k % 4 < 2, k % 2 == 0
    sign = ['', 'CR', '-'][k // 4]
    whole, part = digits[:d - q], digits[d - q:]
    w = len(whole) + ((len(whole) - 1) // 3 if commas and whole else 0) + (q + 1 if q else 0)
    if n == 0 and not zeros:
        return ' ' * (w + len(sign))
    whole = whole.lstrip('0')
    if commas:
        whole = '{:,}'.format(int(whole)) if whole else ''
    if q:
        text = whole + '.' + part
    else:
        text = whole or '0'
    return text.rjust(w) + (sign if minus else ' ' * len(sign))

n = bad = 0
for line in sys.stdin:
    line = line.rstrip('\n')
    if line.startswith('FAULT'):
        print(line); print(sys.stdin.read()); sys.exit(1)
    head, got = line.split('|', 1)
    code, d, q, v = head.split(',')
    want = '[' + edit(code, int(d), int(q), v) + ']'
    n += 1
    if got != want:
        bad += 1
        if bad < 12: print('differs:', line, ' wanted', want)
print(n, 'numbers through edit codes,', bad, 'differ')
sys.exit(bad > 0)
