/* v0.42 tests. Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT,
   v0.36 Claude (Fable 5.2), v0.37+ Muse. No external compiler is
   invoked; expected values were checked against gcc 13.3 on x86-64
   Linux while the tests were written. Long double input: scanf
   %Lf/%Le/%Lg/%La (with %f float and %lf double) and
   strtof/strtod/strtold/atof, converted exactly from the digit
   string. Step-budget performance: packed audit journal and hot-path
   fast paths with identical steps, events and results. */
nl="0a"x
/* scanf float lengths are scanf lengths: %f float, %lf double, %Lf long double */
call out '#include <stdio.h>'||nl||'int main(){long double x;double d;float f;int n=sscanf("0.1 0.1 0.1","%Lf %lf %f",&x,&d,&f);printf("%d %La %a %a",n,x,d,(double)f);return 0;}',"3 0xc.ccccccccccccccdp-7 0x1.999999999999ap-4 0x1.99999ap-4","sscanf %Lf %lf %f exact values"
call out '#include <stdio.h>'||nl||'int main(){long double x,y,z;int n=sscanf("1.5e2 -0.25 0x1.8p1","%Le %Lg %La",&x,&y,&z);printf("%d %.21Le %.21Le %.21Le",n,x,y,z);return 0;}',"3 1.500000000000000000000e+02 -2.500000000000000000000e-01 3.000000000000000000000e+00","sscanf %Le %Lg %La"
call out '#include <stdio.h>'||nl||'int main(){long double x;int n=sscanf("12345.678","%5Lf",&x);printf("%d %.21Le",n,x);return 0;}',"1 1.234500000000000000000e+04","sscanf field width bounds the subject sequence"
call out '#include <stdio.h>'||nl||'int main(){long double x;int n=sscanf("2.5 3.5","%*Lf %Lf",&x);printf("%d %.21Le",n,x);return 0;}',"1 3.500000000000000000000e+00","sscanf suppressed long double"
call out '#include <stdio.h>'||nl||'int main(){long double x;int n=sscanf("inf 2.5","%*Lf %Lf",&x);printf("%d %.21Le",n,x);return 0;}',"1 2.500000000000000000000e+00","suppressed nonfinite input is consumed, nothing stored"
call out '#include <stdio.h>'||nl||'int main(){double d;int n=sscanf("1e","%lf",&d);printf("%d %g",n,d);n=sscanf(".5","%lf",&d);printf(" %d %g",n,d);n=sscanf("5.","%lf",&d);printf(" %d %g",n,d);n=sscanf("- 7","%lf",&d);printf(" %d",n);return 0;}',"1 1 1 0.5 1 5 0","incomplete exponent, .5, 5., sign-only matching failure"
call bad '#include <stdio.h>'||nl||'int main(){double d;return sscanf("1.5","%Lf",&d);}',"UB_FORMAT","%Lf into double refused"
call bad '#include <stdio.h>'||nl||'int main(){long double x;return sscanf("1.5","%lf",&x);}',"UB_FORMAT","%lf into long double refused"
call bad '#include <stdio.h>'||nl||'int main(){long double x;return sscanf("1e9999","%Lf",&x);}',"UB_CONVERSION_RANGE","scanf long double overflow refused"
call bad '#include <stdio.h>'||nl||'int main(){long double x;return sscanf("inf","%Lf",&x);}',"FLOAT: nonfinite","scanf inf refused by name, nonfinite not modeled"
call bad '#include <stdio.h>'||nl||'int main(){long double x;return sscanf("nan","%Lf",&x);}',"FLOAT: nonfinite","scanf nan refused by name"
call outIn '#include <stdio.h>'||nl||'int main(){long double x;int n=scanf("%Lf",&x);printf("%d %La",n,x);return 0;}',"0.1","1 0xc.ccccccccccccccdp-7","scanf long double from guest stdin"
call outIn '#include <stdio.h>'||nl||'int main(){long double x;printf("%d",scanf("%Lf",&x));return 0;}',"","-1","scanf long double at end of input returns EOF"
/* strtold and family */
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'int main(){char *e;long double x=strtold("  -2.5e2xyz",&e);printf("%.21Le %s",x,e);return 0;}',"-2.500000000000000000000e+02 xyz","strtold value and end pointer"
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'int main(){printf("%La %La %a %a",strtold("0.1",0),strtold("0x1.8p1",0),strtod("0.1",0),(double)strtof("0.1",0));return 0;}',"0xc.ccccccccccccccdp-7 0xcp-2 0x1.999999999999ap-4 0x1.99999ap-4","strtold hex and decimal, strtod, strtof exact"
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'int main(){printf("%La",strtold("1e-4950",0));return 0;}',"0x0.000000000000003p-16385","strtold subnormal long double"
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'#include <errno.h>'||nl||'int main(){errno=0;long double x=strtold("1e-9999",0);printf("%.21Le %d",x,errno);return 0;}',"0.000000000000000000000e+00 34","strtold underflow to zero sets ERANGE"
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'int main(){const char *s="xyz";char *e;long double x=strtold(s,&e);printf("%.21Le %d",x,e==s);return 0;}',"0.000000000000000000000e+00 1","strtold no conversion, end pointer at start"
call out '#include <stdio.h>'||nl||'#include <stdlib.h>'||nl||'int main(){printf("%g %.21Le",atof("2.5"),strtold("1e4932",0));return 0;}',"2.5 1.000000000000000000006e+4932","atof and strtold near long double max"
call bad '#include <stdlib.h>'||nl||'int main(){return (int)strtold("1e9999",0);}',"FLOAT_RANGE","strtold overflow refused, HUGE_VALL not modeled"
call bad '#include <stdlib.h>'||nl||'int main(){return (int)strtold("infinity",0);}',"FLOAT: nonfinite","strtold infinity refused by name"
call out '#include <stdio.h>'||nl||'long double strtold(const char *,char **);int main(){printf("%.21Le",strtold("2.5",0));return 0;}',"2.500000000000000000000e+00","declared strtold prototype links to the modelled function"
/* step-budget performance: same steps, events and answers, faster */
e=.CEngine~new
call ck e~stepLimit=4000000 & e~auditLimit=2000000,"default budgets 4000000 steps, 2000000 audit events (v0.42)"
call ck e~run('int main(){int n;int t;int c;int p;c=0;n=2;while(n<1000){t=2;p=1;while(t*t<=n){if(n%t==0)p=0;t++;}n++;if(p)c++;}return c;}')=168,"primes to 1000 result"
call ck e~steps=320005,"primes to 1000 step count unchanged by fast paths"
call ck e~auditCount=e~auditEvents~items & e~auditEvents[1][3]=="WRITE","packed journal materialises the same rows"
ev=e~auditEvents[e~auditCount]
call ck ev[1]=e~auditCount & e~auditRow(e~auditCount)[3]==ev[3],"auditRow agrees with materialised journal"
call out 'int main(){int *p;{p=&(int){4};}return 0;}','',"compound literal block runs"
call bad 'int main(){int *p;{p=&(int){4};}return *p;}',"UB_DANGLING","compound literal still expires with its block"
call bad 'int main(){int x=1;return x++ + x;}',"UB_UNSEQUENCED","unsequenced read/write still refused"
call out '#include <stdio.h>'||nl||'int main(){int s=0;for(int i=0;i<100;i++){int x=i;s+=x;}printf("%d",s);return 0;}',"4950","block declarations in a loop still scoped per iteration"
say "PASS v0.42 long double scanf and strtold, step-budget performance"
exit 0
::routine out
 use strict arg source,expected,msg
 e=.CEngine~new
 signal on syntax name outbad
 e~run(source)
 call ck e~output==expected,msg
 return
outbad:
 c=condition("O"); say "DETAIL" c~message; call ck 0,msg
::routine outIn
 use strict arg source,input,expected,msg
 e=.CEngine~new; e~input=input
 signal on syntax name outinbad
 e~run(source)
 call ck e~output==expected,msg
 return
outinbad:
 c=condition("O"); say "DETAIL" c~message; call ck 0,msg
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
::requires "CDialectGnu.cls"
