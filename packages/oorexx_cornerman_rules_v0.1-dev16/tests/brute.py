# brute.py -- M1: random rule sets judged by a separate program, every request
# one at a time, against the regions the check reports and the decisions made.
# python3 brute.py make SEED N cases.jsonl | python3 brute.py judge cases.jsonl answers.jsonl
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
COMPUTED=False
import json,random,sys,itertools,re
from fractions import Fraction as F
DAYS=["2026-01-01","2026-02-28","2026-03-01","2026-03-31","2026-04-01","2026-06-30","2026-07-01"]
def make(rng):
    fields=[];dom={}
    kinds=rng.sample(["whole","real","choice","open","flag","date"],rng.randint(2,4))
    for i,k in enumerate(kinds):
        n="f%d"%i
        if k=="whole": fields.append(dict(name=n,type="NUMBER",min=0,max=12,whole=True)); dom[n]=list(range(13))
        elif k=="real": fields.append(dict(name=n,type="NUMBER",min=0,max=6)); dom[n]=[x/2 for x in range(13)]
        elif k=="choice": fields.append(dict(name=n,type="STRING",values=["A","B","C"])); dom[n]=["A","B","C"]
        elif k=="open": fields.append(dict(name=n,type="STRING")); dom[n]=["A","B","zz"]
        elif k=="flag": fields.append(dict(name=n,type="BOOLEAN")); dom[n]=[True,False]
        else: fields.append(dict(name=n,type="DATE",min="2026-05-01",max="2026-05-06")); dom[n]=["2026-05-0%d"%x for x in range(1,7)]
    kind=dict(zip([f["name"] for f in fields],kinds)); real=[]
    def cell(n):
        k=kind[n]; r=rng.random()
        if r<.35: return "-"
        if k in("choice","open"):
            v=rng.sample(["A","B","C"] if k=="choice" else ["A","B"],rng.randint(1,2)); t=",".join('"%s"'%x for x in v)
            return "not(%s)"%t if rng.random()<.3 else t
        if k=="flag": return rng.choice(["true","false"])
        if k=="date": a,b=sorted(rng.sample(range(1,7),2)); f=lambda x:"2026-05-0%d"%x
        else: a,b=sorted(rng.sample(range(0,13 if k=="whole" else 7),2)); f=str
        r=rng.random()
        if r<.5: return rng.choice(["<","<=",">",">="])+" "+f(a if rng.random()<.5 else b)
        if r<.6: return f(a)
        return rng.choice("[(")+f(a)+".."+f(b)+rng.choice("])")
    num=rng.random()<.4
    outs=[dict(name="o",type="NUMBER",combine=rng.choice(["ANY","UNIQUE","LATEST","PRIORITY","SUM","MIN","MAX"]))] if num else [dict(name="o",type="STRING",values=["X","Y","Z"],combine=rng.choice(["ANY","UNIQUE","LATEST","SEVEREST","PRIORITY"]))]
    vals=["1","2","5"] if num else ['"X"','"Y"','"Z"']
    rules=[];derived=[]
    def table(out,vals,policy):
        ins=rng.sample(fields,rng.randint(1,len(fields))); t="policy "+policy+"\n"
        if policy=="PRIORITY": t+="order %s: %s\n"%(out,", ".join(vals))
        t+=" | ".join(f["name"] for f in ins)+" || "+out+"\n"
        for _ in range(rng.randint(1,4)): t+=" | ".join(cell(f["name"]) for f in ins)+" || "+rng.choice(vals)+"\n"
        return t
    numeric=[n for n in kind if kind[n] in("whole","real","flag","date")]
    def lit(n):
        k=kind[n]
        return {"sum":str(rng.randint(-4,14)),"flag":str(rng.randint(0,1)),"date":"2026050%d"%rng.randint(1,6),"whole":str(rng.randint(0,12)),"real":str(rng.randint(0,6))}[k]
    ab=[n for n in kind if kind[n] in("whole","real")]
    if COMPUTED and ab:
        a,b=rng.choice(ab),rng.choice(ab)
        rules.append(dict(id="sum",language="FEEL",output="",definition="%s * 2 - %s"%(a,b))); derived.append(dict(name="s",type="NUMBER",rule="sum"))
        kind["s"]="sum"; numeric+=["s","s"]
    if rng.random()<.3:
        derived+=[dict(name="d",type="STRING",rule="help",output="d")]
        rules.append(dict(id="help",language="DECISION-TABLE",output="",definition=table("d",['"P"','"Q"'],"FIRST")+"")); rules[-1]["definition"]+="".join("- | "*(rules[-1]["definition"].split("\n")[1].count("|")-2))+'- || "P"\n'
    for i in range(rng.randint(1,4)):
        r=dict(id="r%d"%i)
        c=rng.random()
        if c<.6 or not numeric: r.update(language="DECISION-TABLE",definition=table("o",vals,rng.choice(["UNIQUE","ANY","FIRST","PRIORITY"])),output="o")
        else:
            def cond():
                n=rng.choice(numeric); return "%s %s %s"%(n,rng.choice(["=","<",">=",">","<=","!="]),lit(n))
            q=cond()
            for _ in range(rng.randint(0,2)): q+=rng.choice([" and "," or "])+cond()
            r.update(language="FEEL",output="o",definition="if %s then %s else %s"%(q,rng.choice(vals),rng.choice(vals+(['"NONE"']*3 if not num else []))))
        if any(x["name"]=="d" for x in derived) and r["language"]=="DECISION-TABLE" and rng.random()<.5:
            L=r["definition"].split("\n"); h=next(i for i,l in enumerate(L) if "||" in l); L[h]="d | "+L[h]
            for j in range(h+1,len(L)):
                if L[j]: L[j]=rng.choice(["-",'"P"','"Q"'])+" | "+L[j]
            r["definition"]="\n".join(L)
        if rng.random()<.3: n=rng.choice([k for k in kind if k!="s"]); t=cell(n); r["applies"]={n:t}
        if rng.random()<.3: r["priority"]=rng.randint(0,2)
        if rng.random()<.2: r["mandatory"]=True
        if rng.random()<.2: r["from"]="2026-03-01"
        if rng.random()<.2: r["until"]=rng.choice(["2026-03-31","2026-06-30"])
        rules.append(r)
    e=dict(endpoint="e",version="1",fields=fields,outputs=outs,rules=rules)
    if derived: e["derived"]=derived
    return e,dom
