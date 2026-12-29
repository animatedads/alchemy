"""judge.py [N] [SEED] -- random policies and random work, held against a second account of the rules that shares no code with the package or the model.
Python on purpose. CA02 to CA22. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29."""
import calendar,datetime as D,json,os,random,subprocess,sys,tempfile
N=int(sys.argv[1]) if len(sys.argv)>1 else 60; R=random.Random(int(sys.argv[2]) if len(sys.argv)>2 else 291226); here=os.path.dirname(os.path.abspath(__file__)); pick=R.choice
SEC=['PUBLIC','CUSTOMER','INTERNAL','RESTRICTED','SECRET']; KINDS=['KA','KB']; ST=['S1','S2','S3','S4']; ROLES=['RA','RB','RC']; WHAT=['WA','WB']; SORT=['X','Y']; ACT=['GO','BACK','STOP']; PR=['CALL','MAIL']; UN=['HOURS','DAYS','WORKDAYS','MONTHS']; WEEK=['MON','TUE','WED','THU','FRI','SAT','SUN']
def maybe(d,k,v,p):
    if R.random()<p: d[k]=v
def policy():
    p={'name':'P','opens':[],'attach':[],'steps':[],'views':[],'ends':R.sample(ST,R.randint(1,2))}
    for i in range(R.randint(1,3)):
        r={'id':'o%d'%i,'state':pick(ST)}; maybe(r,'kind',pick(KINDS),.5); maybe(r,'by',pick(ROLES),.3); maybe(r,'secrecy',pick(SEC),.6); maybe(r,'owner',pick(ROLES),.5); p['opens'].append(r)
    for i in range(R.randint(1,4)):
        r={'id':'a%d'%i}; maybe(r,'kind',pick(KINDS),.3); maybe(r,'state',pick(ST),.2); maybe(r,'what',pick(WHAT),.4); maybe(r,'sort',pick(SORT),.3); maybe(r,'by',pick(ROLES),.4); maybe(r,'allow',False,.25); p['attach'].append(r)
    for i in range(R.randint(2,7)):
        r={'id':'s%d'%i,'do':pick(ACT),'to':pick(ST)}; maybe(r,'kind',pick(KINDS),.3); maybe(r,'from',pick(ST),.8); maybe(r,'by',pick(ROLES),.5)
        if R.random()<.4: r['needs']=[{'what':pick(WHAT)} if R.random()<.6 else {'what':pick(WHAT),'sort':pick(SORT)} for _ in range(R.randint(1,2))]
        p['steps'].append(r)
    p['views'].append({'id':'v0','upTo':pick(SEC[2:]),'above':pick(['SHELL','HIDE'])})
    for i in range(1,R.randint(1,3)):
        r={'id':'v%d'%i,'upTo':pick(SEC)}; maybe(r,'kind',pick(KINDS),.4); maybe(r,'role',pick(ROLES),.8); maybe(r,'above',pick(['SHELL','HIDE']),.7); p['views'].append(r)
    if focus:   # a small policy that lets nearly everything pass, so that reminders and promises meet each other often
        p.update(opens=[{'id':'o0','state':'S1','owner':pick(ROLES)}],attach=[{'id':'a0'}],steps=[{'id':'s0','from':'S1','do':'GO','to':'S2'},{'id':'s1','from':'S2','do':'BACK','to':'S1'},{'id':'s2','from':'S2','do':'STOP','to':'S3'}],ends=['S3'],views=[{'id':'v0','upTo':'SECRET'},{'id':'v1','role':'RB','upTo':pick(['INTERNAL','INTERNAL','INTERNAL','PUBLIC'])}])
    if R.random()<.7:
        p['deadlines']=[]
        for i in range(R.randint(1,3)):
            r={'id':'d%d'%i,'within':pick([1,2,3,5,30]),'unit':pick(UN)}; maybe(r,'kind',pick(KINDS),.3); maybe(r,'starts',pick(ST),.4); maybe(r,'owner',pick(ROLES),.5)
            if R.random()<.6: r['stops']=R.sample(ST,R.randint(1,2))
            p['deadlines'].append(r)
    if R.random()<.7:
        p['promises']=[{'id':'p0','do':'MAKE'},{'id':'p1','do':'KEEP'}]
        if R.random()<.15: p['promises'].pop()
        for r in p['promises']: maybe(r,'by',pick(ROLES),.2)
        for i in range(2,R.randint(3,7)):
            r={'id':'p%d'%i,'do':pick(['MAKE','KEEP','MOVE','CANCEL','MOVE'])}; maybe(r,'kind',pick(KINDS),.3); maybe(r,'what',pick(PR),.5); maybe(r,'by',pick(ROLES),.4); maybe(r,'allow',False,.2)
            if R.random()<.4: r['within']=pick([1,2,4,40]); r['unit']=pick(UN)
            p['promises'].append(r)
    if focus: p['promises']=[{'id':'p%d'%i,'do':x} for i,x in enumerate(['MAKE','KEEP','MOVE','CANCEL'])]
    if R.random()<.9 and ('deadlines' in p or 'promises' in p):
        p['reminders']=[]
        for i in range(R.randint(1,3)):
            r={'id':'r%d'%i,'when':pick(['BEFORE','AFTER']),'count':pick([1,1,2,5,20]),'unit':pick(UN[:3])}; maybe(r,'kind',pick(KINDS),.2); maybe(r,'to',pick(ROLES),.5); maybe(r,'about',pick(['DEADLINE','PROMISE']),.6)
            if 'about' in r and R.random()<.5: r['what']=pick(PR) if r['about']=='PROMISE' else 'D%d'%R.randint(0,2)
            if r['unit']=='HOURS' or r['when']=='BEFORE': maybe(r,'count',0,.2)
            p['reminders'].append(r)
    if R.random()<.5: p['calendar']={'holidays':['2026-12-25','2026-12-28','2027-01-01'][:R.randint(1,3)]}; maybe(p['calendar'],'workdays',R.sample(WEEK,R.randint(1,6)),.4)
    return p
