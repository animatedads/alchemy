"""Independent byte-level union representation oracle; no C compiler."""
import json, random, subprocess
rng=random.Random(20261227)
p=subprocess.Popen(["rexx","bench_api.rex"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                   stderr=subprocess.PIPE,text=True)
n=0; cases=0
def call(op,**kw):
    global n
    n+=1
    p.stdin.write(json.dumps(dict(id=n,op=op,**kw))+"\n");p.stdin.flush()
    raw=p.stdout.readline()
    assert raw,"API ended: "+p.stderr.read()
    r=json.loads(raw)
    assert r["ok"] and r["id"]==n,r
    return r["data"]
def run(source,profile,expected="RETURN"):
    global cases
    call("open",source=source,**profile)
    r=call("finish")
    if expected=="RETURN":
        assert r["status"]=="RETURN" and r["result"]=="1",(source,profile,r)
    else:
        assert r["status"]=="REFUSE" and expected+":" in r["result"],(source,profile,r)
    cases+=1
try:
    for bits,order,profile in [(64,"little",{}),(32,"big",dict(dialect="aix-openxl",dialectOptions={"MODE":"32"})),(64,"big",dict(dialect="aix-openxl",dialectOptions={"MODE":"64"}))]:
        base="union U{unsigned long u;long i;unsigned char b;};"
        for j in range(40):
            v=rng.randrange(1<<bits); b=bytearray(v.to_bytes(bits//8,order))
            pos=rng.randrange(len(b)); replacement=rng.randrange(256)
            old=b[0]; b[pos]=replacement
            result=int.from_bytes(b,order); signed=int.from_bytes(b,order,signed=True)
            signed_literal=f"{signed}L" if signed!=-(1<<(bits-1)) else f"(-{(1<<(bits-1))-1}L-1L)"
            source=base+f"int main(){{union U a;a.u={v}UL;int old=a.b;unsigned char *p=(unsigned char*)&a;p[{pos}]={replacement};union U c=a;return old=={old} && c.u=={result}UL && c.i=={signed_literal} && c.b=={b[0]};}}"
            run(source,profile)
        for j in range(10):
            v=rng.randrange(1<<bits); b=rng.randrange(256)
            source=base+f"int main(){{union U a;a.u={v}UL;a.b={b};return a.u==0;}}"
            run(source,profile,"UB_UNINITIALIZED")
        # Pointer representation is symbolic, not a fabricated native address.
        # Check values and aliases using randomly chosen independent targets.
        for j in range(30):
            a,b,c=(rng.randrange(1,100000) for _ in range(3))
            idx=rng.randrange(2)
            source=("union P{int *p;int *q;};"
                    f"int main(){{int a[2]={{{a},{b}}};union P u={{&a[{idx}]}},v;"
                    "memcpy(&v,&u,sizeof v);"
                    f"int **pp=&v.q;**pp={c};"
                    f"return a[{idx}]=={c} && a[{1-idx}]=={[a,b][1-idx]} && v.p==u.q;}}")
            run(source,profile)
        for j in range(10):
            # Mutating a known pointer representation byte must revoke provenance.
            # Read the byte first, flip exactly one bit, and try the pointer.
            idx=rng.randrange(bits//8)
            source=("union P{int *p;unsigned long n;};"
                    "int main(){int x=9;union P u={&x};unsigned char *b=(unsigned char*)&u;"
                    f"b[{idx}]^=128;return *u.p;}}")
            run(source,profile,"UB_POINTER_REPR")
    print(f"GENERATED_UNION {cases} cases, 0 failures (seed 20261227; independent Python byte oracle)")
finally:
    p.stdin.close(); p.wait(timeout=10)
