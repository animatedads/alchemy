/* v0.43 tests. Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT,
   v0.36 Claude (Fable 5.2), v0.37+ Muse. No external compiler is
   invoked; expected values were checked against gcc 13.3 on x86-64
   Linux while the tests were written. 8-queens performance: the heap
   int access path, index evaluation, call/scope dispatch and the
   audit offset index are faster with identical steps, audit rows,
   previous-writer links and refusals. The default budgets are
   unchanged; 00040 still refuses LIMIT_AUDIT by name, sooner. */
nl="0a"x
/* recursion-heavy programs with known results, exact steps and rows */
e=.CEngine~new
call ck e~run("int fib(int n){if(n<2)return n;return fib(n-1)+fib(n-2);}int main(){return fib(20);}")=6765,"fib(20) recursion result"
call ck e~steps=273638 & e~auditCount=98509,"fib(20) step and audit counts unchanged"
call out "int ack(int m,int n){if(m==0)return n+1;if(n==0)return ack(m-1,1);return ack(m-1,ack(m,n-1));}int main(){return ack(2,7);}","17","Ackermann recursion result"
call out "int f(void){return 1;}int main(){int a=f();int s=0;int i;for(i=0;i<3;i++){int (*f)(void)=0;s+=f==0;}return a*10+s;}","13","local function pointer shadows global function in its block"
call out "int x=1;int main(){int s=0;int i;for(i=0;i<3;i++){int x=i+10;s+=x;}return s*10+x;}","331","local variable shadows global in each loop block"
/* 4-queens over a heap int array: the 00040 shape, exact counts */
e=.CEngine~new
src="#include <stdlib.h>"||nl||"int N;"||nl||"int *t;"||nl||"int main(){t=calloc(16,sizeof(int));go(0,0,0);return N;}"||nl
src=src||"int chk(int x,int y){int i;int r;for(r=i=0;i<4;i++){r=r+t[x+4*i];r=r+t[i+4*y];if(x+i<4 & y+i<4)r=r+t[x+i+4*(y+i)];if(x+i<4 & y-i>=0)r=r+t[x+i+4*(y-i)];if(x-i>=0 & y+i<4)r=r+t[x-i+4*(y+i)];if(x-i>=0 & y-i>=0)r=r+t[x-i+4*(y-i)];}return r;}"||nl
src=src||"int go(int n,int x,int y){if(n==4){N++;return 0;}for(;y<4;y++){for(;x<4;x++)if(chk(x,y)==0){t[x+4*y]++;go(n+1,x,y);t[x+4*y]--;}x=0;}return 0;}"||nl
call ck e~run(src)=2,"4-queens heap board result"
call ck e~steps=201303 & e~auditCount=111446,"4-queens step and audit counts unchanged by fast paths"
/* auditRow random, sequential and chunk-boundary access agree */
rows=e~auditEvents
ok=1
do i over .array~of(111446,1,255,256,257,511,512,513,1000,50000,111445,2,3,258,514)
  r=e~auditRow(i)
  do f=1 to 9
    if r[f]\==rows[i][f] then ok=0
  end
end
call ck ok,"auditRow agrees with materialised journal across chunk boundaries"
ok=1
do i=250 to 520
  r=e~auditRow(i)
  if r[1]\=i | r[3]\==rows[i][3] | r[4]\==rows[i][4] then ok=0
