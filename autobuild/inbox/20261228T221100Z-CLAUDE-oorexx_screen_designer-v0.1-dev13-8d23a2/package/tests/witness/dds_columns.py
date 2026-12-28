"""Reads display file DDS by IBM's columns and draws the screen, on its own:
no code shared with the plugin.  Compares with the plugin's picture and
applies IBM's rule of one space between fields.
Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   usage: dds_columns.py FOLDER"""
import sys, glob, re
NUM = set('0123456789')
def width(digits, dec, shift, use, edt):
    if dec is None: return digits
    if edt:
        whole = digits - dec; n = digits
        if edt in 'XZ': return n
        n += dec > 0
        if edt in '12ABJKNO': n += max(0, (whole - 1) // 3)
        if edt in 'ABCD': n += 2
        if edt in 'JKLMNOPQ': n += 1
        return n
    if use in 'IB':
        if (shift or 'S') == 'S': return digits + 1
        if shift in 'NY' and dec: return digits + 1
    return digits
bad = files = 0
for p in sorted(glob.glob(sys.argv[1] + '/*.dspf')):
    files += 1; ents = []; carry = False
    for l in open(p).read().split('\n'):
        if not l: continue
        assert len(l) <= 80 and l[5] == 'A', (p, l)
        l = l.ljust(80); kw = l[44:80].rstrip()
        if carry: ents[-1]['kw'] = ents[-1]['kw'][:-1] + kw
        elif l[16] == 'R': ents.append(dict(kind='R', kw=kw))
        elif l[18:28].strip() or l[38:44].strip(): ents.append(dict(kind='F', name=l[18:28].strip(), len=l[29:34], sh=l[34].strip(), dec=l[35:37], use=l[37], row=l[38:41], col=l[41:44], kw=kw))
        else: ents[-1]['kw'] += ' ' + kw
        carry = kw.endswith('-') and len(kw) == 36
    for e in ents:                          # numbers stand to the right of their columns
        if e['kind'] == 'F':
            for k in ('len', 'dec', 'row', 'col'):
                if e[k] != e[k].strip().rjust(len(e[k])): bad += 1; print(p, k, repr(e[k]), 'is not put to the right')
            e['row'] = int(e['row']); e['col'] = int(e['col'])
    grid = [' '] * 1920; taken = []
    for e in ents:
        if e['kind'] != 'F': continue
        at = (e['row'] - 1) * 80 + e['col'] - 1
        if e['name']:
            dec = int(e['dec']) if e['dec'].strip() else None
            m = re.search(r'EDTCDE\((.)', e['kw'])
            w = width(int(e['len']), dec, e['sh'], e['use'], m and m.group(1))
            s = ('_' if e['use'] in 'IB' else 'O' if dec is None else '9') * w
        else:
            m = re.match(r"\s*'((?:[^']|'')*)'", e['kw']); s = m.group(1).replace("''", "'")
        if at == 0 or any(at <= b + 1 and a <= at + len(s) for a, b in taken): bad += 1; print(p, 'no space round', e)
        taken.append((at, at + len(s) - 1)); grid[at:at + len(s)] = s
    mine = [''.join(grid[i * 80:i * 80 + 80]).rstrip() for i in range(24)]
    his = [x.rstrip() for x in open(p[:-5] + '.txt').read().split('\n')[:24]]
    if mine != his:
        bad += 1; print(p, 'the pictures differ'); [print(repr(a), repr(b)) for a, b in zip(mine, his) if a != b]
print('dds_columns:', files, 'files read,', bad, 'wrong'); sys.exit(bad > 0)
