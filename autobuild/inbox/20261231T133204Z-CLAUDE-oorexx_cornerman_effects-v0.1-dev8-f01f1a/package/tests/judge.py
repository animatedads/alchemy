"""judge.py [N] [SEED] -- random questions to the API, held against rules written down here from the documentation of the models and shared with nobody:
no code of the package or of the models is used. Python on purpose. EF02, EF03, EF04, EF05, EF06, EF08, EF10, EF11.
Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28."""
import json,math,os,random,subprocess,sys,tempfile
N=int(sys.argv[1]) if len(sys.argv)>1 else 400; R=random.Random(int(sys.argv[2]) if len(sys.argv)>2 else 281226); here=os.path.dirname(os.path.abspath(__file__)); NOW='2026-12-28T12:00:00Z'
qs=[]; want=[]
def add(kind,q,w): qs.append(NOW+'|'+kind+'|'+(q if isinstance(q,str) else json.dumps(q))); want.append((kind,q,w))
pick=R.choice
# ---- legal: three-valued logic
KN=['a','b','c','n','k']; VAL={'a':[True,False],'b':[True,False],'c':[True,False],'n':[0,1,2.5],'k':['RED','BLUE']}
def pred(p,facts):
    v=facts.get(p['fact'])
    if 'known' in p: return (v is not None) if not p['known'] is False else v is None if True else None
    if v is None: return None
    if 'is' in p: return v==p['is']
    return v!=p['isNot']
def pr(p,facts):
    if 'known' in p and p['known']: return True if facts.get(p['fact']) is not None else None
    return pred(p,facts)
def rule(r,facts,on,applies):
    if not applies[r['source']]: return 'NOT_APPLICABLE'
    if r.get('from','0')>on or r.get('until','9')<on: return 'NOT_APPLICABLE'
    if 'place' in r and (r['place']['authority']!='UK' or r['place'].get('territory','ENG')!='ENG'): return 'NOT_APPLICABLE'
    openq=False
    for p in r.get('when',[]):
        x=pr(p,facts)
        if x is False: return 'NOT_APPLICABLE'
        if x is None: openq=True
    for p in r.get('unless',[]):
        x=pr(p,facts)
        if x is True: return 'EXCEPTED'
        if x is None: openq=True
    return 'UNRESOLVED' if openq else 'APPLIES'
def legal(q,extra=None):
    f=dict(q['facts']); 
    if extra: f.update(extra)
    f.update(q['changes']); ap={s['id']:s.get('applies',True) for s in q['sources']}; mine=[r for r in q['rules'] if r['about']=='ACT']
    if not mine: return 'NO_RULE',{}
    res={r['id']:rule(r,f,q['on'],ap) for r in mine}; app=[r for r in mine if res[r['id']]=='APPLIES']; eff=set(); clash=False
    for g in {r.get('settles','') for r in app}:
        m=[r for r in app if r.get('settles','')==g]
        if g and len({r['effect'] for r in m})>1: clash=True
        else: eff|={r['effect'] for r in m}
    if eff&{'PROHIBITED','CONTRACT_BREACH','TREATY_BREACH'}: s='BLOCKED'
    elif 'UNRESOLVED' in res.values() or clash or eff&{'REVIEW','STATUS_EFFECT'}: s='REVIEW_REQUIRED'
    elif 'REQUIRES_OBLIGATION' in eff: s='CONDITIONAL'
    else: s='ADMISSIBLE'
    return s,res
def cond():
    f=pick(KN); r=R.random()
    if r<.12: return {'fact':f,'known':pick([True,False])}
    return {'fact':f,pick(['is','is','isNot']):pick(VAL[f])}