def split(s,c=","):
    out=[];q=False;d=0;b=""
    for ch in s:
        if ch=='"': q=not q
        if not q and ch in "([": d+=1
        if not q and ch in ")]": d-=1
        if ch==c and not q and d<=0 or (ch==c and not q and c=="|"): out.append(b.strip()); b=""; d=0
        else: b+=ch
    return out+[b.strip()]
def const(s):
    s=s.strip()
    if s[:1]=='"': return s[1:-1]
    if s in("true","false"): return s=="true"
    if re.fullmatch(r"\d{4}-\d\d-\d\d",s): return s
    return F(s)
def test(t,v):
    t=t.strip()
    if t=="-" or t=="": return True
    if isinstance(v,(int,float)) and not isinstance(v,bool): v=F(v)
    # ranges end in either bracket, so cut on commas outside quotes only
    parts=[];q=False;b=""
    if t.startswith("not("): return not test(t[4:-1],v)
    for ch in t:
        if ch=='"': q=not q
        if ch=="," and not q: parts.append(b); b=""
        else: b+=ch
    parts.append(b)
    for p in parts:
        p=p.strip()
        if p[0] in "[(" and ".." in p:
            a,b=p[1:-1].split(".."); a=const(a);b=const(b)
            if (v>=a if p[0]=="[" else v>a) and (v<=b if p[-1]=="]" else v<b): return True
            continue
        m=re.match(r"(<=|>=|<|>|=)?(.*)",p); op=m.group(1) or "="; w=const(m.group(2))
        if {"=":lambda:v==w,"<":lambda:v<w,">":lambda:v>w,"<=":lambda:v<=w,">=":lambda:v>=w}[op](): return True
    return False
def table(text,facts):
    lines=[l for l in text.split("\n") if l.strip()]; policy="UNIQUE";order=[]
    while "||" not in lines[0]:
        l=lines.pop(0)
        if l.startswith("policy"): policy=l[7:].strip()
        if l.startswith("order"): order=[const(x) for x in l.split(":")[1].split(",")]
    ins=[x.strip() for x in lines[0].split("||")[0].split("|")]; hits=[]
    for l in lines[1:]:
        a,b=l.split("||"); c=[x for x in a.split("|")]
        if all(test(t,facts[n]) for t,n in zip(c,ins)): hits.append(const(b))
    if not hits: return None
    if policy=="UNIQUE" and len(hits)>1: return "CONFLICT"
    if policy=="ANY" and len(set(hits))>1: return "CONFLICT"
    if policy=="PRIORITY": return min(hits,key=order.index)
    return hits[0]
def feel(text,facts):
    m=re.match(r"if (.*) then (.*) else (.*)",text)
    def num(v): return F(int(v)) if isinstance(v,bool) else F(v.replace("-","")) if isinstance(v,str) else F(v)
    def c(s):
        n,op,w=s.split(); v=num(facts[n]);w=F(w)
        return {"=":v==w,"!=":v!=w,"<":v<w,">":v>w,"<=":v<=w,">=":v>=w}[op]
    r=any(all(c(y) for y in x.split(" and ")) for x in m.group(1).split(" or "))
    v=const(m.group(2) if r else m.group(3))
    return None if v=="NONE" else v
