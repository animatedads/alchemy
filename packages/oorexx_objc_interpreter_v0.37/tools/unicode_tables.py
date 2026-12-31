# unicode_tables.py -- writes the four tables of OcUnicode.cls anew, from the
# Unicode data that Python brings. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
import re, unicodedata as U
BMP = [u for u in range(128, 65536) if not 0xd800 <= u < 0xe000]
def runs(f):
    r = []
    for u in BMP:
        x = f(chr(u))
        if len(x) != 1 or ord(x) == u or ord(x) > 65535: continue
        d = ord(x) - u
        if r and r[-1][2] == d and r[-1][3] in (0, u - r[-1][1]) and u - r[-1][1] <= 2: r[-1][3] = u - r[-1][1]; r[-1][1] = u
        else: r.append([u, u, d, 0])
    return ' '.join('%d.%d.%d.%d' % (a, b - a, d, max(s, 1)) for a, b, d, s in r)
def kind(c):
    r = []
    for u in BMP:
        if U.category(chr(u))[0] in c:
            if r and r[-1][1] == u - 1: r[-1][1] = u
            else: r.append([u, u])
    return ' '.join('%d.%d' % (a, b - a + 1) for a, b in r)
s = open('OcUnicode.cls').read()
for n, t in (('capitals', runs(str.upper)), ('smalls', runs(str.lower)), ('letters', kind('LM')), ('numbers', kind('N'))):
    s = re.sub('::constant %s "[^"]*"' % n, '::constant %s "%s"' % (n, t), s)
open('OcUnicode.cls', 'w').write(s); print(U.unidata_version)
