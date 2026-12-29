"""judge.py [N] [SEED] -- random policies and random work, held against a second account of the rules that shares no code with the package or the model.
Python on purpose. CA02 to CA12. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29."""
import json,os,random,subprocess,sys,tempfile
N=int(sys.argv[1]) if len(sys.argv)>1 else 60; R=random.Random(int(sys.argv[2]) if len(sys.argv)>2 else 291226); here=os.path.dirname(os.path.abspath(__file__)); pick=R.choice
SEC=['PUBLIC','CUSTOMER','INTERNAL','RESTRICTED','SECRET']; KINDS=['KA','KB']; ST=['S1','S2','S3','S4']; ROLES=['RA','RB','RC']; WHAT=['WA','WB']; SORT=['X','Y']; ACT=['GO','BACK','STOP']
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
    return p
def best(rules,facts,weight):
    c=[(-sum(weight[k] for k in weight if k in r),r['id'].upper(),r) for r in rules if all(r[k]==facts[k] for k in weight if k in r)]
    return min(c,key=lambda t:t[:2])[2] if c else None
opn=lambda p,k,r:best(p['opens'],{'kind':k,'by':r},{'kind':10,'by':5}); att=lambda p,k,s,w,o,r:best(p['attach'],{'kind':k,'state':s,'what':w,'sort':o,'by':r},{'kind':16,'state':8,'what':4,'sort':2,'by':1})
stp=lambda p,k,s,a,r:best([x for x in p['steps'] if x['do']==a],{'kind':k,'from':s,'by':r},{'kind':8,'from':4,'by':2}); vw=lambda p,k,r:best(p['views'],{'kind':k,'role':r},{'kind':2,'role':1})
sec=lambda r:SEC.index(r.get('secrecy','INTERNAL'))
def named(p):
    k={r['kind'] for l in('opens','attach','steps','views') for r in p[l] if 'kind' in r}; ro={r['by'] for l in('opens','attach','steps') for r in p[l] if 'by' in r}|{r['role'] for r in p['views'] if 'role' in r}; return k,ro
def fit(p):
    """is there a fault that must keep the policy from being published"""
    k,ro=named(p); ok={r.get('kind') for r in p['opens']}
    if None not in ok and k-ok: return False
    if None in ok: k=k|{'?'}
    roles=sorted(ro)+['?']; everywhere=set(); used=set()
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
        everywhere|=reach; good=reach&set(p['ends'])
        for _ in reach: good|={a for a,b,_ in edges if b in good}
        if good!=reach: return False
        for _,_,e in edges:
            for q in e.get('needs',[]):
                sorts=[q['sort']] if 'sort' in q else SORT+['?']
                if not any((m:=att(p,kind,s,q['what'],o,r)) and m.get('allow',True) for s in reach for r in roles for o in sorts): return False
        for r in p['attach']:
            if r.get('allow',True) and 'by' in r and r.get('kind',kind)==kind: act.add(r['by'])
        for r in act-{'?'}:
            v=vw(p,kind,r)
            if not v or SEC.index(v['upTo'])<max(sec(o) for o in op): return False
    if set(p['ends'])-everywhere: return False
    if any(r['state'] not in everywhere for r in p['attach'] if 'state' in r): return False
    return all(r['id'] in used for r in p['steps'])