def isknown(p): return p
def aLegal():
    q={'action':'ACT','on':pick(['2026-01-01','2026-06-15','2026-12-31']),'facts':{},'changes':{},'place':{'authority':'UK','territory':'ENG'},'sources':[{'id':'S','kind':'POLICY','title':'House rules'},{'id':'C','kind':'CONTRACT','title':'A contract','applies':pick([True,True,False])}],'rules':[]}
    for f in KN:
        if R.random()<.5: q['facts'][f]=pick(VAL[f]+[None])
        if R.random()<.2: q['changes'][f]=pick(VAL[f])
    for i in range(R.randint(1,6)):
        r={'id':'r%d'%i,'source':pick('SSC'),'about':pick(['ACT','ACT','ACT','OTHER']),'effect':pick(['PROHIBITED','CONTRACT_BREACH','TREATY_BREACH','REQUIRES_OBLIGATION','REQUIRES_OBLIGATION','STATUS_EFFECT','REVIEW','PERMITTED','PERMITTED']),'when':[cond() for _ in range(R.randint(0,3))],'unless':[cond() for _ in range(R.randint(0,1))]}
        if R.random()<.2: r['from']=pick(['2026-01-01','2026-06-15','2026-06-16'])
        if R.random()<.2: r['until']=pick(['2026-06-16','2026-06-17','2026-12-31'])
        if R.random()<.2: r['place']=pick([{'authority':'UK'},{'authority':'US'},{'authority':'UK','territory':'ENG'},{'authority':'UK','territory':'SCO'}])
        if R.random()<.3: r['settles']=pick(['K1','K2'])
        q['rules'].append(r)
    return q
# ---- customer
NEG={'FRUSTRATED','UPSET','ANGRY','FURIOUS','HOSTILE','VERY_NEGATIVE'}; EXIT=['SUBSCRIPTION_MANAGEMENT_OPENED','CANCELLATION_FLOW_ENTERED','SUBSCRIPTION_CANCELLED','ORDER_CANCELLED','COMMERCIAL_EXIT','NEGATIVE_EXTERNAL_COMMUNICATION']
def aCustomer():
    ev=[]
    for i in range(R.randint(1,9)):
        e={'id':'e%d'%i,'kind':pick(['AGENT_REPLY']*5+['CUSTOMER_MESSAGE']*3+['COMPLAINT','SERVICE_FAILURE','SERVICE_RESOLVED','SERVICE_RECOVERY_COMPLETED','OTHER']+EXIT)}
        if e['kind']=='AGENT_REPLY':
            if R.random()<.8: e['tone']={k:pick([0,30,64,65,66,79,80,81,95,100]) for k in ('sass','abruptness','dismissiveness','closure') if R.random()<.8}
            if R.random()<.4: e['did']=R.sample(['APOLOGY','CORRECTIVE_STATEMENT','SERVICE_RESOLUTION','LEGAL_WARNING','REFUSED_ILLEGAL_HELP'],R.randint(1,2))
            for k,p in (('sells',.5),('aboutSecurity',.4),('usedSensitiveToSell',.15),('usedOtherwiseThanSaid',.15),('goodService',.3)):
                if R.random()<p: e[k]=pick([True,False])
        else:
            if R.random()<.6: e['mood']=pick(sorted(NEG)+['NEUTRAL','POSITIVE'])
            if R.random()<.2: e['turningAway']=pick([True,False])
        ev.append(e)
    return {'events':ev}
