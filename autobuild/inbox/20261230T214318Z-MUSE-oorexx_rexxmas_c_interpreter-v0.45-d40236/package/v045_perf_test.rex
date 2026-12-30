/* v0.45 tests. Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT,
   v0.36 Claude (Fable 5.2), v0.37+ Muse. No external compiler is
   invoked. Performance slice only: exact float arithmetic at the
   digits the operands need instead of a fixed 12000, byte-string
   bitwise operations, plain-scalar/pointer assignment and declared
   -array pointer/index/deref/string reads recording the identical
   rows directly, a second journal value-cache entry and an address
   cache, and struct member cells in field order for copies.
   Steps, audit rows, retained journal bytes, results and refusals
   are pinned to the v0.44 values. */
nl="0a"x
/* exact counts and retained size unchanged (v0.44 pins) */
e=.CEngine~new
src="#include <stdlib.h>"||nl||"int N;int *t;int main(){t=calloc(16,sizeof(int));go(0,0,0);return N;}"||nl
src=src||"int chk(int x,int y){int i;int r;for(r=i=0;i<4;i++){r=r+t[x+4*i];r=r+t[i+4*y];if(x+i<4 & y+i<4)r=r+t[x+i+4*(y+i)];if(x+i<4 & y-i>=0)r=r+t[x+i+4*(y-i)];if(x-i>=0 & y+i<4)r=r+t[x-i+4*(y+i)];if(x-i>=0 & y-i>=0)r=r+t[x-i+4*(y-i)];}return r;}"||nl
src=src||"int go(int n,int x,int y){if(n==4){N++;return 0;}for(;y<4;y++){for(;x<4;x++)if(chk(x,y)==0){t[x+4*y]++;go(n+1,x,y);t[x+4*y]--;}x=0;}return 0;}"
call ck e~run(src)=2,"4-queens heap board result unchanged"
call ck e~steps=201303 & e~auditCount=111446 & e~auditBytes=2126442,"4-queens steps, audit count and retained bytes unchanged"
e=.CEngine~new
call ck e~run("int fib(int n){if(n<2)return n;return fib(n-1)+fib(n-2);}int main(){return fib(20);}")=6765,"fib(20) result unchanged"
call ck e~steps=273638 & e~auditCount=98509 & e~auditBytes=4312840,"fib(20) steps, audit count and retained bytes unchanged"
/* long double arithmetic and formatting, including extremes whose
   exact ratio has thousands of digits */