lines=[]; want=[]
def add(op,g,w): 
    global clock; clock+=1; lines.append('2026-12-29T%02d:%02d:%02dZ|%s|%s'%(clock//3600,clock//60%60,clock%60,op,json.dumps(g))); want.append(w)
stats={}
for _ in range(N):
    clock=0; lines.append('NEW'); want.append(None); vers=[]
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
            cur=vers[-1]; op=pick(['open','attach','attach','step','step','step','next','get','find','erase' if R.random()<.15 else 'step']); role=pick(ROLES+['RX']); cid=pick(['c1','c2','c3']); c=cases.get(cid)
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
                cases[cid]=c={'kind':kind,'state':o['state'],'sec':sec(o),'v':len(vers)-1,'el':[],'n':1}; s=see(); add(op,g,('opened',s=='YES',o['state']))
                if R.random()<.5: add(op,g,('again',)); add(op,dict(g,by='C'),('code',409))
                continue
            if op=='find':
                exp=[]
                for i,x in cases.items():
                    if x=='gone': continue
                    v=vw(cur,x['kind'],role)
                    if v and x['sec']<=SEC.index(v['upTo']): exp.append((i,x['state']))
                    elif v and v.get('above')=='SHELL': exp.append((i,None))
                add(op,{'role':role},('find',sorted(exp,key=str))); continue
            s=see(); base={'case':cid,'role':role}
            if op!='get' and op!='next': base['by']='B'
            if op=='attach': base.update(id='e%d'%len(lines),what=pick(WHAT),sort=pick(SORT),system='SYS',ref='1',secrecy=pick(SEC))
            if op=='step': base['do']=pick(ACT)
            if s=='NO': add(op,base,('code',404)); continue
            if s=='SHELL': add(op,base,('is','RESTRICTED',0)); continue
            p=vers[c['v']]; has=lambda q:any(e[0]==q['what'] and q.get('sort',e[1])==e[1] for e in c['el'])
            if op=='attach':
                r=att(p,c['kind'],c['state'],base['what'],base['sort'],role)
                if not r: add(op,base,('is','NO_RULE',0))
                elif not r.get('allow',True): add(op,base,('is','FORBIDDEN',1))
                else: c['el'].append((base['what'],base['sort'],SEC.index(base['secrecy']))); c['n']+=1; add(op,base,('is','ATTACHED',0)); add(op,base,('code',409))
            elif op=='step':
                r=stp(p,c['kind'],c['state'],base['do'],role); base['key']='k%d'%len(lines)
                if r:
                    if all(has(q) for q in r.get('needs',[])): c['state']=r['to']; c['n']+=1; add(op,base,('moved',r['to'],r['id'].upper())); add(op,base,('again',))
                    else: add(op,base,('is','MISSING',0))
                else: add(op,base,('is','OTHER_ROLE' if any(stp(p,c['kind'],c['state'],base['do'],x) for x in ROLES+['?']) else 'NO_RULE',0))
            elif op=='next':
                o=[];b=[]
                for a in sorted({x['do'] for x in p['steps']}):
                    r=stp(p,c['kind'],c['state'],a,role)
                    if r: (o if all(has(q) for q in r.get('needs',[])) else b).append(a)
                add(op,base,('next',o,b,c['state'] in p['ends']))
            elif op=='get':
                lim=SEC.index(vw(cur,c['kind'],role)['upTo']); add(op,base,('get',c['state'],sum(e[2]<=lim for e in c['el']),sum(e[2]>lim for e in c['el']),c['n']))
            else: cases[cid]='gone'; add(op,base,('is','ERASED',0)); add('get',{'case':cid,'role':role},('code',404))
fd,fn=tempfile.mkstemp(); os.write(fd,('\n'.join(lines)+'\n').encode()); os.close(fd); p=subprocess.run(['rexx',here+'/batch.rex',fn],capture_output=True,text=True); os.unlink(fn); out=p.stdout.split('\n')[:-1]; asked=[(l,w) for l,w in zip(lines,want) if w]
bad=0
if len(out)!=len(asked): print('stopped:',len(out),'of',len(asked),[x for x in out if x.startswith('FAULT')][:3],p.stderr[-800:]); sys.exit(1)
last=None
for (l,w),o in zip(asked,out):
    code,dec,body=o.split(' ',2); d=json.loads(body); code=int(code); dec=int(dec); k=w[0]; s=d.get('status'); stats[s or code]=stats.get(s or code,0)+1
    if k=='policy': ok=(s in('PUBLISHED','UNCHANGED','FIT'))==w[1] and (w[1] or d['problems'])
    elif k=='code': ok=code==w[1]
    elif k=='is': ok=(s,dec)==(w[1],w[2])
    elif k=='opened': ok=s=='OPENED' and dec==0 and (d.get('state')==w[2])==w[1]
    elif k=='again': x=dict(d); ok=x.pop('again',0) is True and x==last and dec==0
    elif k=='find': ok=sorted(((x['case'],x.get('state')) for x in d['cases']),key=str)==w[1]
    elif k=='moved': ok=(s,d['state'],d['rule'],dec)==('MOVED',w[1],w[2],1)
    elif k=='next': ok=([x['do'] for x in d['open']],[x['do'] for x in d['blocked']],d['ended'])==(w[1],w[2],w[3]) and dec==0
    else: ok=(d['state'],len(d['attached']),d['notShown'],len(d['history']),d['chainWhole'])==(w[1],w[2],w[3],w[4],True)
    last=d
    if not ok:
        bad+=1
        if bad<=4: print('WRONG',w,'\n  ',l[:900],'\n  ',o[:900])
for k in sorted(stats,key=str): print('  %-20s %d'%(k,stats[k]))
print('JUDGE %d calls, %d wrong'%(len(asked),bad)); sys.exit(bad>0)
