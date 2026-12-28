"""Seeded, source-only independent arithmetic oracle for target long models."""
import json, random, subprocess
rng=random.Random(20261226)
p=subprocess.Popen(["rexx","bench_api.rex"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                   stderr=subprocess.PIPE,text=True)
n=0; cases=0
def call(op, **fields):
    global n
    n+=1
    p.stdin.write(json.dumps({"id":n,"op":op,**fields})+"\n");p.stdin.flush()
    raw=p.stdout.readline()
    assert raw, "API ended: "+p.stderr.read()
    r=json.loads(raw)
    assert r["ok"] and r["id"]==n,r
    return r["data"]
def run(bits,source,reason=None):
    global cases
    call("open",source=source,dialect="aix-openxl",dialectOptions={"MODE":str(bits)})
    r=call("finish")
    if reason:
        assert r["status"]=="REFUSE" and reason+":" in r["result"],(bits,source,r)
    else:
        assert r["status"]=="RETURN" and r["result"]=="1",(bits,source,r)
    cases+=1
def sl(v,bits):
    lo=-(1<<(bits-1))
    if v==lo: return f"(-{(-lo)-1}L-1L)"
    return f"{v}L"
def ul(v): return f"{v}UL"
def div0(a,b):
    return (abs(a)//abs(b))*(-1 if (a<0)!=(b<0) else 1)
try:
    for bits in (32,64):
        mask=(1<<bits)-1; lo=-(1<<(bits-1)); hi=-lo-1
        for op in ("+","-","*","/","%","&","|","^","<<",">>"):
            for j in range(8):
                a=rng.randrange(mask+1);b=rng.randrange(mask+1)
                if op in ("/","%"): b=max(1,b)
                if op in ("<<",">>"): b=rng.randrange(bits)
                v={"+":lambda:a+b,"-":lambda:a-b,"*":lambda:a*b,
                   "/":lambda:a//b,"%":lambda:a%b,"&":lambda:a&b,
                   "|":lambda:a|b,"^":lambda:a^b,"<<":lambda:a<<b,
                   ">>":lambda:a>>b}[op]() & mask
                run(bits,f"int main(){{unsigned long a={ul(a)},b={ul(b)};return (a{op}b)=={ul(v)} && sizeof(a{op}b)=={bits//8};}}")
        for op in ("+","-","*","/","%"):
            pairs=[(lo,-1),(hi,1),(lo,1),(hi,hi)] + [(rng.randint(lo,hi),rng.randint(lo,hi)) for _ in range(8)]
            for a,b in pairs:
                if op in ("/","%") and b==0:b=1
                v={"+":lambda:a+b,"-":lambda:a-b,"*":lambda:a*b,
                   "/":lambda:div0(a,b),"%":lambda:a-div0(a,b)*b}[op]()
                invalid=not lo<=v<=hi or (op in ("/","%") and a==lo and b==-1)
                decl=f"long a={sl(a,bits)},b={sl(b,bits)};"
                if invalid:
                    run(bits,f"int main(){{{decl}long r=a{op}b;return 0;}}","UB_OVERFLOW")
                else:
                    run(bits,f"int main(){{{decl}return (a{op}b)=={sl(v,bits)} && sizeof(a{op}b)=={bits//8};}}")
        for j in range(16):
            a=rng.randint(-2147483648,2147483647);b=rng.randrange(1<<32)
            if bits==32:v=(a+b)&mask;expected=ul(v)
            else:v=a+b;expected=sl(v,bits)
            run(bits,f"int main(){{long a={sl(a,bits)};unsigned int b={b}U;return a+b=={expected};}}")
        for j in range(12):
            a=rng.randrange(mask+1); packed=a.to_bytes(bits//8,"big")
            expr=" && ".join(f"p[{i}]=={v}" for i,v in enumerate(packed))
            run(bits,f"int main(){{unsigned long a={ul(a)};unsigned char *p=(unsigned char*)&a;return {expr};}}")
    for bits in (32,64):
        expected=18<<(bits-8)
        src=("void patch(unsigned char *p){\n"
             "p[0]=18;\n}\nint main(){\nunsigned long x=0;\n"
             "patch((unsigned char*)&x);\n"
             f"return x=={expected}UL;\n}}")
        call("open",source=src,dialect="aix-openxl",dialectOptions={"MODE":str(bits)})
        assert call("finish")["result"]=="1"
        audit=call("inspect",field="audit",count=500)["rows"]
        writer=next(e for e in audit if e[2]=="WRITE" and ".byte[0]" in e[3] and e[4].startswith("patch#"))
        reader=next(e for e in audit if e[2]=="READ" and e[3]==writer[3] and e[8]==writer[0])
        assert writer[5]=="2" and reader[5]=="7",(writer,reader)
        why=call("why",event=int(reader[0]))["rows"]
        assert why[1]==writer
        call("rewind",step=int(reader[1]))
        assert call("finish")["result"]=="1"
        assert call("why",event=int(reader[0]))["rows"]==why
        cases+=1
    print(f"GENERATED_AIX {cases} cases, 0 failures (seed 20261226; independent integer oracle)")
finally:
    p.stdin.close();p.wait(timeout=15)
    assert p.returncode==0,p.stderr.read()
