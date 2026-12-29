/* Architecture Tom Dyer; independent source-only declaration/initializer tests. */
numeric digits 40
e=.CEngine~new; checks=0
stdio="#include <stdio.h>"||"0a"x
wchar="#include <wchar.h>"||"0a"x
call good 'struct A{int x,y;};struct B{int a;union{int b,c;};struct A d;};struct B b={1,2,{3,4}};int main(){return b.a+b.c+b.d.y;}',7,"","mixed nested union and brace boundary"
call good 'struct A{int x,y;};struct B{int a;struct A b;int c;};int main(){int x=2;struct B b={1,x,x+1,4};return b.a+b.b.x+b.b.y+b.c;}',10,"","runtime flat initialization"
call good 'struct A{int x,y;};struct B{struct A a;int b;};int main(){struct A a={2,3};struct B b={a,4};return b.a.x+b.a.y+b.b;}',9,"","whole struct expression consumes one element"
call good 'struct A{int x,y;};int main(){int x=2;struct A a[]={1,x,{3,4},5,6};return sizeof a==24 && a[1].y==4 && a[2].x==5;}',1,"","inferred mixed struct array"
call good 'struct A{int x,y;};int main(){struct A s={3,4};struct A a[]={s,5,6};return sizeof a==16 && a[0].y==4 && a[1].x==5;}',1,"","inferred whole struct and flat values"
call good 'int main(){int a[][2]={{1},2,3};return sizeof a==16 && a[0][1]==0&&a[1][1]==3;}',1,"","mixed matrix grouping"
call good 'struct A{char s[4];int n;};struct B{struct A a;int n;};int main(){struct B b={"ab",3,4};return b.a.s[1]==98&&b.a.s[2]==0&&b.a.n==3&&b.n==4;}',1,"","string subobject occupies one slot"
call good 'struct A{int a[2];int x;};int main(){int i=0;struct A a={++i,++i,++i};return i==3&&a.a[0]==1&&a.a[1]==2&&a.x==3;}',1,"","initializer expressions evaluated exactly once"
call good 'struct A{int a,b;};int main(){struct A a={1,2};struct A b={a.a};return b.b;}',0,"","trailing implicit zero"
call bad 'struct A{int a[2];};int main(){int x=1;struct A a={x,2,3};return 0;}',"too many struct initializers","excess runtime aggregate refusal"
call bad 'int main(){int a[1][2]={{1,2},3};return 0;}',"too many initializers","excess mixed matrix"
call good 'int sum(const int *p){return p[0]+p[1];}int main(){int a[2]={4,5};const int *p=a;return sum(p);}',9,"","qualified guest parameter"
call good 'int sum(const int p[2]){return p[0]+p[1];}int main(){int a[2]={4,5};return sum(a);}',9,"","qualified array decay"
call good 'int main(){const int x=7;const int *p=&x;return *p;}',7,"","address of actual const scalar"
call good 'int main(){int x=8;const int *p=&x;*(int*)p=5;return x;}',5,"","explicit cast to mutable actual object"
call good 'int main(){int a[3]={1,2,3};const int *p=a;return (p+2)-a==2 && *(p+1)==2;}',1,"","qualified pointer arithmetic"
call good 'int main(){int x=2;const void *v=&x;const int *p=v;return *p;}',2,"","const void conversion"
call good 'int main(){int x=3;int *p=&x;const int *q=p;return *(0?p:q);}',3,"","conditional composite pointer qualification"
call good 'int main(){int x=4;const int *const p=&x;return *p;}',4,"","const pointer to const scalar"
call good 'int main(){int x=5;int *const p=&x;*p=7;return x;}',7,"","const pointer object not const pointee"
call good 'int f(const char *p){return strlen(p);}int main(){return f("abc");}',3,"","const character view library read"
call good 'int f(const int *p){return *p;}int main(){int x=6;int(*p)(const int*)=f;return p(&x);}',6,"","qualified indirect signature"
call good 'int f(int *const p){return *p;}int f(int*);int main(){int x=6;return f(&x);}',6,"","top-level parameter const compatibility"
call bad 'int main(){int x=1;const int *p=&x;*p=2;return 0;}',"TYPE_CONST","write through const view"
call bad 'int main(){int x=1;const int *p=&x;++*p;return 0;}',"TYPE_CONST","increment through const view"
call bad 'int main(){int x=1;const int *p=&x;int *q=p;return 0;}',"TYPE_CONST","implicit const drop"
call bad 'int main(){const int x=1;int *p=(int*)&x;*p=2;return 0;}',"TYPE_CONST","actual const survives explicit cast"
call bad 'int main(){int x=1;int *const p=&x;p=0;return 0;}',"TYPE_CONST","const pointer assignment"
call bad 'int main(){int x=1;const int *p=&x;memset(p,0,4);return 0;}',"TYPE_CONST","const byte destination"
call bad 'int main(){int x=1,y=2;const int *p=&x;memcpy(p,&y,4);return 0;}',"TYPE_CONST","const copy destination"
call bad 'int main(){int *x=malloc(4);const int *p=x;free(p);return 0;}',"TYPE_CONST","const pointer free refused"
call good 'int f(int a[static 2]){return a[1];}int main(){int a[2]={4,7};return f(a);}',7,"","parameter static bound"
call bad 'int f(int a[static 2]){return a[0];}int main(){int a[1]={4};return f(a);}',"UB_BOUNDS","array contract enforces minimum even without access"
call bad 'int f(int a[static 2]);int f(int *a){return a[0];}int main(){int a[1]={4};return f(a);}',"UB_BOUNDS","prototype minimum preserved"
call good 'int f(int a[const 2]){a[1]=7;return a[1];}int main(){int a[2]={1,2};return f(a);}',7,"","array qualifier applies to pointer"
call bad 'int f(int a[const 2]){a=0;return 0;}int main(){int a[2]={1,2};return f(a);}',"TYPE_CONST","const array parameter pointer not assignable"
call good 'int f(int a[volatile 2]){a[1]=7;return a[1];}int main(){int a[2]={1,2};return f(a);}',7,"","volatile pointer parameter with audited access"
call bad 'int f(int *restrict a){return *a;}int main(){int x=1;return f(&x);}',"restrict or VLA","restrict definition fail closed"
call good 'int f(int x){return x+1;}int (*g(int x))(int){if(x)return f;return 0;}int main(){return g(1)(6);}',7,"","function returning function pointer"
call good 'int f(int x){return x+1;}int (*g(int x))(int){return f;}int main(){int (*(*p)(int))(int)=g;return p(1)(6);}',7,"","nested indirect result signature"
call bad 'int f(int x){return x;}int (*g(int x))(int){return 0;}int main(){return g(0)(1);}',"UB_NULL_CALL","null returned function pointer"
call good 'int main(){int i=0;return _Generic(i++,int:i,default:9)==0&&i==0;}',1,"","generic control never evaluated"
call good 'int main(){int i;return _Generic(i,int:7,default:8);}',7,"","generic uninitialized controlling object not read"
call good 'int main(){int x=1;_Generic(x,int:x,default:x)=8;return x;}',8,"","generic lvalue"
call good 'int f(int x){return x+3;}int main(){return _Generic(0,int:f,default:0)(4);}',7,"","generic chosen function"
call good 'int main(){const int x=2;const int *p=&x;return _Generic(x,int:1,const int:0)&&_Generic(p,const int*:1,int*:0);}',1,"","generic controlling lvalue qualification"
call good 'int main(){int a[4];return _Generic(a,int*:5,int[4]:2);}',5,"","generic array decay"
call good 'int main(){return _Generic(1,int:6,default:1/0);}',6,"","generic unchosen division not evaluated"
call bad 'int main(){return _Generic(1,int:1,signed int:2);}',"GENERIC: duplicate","duplicate compatible generic types"
call bad 'int main(){return _Generic(1,long:2);}',"GENERIC: no compatible","no match refusal"
call good stdio||'int main(){int(*f)(FILE*,const char*,...)=fprintf;return f(stdout,"%s %d","abc",7);}',5,"abc 7","indirect fprintf stdout"
call good stdio||'int main(){FILE *f=fopen("a","w+");int n=fprintf(f,"%d",42);rewind(f);int x=fgetc(f);fclose(f);return n==2&&x==52;}',1,"","formatted output to virtual file"
call bad stdio||'int main(){FILE *f=fopen("a","w");fclose(f);return fprintf(f,"x");}',"UB_STREAM_CLOSED","closed formatted stream refusal"
call bad stdio||'int main(){return fprintf(stdin,"x");}',"API_STREAM","input stream unsupported as output"
call good wchar||'int main(){wchar_t s[]=L"A\u4F60\U0001F600";return sizeof s==16&&s[0]==65&&s[1]==20320&&s[2]==128512&&s[3]==0;}',1,"","wide code points and terminating zero"
call good wchar||'int main(){wchar_t s[2]=L"ab";return s[0]==97&&s[1]==98;}',1,"","exact size may omit wide terminator"
call good wchar||'int main(){wchar_t *p=L"ab" L"c";return p[2]==99&&p[3]==0;}',1,"","adjacent wide literals"
call good wchar||'int main(){return L''\u20AC''==8364 && sizeof(L"abc")==16;}',1,"","wide character constant and sizeof"
call good wchar||'struct S{wchar_t a[3];int b;};int main(){struct S s={L"ab",4};return s.a[1]==98&&s.a[2]==0&&s.b==4;}',1,"","wide aggregate member"
call bad wchar||'int main(){wchar_t *p=L"abc";p[0]=1;return 0;}',"UB_READONLY","wide literal read-only"
call bad wchar||'int main(){wchar_t s[1]=L"ab";return 0;}',"too many initializers","wide initializer extent"
call bad wchar||'int main(){return L''\uD800'';}',"surrogate","surrogate refused"
opts=.directory~new; opts["MODE"]="32"; e~dialect=.CDialectAix~new(opts)
call good 'int main(){int a[2]={2,7};const int *p=a;return _Generic(p,const int*:p[1],default:0);}',7,"","AIX32 qualifier and generic semantics"
call bad wchar||'int main(){return L''a'';}',"ABI_UNSUPPORTED","AIX wide encoding not invented"
opts["MODE"]="64"; e~dialect=.CDialectAix~new(opts)
call good 'int f(const int *p){return *p;}int main(){int x=9;return f(&x);}',9,"","AIX64 qualified pointer"
say checks "semantic coverage assertions"
exit 0
good: procedure expose e checks
use arg source,want,out,label
signal on syntax name failed
got=e~run(source)
if got\=want | e~output\==out then do; say "FAIL" label got want c2x(e~output) c2x(out); exit 1; end
checks+=1; say "PASS" label
return
failed:
say "FAIL" label condition("O")~message; exit 1
bad: procedure expose e checks
use arg source,want,label
signal on syntax name caught
a=e~run(source)
say "FAIL" label "accepted" a; exit 1
caught:
if pos(want,condition("O")~message)=0 then do; say "FAIL" label condition("O")~message; exit 1; end
checks+=1; say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
