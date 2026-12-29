/* v0.40 tests. Architecture: Tom Dyer. C v0.1-v0.35 Luna/ChatGPT,
   v0.36 Claude Fable, v0.37+ Muse. No external compiler is invoked;
   expected values were checked against gcc 13.3 on x86-64 Linux while
   the tests were written. */
nl="0a"x
iso=.CDialect~new; g=.CDialectGnu~new
/* abstract and parenthesised declarators (c-testsuite 00209) */
call run iso,'int f(int g(int),int x){return g(x);}int h(int x){return x+1;}int main(){return f(h,41);}',42,"abstract function parameter adjusts to pointer"
call run iso,'int f(int (int),int);int h(int x){return x+1;}int f(int g(int),int x){return g(x);}int main(){return f(h,41);}',42,"typedef-less abstract parameter types agree"
call run iso,'int main(){int a[3]={1,2,3};int (*p)[3]=&a;return (*p)[2]*10+(sizeof(int*[3])==24);}',31,"pointer to whole array and sizeof array of pointers"
call run iso,'typedef int F(int);typedef int A[3];int h(int x){return x*2;}int main(){F*p=h;A a={1,2,3};return p(10)+a[2];}',23,"function and array typedefs"
call run iso,'int f(int a[4],int b){return a[3]+b;}int main(){int a[4]={0,0,0,7};return f(a,1);}',8,"array parameter decay"
call run iso,'int main(){return sizeof(int(*)(void))==8&&_Alignof(int(*)[3])==8&&sizeof(int(*[4])(int))==32;}',1,"sizeof and alignof abstract declarators"
call reject iso,'int main(){return sizeof(int(int));}',"TYPE: sizeof or alignof a function type","sizeof a function type refused by name"
call run iso,'int (f)(int x){return x+1;}int main(){int (y)=41;return f(y);}',42,"parenthesised declarators"
call run g,'enum E;int f1(int(),int);int f1(int g(),int x){return g()+x;}int h(void){return 40;}int main(){enum E*p=0;return f1(h,2)+(p==0);}',43,"00209 pattern in GNU flavour"
call reject iso,'enum E;int main(){enum E*p=0;return p==0;}',"PARSE","forward enum still refused in ISO flavour"
/* _Alignas */
call run iso,'_Alignas(16) int x;int main(){_Alignas(8) int y=3;return y;}',3,"_Alignas on objects"
call reject iso,'struct S{char c;_Alignas(16) int i;};int main(){return sizeof(struct S);}',"ALIGNAS: member alignment above natural","member _Alignas above natural refused by name"
/* packed struct and union (00210), GNU only */
call run g,'struct __attribute__((packed)) P{char c;int i;};int main(){struct P p;p.c=1;p.i=0x01020304;unsigned char*q=(unsigned char*)&p;return sizeof(struct P)==5&&_Alignof(struct P)==1&&q[1]==4&&q[4]==1&&p.i==0x01020304;}',1,"packed struct layout and bytes"
call run g,'typedef union U{int i;char c[5];} __attribute__((packed)) U;int main(){return sizeof(U)==5&&_Alignof(U)==1;}',1,"packed union after the closing brace"
call run g,'struct __attribute__((packed)) P{unsigned a:3;unsigned b:5;char c;};int main(){struct P p;p.a=5;p.b=17;p.c=9;return sizeof(struct P)==2&&p.a==5&&p.b==17&&p.c==9;}',1,"packed bitfields are contiguous"
call run g,'struct __attribute__((packed)) P{char c;int i;};struct F{char c;struct P a;char d;};int main(){struct F f;f.c=1;f.a.i=0x01020304;f.d=2;unsigned char*q=(unsigned char*)&f;return sizeof(struct F)==7&&q[2]==4&&q[6]==2;}',1,"nested packed struct"
call run g,'#include <stdlib.h>'||nl||'struct __attribute__((packed)) P{char c;int i;};int main(){struct P*p=malloc(sizeof(struct P));p->c=1;p->i=0x01020304;int ok=p->i==0x01020304&&((unsigned char*)p)[1]==4;free(p);return ok;}',1,"packed struct on the heap, unaligned member"
call reject iso,'struct __attribute__((packed)) P{char c;int i;};int main(){return sizeof(struct P);}',"PARSE","packed refused in ISO flavour"
call reject .CDialectGnu~new("c17","packed-struct"),'struct __attribute__((packed)) P{char c;int i;};int main(){return sizeof(struct P);}',"GNU attribute packed not modeled","packed refused when the extension is left out"
call reject g,'struct P{char c;int i __attribute__((packed));};int main(){return sizeof(struct P);}',"GNU packed member attribute not modeled","member-level packed refused by name"
/* empty struct (00216), GNU only */
call run g,'struct E{};struct C{char a;struct E e;char b;};int main(){struct C c;c.a=1;c.b=2;struct E arr[3];return sizeof(struct E)==0&&_Alignof(struct E)==1&&sizeof(struct C)==2&&sizeof(arr)==0&&c.a+c.b==3;}',1,"empty struct, member and array"
call run g,'struct E{};int f(struct E e){return 7;}int main(){struct E e;struct E h=e;return f(h);}',7,"empty struct assignment and parameter"
call run g,'struct E{};struct C{char a;struct E e;char b;};int main(){struct C c={1,(struct E){},2};return c.a+c.b+sizeof(struct C);}',5,"empty struct compound literal in initializer"
call reject iso,'struct E{};int main(){return sizeof(struct E);}',"empty struct not modeled","empty struct refused in ISO flavour"
call reject .CDialectGnu~new("c17","empty-struct"),'struct E{};int main(){return sizeof(struct E);}',"empty struct not modeled","empty struct refused when the extension is left out"
/* function pointer through void * (00210), GNU only */
call run g,'int f(void){return 42;}int main(){void*p=&f;return ((int(*)(void))p)();}',42,"function pointer through void star"
call run g,'int f(void){return 42;}struct W{void*func;};struct W w={f};int main(){int(*p)(void)=w.func;return p();}',42,"function pointer stored in a void star member"
call reject iso,'int f(void){return 42;}int main(){void*p=&f;return ((int(*)(void))p)();}',"TYPE:","function pointer to void star refused in ISO flavour"
call reject g,'int f(int x){return x;}int main(){void*p=&f;return ((int(*)(void))p)();}',"UB_CALL_TYPE","wrong signature after void star refused at the call"
/* flexible and zero-length members, range designators (00216), GNU only */
call run g,'struct S{int a;int r[];};struct S h={1,{2,3}};int main(){return h.r[0]+h.r[1]+sizeof(struct S);}',9,"flexible array member declaration and initialization"
call run g,'struct A{int i;int j;int k;int l;};struct C{struct A a;int r[0];};struct D{struct A a;int r[];};int main(){struct C c={.a.j=5};struct D d={.a.j=5};return (sizeof(struct C)==16)+(sizeof(struct D)==16)+c.a.j+d.a.j;}',12,"zero-length and flexible members, designator chain"
call reject iso,'struct S{int a;int r[];};int main(){return sizeof(struct S);}',"flexible array member not modeled","flexible member refused in ISO flavour"
call run g,'int main(){int a[6]={[1 ... 3]=9,[2]=7};return a[0]+a[1]+a[2]+a[3]+a[4];}',25,"range designator with a later override"
call reject iso,'int main(){int a[4]={[0 ... 2]=9};return a[1];}',"GNU range designator not modeled","range designator refused in ISO flavour"
/* long double: 80-bit extended value, 16-byte object (00204) */
call run iso,'int main(){long double x=0.1L;return sizeof(long double)==16&&_Alignof(long double)==16&&x+0.2L==0.3L;}',1,"long double size, alignment and arithmetic"
call run iso,'struct S{char c;long double x;char d;};int main(){struct S s;s.c=1;s.x=1.5L;s.d=2;return sizeof(struct S)==48&&s.x==1.5L&&s.c+s.d==3;}',1,"long double struct member layout"
call run iso,'int main(){long double x=1.0L;unsigned char*p=(unsigned char*)&x;return p[7]==128&&p[8]==255&&p[9]==63&&p[15]==0;}',1,"long double x87 byte representation"
call run iso,'#include <stdarg.h>'||nl||'long double f(int n,...){va_list ap;va_start(ap,n);long double x=va_arg(ap,long double);va_end(ap);return x;}'||nl||'int main(){return f(1,2.5L)==2.5L;}',1,"long double through variadic arguments"
call run iso,'#include <math.h>'||nl||'int main(){return fabsl(-2.5L)==2.5L&&sqrtl(4.0L)==2.0L&&floorl(2.7L)==2.0L;}',1,"long double math suffixes"
call run iso,'#include <float.h>'||nl||'int main(){return FLT_RADIX==2&&LDBL_MANT_DIG==64&&LDBL_MAX_EXP==16384&&LDBL_MIN_EXP==-16381&&DECIMAL_DIG==21;}',1,"float.h long double constants"
call out iso,'#include <stdio.h>'||nl||'int main(){printf("%.1Lf %Lg %Le %La",2.5L,100000.0L,12345.678L,0.1L);return 0;}',"2.5 100000 1.234568e+04 0xc.ccccccccccccccdp-7","printf Lf Lg Le La"
call out iso,'#include <stdio.h>'||nl||'int main(){printf("%.0Lf %#Lg %La %La",2.5L,100000.0L,1.5L,1.0L);return 0;}',"2 100000. 0xcp-3 0x8p-3","printf long double rounding and alternate form"
call reject iso,'#include <stdio.h>'||nl||'int main(){printf("%Lf",2.5);return 0;}',"UB_FORMAT: long double argument required","percent Lf with a double refused"
call reject iso,'#include <stdio.h>'||nl||'int main(){printf("%f",2.5L);return 0;}',"UB_FORMAT: long double argument needs L length","percent f with a long double refused"
/* const through array-parameter decay and _Generic: the v0.37 generated
   semantic case that failed Autobuild, at its cause. const int a[static 3]
   adjusts to const int *, not int * const. */
