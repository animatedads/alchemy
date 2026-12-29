"""Independent byte-level union representation oracle; no C compiler."""
import random, subprocess
rng=random.Random(20261227)
p=subprocess.Popen(["rexx","union_oracle.rex"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,
                   stderr=subprocess.PIPE,text=True)
cases=0
def run(source,profile,expected="RETURN"):
    global cases
    mode=profile.get("dialectOptions",{}).get("MODE","linux")
    p.stdin.write(mode+"\t"+source.encode().hex()+"\n");p.stdin.flush()
    raw=p.stdout.readline()
    assert raw,"oracle ended: "+p.stderr.read()
    status,result=raw.rstrip("\n").split("\t",1)
    if expected=="RETURN":
        assert status=="RETURN" and result=="1",(source,profile,raw)
    else:
        assert status=="REFUSE" and expected+":" in result,(source,profile,raw)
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
        # Independent byte oracle for nested, aligned scalar/array/struct views.
        for j in range(40):
            vals=[rng.randrange(2**32) for _ in range(4)]
            raw=bytearray(b"".join(v.to_bytes(4,order) for v in vals))
            off=rng.randrange(16); replacement=rng.randrange(256)
            raw[off]=replacement
            expect=[int.from_bytes(raw[k:k+4],order) for k in range(0,16,4)]
            source=("union U{unsigned int a[2][2];struct S{unsigned int x,y,z,w;} s;unsigned char b[16];};"
                    "int main(){union U u={{{%dU,%dU},{%dU,%dU}}};"%tuple(vals)
                    +f"u.b[{off}]={replacement};union U v=u;"
                    +f"return v.s.x=={expect[0]}U && v.s.y=={expect[1]}U && v.s.z=={expect[2]}U && v.s.w=={expect[3]}U"
                    +f" && &u.a[1][0]==&u.s.z && u.b[{off}]=={replacement};}}")
            run(source,profile)
        for j in range(20):
            a,b,c=(rng.randrange(1,100000) for _ in range(3))
            idx=rng.randrange(2)
            source=("union U{int *a[2];struct S{int *x,*y;} s;};"
                    f"int main(){{int x={a},y={b};struct S s={{&x,&y}};union U u,v;u.s=s;"
                    "memcpy(&v,&u,sizeof v);"
                    +f"*v.a[{idx}]={c};return x=={c if idx==0 else a} && y=={c if idx==1 else b} && v.s.y==&y;}}")
            run(source,profile)
        for j in range(10):
            idx=rng.randrange(2)
            source=("union U{unsigned int a[2];struct S{unsigned int x,y;} s;};"
                    f"int main(){{union U u;u.a[{idx}]=7;return u.s.{'y' if idx==0 else 'x'};}}")
            run(source,profile,"UB_UNINITIALIZED")
        # Independently compute packed byte values in each modeled ABI.
        for j in range(40):
            w=rng.randrange(1,8); z=8-w
            a=rng.randrange(1<<w); b=rng.randrange(1<<z)
            q=rng.randrange(256)
            expect=(a|(b<<w)) if order=="little" else ((a<<z)|b)
            aa=(q&((1<<w)-1)) if order=="little" else q>>z
            bb=q>>w if order=="little" else q&((1<<z)-1)
            source=(f"union U{{struct S{{unsigned a:{w},b:{z};}} s;unsigned char bytes[4];}};"
                    f"int main(){{union U *u=malloc(sizeof *u);u->s.a={a};u->s.b={b};"
                    f"int old=u->bytes[0];u->bytes[0]={q};union U v=*u;free(u);"
                    f"return old=={expect} && v.s.a=={aa} && v.s.b=={bb};}}")
            run(source,profile)
        for j in range(20):
            a,b,c=(rng.randrange(1,100000) for _ in range(3))
            source=("struct S{union{int a,b;};int c;};"
                    f"int main(){{struct S *s=malloc(2*sizeof *s);s[1].a={a};s[1].c={b};"
                    f"s=realloc(s,3*sizeof *s);s[1].b={c};int r=s[1].a=={c} && s[1].c=={b};free(s);return r;}}")
            run(source,profile)
    print(f"GENERATED_UNION {cases} cases, 0 failures (seed 20261227; independent Python byte oracle)")
finally:
    p.stdin.close(); p.wait(timeout=10)
