# books.py -- M3 and M4: the separate judge. Shares no code with the package.
# python3 -I books.py make3|make4 SEED N out | judge3|judge4 in answers
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
import sys,json,random,os,datetime,itertools,importlib.util
here=os.path.dirname(os.path.abspath(__file__))
def brute():
    a=sys.argv; sys.argv=["x","none"]; sp=importlib.util.spec_from_file_location("b",here+"/brute.py"); m=importlib.util.module_from_spec(sp)
    src=open(here+"/brute.py").read(); src=src[:src.index('if sys.argv[1]=="make"')]; exec(compile(src,"brute","exec"),m.__dict__); sys.argv=a; return m
PL=["A1","A2","B1","B2","C1"]; AREA={"A":["A1","A2"],"B":["B1","B2"],"AB":["A","B"]}
def leaves(n): return [n] if n not in AREA else [y for x in AREA[n] for y in leaves(x)]
D0=datetime.date(2026,1,1); day=lambda i:(D0+datetime.timedelta(days=i)).isoformat()
def make3(rng):
    steps=[];known=["main"]
    def rule():
        a=rng.randint(0,9); r={"id":rng.choice("pqrs"),"rule":"if n %s %d then v -> %s"%(rng.choice(["<",">=","=","!="]),a,rng.choice(["x","y","z"]))}
        if rng.random()<.2: r["rule"]="v -> "+rng.choice("xyz")
        if rng.random()<.6: r["from"]=day(rng.randint(0,40))
        if rng.random()<.3: r["until"]=day(rng.randint(20,60))
        if rng.random()<.4: r["regions"]=[rng.choice(["A","B","AB","C1","A2"])]
        if rng.random()<.2: r["exceptRegions"]=[rng.choice(["A1","B"])]
        return r
    steps.append(["put","main",json.dumps(rule())])
    for _ in range(rng.randint(4,14)):
        c=rng.random()
        if c<.62: steps.append(["put",rng.choice(known),json.dumps(rule())])
        elif c<.7: steps.append(["take",rng.choice(known),rng.choice("pqrs")])
        elif c<.82 and len(known)<4: n="b%d"%len(known); steps.append(["branch",n,rng.choice(known)]); known.append(n)
        elif len(known)>1: a,b=rng.sample(known,2); steps.append(["merge",a,b,json.dumps({i:rng.choice(["from","into"]) for i in "pqrs"}) if rng.random()<.7 else ""])
    e={"endpoint":"e","parameters":[{"name":"n","type":"NUMBER","min":0,"max":9,"whole":True},{"name":"place","type":"STRING"}],"groups":["g"],"returns":[{"name":"v","type":"STRING","values":["x","y","z"]}],"regions":{"parameter":"place","areas":dict(AREA,C=["C1"])}}
    calls=[[rng.randint(0,9),rng.choice(PL),b,day(rng.randint(0,65))] for b in known for _ in range(25)]
    return dict(steps=steps,endpoint=json.dumps(e),calls=calls)
def valid(r):
    if r.get("until") and r.get("from") and r["from"]>r["until"]: return False
    return True
def run3(c):
    # a branch is a list of commits; a commit is (id, parents, state)
    revs={};commits=[];head={};out=[]
    def commit(b,st,par): commits.append((len(commits),par,st)); head[b]=len(commits)-1
    def anc(i):
        s=set();t=[i]
        while t:
            x=t.pop()
            if x in s: continue
            s.add(x); t+=commits[x][1]
        return s
    for q in c["steps"]:
        if q[0]=="put":
            r=json.loads(q[2]);b=q[1]
            if not valid(r): out.append("INVALID_ARGUMENT"); continue
            if b not in head and b!="main" or (b=="main" and not head and False): out.append("NOT_FOUND"); continue
            st=dict(commits[head[b]][2]) if b in head else {}
            cur=st.get(r["id"],[])
            if any(revs[r["id"]][n-1]==r for n in cur): out.append("CONFLICT"); continue
            revs.setdefault(r["id"],[]).append(r); f=r.get("from","")
            st[r["id"]]=[n for n in cur if revs[r["id"]][n-1].get("from","")<f]+[len(revs[r["id"]])]
            commit(b,st,[head[b]] if b in head else []); out.append("ok")
        elif not head: out.append("NOT_FOUND")
        elif q[0]=="take":
            b=q[1]; st=dict(commits[head[b]][2]) if b in head else None
            if st is None or q[2] not in st: out.append("NOT_FOUND"); continue
            del st[q[2]]; commit(b,st,[head[b]]); out.append("ok")
        elif q[0]=="branch":
            if q[2] not in head: out.append("NOT_FOUND"); continue
            commit(q[1],commits[head[q[2]]][2],[head[q[2]]]); out.append("ok")
        else:
            a,b=q[1],q[2]
            if a not in head or b not in head: out.append("NOT_FOUND"); continue
            base=max(anc(head[a])&anc(head[b]),default=None); old=commits[base][2] if base is not None else {}
            A=commits[head[a]][2];B=commits[head[b]][2];st=dict(B);keep=json.loads(q[3]) if q[3] else {};clash=False;ch=False
            for i in "pqrs":
                o,t,m=old.get(i),A.get(i),B.get(i)
                if t==o or t==m: continue
                if m!=o:
                    if i not in keep: clash=True; continue
                    if keep[i]=="into": continue
                ch=True
                if t is None: st.pop(i,None)
                else: st[i]=t
            if clash: out.append("BOTH_CHANGED"); continue
            if not ch: out.append("NOTHING_TO_MERGE"); continue
            commit(b,st,[head[b],head[a]]); out.append("MERGED")
    return out,revs,commits,head