T=lambda t:t.strftime('%Y-%m-%dT%H:%M:%SZ')
def after(p,t,r):
    n,u=r['within'],r['unit']; day=t.date()
    if u=='HOURS': return t+D.timedelta(hours=n)
    if u=='DAYS': day+=D.timedelta(days=n)
    elif u=='MONTHS': k=day.month-1+n; y,m=day.year+k//12,k%12+1; day=D.date(y,m,min(day.day,calendar.monthrange(y,m)[1]))
    else:
        c=p.get('calendar',{}); w=c.get('workdays',WEEK[:5]); h=c.get('holidays',[])
        while n:
            day+=D.timedelta(days=1); n-=WEEK[day.weekday()] in w and str(day) not in h
    return D.datetime.combine(day,D.time(23,59,59))
def runs(p,c):
    """[deadline, since, until or None, due] for each run, from the list of states with their times"""
    o=[]
    for r in p.get('deadlines',[]):
        if r.get('kind',c['kind'])!=c['kind']: continue
        s=None
        for i,(t,st) in enumerate(c['h']):
            if s is not None and (st in r.get('stops',[]) or st in p['ends']): o.append((r,s,t,after(p,s,r))); s=None
            if s is None and (r['starts']==st if 'starts' in r else i==0): s=t
        if s is not None: o.append((r,s,None,after(p,s,r)))
    return o
def ripe(p,due,r):
    n=r['count']; s=1 if r['when']=='AFTER' else -1
    if r['unit']=='HOURS': return due+D.timedelta(hours=s*n)
    day=due.date(); c=p.get('calendar',{}); w=c.get('workdays',WEEK[:5]); h=c.get('holidays',[])
    while n: day+=D.timedelta(days=s); n-=r['unit']=='DAYS' or WEEK[day.weekday()] in w and str(day) not in h
    return D.datetime.combine(day,D.time(0))
prm=lambda p,k,w,a,r:best([x for x in p.get('promises',[]) if x['do']==a],{'kind':k,'what':w,'by':r},{'kind':4,'what':2,'by':1})
def best(rules,facts,weight):
    c=[(-sum(weight[k] for k in weight if k in r),r['id'].upper(),r) for r in rules if all(r[k]==facts[k] for k in weight if k in r)]
    return min(c,key=lambda t:t[:2])[2] if c else None
