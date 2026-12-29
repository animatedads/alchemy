"""Independent arithmetic, shape and Unicode scalar oracle. No C compiler."""
import random, subprocess
rng=random.Random(20261229)
p=subprocess.Popen(["rexx","union_oracle.rex"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
total=0
def run(src, mode="linux"):
    global total
    p.stdin.write(mode+"\t"+src.encode("utf-8").hex()+"\n");p.stdin.flush()
    out=p.stdout.readline()
    assert out.rstrip()=="RETURN\t1",(mode,src,out)
    total+=1
try:
    for mode in ("linux","32","64"):
        for i in range(30):
            a,b,c,d,e=[rng.randrange(1,1000) for _ in range(5)]
            run("struct S{int a[2];int b;};struct T{int x;struct S s;int y;};"
                f"int main(){{int x={b};struct T t={{{a},x,{c},{{{d}}},{e}}};"
                f"return t.x=={a}&&t.s.a[0]=={b}&&t.s.a[1]=={c}&&t.s.b=={d}&&t.y=={e};}}",mode)
        for i in range(30):
            a,b,c=[rng.randrange(1,1000) for _ in range(3)]
            run(f"int f(const int a[static 3]){{return a[0]+a[1]+a[2];}}int main(){{int a[3]={{{a},{b},{c}}};"
                f"const int *p=a;return _Generic(p,const int*:f(p),default:0)=={a+b+c}&&p+2-a==2;}}",mode)
        for i in range(15):
            a,b=[rng.randrange(1,1000) for _ in range(2)]
            run(f"int add(int x){{return x+{a};}}int (*factory(int n))(int){{return add;}}"
                f"int main(){{int (*(*p)(int))(int)=factory;return p(0)({b})=={a+b};}}",mode)
    for _ in range(30):
        scalars=[rng.choice([rng.randrange(32,127),rng.randrange(0x100,0xD800),rng.randrange(0xE000,0x10000),rng.randrange(0x10000,0x110000)]) for _ in range(6)]
        # Universal-escape forms avoid literal quoting, raw UTF-8 witnesses
        # use non-ASCII scalars only. Python independently provides ord().
        escaped="".join("\\U%08X"%x for x in scalars)
        raw="".join(chr(x) if x>127 else "\\u%04X"%x for x in scalars)
        run('#include <wchar.h>\nint main(){wchar_t a[]=L"'+escaped+'";wchar_t b[]=L"'+raw+'";return sizeof(a)==28&&sizeof(b)==28&&'+
            "&&".join(f"a[{j}]=={x}&&b[{j}]=={x}" for j,x in enumerate(scalars))+"&&a[6]==0&&b[6]==0;}")
    print(f"GENERATED_SEMANTIC {total} cases, 0 failures (seed 20261229; Python integer, shape and Unicode oracle)")
finally:
    p.stdin.close();p.wait(timeout=10)
