import json, random, sys
from xml.sax.saxutils import escape, quoteattr
seed=int(sys.argv[1]); n=int(sys.argv[2]); outf=sys.argv[3]
random.seed(seed)
NAMES=["order","item","price","note","customer","line","qty","sku","address","city"]
TXT=["Fish & chips","A < B","plain","naïve café","Tom's","x > y","100%","R&D"]
def elem(d):
    nm=random.choice(NAMES)
    attrs={}
    for _ in range(random.randint(0,2)):
        attrs[random.choice(["id","type","currency","code"])]=random.choice(["1","GBP","a-b","x7","on"])
    at="".join(" %s=%s"%(k,quoteattr(v)) for k,v in attrs.items())
    if d>2 or random.random()<0.4:
        return "<%s%s>%s</%s>"%(nm,at,escape(random.choice(TXT)),nm), True
    kids=[elem(d+1)[0] for _ in range(random.randint(1,3))]
    return "<%s%s>%s</%s>"%(nm,at,"".join(kids),nm), False
def doc(): return "<doc>"+"".join(elem(1)[0] for _ in range(random.randint(1,3)))+"</doc>"
import re
def corrupt(s,ks):
    for k in ks:
        if k=="amp": s=s.replace("&amp;","&",1)
        elif k=="lt": s=s.replace("&lt; ","< ",1)
        elif k=="unquote": s=re.sub(r'(\w+)="([A-Za-z0-9-]+)"',r'\1=\2',s,count=1)
        elif k=="case":
            m=re.search(r'</(\w+)>',s)
            if m: s=s[:m.start()]+"</"+m.group(1).upper()+">"+s[m.end():]
        elif k=="leafclose":
            # drop the end tag of a text-only element
            m=re.search(r'(<(\w+)[^<>]*>[^<>]*)</\2>',s)
            if m: s=s[:m.start()]+m.group(1)+s[m.end():]
        elif k=="fence": s="```xml\n"+s+"\n```"
        elif k=="prose": s="Here is the XML you wanted:\n"+s+"\nLet me know!"
        elif k=="nbsp": s=s.replace("&#160;","&nbsp;",1)
    return s
K=["amp","lt","unquote","case","leafclose","fence","prose"]
out=[]
for i in range(n):
    d=doc(); ks=random.sample(K,random.randint(1,3))
    if "fence" in ks and "prose" in ks: ks.remove("prose")
    out.append({"id":"XG%03d"%i,"in":corrupt(d,ks),"expect":d,"kinds":ks})
for i in range(n//5):
    d=doc(); cut=int(len(d)*random.uniform(0.4,0.9))
    out.append({"id":"XT%03d"%i,"in":d[:cut],"expect":"","kinds":["truncate"]})
open(outf,"w").write("".join(json.dumps(x,ensure_ascii=False)+"\n" for x in out))
print(len(out))