def judge(e,facts,day):
    facts=dict(facts)
    for r in e["rules"]:
        if r["id"]=="sum": m=re.match(r"(\w+) \* 2 - (\w+)",r["definition"]); facts["s"]=F(facts[m.group(1)])*2-F(facts[m.group(2)])
        if r["id"]=="help": facts["d"]=table(r["definition"],facts)
    said=[]
    for r in e["rules"]:
        if r["id"] in("help","sum"): continue
        if r.get("from","0")>day or r.get("until","9")<day: continue
        if not all(test(t,facts[n]) for n,t in r.get("applies",{}).items()): continue
        v=table(r["definition"],facts) if r["language"]=="DECISION-TABLE" else feel(r["definition"],facts)
        if v=="CONFLICT": return ("CONFLICT",)
        if v is not None: said.append((r,v))
    if not said: return ("GAP",)
    how=e["outputs"][0]["combine"]
    if how in("SUM","MIN","MAX"): return ("VALUE",{"SUM":sum,"MIN":min,"MAX":max}[how](v for _,v in said))
    must=[x for x in said if x[0].get("mandatory")]; said=must or said
    if how=="PRIORITY": top=max(x[0].get("priority",0) for x in said); said=[x for x in said if x[0].get("priority",0)==top]
    if how=="LATEST": top=max(x[0].get("from","") for x in said); said=[x for x in said if x[0].get("from","")==top]
    if how=="SEVEREST": return ("VALUE",min((v for _,v in said),key=["X","Y","Z"].index))
    if how=="UNIQUE" and len(said)>1: return ("CONFLICT",)
    if len(set(v for _,v in said))>1: return ("CONFLICT",)
    return ("VALUE",said[0][1])
def requests(e,dom):
    names=[f["name"] for f in e["fields"]]
    for d in DAYS:
        for c in itertools.product(*[dom[n] for n in names]): yield dict(zip(names,c)),d
if sys.argv[1]=="make":
    COMPUTED=len(sys.argv)>5; rng=random.Random(int(sys.argv[2]))
    with open(sys.argv[4],"w") as f:
        for _ in range(int(sys.argv[3])):
            e,dom=make(rng); allq=list(requests(e,dom)); q=rng.sample(allq,min(60,len(allq)))
            f.write(json.dumps(dict(endpoint=e,dom=dom,requests=[dict(facts=a,asOf=b) for a,b in q]))+"\n")
else:
    n=reg=dec=bad=0;refused=0;st={}
    never=missed=open_=shown=loose=0
    for a,b in zip(open(sys.argv[2]),open(sys.argv[3])):
        c=json.loads(a);r=json.loads(b);e=c["endpoint"];n+=1
        errs=[f for f in r["findings"] if f["severity"]=="ERROR" and "region" not in f]
        if errs: refused+=1; print("REFUSED",n,errs[0]["code"],errs[0]["message"][:150]) if refused<6 else 0; continue
        pg=r["proof"]["o"]["proof"]=="PROVED"; pc=r["proof"]["o"]["conflicts"]=="PROVED"
        if not pg: never+=1
        if not pc: open_+=1
        # each region's own example must show what the region says, sampled or not
        for w,x in [("GAP",g) for g in r["gaps"]]+[("CONFLICT",f["region"]) for f in r["findings"] if "region" in f]:
            q={k:v[0] for k,v in c["dom"].items()}; q.update(x["example"]); shown+=1
            if judge(e,q,x["asOf"])[0]!=w: bad+=1; print("EXAMPLE",n,w,x,judge(e,q,x["asOf"])) if bad<8 else 0
        if any("tried:" in t for g in r["gaps"] for t in g["where"].values()) or any("tried:" in t for f in r["findings"] if "region" in f for t in f["region"]["where"].values()) or not pg: loose+=1; decisions=True
        else: decisions=False
        gaps=[g["where"] for g in r["gaps"]]; conf=[f["region"]["where"] for f in r["findings"] if "region" in f]
        inside=lambda w,q,d: all(test(t,d if k=="as-of date" else q[k]) for k,t in w.items())
        spoke=set()
        for q,d in (() if decisions else requests(e,c["dom"])):
            want=judge(e,q,d)[0]; got="GAP" if any(inside(w,q,d) for w in gaps) else "CONFLICT" if any(inside(w,q,d) for w in conf) else "VALUE"; reg+=1
            st[want]=st.get(want,0)+1
            # a gap or a conflict that is reported must be there; one that is there
            # must be reported when the answer says PROVED
            if want!=got and got=="VALUE" and not (pg if want=="GAP" else pc): missed+=1
            elif want!=got:
                bad+=1
                if bad<8: print("REGION",n,q,d,"want",want,"got",got); print(json.dumps(e))
        for q,x in zip(c["requests"],r["answers"]):
            w=judge(e,q["facts"],q["asOf"]); g=x.get("o",["?"]); dec+=1
            ok=w[0]==g[0] and (w[0]!="VALUE" or (F(str(g[1])) if isinstance(g[1],(int,float)) else g[1])==w[1])
            if not ok:
                bad+=1
                if bad<8: print("DECIDE",n,q,"want",w,"got",g,x.get("wrong")); print(json.dumps(e))
    print("rule sets",n,"refused",refused,"| requests against the regions",reg,st,"| decisions",dec,"| disagreements",bad,"| examples shown again",shown,"| sets only sampled",loose,"| sets with gaps not proved",never,"conflicts not proved",open_,"requests missed there",missed)
