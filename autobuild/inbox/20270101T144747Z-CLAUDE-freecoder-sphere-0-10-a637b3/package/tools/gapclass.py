#!/usr/bin/env python3
# gapclass.py - sort the tasks of corpus/gaps.txt into three lists from each run's plan42c validate output.
# Run from the work folder.  Claude (Sonnet 5.6), free-coder chat, 31 Dec 2026.
import json, glob, re, collections
OUTSIDE = {  # need a network or sound by the task's own nature
 'Active-Directory-Search-for-a-user':'network','Audio-alarm':'sound','DNS-query':'network','Echo-server':'network',
 'FTP':'network','HTTPS':'network','HTTPS-Client-authenticated':'network','MAC-vendor-lookup':'network','Sockets':'network',
 'Rosetta-Code-Find-unimplemented-tasks':'network','Rosetta-Code-Tasks-without-examples':'network'}
SLIP = re.compile(r'placeholder|unused|dummy|removed')
def load(p):
    try: return json.load(open(p))
    except Exception: return None
def family(n):
    s = n[10:] if n.startswith('preferred.') else n
    h = s.split('.')[0]
    if h in ('file','fs') or s in ('os.rename','os.list_directory'): return 'files'
    if h in ('math','abs','floor'): return 'maths'
    if h in ('random','random_uniform'): return 'random'
    if h in ('input','stdin','ui','keyboard','terminal','cli') or n.startswith('p42.stdin'): return 'console'
    if h in ('net','web','http','dns','ad','ldap','audio'): return 'network or sound'
    if h in ('string','text','data','json','dict','list','expr','html'): return 'strings, data, lists'
    if h in ('clock','concurrency'): return 'time'
    return 'other'
def real(n):
    if not n or SLIP.search(n): return False
    return '.' in n or n in ('abs','floor','random_uniform')
rows = {}
for t in open('corpus/gaps.txt').read().split():
    runs = []
    for d in sorted(glob.glob('p42-*/tasks/' + glob.escape(t))):
        v = load(d + '/plan42.validate.txt')
        if v is None: runs.append(None); continue
        names = [x.get('op') for x in v.get('unknown_ops') or []] + [x.get('name') for x in v.get('unknown_capabilities') or []]
        other = bool(v.get('field_problems') or v.get('label_problems')) or any(not real(n) for n in names)
        runs.append((sorted({n for n in names if real(n)}), other))
    missing = sorted({n for r in runs if r for n in r[0]})
    cls = 'a' if t in OUTSIDE else ('b' if missing else 'c')
    rows[t] = (cls, missing, runs)
if __name__ == '__main__':
    by = collections.Counter(r[0] for r in rows.values()); print('counts', dict(by))
    one = collections.Counter(); 
    for t,(cls,m,runs) in rows.items():
        if cls != 'b': continue
        fam = [frozenset(family(n) for n in r[0]) for r in runs if r and r[0] and not r[1]]
        best = min(fam, key=len) if fam else None
        one[' + '.join(sorted(best)) if best else 'no run is missing capabilities only'] += 1
    for k,v in one.most_common(): print(v, k)
    print('c:', ' '.join(t for t,r in rows.items() if r[0]=='c'))
    for fam in ('files',):
        n=collections.Counter(x for r in rows.values() if r[0]=='b' for x in r[1] if family(x)==fam); print(n.most_common(8))
