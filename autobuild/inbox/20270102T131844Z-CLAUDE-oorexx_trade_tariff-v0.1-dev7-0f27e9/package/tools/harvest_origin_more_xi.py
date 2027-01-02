# harvest_origin_more_xi.py CODES.TSV COUNTRIES [HEADINGS...] : after harvest_origin_xi.py, every code of every heading (or of those named) in full; says in which headings a code between differs from the first
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
import sys,json,os,collections; from concurrent.futures import ThreadPoolExecutor as E; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import origin_api as tt
def rules(d,sch):
    """the older form of the EU's schemes: heading, description, rule, alternative"""
    I={(i['type'],i['id']):i['attributes'] for i in d.get('included',[])}; o={}
    for s in d['data']:
        k=s['attributes']['scheme_code']
        if k in sch: o[k]=[[a['heading'],a['description'],[[x,None,None] for x in(a['rule'],a.get('alternate_rule')) if x and x.strip() not in('','None')]] for a in (I[(x['type'],x['id'])] for x in s['relationships'].get('rules',{}).get('data') or [])]
    return o
H=collections.defaultdict(set)
for l in open(sys.argv[1]).read().split('\n')[1:]:
    f=l.split('\t')
    if len(f)>3 and f[2]=='80' and f[1][4:6]!='00' and f[1][:2]<'98': H[f[1][:4]].add(f[1][:6])
only=set(sys.argv[3:])
for c in sys.argv[2].split(','):
    f='by/xi_%s.json'%c; R=json.load(open(f)); r=R['r']; todo=[(h,x) for h in sorted(H) if not only or h in only for x in sorted(H[h]) if x not in r]; diff=set()
    with E(10) as e:
        for (h,x),d in zip(todo,e.map(lambda q:tt.get(q[1],c,'xi'),todo)):
            if d is None: print('failed',x); continue
            r[x]=rules(d,R['sch'])
            if r[x]!=r[sorted(H[h])[0]]: diff.add(h)
    json.dump(R,open(f+'.n','w',encoding='utf-8'),ensure_ascii=False); os.replace(f+'.n',f); print(c,len(todo),'asked; differ:',' '.join(sorted(diff)),flush=True)