opn=lambda p,k,r:best(p['opens'],{'kind':k,'by':r},{'kind':10,'by':5}); att=lambda p,k,s,w,o,r:best(p['attach'],{'kind':k,'state':s,'what':w,'sort':o,'by':r},{'kind':16,'state':8,'what':4,'sort':2,'by':1})
stp=lambda p,k,s,a,r:best([x for x in p['steps'] if x['do']==a],{'kind':k,'from':s,'by':r},{'kind':8,'from':4,'by':2}); vw=lambda p,k,r:best(p['views'],{'kind':k,'role':r},{'kind':2,'role':1})
sec=lambda r:SEC.index(r.get('secrecy','INTERNAL'))
def named(p):
    k={r['kind'] for l in('opens','attach','steps','views','deadlines','promises','reminders') for r in p.get(l,[]) if 'kind' in r}; ro={r['by'] for l in('opens','attach','steps','promises') for r in p.get(l,[]) if 'by' in r}|{r['role'] for r in p['views'] if 'role' in r}; return k,ro
def fit(p):
    """is there a fault that must keep the policy from being published"""
    k,ro=named(p); ok={r.get('kind') for r in p['opens']}
    if None not in ok and k-ok: return False
    if None in ok: k=k|{'?'}
    ro|=set(); roles=sorted(ro)+['?']; everywhere=set(); used=set(); made=set(); firsts={}; seenby={}
    for kind in k:
        op=[o for o in(opn(p,kind,r) for r in roles) if o]; reach=set(); todo=[o['state'] for o in op]; edges=[]; act=set()
        if not op: return False
        while todo:
            s=todo.pop()
            if s in reach: continue
            reach.add(s)
            for a in {x['do'] for x in p['steps']}:
                for r in roles:
                    e=stp(p,kind,s,a,r)
                    if e: edges.append((s,e['to'],e)); act|={r} if e.get('by')==r else set(); todo.append(e['to']); used.add(e['id'])
        firsts[kind]={o['state'] for o in op}; seenby[kind]=reach
        for w in PR+['?']:
            if any((m:=prm(p,kind,w,'MAKE',r)) and m.get('allow',True) for r in roles):
                made.add(w)
                if not any((m:=prm(p,kind,w,'KEEP',r)) and m.get('allow',True) for r in roles): return False
        everywhere|=reach; good=reach&set(p['ends'])
        for _ in reach: good|={a for a,b,_ in edges if b in good}
        if good!=reach: return False
        for _,_,e in edges:
            for q in e.get('needs',[]):
                sorts=[q['sort']] if 'sort' in q else SORT+['?']
                if not any((m:=att(p,kind,s,q['what'],o,r)) and m.get('allow',True) for s in reach for r in roles for o in sorts): return False
        for r in p['attach']:
            if r.get('allow',True) and 'by' in r and r.get('kind',kind)==kind: act.add(r['by'])
        act|={r['by'] for r in p.get('promises',[]) if 'by' in r and r.get('allow',True) and r.get('kind',kind)==kind}
        for r in p.get('reminders',[]):
            if r.get('kind',kind)!=kind: continue
            if 'to' in r: act.add(r['to']); continue
            if r.get('about')=='PROMISE': continue
            for t in p.get('deadlines',[]):
                if t.get('kind',kind)!=kind or r.get('what',t['id'].upper())!=t['id'].upper(): continue
                if 'owner' in t: act.add(t['owner'])
                elif any('owner' not in o for o in op): return False
                else: act|={o['owner'] for o in op}
        for r in act-{'?'}:
            v=vw(p,kind,r)
            if not v or SEC.index(v['upTo'])<max(sec(o) for o in op): return False
    for r in p.get('deadlines',[]):
        ks=[x for x in k if r.get('kind',x)==x]; at=set().union(*[seenby[x] for x in ks]); st={r['starts']} if 'starts' in r else set().union(*[firsts[x] for x in ks]); sp=set(r.get('stops',[]))
        if st-at or sp-at or st&(sp|set(p['ends'])): return False
    for r in p.get('reminders',[]):
        a=r.get('about'); dl=p.get('deadlines',[]) if a!='PROMISE' else []; mk=made if a!='DEADLINE' else set()
        if not dl and not mk: return False
        if 'what' in r and not (r['what'] in mk if a=='PROMISE' else any(t['id'].upper()==r['what'] and ('kind' not in t or 'kind' not in r or t['kind']==r['kind']) for t in dl)): return False
    if any(r['do']!='MAKE' and r.get('allow',True) and 'what' in r and r['what'] not in made for r in p.get('promises',[])): return False
    if set(p['ends'])-everywhere: return False
    if any(r['state'] not in everywhere for r in p['attach'] if 'state' in r): return False
    return all(r['id'] in used for r in p['steps'])
