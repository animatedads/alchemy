# harvest.py COUNTRY SCHEME : product rules of one scheme. The first and the last six-digit code of each heading; when they differ or a rule is
# narrower than the heading, every code of it. One request at a time. Claude (Opus 5.6), 2027-01-01.
import sys,json,re,time,os; sys.path.insert(0,'.'); from origin_api import get
c,sch=sys.argv[1:3]; H={}
for l in open('data/codes.tsv').read().split('\n')[1:]:
    f=l.split('\t')
    if len(f)>3 and f[2]=='80' and f[1][2:4]!='00' and f[1][:2]<'98': H.setdefault(f[1][:4],set()).add(f[1][:6])
fn='rules_%s.json'%sch; R=json.load(open(fn)) if os.path.exists(fn) else {}; n=0
def one(h):
    global n
    if h in R: return R[h]
    for t in range(4):
        d=get(h,c); n+=1; time.sleep(.1)
        if 'data' in d: break
        time.sleep(2)
    else: return None
    I={(i['type'],i['id']):i for i in d['included']}; o=[]
    for s in d['data']:
        if s['attributes']['scheme_code']!=sch: continue
        for x in s['relationships']['rule_sets']['data']:
            r=I[('rules_of_origin_rule_set',x['id'])]; o.append([r['attributes']['heading'],r['attributes']['subdivision'],[[I[('rules_of_origin_v2_rule',y['id'])]['attributes'][k] for k in('rule','operator','footnotes')] for y in r['relationships']['rules']['data']]])
    R[h]=o; return o
def wide(o,h):
    return all(len(re.sub(r'\D','',p))<=4 for s in o for p in re.split(r'-| to ',s[0]))
for h in sorted(H):
    L=sorted(x for x in H[h] if x[4:]!='00') or [h+'00']; a,b=one(L[0]),one(L[-1])
    if a!=b or not a or not wide(a,h):
        for x in L[1:-1]: one(x)
    if n%40<2: json.dump(R,open(fn,"w",encoding="utf-8"),ensure_ascii=False)
json.dump(R,open(fn,"w",encoding="utf-8"),ensure_ascii=False); print('DONE',sch,len(R),'codes',n,'requests')
