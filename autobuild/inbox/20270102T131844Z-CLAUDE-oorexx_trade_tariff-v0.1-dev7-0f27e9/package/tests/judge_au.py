# judge_au.py RAW N SEED DAY -- a second reading of the pages of the Border Force, written apart from htm2tsv.py and build_au.rex (regular expressions on the
# HTML, rules worked out again), against what TariffMeasures says: general rate, rates for the country, the 35%. Code: Claude (Opus 5.6), 2027-01-01.
import re,sys,html,random,subprocess,os,datetime as D
raw,n,seed,day=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]; here=os.path.dirname(os.path.abspath(__file__)); random.seed(seed)
def rows(f):
    t=open('%s/%s.html'%(raw,f),encoding='utf-8').read()
    for r in re.findall(r'<tr\b.*?</tr>',t,re.S|re.I): yield [re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',c)).replace('\u200b','')).strip() for c in re.findall(r'<t[dh]\b[^>]*>(.*?)</t[dh]>',r,re.S|re.I)],t
M=dict((m,i+1) for i,m in enumerate('January February March April May June July August September October November December'.split()))
W=r'From\s*(\d{1,2}) (%s) (\d{4}) ?:?'%'|'.join(M)
def now(s):                                  # the piece of a dated rate that holds on the day
    p=re.split(W,s); best=p[0].strip() or None
    for i in range(1,len(p),4):
        if '%s-%02d-%02d'%(p[i+2],M[p[i+1]],int(p[i]))<=day: best=p[i+3].strip()
    return best
sq=lambda s:re.sub(r'\s+','',s or '').replace('plus',' plus ')
L={}
for c in range(1,98):
    if c==77: continue
    for r,t in rows('ch-chapter-%d'%c):
        if len(r)>=5 and re.match(r'\d{4}\.\d\d\.\d\d\b',r[0]) and not r[4].startswith('View') and r[4]: L[r[0][:10]]=(r[4],'if a DC rate is shown' in re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>','',t))))
S1=[]; cur=None
for r,_ in rows('sch-1'):
    if len(r)>=2 and r[1]=='Abbreviation': cur=set(); S1.append(cur)
    elif len(r)>=2 and len(r[1])==2: cur.add(r[1].upper())
FI,LDC,DC,DCS,DCT=S1[0],S1[1]|S1[2],S1[3]|S1[4],S1[5]|S1[6],S1[7]|S1[8]
A={'4a':'SG','5':'US','6':'TH','6a':'PE','7':'CL','8':'BN KH ID LA MY MM NZ PH SG TH VN','8a':'CK KI NZ NU WS SB TO TV VU','8b':'BN CA CL JP MY MX PE NZ SG VN GB','9':'MY','9a':'ID','10':'KR','10a':'IN','11':'JP','12':'CN','13':'HK','14':'BN KH CN ID JP KR LA MY NZ PH SG TH VN','15':'GB','16':'AE'}
T={}
for s in A:
    T[s]={}; code=None
    for f in ([s] if s!='14' else ['14','14-2','14-3']):
        for r,_ in rows('sch-'+f):
            if len(r)<3 or r[0]=='Item': continue
            m=re.match(r'(\d{4}\.\d\d\.\d\d)(\*?)',r[1])
            if m: code=m[1]; T[s][code]=[bool(m[2]) ,'']
            elif r[1] and code: T[s][code][0]=True       # rates for parts of the code
            if code:
                x=' '.join(r[2:]); 
                if re.search(r'[A-Za-z]{4}',re.sub(r'\(Rate No\.? ?\d+\)?|From|plus|Free|stick|alcohol|calculated|content|which|percentage|volume|exceeds|blend|other|substances|ethanol|gasoline|diesel|tobacco|goods|lower|less|%s'%'|'.join(M),'',x)) and not re.search('of |/L',x): T[s][code][0]=True
                T[s][code][1]+=' '+re.sub(r'\(Rate No\.? ?\d+\)?','',x)
def lab(s):
    s=re.sub(r'NZ ?/PG/FI/DC/ ?LDC(/SG)*','ALL',s).replace('DTC','DCT'); p=re.split(r'\b(ALL|DCS|DCT|LDC|DC|CA|MY)\b ?[:;]? ?|(?<=[%a-z])(?:(DCS|DCT|CA))[:;]?',s); o={'':p[0].strip()}
    i=1
    while i<len(p): o[p[i] or p[i+1]]=(p[i+2] or '').strip(' :;'); i+=3
    return o
def expect(c,k):
    s,ua=L[c]; r=lab(now(s)); g=r['']; e=set()
    if g!='Free':
        five=r.get('ALL','Free'); dc=r.get('DC',five)
        if k in('NZ','PG') or k in FI: e.add(five)
        if k in LDC: e.add(r.get('LDC',five))
        if k in DC: e.add(dc)
        if k in DCS and k not in DCT and 'DCS' in r: e.add(r['DCS'])
        if k in DCT and ('DCT' in r or 'DCS' in r): e.add(r.get('DCT',r.get('DCS')))
        if k=='CA' and 'CA' in r: e.add(r['CA'])
        if k=='MY' and 'MY' in r: e.add(r['MY'])
        if k=='UA': e.add(dc if ua and ('ALL' in r or 'DC' in r) else 'Free')
        for a,who in A.items():
            if k in who.split():
                if c not in T[a]: e.add('Free')
                elif T[a][c][0]: return g,None
                else: e.add(now(T[a][c][1]))
    return g,e
C=sorted(L); duty=[c for c in C if now(L[c][0])!='Free']; ks=sorted(set('NZ PG FJ KI CA UA RU BY US GB CN JP KR IN TH MY SG VN ID PE CL MX AE HK TW DE FR BR TR ZA BD KH LA MM PH BN WS VU AR PK LK'.split())); Q=[(random.choice(duty if random.random()<.8 else C),random.choice(ks)) for _ in range(n)]
p=subprocess.run(['rexx',here+'/ours_au.rex',day],input='\n'.join('%s %s'%(c.replace('.',''),k) for c,k in Q)+'\n',capture_output=True,text=True); O=p.stdout.strip().split('\n'); same=skip=0
for (c,k),o in zip(Q,O):
    g,e=expect(c,k); st,og,lo,ex=(o.split('|')+['']*4)[:4]
    if e is None: skip+=1; same+=0; e=None
    ok=sq(og)==sq(g) and (e is None or set(map(sq,filter(None,lo.split(';'))))==set(map(sq,e))) and (ex!='')==(k in('RU','BY') and day<='2027-10-24')
    if e is not None: same+=ok
    if not ok: print(c,k,'HERE',o[:200],'| PAGES',g[:60],e)
print('AU',same,'of',n-skip,'the same;',skip,'left out: the agreement has rates for parts of the code;',len(C),'codes read,',len(duty),'with a duty'); print(p.stderr[:500])