lines=[]; want=[]; lastrole='RA'; focus=False
def add(op,g,w): 
    global clock; lines.append('%s|%s|%s'%(T(clock),op,json.dumps(g))); clock+=D.timedelta(seconds=1); want.append(w)
stats={}
# the calendar alone, many times
for _ in range(N*20):
    t=D.datetime(2023,1,1)+D.timedelta(seconds=R.randint(0,6*365*86400)); r={'within':pick([1,2,3,7,12,25,60,R.randint(1,300)]),'unit':pick(UN)}; w=R.sample(WEEK,R.randint(1,7)); h=sorted({str(t.date()+D.timedelta(days=R.randint(0,40))) for _ in range(R.randint(0,15))})
    lines.append('%s|after|%s %d %s/%s/%s'%(T(t),T(t),r['within'],r['unit'],' '.join(w),' '.join(h))); want.append(('after',T(after({'calendar':{'workdays':w,'holidays':h}},t,r))))
for _ in range(N):
    focus=R.random()<.4; clock=D.datetime(2026,12,1,8)+D.timedelta(seconds=R.randint(0,2500000)); lines.append('NEW'); want.append(None); vers=[]
    while len(vers)<R.choice([1,2]):
        for _t in range(400):
            p=policy(); g=fit(p)
            if _t<12: add('policy',{'by':'T','try':True,'policy':p},('policy',g))
            if g or R.random()<.02: break
        if not g:
            add('policy',{'by':'T','policy':p},('policy',False)); stats['refused policies']=stats.get('refused policies',0)+1; continue
        same=vers and json.dumps(vers[-1],sort_keys=True)==json.dumps(p,sort_keys=True); add('policy',{'by':'T','policy':p},('policy',True)); vers.append(p) if not same else None
        if len(vers)==1:
            pass
        # work under what is current
        cases={} if len(vers)==1 else cases
        for _w in range(R.randint(20,50)):
            clock+=D.timedelta(seconds=pick([0,0,60,7000,50000,100000,300000]))
            cur=vers[-1]; op=pick(['remind']*5+(['promise','promise','settle','remind','remind']*3 if focus else [])+['promise','promise','promise','settle','settle','due','due','open','attach','attach','step','step','step','next','get','get','find','erase' if R.random()<.15 else 'step']); role=pick(ROLES+['RX']); again=focus and R.random()<.5; role=lastrole if again else role; op='remind' if again and R.random()<.4 else op; cid=pick(['c1','c2','c3']); c=cases.get(cid)
            if c is None and op!='open' and R.random()<.93: op='open'
            def see():
                if c is None or c=='gone': return 'NO'
                v=vw(cur,c['kind'],role)
                if not v: return 'NO'
                if c['sec']>SEC.index(v['upTo']): return 'SHELL' if v.get('above')=='SHELL' else 'NO'
                return 'YES'
            if op=='open':
                kind=pick(KINDS+['KC']); key='k%d'%len(lines); g={'case':cid,'policy':'p','kind':kind,'by':'B','role':role,'key':key}
                if c: add(op,g,('code',409)); continue
                o=opn(cur,kind,role)
                if not o: add(op,g,('is','NO_RULE',0)); continue
                cases[cid]=c={'kind':kind,'state':o['state'],'sec':sec(o),'told':set(),'v':len(vers)-1,'el':[],'n':1,'h':[(clock,o['state'])],'pr':{},'or':o.get('owner','')}; s=see(); add(op,g,('opened',s=='YES',o['state']))
                if R.random()<.5: add(op,g,('again',)); add(op,dict(g,by='C'),('code',409))
                continue
            if op=='find':
                exp=[]
                for i,x in cases.items():
                    if x=='gone': continue
                    v=vw(cur,x['kind'],role)
                    if v and x['sec']<=SEC.index(v['upTo']): exp.append((i,x['state']))
                    elif v and v.get('above')=='SHELL': exp.append((i,None))
                add(op,{'role':role},('find',sorted(exp,key=str),False)); add(op,{'role':role,'limit':1},('more',len(exp)>1)); continue
            if op=='remind':
                a=[]; whose=[r['to'] for v in vers for r in v.get('reminders',[]) if 'to' in r]+[x[k] for x in cases.values() if x!='gone' for k in('or',) if x[k]]+[z['or'] for x in cases.values() if x!='gone' for z in x['pr'].values()]
                if whose and R.random()<.9 and not again: role=pick(whose)
                lastrole=role
                for i,x in cases.items():
                    if x=='gone': continue
                    v=vw(cur,x['kind'],role)
                    if not v or x['sec']>SEC.index(v['upTo']): continue
                    q=vers[x['v']]; it=[(due,'D-'+r['id'].upper(),r.get('owner',x['or']),r['id'].upper(),0,s) for r,s,e,due in runs(q,x) if e is None]+[(z['due'],'P-'+n.upper(),z['or'],z['what'],z['sec'],z['mv']) for n,z in x['pr'].items() if z['state']=='OPEN']
                    for due,n,ow,wh,se,since in it:
                        for r in q.get('reminders',[]):
                            if r.get('kind',x['kind'])!=x['kind'] or r.get('about','')[:1] not in ('',n[0]) or r.get('what',wh)!=wh or r.get('to',ow)!=role or se>SEC.index(v['upTo']): continue
                            t=ripe(q,due,r); k=(r['id'],n,due,since)
                            if t<=clock and k not in x['told']: a.append(('%s %s %s %s'%(T(t),i.upper(),r['id'].upper(),n),'%s %d'%(T(due),clock>due),x,k))
                a.sort(key=lambda y:y[0]); n=min(50,(len(a)+1)//2); lines.append('%s|remind|%s %d'%(T(clock),role,pick([1,2,5,50]))); clock+=D.timedelta(seconds=1)
                want.append(('remind',[y[0]+' '+y[1] for y in a],'%d 0 0 0 %d'%(n,n) if n else ''))
                for y in a[::2][:50]: y[2]['told'].add(y[3])
                continue
            if op=='due':
                a=[]; lim=pick([1,2,3,20]); g={'role':role,'limit':lim}; want_=pick([None,None,pick(ROLES)]); late=R.random()<.3; un=pick([None,None,clock+D.timedelta(days=pick([1,5,30]))])
                if want_: g['ownerRole']=want_
                if late: g['overdue']=True
                if un: g['until']=T(un)
                for i,x in cases.items():
                    if x=='gone': continue
                    v=vw(cur,x['kind'],role)
                    if not v or x['sec']>SEC.index(v['upTo']): continue
                    q=vers[x['v']]; it=[(due,'DEADLINE',r['id'].upper(),r.get('owner',x['or'])) for r,_,e,due in runs(q,x) if e is None]+[(z['due'],'PROMISE',n.upper(),z['or']) for n,z in x['pr'].items() if z['state']=='OPEN' and z['sec']<=SEC.index(v['upTo'])]
                    a+=['%s %s %s %s %d'%(T(d),i.upper(),so,n,clock>d) for d,so,n,ow in it if (not want_ or ow==want_) and (not late or clock>d) and (not un or d<=un)]
                now_=clock; add('pages',g,('pages',sorted(a))); clock=now_; add('due',g,('due',sorted(a)[:lim],len(a)>lim)); continue
            s=see(); base={'case':cid,'role':role}
            if op!='get' and op!='next': base['by']='B'
            if op=='attach': base.update(id='e%d'%len(lines),what=pick(WHAT),sort=pick(SORT),system='SYS',ref='1',secrecy=pick(SEC))
            if op=='step': base['do']=pick(ACT)
            if op=='promise': base.update(id='q%d'%len(lines),what=pick(PR),due=T(clock+D.timedelta(seconds=pick([3000,80000,200000,900000,9000000]))),ownerRole=pick(ROLES),secrecy=pick(SEC))
            if op=='promise' and c and c!='gone' and R.random()<.5:
                r=prm(vers[c['v']],c['kind'],base['what'],'MAKE',role)
                if r and 'within' in r: base['due']=T(after(vers[c['v']],clock,r)+D.timedelta(seconds=pick([0,0,1])))
            if op=='promise' and R.random()<.3: base['due']=base['due'][:10] if base['due'][:10]>T(clock)[:10] else base['due']
            if op=='settle':
                base['id']=pick(list(c['pr'])) if c and c!='gone' and c['pr'] and R.random()<.95 else 'nope'; base['do']=pick(['KEEP','KEEP','MOVE','CANCEL'])
                if base['do']=='MOVE': base['due']=T(clock+D.timedelta(seconds=pick([80000,200000,9000000])))
            if s=='NO': add(op,base,('code',404)); continue
            if s=='SHELL': add(op,base,('is','RESTRICTED',0)); continue
            p=vers[c['v']]; has=lambda q:any(e[0]==q['what'] and q.get('sort',e[1])==e[1] for e in c['el'])
            if op in('promise','settle'):
                full=lambda t:D.datetime.strptime(t if 'T' in t else t+'T23:59:59Z','%Y-%m-%dT%H:%M:%SZ'); z=None
                if op=='settle':
                    z=c['pr'].get(base['id'])
                    if not z or z['sec']>SEC.index(vw(cur,c['kind'],role)['upTo']): add(op,base,('code',404)); continue
                    if z['state']!='OPEN': add(op,base,('code',409)); continue
                if 'due' in base and R.random()<.3:   # the same by so many days: the calendar of the case's policy
                    del base['due']; base['within']=pick([1,2,4,40]); base['unit']=pick(UN); given=after(p,clock,base)
                else: given=full(base['due']) if 'due' in base else None
                w=z['what'] if z else base['what']; do=base.get('do','MAKE'); r=prm(p,c['kind'],w,do,role); base['key']='k%d'%len(lines)
                if not r: add(op,base,('is','OTHER_ROLE' if any(prm(p,c['kind'],w,do,x) for x in ROLES) else 'NO_RULE',0)); continue
                if not r.get('allow',True) or given and 'within' in r and given>after(p,clock,r): add(op,base,('is','FORBIDDEN',1)); continue
                c['n']+=1
                if not z: c['pr'][base['id']]={'what':w,'due':given,'or':base['ownerRole'],'sec':SEC.index(base['secrecy']),'state':'OPEN','mv':0}; st='PROMISED'
                elif do=='MOVE': z['due']=given; z['mv']+=1; st='MOVED'
                else: st=z['state']='CANCELLED' if do=='CANCEL' else 'KEPT' if clock<=z['due'] else 'KEPT_LATE'
                add(op,base,('is',st,0)); add(op,base,('again',)); continue
            if op=='attach':
                r=att(p,c['kind'],c['state'],base['what'],base['sort'],role)
                if not r: add(op,base,('is','NO_RULE',0))
                elif not r.get('allow',True): add(op,base,('is','FORBIDDEN',1))
                else: c['el'].append((base['what'],base['sort'],SEC.index(base['secrecy']))); c['n']+=1; add(op,base,('is','ATTACHED',0)); add(op,base,('code',409))
            elif op=='step':
                r=stp(p,c['kind'],c['state'],base['do'],role); base['key']='k%d'%len(lines)
                if r:
                    if all(has(q) for q in r.get('needs',[])): c['state']=r['to']; c['n']+=1; c['h'].append((clock,r['to'])); add(op,base,('moved',r['to'],r['id'].upper())); add(op,base,('again',))
                    else: add(op,base,('is','MISSING',0))
                else: add(op,base,('is','OTHER_ROLE' if any(stp(p,c['kind'],c['state'],base['do'],x) for x in ROLES+['?']) else 'NO_RULE',0))
            elif op=='next':
                o=[];b=[]
                for a in sorted({x['do'] for x in p['steps']}):
                    r=stp(p,c['kind'],c['state'],a,role)
                    if r: (o if all(has(q) for q in r.get('needs',[])) else b).append(a)
                add(op,base,('next',o,b,c['state'] in p['ends']))
            elif op=='get':
                lim=SEC.index(vw(cur,c['kind'],role)['upTo']); add(op,base,('get',c['state'],sum(e[2]<=lim for e in c['el']),sum(e[2]>lim for e in c['el']),c['n'],sorted((r['id'].upper(),T(a),T(d),('RUNNING' if clock<=d else 'OVERDUE') if e is None else 'MET' if e<=d else 'MISSED') for r,a,e,d in runs(p,c)),sorted((i,T(z['due']),'OVERDUE' if z['state']=='OPEN' and clock>z['due'] else z['state'],z['mv']) for i,z in c['pr'].items() if z['sec']<=lim)))
            else: cases[cid]='gone'; add(op,base,('is','ERASED',0)); add('get',{'case':cid,'role':role},('code',404))
fd,fn=tempfile.mkstemp(); os.write(fd,('\n'.join(lines)+'\n').encode()); os.close(fd); p=subprocess.run(['rexx',here+'/batch.rex',fn],capture_output=True,text=True); os.unlink(fn); out=p.stdout.split('\n')[:-1]; asked=[(l,w) for l,w in zip(lines,want) if w]
bad=0
if len(out)!=len(asked): print('stopped:',len(out),'of',len(asked),[x for x in out if x.startswith('FAULT')][:3],p.stderr[-800:]); sys.exit(1)
last=None
for (l,w),o in zip(asked,out):
    code,dec,body=o.split(' ',2); d=json.loads(body); code=int(code); dec=int(dec); k=w[0]; s=d.get('status'); stats[s or code]=stats.get(s or code,0)+1
    if k=='policy': ok=(s in('PUBLISHED','UNCHANGED','FIT'))==w[1] and (w[1] or bool(d.get('problems')))
    elif k=='code': ok=code==w[1]
    elif k=='is': ok=(s,dec)==(w[1],w[2])
    elif k=='opened': ok=s=='OPENED' and dec==0 and (d.get('state')==w[2])==w[1]
    elif k=='again': x=dict(d); ok=x.pop('again',0) is True and x==last and dec==0
    elif k=='more': ok=d['more']==w[1]
    elif k=='find': ok=d['more']==w[2] and sorted(((x['case'],x.get('state')) for x in d['cases']),key=str)==w[1]
    elif k=='moved': ok=(s,d['state'],d['rule'],dec)==('MOVED',w[1],w[2],1)
    elif k=='after': ok=d['at']==w[1]
    elif k=='remind': ok=(d.get('all'),d.get('ack'))==(w[1],w[2]); stats['reminders']=stats.get('reminders',0)+len(w[1])
    elif k=='pages': ok=d.get('all')==w[1]
    elif k=='due': ok=['%s %s %s %s %d'%(x['due'],x['case'].upper(),x['sort'],x['id'].upper(),x['overdue']) for x in d['due']]==w[1] and d['more']==w[2]
    elif k=='next': ok=([x['do'] for x in d['open']],[x['do'] for x in d['blocked']],d['ended'])==(w[1],w[2],w[3]) and dec==0
    else: ok=(d['state'],len(d['attached']),d['notShown'],len(d['history']),d['chainWhole'],sorted((x['deadline'],x['since'],x['due'],x['state']) for x in d.get('deadlines',[])),sorted((x['id'],x['due'],x['state'],x['moved']) for x in d.get('promises',[])))==(w[1],w[2],w[3],w[4],True,w[5],w[6])
    if k=='pages':
        n='list 0' if not w[1] else 'list 1-3' if len(w[1])<4 else 'list 4+'; stats[n]=stats.get(n,0)+1
    if k=='get':
        for r in w[5]: stats['deadline '+r[3]]=stats.get('deadline '+r[3],0)+1
    if k=='due' and w[2]: stats['list with more']=stats.get('list with more',0)+1
    last=d
    if not ok:
        bad+=1
        if bad<=4: print('WRONG',w,'\n  ',l[:900],'\n  ',o[:900])
for k in sorted(stats,key=str): print('  %-20s %d'%(k,stats[k]))
print('JUDGE %d calls, %d wrong'%(len(asked),bad)); sys.exit(bad>0)