end
call ck ok,"auditRow sequential scan agrees across chunk boundaries"
call ck e~auditRow(0)==.nil & e~auditRow(e~auditCount+1)==.nil,"auditRow outside the journal is nil"
/* heap int byte rows and previous-writer links are the general ones */
e=.CEngine~new
call ck e~run("#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));t[3]=7;int x=t[3]+1;free(t);return x;}")=8,"heap int write and read result"
ev=e~auditEvents
call ck ev[20][3]=="WRITE" & ev[20][4]=="heap1[12]" & ev[20][7]=="0<uchar>" & ev[20][8]=="7<uchar>" & ev[20][9]=14,"heap int write records byte 0 row with calloc writer link"
call ck ev[25][3]=="READ" & ev[25][4]=="heap1[12]" & ev[25][8]=="7<uchar>" & ev[25][9]=20,"heap int read records byte 0 row linked to its writer"
call ck ev[28][4]=="heap1[15]" & ev[28][9]=23,"heap int read records byte 3 row linked to its writer"
call ck ev[44][3]=="EXPIRE" & ev[44][4]=="heap1[12]" & ev[44][7]=="7<uchar>" & ev[44][9]=20,"heap byte expiry row linked to its writer"
/* heap int semantics around the fast path */
call out "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));t[1]=-1;t[2]=2147483647;return t[1]==-1 && t[2]==2147483647;}","1","heap int negative and maximum values"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));t[0]=2147483647;t[0]++;return t[0];}","UB_OVERFLOW","heap int increment overflow still refused"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));t[0]=2147483647;return t[0]+1;}","UB_OVERFLOW","heap int addition overflow still refused"
call out "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));unsigned char *b=(unsigned char*)t;b[0]=255;b[1]=1;return t[0];}","511","byte-patched heap int reads back through the general path"
call out "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));t[0]=0x01020304;unsigned char *b=(unsigned char*)t;return b[0]*1000000+b[1]*10000+b[2]*100+b[3];}","4030201","heap int byte order unchanged"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=malloc(sizeof(int));return t[0];}","UB_UNINITIALIZED","uninitialized heap int read refused"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=malloc(sizeof(int));*(char*)t=1;return t[0];}","UB_UNINITIALIZED","partly initialized heap int read refused"
call bad "#include <stdlib.h>"||nl||"int main(){double *d=malloc(sizeof(double));*d=1.5;return *(int*)d;}","UB_EFFECTIVE_TYPE","heap int read through stored double refused"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));return t[4];}","UB_BOUNDS","heap int one-past read refused"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));return t[-1];}","UB_BOUNDS","heap int negative index refused"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));free(t);return t[0];}","UB_DANGLING","expired heap int read refused"
call bad "#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));return t[0]++ + t[0];}","UB_UNSEQUENCED","unsequenced heap int read/write still refused"
call out "#include <stdlib.h>"||nl||"int main(){int a[4]={5,6,7,8};int *p=a;p[2]++;return a[2]*10+p[0];}","85","declared int array index read and increment"
call bad "int main(){int a[4]={5,6,7,8};return a[4];}","UB_BOUNDS","declared int array one-past read refused"
/* a journal row longer than the auditRow window */
longName=copies("a",600)
call bad "int main(){int "||longName||";return "||longName||";}","UB_UNINITIALIZED","long-name uninitialized read refused"
r=longRow(longName)
call ck pos(longName,r[1][4])>0 & r[1][3]=="FAULT","auditRow reads a row longer than its window"
call ck r[2]==r[1][4],"long audit row agrees with materialised journal"
/* named limit refusals still fire, by name, never truncation */
e=.CEngine~new
call ck e~stepLimit=4000000 & e~auditLimit=2000000 & e~cellLimit=100000,"default budgets unchanged in v0.43"
call badLim "int main(){int i=0;while(1){i++;}return i;}","LIMIT_STEPS",1000,0,"runaway program refuses LIMIT_STEPS by name"
call badLim "int main(){int i=0;while(1){i++;}return i;}","LIMIT_AUDIT",0,1000,"runaway program refuses LIMIT_AUDIT by name"
call badLim "int main(){int i;for(i=0;i<100;i++){int x=i;int y=x+1;}return 0;}","LIMIT_MEMORY",0,0,"cell allocation budget refuses LIMIT_MEMORY by name"
say "PASS v0.43 8-queens performance, identical steps and audit rows"
exit 0
::routine out
 use strict arg source,expected,msg
 e=.CEngine~new
 signal on syntax name outbad
 v=e~run(source)
 call ck v=expected,msg
 return
outbad:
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
::routine badLim
 use strict arg source,reason,stepLim,auditLim,msg
 e=.CEngine~new
 if stepLim>0 then e~stepLimit=stepLim
 if auditLim>0 then e~auditLimit=auditLim
 if stepLim=0 & auditLim=0 then e~cellLimit=10
 signal on syntax name badlimok
 e~run(source)
 call ck 0,msg
 return
badlimok:
 c=condition("O")
 if pos(reason,c~message)=0 then say "DETAIL" c~message
 call ck pos(reason,c~message)>0,msg
::routine longRow
 use strict arg name
 e=.CEngine~new
 signal on syntax name longrowbad
 e~run("int main(){int "||name||";return "||name||";}")
 return .array~of(.array~of(0,0,"NONE",""),"")
longrowbad:
 r=e~auditRow(e~auditCount)
 return .array~of(r,e~auditEvents[e~auditCount][4])
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectGnu.cls"