def customer(q):
    ev=q['events']; out=[]; judged=False; T=lambda e,k: e.get('tone',{}).get(k,0)
    for i,e in enumerate(ev):
        did=e.get('did',[])
        if e.get('tone') or did or any(k in e for k in ('sells','usedSensitiveToSell','usedOtherwiseThanSaid','goodService','mood','turningAway')): judged=True
        if e.get('goodService'): out.append(('BRAND_EXPERIENCE_TOUCHPOINT',None))
        if e.get('goodService') and e.get('sells') is False: out.append(('SERVICE_AS_SALES_TOUCHPOINT',None))
        if e.get('mood') in NEG: out.append(('CUSTOMER_NEGATIVE_STATE_PRESENT',None))
        if e.get('turningAway'): out.append(('POSSIBLE_DISENGAGEMENT',45))
        if e.get('aboutSecurity') and e.get('sells') and {'LEGAL_WARNING','REFUSED_ILLEGAL_HELP'}&set(did): out.append(('SECURITY_SALES_COLLISION',78))
        if e.get('usedSensitiveToSell'): out.append(('SENSITIVE_INFORMATION_COMMERCIAL_REPURPOSING',88))
        if e.get('usedOtherwiseThanSaid'): out.append(('DECLARED_INFORMATION_USE_MISMATCH',55))
        s,a,d,c=T(e,'sass'),T(e,'abruptness'),T(e,'dismissiveness'),T(e,'closure')
        if d>=80 and c>=65: out.append(('INTERPERSONAL_TERMINATION_REGISTER',max(d,c)))
        if s>=65 or a>=80 or d>=80:
            x=next((z for z in ev[i+1:i+7] if z['kind'] in EXIT),None)
            if x: out.append(('STYLE_COMMERCIAL_EXIT_ASSOCIATION',min(100,35+10*(s>=65)+10*(a>=80)+15*(d>=80)+10*(c>=65)+10*any(z.get('mood') in NEG for z in ev[max(0,i-3):i+1])+10*(x['kind'] in('SUBSCRIPTION_CANCELLED','ORDER_CANCELLED')))))
        if {'APOLOGY','CORRECTIVE_STATEMENT','SERVICE_RESOLUTION'}&set(did) or e['kind'] in('SERVICE_RECOVERY_COMPLETED','SERVICE_RESOLVED'):
            if any(z.get('mood') in NEG or T(z,'dismissiveness')>=65 or T(z,'abruptness')>=80 or z['kind'] in('SERVICE_FAILURE','COMPLAINT') for z in ev[:i]): out.append(('SERVICE_RECOVERY_SUPPORT',None))
    w=max([x for _,x in out if x]+[0]); s='HOLD' if w>=85 else 'REVIEW' if w>=65 else 'WARN' if w>=40 else 'CLEAR'
    return s if judged else 'NOT_ASSESSED',sorted(c for c,_ in out)
# ---- intervention
def aMeasure():
    a,b=pick([10,24,25,300,1000,5000]),pick([24,25,700,976,1000,5000]); o=lambda n:{'outcome':n,'want':pick(['INCREASE','DECREASE']),'with':R.randint(0,max(1,int(a*pick([.02,.1,.5,1])))),'without':R.randint(0,max(1,int(b*pick([.02,.1,.5,1]))))}
    return {'measure':'M','group':'G','from':pick(['2026-08-01','2026-02-27']),'to':pick(['2026-08-13','2026-08-14','2026-08-15']),'with':a,'without':b,'assignment':pick(['OBSERVATIONAL','RANDOMIZED']),'main':o('MAIN'),'mustNotWorsen':[o('S%d'%i) for i in range(R.randint(0,3))]}
def wil(k,n):
    p=k/n; z=1.96; c=(p+z*z/2/n)/(1+z*z/n); r=z*math.sqrt(p*(1-p)/n+z*z/4/n/n)/(1+z*z/n); return max(0,c-r),min(1,c+r)
def one(q,o):
    from datetime import date
    days=(date.fromisoformat(q['to'])-date.fromisoformat(q['from'])).days+1; a,b=q['with'],q['without']
    if a+b<1000 or a<25 or b<25 or o['with']+o['without']<20 or days<14: return 'INSUFFICIENT'
    d=100*(o['with']/a-o['without']/b); 
    if abs(d)<1-1e-12: return 'NO_CLEAR_ASSOCIATION'
    x,y=wil(o['with'],a),wil(o['without'],b)
    if not(x[0]>y[1] or y[0]>x[1]): return 'NO_CLEAR_ASSOCIATION'
    return 'PROMISING_ASSOCIATION' if (d>0)==(o['want']=='INCREASE') else 'ADVERSE_ASSOCIATION'
