# judge_origin.py N SEED [SCHEME ...] -- the product rules here against HMRC's API, for random six-digit codes that were not asked when the lists were made; where
# all were asked, for any. Ranges, parts, words of every rule (an independent cleaning), ended ones included. Needs TRADE_TARIFF_KEY; not run by Autobuild.
# With JUDGE_PLACE=EU: the EU's schemes in the older form of Northern Ireland. What HMRC has as a heading without any rule is not kept here, so it is left out there too.
# Code: Claude (Opus 5.6), 2027-01-01, 2027-01-02.
import sys,random,os,re,glob; here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here+'/../tools'); import origin_api as tt
from concurrent.futures import ThreadPoolExecutor as E
n,seed,only=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3:]; D=here+'/../data/'; who={}; EU=os.environ.get('JUDGE_PLACE')=='EU'; kind_='xi' if EU else 'uk'
for l in open(D+'origin.tsv',encoding='utf-8').read().split('\n')[1:]:
    f=l.split('\t')
    if len(f)>8 and f[0]==('EU' if EU else 'UK') and f[8] and (not EU or f[8].startswith('xi-')): who[f[1]]=[c for c in f[3].split() if c not in('RS','EU')]
word=lambda s:re.sub(r'[^a-z0-9%$.]','',re.sub(r'\(until [^)]*\)','',re.sub(r'\{\{[^}]*\}\}','',re.sub(r'<[^>]*>','',re.sub(r'\]\([^)]*\)','',s or '')))).replace('&nbsp;','').lower()).replace('.','')
bad=0
for k in sorted(who):
    if only and k not in only: continue
    T,S,H={},{},{}
    for l in open(D+'origin/%s%s.tsv'%('xi-' if EU else '',k),encoding='utf-8').read().split('\n')[1:]:
        f=l.split('\t')
        if f[0]=='T': T[f[1]]=f[2]
        elif f[0]=='S': S[f[1]]=(word(f[2]),word(f[3]),''.join(word(T[re.split('[@+]',r)[1]]) for r in f[4].split('|') if r))
        elif f[0]=='H': H[f[1]]=(f[2],f[3],dict(x.split('=') for x in f[4].split(';') if x))
    C=sorted({l.split('\t')[1][:6] for l in open(D+'codes.tsv',encoding='utf-8').read().split('\n')[1:] if l.split('\t')[2:3]==['80'] and l.split('\t')[1][4:6]!='00'}); by={}
    for c in C: by.setdefault(c[:4],[]).append(c)
    P=[c for h,L in by.items() if h in H and H[h][0]=='~' for c in L[1:-1]]; kind='not fetched'
    if len(P)<n//2: P=[c for c in C if c[:4] in H]; kind='any'
    random.seed(seed); Q=random.sample(P,min(n,len(P))); con=random.choice(who[k])
    def one(c):
        d=tt.get(c,con,kind_); I={(i['type'],i['id']):i for i in d.get('included',[])}; A=lambda t,i:I[(t,i)]['attributes']
        if EU:
            O=lambda a:''.join(word(re.sub(r'The exception concerning the (.{3,40}?) is applicable until 31\.12\.2002',r'The exception for the \1 ended on 31 December 2002',x)) for x in(a['rule'],a.get('alternate_rule')) if x and x.strip() not in('','None'))
            theirs=sorted({(word(a['heading']),word(a['description']),O(a)) for s in d.get('data',[]) if s['attributes']['scheme_code']==k for x in(s['relationships'].get('rules',{}).get('data') or []) for a in(A(x['type'],x['id']),) if any(y and y.strip() not in('','None') for y in(a['rule'],a.get('alternate_rule')))})
        else: theirs=sorted((word(r['attributes']['heading']),word(r['attributes']['subdivision']),''.join(word(A('rules_of_origin_v2_rule',y['id'])['rule']) for y in r['relationships']['rules']['data'])) for s in d.get('data',[]) if s['attributes']['scheme_code']==k for r in (I[('rules_of_origin_rule_set',x['id'])] for x in s['relationships']['rule_sets']['data']))
        h=H[c[:4]]; ours=sorted({(a,b,r.replace('forsomegoodstheagreementhasarelaxationoranoriginquotalookinitstext','')) for a,b,r in(S[x] for x in h[2].get(c,h[1]).split())} if EU else (S[x] for x in h[2].get(c,h[1]).split())); return c,ours==theirs,ours,theirs
    with E(8) as e: R=list(e.map(one,Q))
    ok=sum(r[1] for r in R); bad+=len(R)-ok; print('%-26s %s %d of %d the same (%s)'%(k,con,ok,len(R),kind),flush=True)
    for r in [r for r in R if not r[1]][:2]: print('   ',r[0],'HERE',str(r[2])[:300],'| HMRC',str(r[3])[:300])
print('different:',bad)
