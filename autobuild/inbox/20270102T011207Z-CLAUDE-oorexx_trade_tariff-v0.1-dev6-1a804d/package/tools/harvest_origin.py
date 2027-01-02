# harvest_origin.py : run in a folder that has schemes_uk.json; python3 harvest_origin.py uk CODES.TSV [COUNTRY ...]. The product rules of every scheme. One country for each group of schemes; the first and the last six-digit code of each heading, and all
# of them where these differ or a rule is for less than a heading. Goes on where it stopped. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
import sys,json,re,os,time; from concurrent.futures import ThreadPoolExecutor as E; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import origin_api as tt
uk=sys.argv[1]; S=json.load(open('schemes_%s.json'%('uk' if uk=='uk' else 'eu'))); who={}
for k,v in S.items():
    for c in v['s']['attributes']['countries']:
        if len(c)==2 and c!='EU': who.setdefault(c,set()).add(k)
need=set().union(*who.values()); cover=[]
while need:
    c=max(sorted(who),key=lambda c:len(who[c]&need)); 
    if not who[c]&need: break
    cover.append((c,sorted(who[c]&need))); need-=who[c]
cover=[x for x in cover if len(sys.argv)<4 or x[0] in sys.argv[3:]]; H={}
for l in open(sys.argv[2]).read().split('\n')[1:]:
    f=l.split('\t')
    if len(f)>3 and f[2]=='80' and f[1][2:4]!='00' and f[1][:2]<'98': H.setdefault(f[1][:4],set()).add(f[1][:6])
def rules(d,sch):
    I={(i['type'],i['id']):i for i in d.get('included',[])}; o={}
    for s in d['data']:
        k=s['attributes']['scheme_code']
        if k in sch: o[k]=[[r['attributes']['heading'],r['attributes']['subdivision'],[[I[('rules_of_origin_v2_rule',y['id'])]['attributes'][z] for z in('rule','operator','footnotes')] for y in r['relationships']['rules']['data']]] for r in (I[('rules_of_origin_rule_set',x['id'])] for x in s['relationships'].get('rule_sets',{}).get('data',[]))]
    return o
wide=lambda o:all(len(re.sub(r'\D','',p))<=4 for s in o for p in re.split(r'-| to ',s[0]))
def heading(c,sch,h):
    L=sorted(x for x in H[h] if x[4:]!='00') or [h+'00']; r={}
    def one(x):
        if x not in r: d=tt.get(x,c,uk); r[x]=rules(d,sch) if d else None
        return r[x]
    a,b=one(L[0]),one(L[-1])
    if a is None or b is None or a!=b or not all(wide(v) for v in a.values()) or len(a)<len(sch) or not all(a.values()):
        for x in L[1:-1]: one(x)
    return r
log=open('all_%s.log'%uk,'a'); say=lambda *x:(print(time.strftime('%H:%M:%S'),*x,file=log),log.flush()); say('countries',len(cover),cover)
for c,sch in cover:
    f='by/%s_%s.json'%(uk,c); os.makedirs('by',exist_ok=True)
    R=json.load(open(f)) if os.path.exists(f) else {'sch':sch,'done':[],'r':{}}; todo=[h for h in sorted(H) if h not in set(R['done'])]
    if not todo: continue
    t=time.time(); n0=tt.N['n']
    with E(10) as e:
        for i,(h,r) in enumerate(zip(todo,e.map(lambda h:heading(c,sch,h),todo))):
            if None in r.values(): say('failed',c,h); continue
            R['r'].update(r); R['done'].append(h)
            if i%200==199: json.dump(R,open(f+'.n','w',encoding='utf-8'),ensure_ascii=False); os.replace(f+'.n',f)
    json.dump(R,open(f+'.n','w',encoding='utf-8'),ensure_ascii=False); os.replace(f+'.n',f); say(c,sch,len(R['done']),'of',len(H),'headings,',tt.N['n']-n0,'requests,',round(time.time()-t),'s',tt.N)
say('DONE',uk)