call run iso,'int f(const int a[static 3]){return a[0]+a[1]+a[2];}int main(){int a[3]={646,305,788};const int *p=a;return _Generic(p,const int*:f(p),default:0)==1739&&p+2-a==2;}',1,"const array parameter decay through _Generic (v0.37 generated case)"
call run iso,'int f(const int a[]){return a[1];}int main(){const int a[2]={1,2};return f(a);}',2,"const array parameter without a bound"
call run iso,'int f(int a[const 3]){return a[0];}int main(){int a[3]={7,2,3};return f(a);}',7,"const inside the brackets qualifies the pointer"
call run iso,'void f(void){}typedef void(*fp)(void);const fp t[2]={f,f};int main(){return sizeof(t)==16&&t[0]==f;}',1,"const array of function pointers, sizeof the array"
say "PASS v0.40 abstract declarators, packed and empty structs, long double, const decay"
exit 0
::routine run
 use strict arg f,source,expected,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg f,source,reason,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="REFUSE" | pos(reason,c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason,c["result"])>0,msg
::routine out
 use strict arg f,source,expected,msg
 e=.CEngine~new; e~dialect=f
 signal on syntax name outbad
 e~run(source)
 call ck e~output==expected,msg
 return
outbad:
 c=condition("O"); say "DETAIL" c~message; call ck 0,msg
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectGnu.cls"
