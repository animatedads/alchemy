"""Independent IEEE binary32/binary64 and callback oracle; never compiles C."""
import random, struct, subprocess
rng=random.Random(20261228)
p=subprocess.Popen(["rexx","union_oracle.rex"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
total=0
def run(src,mode="linux"):
    global total
    p.stdin.write(mode+"\t"+src.encode().hex()+"\n");p.stdin.flush()
    out=p.stdout.readline()
    assert out.rstrip()=="RETURN\t1",(src,out)
    total+=1
def rounded(x,tag):
    return struct.unpack(">"+tag,struct.pack(">"+tag,x))[0]
try:
    for mode,order in [("linux","little"),("32","big"),("64","big")]:
        for tag,t,itype in [("f","float","unsigned int"),("d","double","unsigned long long")]:
            for i in range(20):
                # Exactly representable input values; division is rounded at the target precision.
                a=rounded(rng.randint(-65535,65535)/32,tag)
                b=rounded(rng.randint(1,65535)/64,tag)
                op=rng.choice(["+","-","*","/"])
                r=rounded({"+":lambda:a+b,"-":lambda:a-b,"*":lambda:a*b,"/":lambda:a/b}[op](),tag)
                raw=struct.pack("<"+tag if order=="little" else ">"+tag,r)
                suffix="f" if tag=="f" else ""
                source=f"int main(){{{t} a={a:.17g}{suffix if '.' in format(a,'.17g') else '.0'+suffix},b={b:.17g}{suffix if '.' in format(b,'.17g') else '.0'+suffix};{t} x=a{op}b;unsigned char *p=(unsigned char*)&x;return "+" && ".join(f"p[{j}]=={v}" for j,v in enumerate(raw))+";}"
                run(source,mode)
        for i in range(10):
            data=[rng.randrange(-100,100) for _ in range(6)]; expected=sorted(data)
            source=("#include <stdlib.h>\nint cmp(const void *a,const void *b){int x=*(int*)a,y=*(int*)b;return (x>y)-(x<y);}"
                    "int main(){int a[6]={"+",".join(map(str,data))+"};qsort(a,6,sizeof(int),cmp);return "
                    +" && ".join(f"a[{j}]=={x}" for j,x in enumerate(expected))+";}")
            run(source,mode)
        for i in range(10):
            vals=[rng.randint(-2000,2000) for _ in range(4)]
            source=("#include <stdarg.h>\nint sum(int n,...){va_list a;va_start(a,n);int s=0;for(int i=0;i<n;i++)s+=va_arg(a,int);va_end(a);return s;}"
                    "int main(){return sum(4,"+",".join(map(str,vals))+")=="+str(sum(vals))+";}")
            run(source,mode)
    print(f"GENERATED_NUMERIC {total} cases, 0 failures (seed 20261228; Python struct and integer oracle)")
finally:
    p.stdin.close();p.wait(timeout=10)
