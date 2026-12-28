/* Source-only floating representation, variadic and callback qualification. */
numeric digits 40
checks=0; e=.CEngine~new
std='#include <stdarg.h>'||"0a"x
math='#include <math.h>'||"0a"x
lib='#include <stdlib.h>'||"0a"x
cmp='int cmp(const void *a,const void *b){int x=*(int*)a,y=*(int*)b;return (x>y)-(x<y);}'
call good 'int main(){float a=1.5f;double b=2.25;return a+b==3.75;}',1,"","mixed float and double"
call good 'int main(){float a=16777217.0f;return a==16777216.0f;}',1,"","binary32 nearest-even conversion"
call good 'int main(){double a=9007199254740993.0;return a==9007199254740992.0;}',1,"","binary64 nearest-even conversion"
call good 'int main(){float a=.5f;double b=2e1;return a*b==10.;}',1,"","decimal literal forms"
call good 'int main(){float x=1.5f;return sizeof x==4 && sizeof(x+1)==4 && sizeof(x+1.)==8;}',1,"","floating expression types"
call good 'int main(){double x=-3.9;int i=x;return i==-3 && (int)3.9==3;}',1,"","truncating integer conversion"
call good 'int main(){double x=0.1+0.2;printf("%.17f",x);return 0;}',0,"0.30000000000000004","exact binary64 formatting"
call good 'int main(){printf("%.2f %.2f",-1.125,1.375);return 0;}',0,"-1.12 1.38","format rounding at exact ties"
call good 'int main(){printf("%+08.2f %#.0f",-1.5,2.0);return 0;}',0,"-0001.50 2.","floating signs padding alternate"
call good 'int main(){double a=-0.0;printf("%f",a);return !a;}',1,"-0.000000","negative zero"
call good 'int main(){union U{float f;unsigned u;};union U u={1.0f};return u.u==0x3f800000U;}',1,"","binary32 union representation"
call good 'int main(){union U{double d;unsigned long long u;};union U u={.u=0x3ff0000000000000ULL};return u.d==1.;}',1,"","binary64 union decode"
call good 'int main(){float x=1.0f;unsigned char *p=(unsigned char*)&x;return p[3]==0x3f&&p[2]==0x80;}',1,"","declared floating byte aliases"
call good 'int main(){double *p=malloc(sizeof *p);*p=2.25;double a=*p;free(p);return a==2.25;}',1,"","heap double read/write"
call good 'int main(){double a=2.25,b;memcpy(&b,&a,sizeof a);return b==a;}',1,"","byte copy floating representation"
call good 'struct S{char a;double b;float c;};int main(){struct S s={1,2.25,3.5f},t=s;return sizeof s==24 && t.b==2.25 && t.c==3.5f;}',1,"","Linux floating aggregate layout and copy"
call good 'double f(double x){return x*2;}int main(){double (*p)(double)=f;return p(1.5)==3.;}',1,"","floating indirect function"
call good 'int main(){union U{float f;unsigned u;};union U u={.u=1};return u.f>0.0f && u.f<1e-44f;}',1,"","binary32 subnormal decode"
call good 'int main(){union U{double d;unsigned long long u;};union U u={.u=1};return u.d>0.0 && u.d<1e-323;}',1,"","binary64 subnormal decode"
call good math||'int main(){return sqrt(2.25)==1.5 && sqrtf(4)==2.0f && fabs(-1.25)==1.25;}',1,"","exact sqrt and absolute value"
call good math||'int main(){return floor(-1.25)==-2 && ceil(-1.25)==-1 && trunc(-1.9)==-1 && round(-1.5)==-2;}',1,"","math integer rounding"
call good math||'int main(){printf("%.6f %.6f %.6f %.6f",sin(2),cos(2),exp(1),log(2));return 0;}',0,"0.909297 -0.416147 2.718282 0.693147","bounded transcendentals"
call bad 'int main(){return (int)1e40;}','UB_FLOAT_CAST',"out of range float cast"
call bad 'int main(){float x=1e39f;return 0;}','FLOAT_RANGE',"float overflow refuses"
call bad 'int main(){double x=0.0;return (int)(1.0/x);}','FLOAT_DIV_ZERO',"division nonfinite refuses"
call bad 'int main(){union U{float f;unsigned u;};union U u={.u=0x7f800000U};return u.f>0;}','FLOAT: nonfinite',"infinity representation refuses"
call bad math||'int main(){return (int)sqrt(-1);}','FLOAT_DOMAIN',"sqrt domain"
call bad 'int main(){double x=1.0;return x&1;}','TYPE: invalid floating',"integer-only operator"
call good std||'int f(int n,...){va_list a,b;va_start(a,n);va_copy(b,a);int s=0;for(int i=0;i<n;i++) s+=va_arg(a,int);s+=va_arg(b,int);va_end(a);va_end(b);return s;}int main(){return f(3,1,2,3);}',7,"","variadic list and independent copy"
call good std||'int f(int n,...){va_list a;va_start(a,n);int x=va_arg(a,int);int y=va_arg(a,int);va_end(a);return x+y;}int main(){char a=2;short b=3;return f(2,a,b);}',5,"","default integer promotions"
call good std||'int f(int n,...){va_list a;va_start(a,n);double d=va_arg(a,double);va_end(a);return d==1.5;}int main(){return f(1,1.5f);}',1,"","default binary32 to binary64 promotion"
call good std||'struct S{int n;};int f(int n,...){va_list a;va_start(a,n);struct S s=va_arg(a,struct S);int *p=va_arg(a,int*);va_end(a);return s.n+*p;}int main(){struct S s={3};int n=4;return f(2,s,&n);}',7,"","aggregate and pointer arguments"
call good std||'int f(int n,...){va_list a;va_start(a,n);int x=va_arg(a,int);va_end(a);return x;}int main(){int (*p)(int,...)=f;return p(1,8);}',8,"","variadic indirect call"
call good std||'int f(int n,...){va_list a;va_start(a,n);int x=va_arg(a,int);if(n>0)x+=f(n-1,2);va_end(a);return x;}int main(){return f(2,3);}',7,"","recursive variadic frames"
call bad std||'int f(int n,...){va_list a;va_start(a,n);return va_arg(a,int);}int main(){return f(0);}','VA_LIST: argument list exhausted',"argument count refusal"
call bad std||'int f(int n,...){va_list a;va_start(a,n);return va_arg(a,long);}int main(){return f(1,2);}','VA_LIST: argument type mismatch',"argument type refusal"
call bad std||'int f(int n,...){va_list a;va_start(a,n);va_end(a);return va_arg(a,int);}int main(){return f(1,2);}','VA_LIST: expired or ended',"use after va_end"
call bad std||'int f(int n,...){va_list a;va_start(a,n);va_start(a,n);return 0;}int main(){return f(0);}','VA_LIST: active cursor',"double start"
call bad std||'int f(int n,...){va_list a,b;va_start(a,n);b=a;return 0;}int main(){return f(0);}','VA_LIST: use va_start',"ordinary cursor assignment refused"
call good lib||cmp||'int main(){int a[5]={4,1,5,2,3};qsort(a,5,sizeof(int),cmp);int k=4;int *p=bsearch(&k,a,5,sizeof(int),cmp);return a[0]==1 && a[4]==5 && p==&a[3];}',1,"","qsort and bsearch guest callbacks"
call good lib||cmp||'int main(){int a[5]={1,2,4,5,7},k=3;return bsearch(&k,a,5,sizeof(int),cmp)==0;}',1,"","bsearch absent"
call good lib||cmp||'int main(){int *a=malloc(3*sizeof(int));a[0]=7;a[1]=1;a[2]=3;qsort(a,3,sizeof(int),cmp);int r=a[0]==1 && a[1]==3 && a[2]==7;free(a);return r;}',1,"","heap sort"
call good lib||'struct S{int k;int *p;};int cmp(const void *a,const void *b){return ((struct S*)a)->k-((struct S*)b)->k;}int main(){int x=3,y=7;struct S a[2]={{2,&x},{1,&y}};qsort(a,2,sizeof(struct S),cmp);return a[0].k==1 && *a[0].p==7 && *a[1].p==3;}',1,"","sort preserves nested pointer provenance"
call bad lib||'int cmp(const void *a,const void *b){*(int*)a=9;return 1;}int main(){int a[2]={2,1};qsort(a,2,sizeof(int),cmp);return 0;}','UB_CALLBACK',"comparator modification refused"
call bad lib||cmp||'int main(){int a[2]={2,1};qsort(a,3,sizeof(int),cmp);return 0;}','UB_BOUNDS',"sort extent refused"
call bad lib||'int cmp(int *a,int *b){return *a-*b;}int main(){int a[2]={2,1};qsort(a,2,sizeof(int),cmp);return 0;}','UB_CALL_TYPE',"incompatible comparator refused"
opts=.directory~new; opts["MODE"]="32"; e~dialect=.CDialectAix~new(opts)
call good 'int main(){float x=1.0f;unsigned char *p=(unsigned char*)&x;return p[0]==0x3f && p[1]==0x80;}',1,"","AIX32 modeled big endian float bytes"
call bad 'struct S{double d;};int main(){return 0;}','ABI_UNSUPPORTED',"AIX floating aggregate refuses"
opts["MODE"]="64"; e~dialect=.CDialectAix~new(opts)
call good 'int main(){double x=1.0;unsigned char *p=(unsigned char*)&x;return p[0]==0x3f && p[1]==0xf0;}',1,"","AIX64 modeled big endian double bytes"
r=.CWorkerRecipe~create(std||'int f(int n,...){va_list a;va_start(a,n);double x=va_arg(a,double);va_end(a);return x==1.25;}int main(){return f(1,1.25);}')
c=.CWorkerRecipe~run(r)
call check c["result"]=1,"worker recipe floating variadic result"
call check .CRecordingEnvelope~freeze(c)==.CRecordingEnvelope~freeze(.CWorkerRecipe~run(r)),"floating and va_list cold recording"
say checks "numeric, variadic and callback assertions"; exit 0
good: procedure expose e checks
use arg s,want,out,label
got=e~run(s)
if got\=want | e~output\==out then do; say "FAIL" label got want e~output out; exit 1; end
checks+=1; say "PASS" label
return
bad: procedure expose e checks
use arg s,want,label
signal on syntax name caught
got=e~run(s)
say "FAIL" label "accepted" got;exit 1
caught:
if pos(want,condition("O")~message)=0 then do; say "FAIL" label condition("O")~message;exit 1; end
checks+=1;say "PASS" label
return
check: procedure expose checks
use arg ok,label
if \ok then do; say "FAIL" label;exit 1;end
checks+=1;say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