def call3(revs,st,n,pl,d):
    said=[]
    for i,l in st.items():
        # the last revision that has begun is the only one that can be in force
        begun=[k for k in l if revs[i][k-1].get("from","")<=d]
        if not begun: continue
        k=max(begun,key=lambda k:revs[i][k-1].get("from","")); r=revs[i][k-1]
        if r.get("until","9")<d: continue
        inn=[y for x in r["regions"] for y in leaves(x)] if "regions" in r else PL
        if pl not in inn or pl in [y for x in r.get("exceptRegions",[]) for y in leaves(x)]: continue
        w=r["rule"].split()
        if w[0]=="if":
            a=int(w[3]); ok={"<":n<a,">=":n>=a,"=":n==a,"!=":n!=a}[w[2]]
            if not ok: continue
        said.append((r.get("from",""),w[-1],"%s.%d"%(i,k)))
    if not said: return "GAP",""
    top=max(x[0] for x in said); s=[x for x in said if x[0]==top]
    if len({x[1] for x in s})>1: return "CONFLICT",None
    return s[0][1]," ".join(sorted(x[2] for x in s))
cmd=sys.argv[1]
if cmd[:4]=="make":
    rng=random.Random(int(sys.argv[2])); b=brute() if cmd=="make4" else None
    with open(sys.argv[4],"w") as f:
        for _ in range(int(sys.argv[3])):
            if cmd=="make3": f.write(json.dumps(make3(rng))+"\n"); continue
            e,dom=b.make(rng); g=json.loads(json.dumps(e)); g["version"]="2"
            for r in list(g["rules"]):
                if r["id"]=="help": continue
                c=rng.random()
                if c<.25: g["rules"].remove(r)
                elif c<.5: r["from"]="2026-04-01"; r.pop("until",None)
                elif c<.7: r["mandatory"]=not r.get("mandatory",False)
            if not [r for r in g["rules"] if r["id"]!="help"]: g=json.loads(json.dumps(e))
            f.write(json.dumps(dict(one=e,two=g,dom=dom))+"\n")
elif cmd=="judge3":
    n=st=ca=bad=0;kinds={}
    for a,b in zip(open(sys.argv[2]),open(sys.argv[3])):
        c=json.loads(a);r=json.loads(b);n+=1;out,revs,commits,head=run3(c); m=len(c["steps"]); st+=m
        if r[:m]!=out: bad+=1; print("STEPS",n,out,r[:m]) if bad<6 else 0; continue
        if r[m]!="INTACT": bad+=1; print("CHAIN",n)
        for q,x in zip(c["calls"],r[m+1:]):
            if q[2] not in head: w=("NOT_FOUND",None)
            elif not commits[head[q[2]]][2]: continue
            else:
                S=commits[head[q[2]]][2]
                # a rule left with no place at all is refused when it is put together
                empty=False
                for i,l in S.items():
                    for k in l:
                        z=revs[i][k-1]; inn=[y for t in z["regions"] for y in leaves(t)] if "regions" in z else PL
                        if not [y for y in inn if y not in [u for t in z.get("exceptRegions",[]) for u in leaves(t)]]: empty=True
                if empty: kinds["no place"]=kinds.get("no place",0)+1; bad+=x[0]!="INVALID_ARGUMENT"; continue
                w=call3(revs,S,q[0],q[1],q[3])
            ca+=1; kinds[w[0] if w[0] in("GAP","CONFLICT","NOT_FOUND") else "answer"]=kinds.get(w[0] if w[0] in("GAP","CONFLICT","NOT_FOUND") else "answer",0)+1
            if x[0]!=w[0] or (w[1] is not None and x[1]!=w[1]): bad+=1; print("CALL",n,q,"want",w,"got",x) if bad<6 else 0
    print("histories",n,"steps",st,"calls",ca,kinds,"disagreements",bad)
else:
    b=brute(); n=rq=bad=ref=samp=chg=ex=0
    for a,l in zip(open(sys.argv[2]),open(sys.argv[3])):
        c=json.loads(a);r=json.loads(l);n+=1
        if "refused" in r: ref+=1; continue
        def word(e,q,d): w=b.judge(e,q,d); return str(w[1]) if w[0]=="VALUE" else w[0]
        for x in r["changes"]:
            q={k:v[0] for k,v in c["dom"].items()}; q.update(x["example"]); ex+=1
            if (word(c["one"],q,x["asOf"]),word(c["two"],q,x["asOf"]))!=(x["was"],x["is"]): bad+=1; print("EXAMPLE",n,x) if bad<6 else 0
        if r["proof"]["o"]["proof"]!="PROVED": samp+=1; continue
        inside=lambda w,q,d: all(b.test(t,d if k=="as-of date" else q[k]) for k,t in w.items())
        for q,d in b.requests(c["one"],c["dom"]):
            w=(word(c["one"],q,d),word(c["two"],q,d)); g=[(x["was"],x["is"]) for x in r["changes"] if inside(x["where"],q,d)]; rq+=1; chg+=w[0]!=w[1]
            if (g==[] and w[0]!=w[1]) or (g and any(y!=w for y in g)): bad+=1; print("REQ",n,q,d,w,g) if bad<6 else 0
    print("pairs",n,"refused",ref,"sampled",samp,"requests",rq,"changed",chg,"examples",ex,"disagreements",bad)
