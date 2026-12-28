import json, random, sys
seed=int(sys.argv[1]); n=int(sys.argv[2]); outf=sys.argv[3]
random.seed(seed)
def x12doc():
    ctl="%09d"%random.randint(1,999999999); gs=str(random.randint(1,9999))
    snd=random.choice(["SENDER","ACME","GLOBEX"]); rcv=random.choice(["RECEIVER","INITECH","UMBRELLA"])
    isa="ISA*00*          *00*          *ZZ*%-15s*ZZ*%-15s*260820*1157*^*00501*%s*0*P*:"%(snd,rcv,ctl)
    segs=[isa,"GS*PO*%s*%s*20260820*1157*%s*X*005010"%(snd,rcv,gs)]
    ntx=random.randint(1,3)
    for t in range(ntx):
        st="%04d"%(t+1)
        body=["BEG*00*SA*PO%d**20260820"%random.randint(1000,9999)]
        for k in range(random.randint(1,5)):
            body.append(random.choice(["REF*IA*%d"%random.randint(1,99999),"PO1*%d*%d*EA*%d.50**VN:AB%d"%(k+1,random.randint(1,9),random.randint(1,99),k),"NTE*ZZ*NOTE%d"%k,"DTM*002*20260901"]))
        segs+=["ST*850*"+st]+body+["SE*%d*%s"%(len(body)+2,st)]
    segs+=["GE*%d*%s"%(ntx,gs),"IEA*1*"+ctl]
    return segs,"~"
def edidoc():
    ref="CTRL%d"%random.randint(1,999)
    segs=["UNB+UNOC:3+SENDER+RECEIVER+260820:1045+"+ref]
    nm=random.randint(1,3)
    for m in range(nm):
        body=["BGM+220+PO%d+9"%random.randint(1000,9999)]
        for k in range(random.randint(1,4)):
            body.append(random.choice(["DTM+137:20260820:102","NAD+BY+%d::91"%random.randint(1000,9999),"FTX+AAI+++Price?'s up?+%d%%"%k,"QTY+21:%d"%random.randint(1,50)]))
        segs+=["UNH+%d+ORDERS:D:96A:UN"%(m+1)]+body+["UNT+%d+%d"%(len(body)+2,m+1)]
    segs+=["UNZ+%d+%s"%(nm,ref)]
    return segs,"'"
def render(segs,term,std):
    s="\n".join(x+term for x in segs)
    if std=="EDIFACT": s="UNA:+.? '\n"+s
    return s
out=[]
for i in range(n):
    std=random.choice(["X12","EDIFACT"])
    segs,term=(x12doc() if std=="X12" else edidoc())
    good=render(segs,term,std)
    ks=random.sample(["count","ref","lines","fence","prose","dropse","isa"] if std=="X12" else ["count","ref","lines","fence","prose","dropse"],random.randint(1,3))
    if "fence" in ks and "prose" in ks: ks.remove("prose")
    b=list(segs)
    for k in ks:
        tr=[j for j,x in enumerate(b) if x[:2] in ("SE","GE") or x[:3] in ("IEA","UNT","UNZ")]
        if k=="count" and tr:
            j=random.choice(tr); p=b[j].split("*" if std=="X12" else "+"); p[1]=str(int(p[1])+random.randint(1,5)); b[j]=("*" if std=="X12" else "+").join(p)
        if k=="ref" and tr:
            j=random.choice(tr); p=b[j].split("*" if std=="X12" else "+"); p[2]=p[2]+"9"; b[j]=("*" if std=="X12" else "+").join(p)
        if k=="dropse":
            se=[j for j,x in enumerate(b) if x.startswith("SE*") or x.startswith("UNT+")]
            if len(se)>1: del b[se[0]]
        if k=="isa" and std=="X12":
            b[0]=b[0].replace("SENDER         ","SENDER").replace("ACME           ","ACME").replace("GLOBEX         ","GLOBEX")
    s=render(b,term,std)
    if "lines" in ks:
        lines=s.split("\n"); s="\n".join([lines[0]]+[l[:-1] if l.endswith(term) else l for l in lines[1:]])
    if "fence" in ks: s="```edi\n"+s+"\n```"
    if "prose" in ks: s="Here is the interchange:\n"+s+"\nThanks."
    out.append({"id":"EG%03d"%i,"in":s,"expect":good,"standard":std,"kinds":ks})
for i in range(n//5):
    std=random.choice(["X12","EDIFACT"])
    segs,term=(x12doc() if std=="X12" else edidoc())
    good=render(segs,term,std)
    keep=random.randint(3,len(segs)-2)
    out.append({"id":"ET%03d"%i,"in":render(segs[:keep],term,std),"expect":good,"standard":std,"kinds":["truncate"],"prefix":keep})
open(outf,"w").write("".join(json.dumps(x)+"\n" for x in out))
print(len(out))