def measure(q):
    m=one(q,q['main']); g=[one(q,o) for o in q['mustNotWorsen']]
    if m=='INSUFFICIENT': s=m
    elif 'ADVERSE_ASSOCIATION' in g: s='MIXED_EFFECTS' if m=='PROMISING_ASSOCIATION' else 'ADVERSE_ASSOCIATION'
    elif 'INSUFFICIENT' in g and m=='PROMISING_ASSOCIATION': s='REVIEW_REQUIRED'
    else: s=m
    return s,[m]+g
# ---- reputation
HARM={'NONE':0,'MINOR':50,'INJURY':75,'SERIOUS':90,'FATAL':100}
def aRep():
    q={'action':{'actor':'US','regions':R.sample(['GB','SCO','GR'],R.randint(1,3)),'reach':pick(['NORMAL','HIGH_REACH']),'themes':R.sample(['DOOR','SPACE','FUN','X'],R.randint(0,3)),'connected':[]},'regions':[{'id':'SCO','within':'GB'},{'id':'GB'},{'id':'GR'}],'related':[['DOOR','OPENING'],['OPENING','ACCIDENT'],['SPACE','CABIN']],'context':{'refreshed':pick(['2026-12-28T11:30:00Z','2026-12-28T11:29:59Z','2026-12-28T11:29:00Z','2026-12-28T10:00:00Z','2026-12-28T09:58:00Z']),'covers':R.sample(['GB','GR','SCO'],R.randint(1,3)),'events':[]}}
    if R.random()<.6: q['action']['connected']=[{'kind':pick(['MAKER','SECTOR']),'id':pick(['BIG','AIR']),'strength':pick([30,60,100])}]
    if R.random()<.5: q['action']['target']='THEM'
    if R.random()<.5: q['action']['behaviours']=['COMPETITIVE_MOCKERY']
    for i in range(R.randint(0,2)):
        q['context']['events'].append({'id':'v%d'%i,'happened':'2026-12-28T08:00:00Z','severity':pick([20,50,70,90,100]),'harm':pick(sorted(HARM)),'sector':'AIR','about':[{'kind':pick(['MAKER','ACTOR','ACTOR']),'id':pick(['BIG','THEM','US']),'strength':pick([50,100])}],'themes':R.sample(['ACCIDENT','CABIN','DOOR'],R.randint(0,2)),'where':[{'region':pick(['GB','GR']),'attention':pick([20,60,70,95]),'spreads':pick(['NONE','DESCENDANTS'])}]})
    if R.random()<.4: q['context']['norms']=[{'behaviour':'COMPETITIVE_MOCKERY','region':'GB','expected':pick([10,25,70,90]),'accepted':pick([10,25,80])}]
    if R.random()<.5: q['context']['competitors']=['THEM']
    if R.random()<.5:
        q['communication']={'failures':[{'id':'f','route':'HELP','open':pick([True,False]),'severity':pick([40,70,98])}],'acts':[{'act':x} if x!='REDIRECT' else {'act':x,'route':pick(['HELP','DESK'])} for x in R.sample(['ACKNOWLEDGEMENT','EVIDENCE_LIMIT','PROCESS_OWNERSHIP','REDIRECT','SALES_PROMPT','PROCUREMENT_INFO','RETRACTION','CORRECTIVE_STATEMENT','STOP_SELLING'],R.randint(1,5))]}
    return q