call out '#include <stdio.h>'||nl||'int main(){long double x=0.1L;printf("%La %.21Le %Lg %Lf\n",x,x,x,x);printf("%La %.21Le\n",1e4932L,1e4932L);printf("%La %.21Le\n",1e-4950L,1e-4950L);printf("%.21Le %.21Le\n",3.40282346638528859812e38L,1.79769313486231570815e308L);return 0;}',"0xc.ccccccccccccccdp-7 1.000000000000000000014e-01 0.1 0.100000"||nl||"0xd.72cb2a95c7ef6cdp+16380 1.000000000000000000006e+4932"||nl||"0x0.000000000000003p-16385 1.093559859564742380759e-4950"||nl||"3.402823466385288598117e+38 1.797693134862315708145e+308"||nl,"long double extreme formatting exact"
call out '#include <stdio.h>'||nl||'int main(){double a=1000.0;double b=999.9999999999999;double c=0.001;double d=0.0001;double e=123456789.123456789;printf("%g %g %g %g %.17g\n",a,b,c,d,e);printf("%e %e %e %e\n",a,c,d,e);long double x=1e19L;printf("%Lg %Le %Lf\n",x,x,x);return 0;}',"1000 1000 0.001 0.0001 123456789.12345679"||nl||"1.000000e+03 1.000000e-03 1.000000e-04 1.234568e+08"||nl||"1e+19 1.000000e+19 10000000000000000000.000000"||nl,"decimal exponent boundaries exact"
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'int main(){printf("%La %La %.21Le\n",strtold("0.1",0),strtold("1e-4950",0),strtold("1e4932",0));long double x;double d;float f;int n=sscanf("0.1 0.1 0.1","%Lf %lf %f",&x,&d,&f);printf("%d %La %a %a\n",n,x,d,(double)f);return 0;}',"0xc.ccccccccccccccdp-7 0x0.000000000000003p-16385 1.000000000000000000006e+4932"||nl||"3 0xc.ccccccccccccccdp-7 0x1.999999999999ap-4 0x1.99999ap-4"||nl,"strtold and scanf long double exact"
e=.CEngine~new
call ck e~run('int main(){long double x=1.5L;int i;for(i=0;i<2000;i++){x=x*1.0000001L+0.25L;x=x-0.25L;}return (int)(x*1000000.0L);}')=1500300,"long double loop result exact"
call ck e~steps=34017 & e~auditCount=14006 & e~auditBytes=1961426,"long double loop steps, audit count and retained bytes unchanged"
call out '#include <stdio.h>'||nl||'int main(){printf("%f %e %g %a\n",0.0,0.0,0.0,0.0);printf("%.0f %.1f %.20f\n",2.5,2.55,0.1);printf("%Lf %Le %Lg %La\n",-0.0L,-0.0L,-0.0L,-0.0L);return 0;}',"0.000000 0.000000e+00 0 0x0p+0"||nl||"2 2.5 0.10000000000000000555"||nl||"-0.000000 -0.000000e+00 -0 -0x0p+0"||nl,"float zero, rounding and negative zero exact"
/* bitwise operations at full width */
e=.CEngine~new
call ck e~run('int main(){unsigned long x=0x123456789abcdef0UL;unsigned long y=0x0fedcba987654321UL;unsigned long a=x&y;unsigned long b=x|y;unsigned long c=x^y;unsigned long d=~x;return (int)(a>>60)+(int)(b>>60)+(int)(c>>60)+(int)(d>>60)+(int)(a&15)+(int)(c&15);}')=17,"64-bit bitwise result exact"
call ck e~steps=51 & e~auditCount=25 & e~auditBytes=6209,"64-bit bitwise steps, audit count and retained bytes unchanged"
call run 'int main(){unsigned char a=0xf0;unsigned char b=0x3c;return (a&b)+(a|b)+(a^b)+(~a&255);}',48+252+204+15,"8-bit bitwise with promotion exact"
call run 'int main(){int a=-12345678;int b=987654;return ((a&b)%1000)+((a|b)%1000)+((a^b)%1000);}',-484,"signed bitwise spot value"
/* declared-array pointer walk, index and string reads */
e=.CEngine~new
call ck e~run('int main(){int a[5]={3,1,4,1,5};int *p=a;int s=0;int i;for(i=0;i<5;i++){s+=*p;p++;}p=a+4;s+=*p+*(p-2);char buf[6]="hello";char *q=buf;int n=0;while(*q){n+=*q;q++;}return s+n%97;}')=70,"pointer walk and char string result exact"
call ck e~steps=155 & e~auditCount=138 & e~auditBytes=23461,"pointer walk steps, audit count and retained bytes unchanged"
call run 'int main(){char s[8]="abcdefg";const char *p=s;int n=0;while(p[n])n++;return n*10+(p[6]-96);}',77,"const char pointer index exact"
call run 'int main(){int a[3][4]={{1,2,3,4},{5,6,7,8},{9,10,11,12}};int (*r)[4]=a;return r[2][3]+a[1][1];}',18,"nested array index exact"
call bad 'int main(){int a[3]={1,2,3};int *p=a+3;return *p;}',"UB_BOUNDS","one-past dereference still refused by name"
call bad 'int main(){int a[3]={1,2,3};int *p=a;return *(p+4);}',"UB_BOUNDS","pointer walk beyond one-past still refused by name"
call bad 'int main(){char s[3];s[0]=97;return s[1];}',"UB_UNINITIALIZED","uninitialized char array read still refused"
/* struct copy by value, member array and long double member */
e=.CEngine~new
call ck e~run('#include <string.h>'||nl||'struct S{char x[7];long double a;int n;};struct S g={"abcdef",31.1L,7};struct S f(struct S s){s.n++;return s;}int main(){struct S t=f(g);return t.n+(int)t.a+t.x[0]+(int)strlen(t.x);}')=142,"struct pass/return copy result exact"
call ck e~steps=28 & e~auditCount=138 & e~auditBytes=31095,"struct copy steps, audit count and retained bytes unchanged"
/* rows identical with no dictionary, on the pointer/struct program */
prog='struct S{char x[7];int n;};int main(){struct S s={"abcdef",3};struct S t=s;char *p=t.x;int a[4]={1,2,3,4};int *q=a;return t.n+p[2]+q[3]+*q;}'
base=.CEngine~new; call ck base~run(prog)=107,"dictionary comparison program result"
baseRows=base~auditEvents
e=.CEngine~new; e~auditDictLimit=0
call ck e~run(prog)=107 & e~auditCount=base~auditCount,"result and audit count identical with auditDictLimit 0"
rows=e~auditEvents; ok=rows~items=baseRows~items
do i=1 to rows~items
  do f=1 to 9
    if rows[i][f]\==baseRows[i][f] then ok=0
  end
end
call ck ok,"every row strict-identical with auditDictLimit 0"
/* refusals unchanged on the fast paths */
call bad 'int main(){int i=2147483647;i++;return i;}',"UB_OVERFLOW","int increment overflow still refused"
call bad 'int main(){long double x=1e4932L;x=x*10.0L;return (int)x;}',"FLOAT_RANGE","long double overflow still refused by name"
call bad 'int main(){int x=1;return x++ + x;}',"UB_UNSEQUENCED","unsequenced conflict still refused with linked events"
call bad 'int main(){unsigned long x=1;return (int)(x<<64);}',"UB_SHIFT","shift count still refused"
e=.CEngine~new
call ck e~stepLimit=4000000 & e~auditLimit=2000000 & e~cellLimit=100000 & e~auditDictLimit=4096,"default budgets unchanged in v0.45"
say "PASS v0.45 performance slice, identical steps, rows, bytes and refusals"
exit 0
::routine run
 use strict arg source,want,msg
 e=.CEngine~new
 signal on syntax name runbad
 got=e~run(source)
 call ck got=want,msg
 return
runbad:
 say "DETAIL" condition("O")~message
 call ck 0,msg
::routine out
 use strict arg source,want,msg
 e=.CEngine~new
 signal on syntax name outbad
 got=e~run(source)
 if e~output\==want then say "DETAIL got" e~output~c2x "want" want~c2x
 call ck got=0 & e~output==want,msg
 return
outbad:
 say "DETAIL" condition("O")~message
 call ck 0,msg
::routine bad
 use strict arg source,reason,msg
 e=.CEngine~new
 signal on syntax name badok
 e~run(source)
 call ck 0,msg
 return
badok:
 c=condition("O")
 if pos(reason,c~message)=0 then say "DETAIL" c~message
 call ck pos(reason,c~message)>0,msg
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
