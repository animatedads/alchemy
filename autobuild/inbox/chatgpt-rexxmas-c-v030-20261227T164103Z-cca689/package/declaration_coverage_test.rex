/* Architecture Tom Dyer. Source-only layout/declaration witnesses. */
numeric digits 40
checks=0; e=.CEngine~new
call good 'enum {N=sizeof(long)}; int a[N];int main(){return sizeof(a);}',32,"sizeof in enum constant"
call good 'struct S{char x;int y;};enum {N=sizeof(struct S)};int main(){return N;}',8,"shared padding layout in enum"
call good 'struct S{char x; int a[sizeof(short)];};int main(){return sizeof(struct S);}',12,"sizeof in member extent"
call good 'int main(){int a[2][sizeof(short)];return sizeof(a);}',16,"sizeof in nested array extent"
call good '_Static_assert(sizeof(long)==8,"LP64"); int main(){return 0;}',0,"file assertion"
call good 'struct S{_Static_assert(sizeof(int)==4,"int");char a;long x;};int main(){return sizeof(struct S);}',16,"member assertion"
call good 'int main(){_Static_assert(_Alignof(long)==8,"long");return _Alignof(int[3]);}',4,"block assertion and array alignment"
call good 'int main(){return _Alignof(void*);}',8,"pointer alignment"
call good '#include <stdalign.h>'||"0a"x||'int main(){return alignof(long);}',8,"stdalign header"
call bad 'int f(){_Static_assert(0,"unreachable");return 1;}int main(){return 0;}',"STATIC_ASSERT","never called declaration still checked"
call bad '_Static_assert(1);int main(){return 0;}',"message required","C11 message required"
call bad 'int main(){int x=1;_Static_assert(x,"not constant");return 0;}',"integer constant expression","runtime variable unavailable to declaration check"
call bad 'enum {N=3};int main(){int N=2;_Static_assert(N==3,"shadow");return 0;}',"integer constant expression","shadowed constant not reused"
call bad 'struct S; _Static_assert(sizeof(struct S),"incomplete");int main(){return 0;}',"incomplete struct","incomplete layout"
call bad 'int main(){return _Alignof(void);}',"void object","void alignment rejected"
call bad 'int main(){int x=1;return _Alignof(x);}',"expected type","alignof expression refused"
call good 'int f(const int x){return x+1;}int main(){return f(8);}',9,"const scalar parameter"
call good 'int f(int);int f(int const x){return x;}int main(){return f(6);}',6,"top-level const ignored for function compatibility"
call good 'int f(const int);int f(int x){return ++x;}int main(){return f(6);}',7,"prototype qualifier not copied into body"
call good 'int f(const int x){return x;}int main(){int(*p)(int)=f;return p(5);}',5,"function pointer compatibility"
call bad 'int f(const int x){return ++x;}int main(){return f(1);}',"TYPE_CONST","parameter checked write"
call bad 'int f(const int x){return x=7;}int main(){return f(1);}',"TYPE_CONST","parameter checked assignment"
call bad 'int f(const int *p){return *p;}int main(){return 0;}',"const pointee","pointee remains explicitly unsupported"
call good 'struct S{int a[2];int b;};struct S s={1,2,3};int main(){return s.a[0]+s.a[1]*10+s.b*100;}',321,"flat nested aggregate"
call good 'struct S{int a[2];int b;};struct S s[]={1,2,3,4,5,6,7};int main(){return sizeof(s)+s[2].a[0]+s[2].a[1]+s[2].b;}',43,"inferred aggregate array and trailing zero fill"
call good 'int main(){int a[][2]={1,2,3};return sizeof(a)+a[1][0]+a[1][1];}',19,"inferred matrix flat initializers"
call good 'int main(){int a[2][2]={1,2,3,4};return a[0][1]+a[1][0];}',5,"fixed matrix"
call good 'struct A{int a;};struct B{struct A a;int b;};int main(){struct B b={2,5};return b.a.a+b.b;}',7,"flat nested struct"
call bad 'struct S{int x[2];};struct S s={1,2,3};int main(){return 0;}',"excess flat aggregate","excess scalar refused"
call bad 'int main(){int a[1][2]={1,2,3};return 0;}',"too many initializers","array bounds retained"
call good 'int main(){goto label;{int a[sizeof(int)];label:a[0]=5;return a[0];}}',5,"constant sizeof not VLA"
e~dialect=.CDialect~new("c99")
call bad '_Static_assert(1,"x");int main(){return 0;}',"requires C11","C99 static assertion"
call bad 'int main(){return _Alignof(int);}',"requires C11","C99 alignment"
e~dialect=.CDialect~new("c23")
call good 'static_assert(alignof(int)==4);int main(){return 0;}',0,"C23 assertion without message"
opts=.directory~new; opts["MODE"]="32"; e~dialect=.CDialectAix~new(opts)
call good '_Static_assert(sizeof(long)==4,"ILP32");struct A{char a;long b;};int main(){return sizeof(struct A)+_Alignof(void*);}',12,"AIX32 constant and runtime layout"
opts["MODE"]="64"; e~dialect=.CDialectAix~new(opts)
call good '_Static_assert(sizeof(long)==8,"LP64");struct A{char a;long b;};int main(){return sizeof(struct A)+_Alignof(void*);}',24,"AIX64 constant and runtime layout"
say checks "declaration coverage assertions"
exit 0
good: procedure expose e checks
use arg source,want,label
got=e~run(source)
if got\=want then do; say "FAIL" label got want; exit 1; end
checks+=1; say "PASS" label
return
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