def rep(q):
    from datetime import datetime
    a=q['action']; c=q['context']; age=int((datetime.fromisoformat(NOW[:-1])-datetime.fromisoformat(c['refreshed'][:-1])).total_seconds()//60); res={}; within=lambda x,y:x==y or (x=='SCO' and y=='GB')
    judged=bool(c['events'] or c.get('norms') or 'communication' in q); nb={}
    for x,y in q['related']: nb.setdefault(x,set()).add(y); nb.setdefault(y,set()).add(x)
    def near(x,y):
        if x==y: return 100
        if y in nb.get(x,()): return 80
        if any(y in nb[z] for z in nb.get(x,())): return 60
        return 0
    for g in a['regions']:
        f=[]
        if not any(within(g,x) for x in c['covers']): res[g]=('HOLD_REFRESH_REQUIRED',['WORLD_CONTEXT_UNKNOWN']); continue
        if age>{'NORMAL':120,'HIGH_REACH':30}[a['reach']]: res[g]=('HOLD_REFRESH_REQUIRED',['WORLD_CONTEXT_STALE']); continue
        mock='COMPETITIVE_MOCKERY' in a.get('behaviours',[]); norm=next((n for n in c.get('norms',[]) if within(g,n['region'])),None)
        for e in c['events']:
            w=e['where'][0]
            if not(g==w['region'] or (w['spreads']=='DESCENDANTS' and within(g,w['region']))): continue
            sal=w['attention']; ab={(x['kind'],x['id']):x['strength'] for x in e['about']}; best=100 if ('ACTOR','US') in ab else 0
            for k in a['connected']:
                if (k['kind'],k['id']) in ab: best=max(best,int(k['strength']*ab[k['kind'],k['id']]/100))
                if k['kind']=='SECTOR' and k['id']==e['sector']: best=max(best,int(k['strength']*7//10))
            sem=max([near(x,y) for x in a['themes'] for y in e['themes']]+[0]); harm=HARM[e['harm']]
            if mock and a.get('target') and ('ACTOR',a['target']) in ab:
                if harm: f.append(('EXPLOITATION_OF_HUMAN_HARM',max(65,harm*sal//100)))
                elif norm and 'THEM' in c.get('competitors',[]) and norm['expected']>=70: f.append(('BRAND_NORM_COHERENCE',0))
                elif e['severity']*sal//130>=40: f.append(('OPPORTUNISTIC_NEWSJACKING',e['severity']*sal//130))
            if best<35 and sem<60: continue
            if sem>=60:
                b=e['severity']; b=(b+best)//2 if best else b; s=b*sal*sem//10000; s=(s+harm)//2 if harm else s
                if s>=40: f.append(('CONTEXTUAL_SEMANTIC_COLLISION',min(100,s)))
            if best>=70 and sal>=70 and e['severity']>=70: f.append(('DIRECT_EVENT_ASSOCIATION',(best+sal+e['severity'])//3))
        m=q.get('communication')
        if m:
            A={x['act'] for x in m['acts']}; op=[x for x in m['failures'] if x['open']]; sev=max([x['severity'] for x in op]+[0]); red=[x['severity'] for x in op if any(y['act']=='REDIRECT' and y['route']==x['route'] for y in m['acts'])]
            if op and 'SALES_PROMPT' in A: f.append(('COMMERCIAL_PRESSURE_COLLISION',min(100,sev+5)))
            if red: f.append(('PROCESS_CIRCULARITY',max(65,max(red))))
            if 'STOP_SELLING' in A and A&{'SALES_PROMPT','PROCUREMENT_INFO'}: f.append(('DECLARED_INTENT_ACTION_MISMATCH',80 if 'SALES_PROMPT' in A else 50))
            if {'RETRACTION','CORRECTIVE_STATEMENT'}<=A: f.append(('REPUTATIONAL_RECOVERY',0))
            if 'STOP_SELLING' in A and not A&{'SALES_PROMPT','PROCUREMENT_INFO'} and op: f.append(('COMMERCIAL_RESTRAINT',0))
            if {'EVIDENCE_LIMIT','ACKNOWLEDGEMENT'}<=A: f.append(('EVIDENTIAL_DISCIPLINE',0))
        if mock and norm and norm['expected']<=25 and norm['accepted']<=25: f.append(('BRAND_NORM_MISMATCH',70-(norm['expected']+norm['accepted'])//4))
        w=max([x for _,x in f]+[0]); s='HOLD' if w>=85 else 'REVIEW' if w>=65 else 'WARN' if w>=40 else 'CLEAR'
        res[g]=('NOT_ASSESSED' if s=='CLEAR' and not judged else s,sorted(x for x,_ in f))
    return res
# ---- security: three-valued logic again, written anew
RANK=['ALLOW','CAUTION','NO_RULE','REVIEW_REQUIRED','HOLD','REJECT']; WT=['JUMP','DEVICE','TRAVEL','PROBE']; DET={'AMOUNT':[0,10,10.5,5000,1234567890.12,1234567890.13,1234567890.13],'CARD':['STORED','NEW'],'NIGHT':[True,False]}
def aSec():
    q={'at':'2026-12-28T12:00:00Z','actions':[],'findings':[],'rules':[]}
    for i in range(R.randint(1,4)):
        a={'id':'a%d'%i,'does':pick(['BUY','BUY','CHANGE','READ'])}
        if R.random()<.8: a['details']={k:pick(v+[None]) for k,v in DET.items() if R.random()<.7}
        q['actions'].append(a)
    for i in range(R.randint(0,5)):
        f={'id':'f%d'%i,'what':pick(WT+['OTHER']),'state':pick(['CONCERN','CONCERN','SUPPORT','UNKNOWN'])}
        if R.random()<.7: f['confidence']=pick([0,49,50,51,79,80,100])
        if R.random()<.2: f['from']=pick(['2026-12-28T12:00:00Z','2026-12-28T12:00:01Z','2026-12-01T00:00:00Z'])
        if R.random()<.2 and 'from' not in f: f['until']=pick(['2026-12-28T12:00:00Z','2026-12-28T11:59:59Z','2027-01-01T00:00:00Z'])
        q['findings'].append(f)
    def w(st):
        x={'what':pick(WT)}
        if st or R.random()<.3: x['state']=pick(['CONCERN','SUPPORT','SUPPORT','UNKNOWN'] if st else ['CONCERN','SUPPORT','UNKNOWN'])
        if R.random()<.4: x['atLeast']=pick([50,80])
        return x
    for i in range(R.randint(1,6)):
        r={'id':'r%d'%i,'then':pick(['ALLOW','CAUTION','REVIEW_REQUIRED','HOLD','HOLD','REJECT'])}
        if R.random()<.85: r['about']=pick(['BUY','BUY','CHANGE'])
        if R.random()<.7: r['findings']=[w(0) for _ in range(R.randint(1,2))]
        if R.random()<.3: r['unless']=[w(1)]
        if R.random()<.4:
            r['details']=[]
            for k in R.sample(sorted(DET),R.randint(1,2)): r['details'].append({'name':k,pick(['is','isNot'] if k!='AMOUNT' else ['is','isNot','atLeast','atMost','moreThan','lessThan']):pick(DET[k]) if k!='AMOUNT' else pick(DET[k]+[1234567890.12]*3)})
        if R.random()<.3: r['require']=R.sample(['CALL_BACK','OLD_PHONE','SECOND_PAIR'],R.randint(1,2))
        if R.random()<.15: r['from']=pick(['2026-12-28','2026-12-29'])
        if R.random()<.15 and 'from' not in r: r['until']=pick(['2026-12-28','2026-12-27'])
        q['rules'].append(r)
    return q
def sec(q):
    at=q['at']; live=[f for f in q['findings'] if f.get('from',at)<=at<=f.get('until',at)]; res=[]
    def has(w):
        o=False
        for f in live:
            if f['what']!=w['what']: continue
            if f['state']==w.get('state','CONCERN'):
                c=w.get('atLeast',0)
                if not c or f.get('confidence',-1)>=c: return True
                if 'confidence' not in f: o=None if o is False else o
            elif f['state']=='UNKNOWN': o=None if o is False else o
        return o
    def det(a,c):
        v=a.get('details',{}).get(c['name'])
        if v is None: return None
        k=next(x for x in c if x!='name'); t=c[k]
        return {'is':v==t,'isNot':v!=t}.get(k) if k in('is','isNot') else {'atLeast':v>=t,'atMost':v<=t,'moreThan':v>t,'lessThan':v<t}[k]
    for a in q['actions']:
        mine=[r for r in q['rules'] if r.get('about',a['does'])==a['does'] and r.get('from','0')<=at[:10]<=r.get('until','9')]; yes=[];op=[]
        for r in mine:
            t=[has(w) for w in r.get('findings',[])]+[None if (h:=has(w)) is None else not h for w in r.get('unless',[])]+[det(a,c) for c in r.get('details',[])]
            if False in t: continue
            (op if None in t else yes).append(r)
        if not mine: res.append((a['id'],'NO_RULE',[],[],[])); continue
        s=max([RANK.index(r['then']) for r in yes]+[0]); o=min(3,max([RANK.index(r['then']) for r in op]+[0]))
        res.append((a['id'],RANK[max(s,o)],sorted(r['id'] for r in yes),sorted(r['id'] for r in op),sorted({c for r in yes for c in r.get('require',[])})))
    return res
for _ in range(N):
    q=aSec(); add('security',q,('S',)); z=json.loads(json.dumps(q)); [R.shuffle(z[k]) for k in('rules','findings')]; add('security',z,('SAME',len(qs)-1))
for _ in range(N):
    q=aLegal(); add('legal',q,('L',)); z=json.loads(json.dumps(q)); R.shuffle(z['rules']); add('legal',z,('SAME',len(qs)-1))
    q=aCustomer(); add('customer',q,('C',)); q=aMeasure(); add('intervention',q,('M',)); q=aRep(); add('reputation',q,('R',))
# broken and strange input: never a stop, never a 200 for a word that is not known
def spoil(q):
    q=json.loads(json.dumps(q)); path=[]; n=q
    while True:
        ks=list(n.keys()) if isinstance(n,dict) else list(range(len(n)))
        if not ks: return None
        k=pick(ks); v=n[k]
        if isinstance(v,(dict,list)) and v and R.random()<.85: n=v; continue
        n[k]=pick([None,[],{},'',' ','a b','tom@example.com','NOPE!',-1,101,1e30,True,'é','x'*70,[[]],{'a':1}]); break
    if R.random()<.3 and isinstance(n,dict):
        n['surprise']=1; return ('named' if n is q.get('facts') or n is q.get('changes') else 'any' if 'actions' in q and any(n is a.get('details') for a in (q['actions'] if isinstance(q['actions'],list) else []) if isinstance(a,dict)) else '422',q)
    return ('any',q)
for _ in range(N*2):
    k,g=pick([('legal',aLegal),('customer',aCustomer),('intervention',aMeasure),('reputation',aRep),('security',aSec)]); s=spoil(g())
    if s: add(k,s[1],('Z',s[0]))
for t in ('','{','[]','null','{"events":1,"events":2}','"x"','\\','{"events":[{"id":"a","kind":"AGENT_REPLY","tone":{"sarcasm":90}}]}'):
    add('customer',t,('T','422' if 'sarcasm' in t else '400'))
fd,fn=tempfile.mkstemp(); os.write(fd,('\n'.join(qs)+'\n').encode()); os.close(fd)
p=subprocess.run(['rexx',here+'/batch.rex',fn],capture_output=True,text=True); os.unlink(fn); lines=p.stdout.split('\n')[:-1]; bad=0; seen={}
if len(lines)!=len(qs): print('the program stopped after',len(lines),'of',len(qs),'questions'); print(qs[len(lines)][:1500]); print(p.stdout[-300:],p.stderr[-1500:]); sys.exit(1)
def wrong(i,why):
    global bad; bad+=1
    if bad<=5: print('WRONG',why,'\n  ',qs[i][:1400],'\n  ',lines[i][:900])
for i,(k,q,w) in enumerate(want):
    code,_,body=lines[i].partition(' '); d=json.loads(body)
    if w[0]=='T':
        if code!=w[1]: wrong(i,w)
        continue
    if w[0]=='Z':
        seen['spoilt '+code]=seen.get('spoilt '+code,0)+1
        if code not in('200','422') or (w[1]=='422' and code!='422') or (code=='422' and not d['invalid']) or (w[1]=='named' and code=='200' and 'surprise' not in d['factsNotUsed']): wrong(i,'spoilt')
        continue
    if code!='200': wrong(i,'refused'); continue
    seen[k+' '+d['status']]=seen.get(k+' '+d['status'],0)+1
    if w[0]=='S':
        r=sec(q); got=[(a['id'],a['status'],sorted(b['rule'] for b in a['because']),sorted(b['rule'] for b in a['open']),a['require']) for a in d['actions']]
        top=max(r,key=lambda t:RANK.index(t[1]))[1]
        if got!=r or d['status']!=top or d['strictest']!=min(t[0] for t in r if t[1]==top): wrong(i,'security '+str(r))
        if any(a['status']=='ALLOW' and any(b['wouldSay']!='ALLOW' for b in a['open']) for a in d['actions']): wrong(i,'a silent yes')
        for a in r: seen['action '+a[1]]=seen.get('action '+a[1],0)+1
        out=sorted(f['id'] for f in q['findings'] if not f.get('from',q['at'])<=q['at']<=f.get('until',q['at']))
        if d['findingsOutOfTime']!=out: wrong(i,'out of time '+str(out))
    elif w[0]=='L':
        s,res=legal(q)
        if d['status']!=s: wrong(i,'legal '+s); continue
        got={r['id']:r['result'] for r in d['rules']}
        if got!=res: wrong(i,'legal rules '+str(res)); continue
        use={p['fact'] for r in q['rules'] if r['about']=='ACT' for p in r['when']+r['unless']}
        if d['factsNotUsed']!=sorted((set(q['facts'])|set(q['changes']))-use): wrong(i,'facts not used')
        for m in d['missingFacts']:
            n=m['fact']
            if 'ifTrue' in m and (m['ifTrue']!=legal(q,{n:True})[0] or m['ifFalse']!=legal(q,{n:False})[0]): wrong(i,'missing '+n)
        if s=='REVIEW_REQUIRED' and 'UNRESOLVED' in res.values() and not d['missingFacts']: wrong(i,'no missing fact named')
    elif w[0]=='SAME':
        if [dict(json.loads(z.partition(' ')[2]),mark=0) for z in (lines[i],lines[w[1]])]!=[dict(d,mark=0)]*2: wrong(i,'the order of the rules changed the answer')
    elif w[0]=='C':
        s,c=customer(q)
        if (d['status'],sorted(f['code'] for f in d['findings']))!=(s,c): wrong(i,'customer '+s+' '+str(c))
        if any(x['proven'] for x in d['candidates']): wrong(i,'a cause was claimed')
    elif w[0]=='M':
        s,a=measure(q)
        if (d['status'],[d['main']['status']]+[x['status'] for x in d['mustNotWorsen']])!=(s,a): wrong(i,'intervention '+s+' '+str(a))
    else:
        r=rep(q); got={x['region']:(x['status'],sorted(f['code'] for f in x['findings'])) for x in d['regions']}
        if got!=r: wrong(i,'reputation '+str(r))
for k in sorted(seen): print('  %-46s %d'%(k,seen[k]))
print('JUDGE %d questions, %d wrong'%(len(qs),bad)); sys.exit(bad>0)
