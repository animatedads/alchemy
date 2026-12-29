/* Direct source-only regression; no native compiler or third-party source. */
count=0; failures=0
call good "typedef struct {int x;int y;} Pair; int main(){Pair p={2,3};return p.x+p.y;}",5,"","anonymous typedef"
call good "struct T; typedef struct T T; struct T{int v;T *next;};int main(){T a={3,0};T b={4,&a};return b.next->v+b.v;}",7,"","forward and self referential tag"
call good "struct T{int v;};int main(){struct T a={4};{struct T{int w;} b={7};a.v+=b.w;}return a.v;}",11,"","tag shadow restores outer identity"
call good "int main(){struct T{int a;};struct T x={5};{struct T y={9};x.a+=y.a;}return x.a;}",14,"","block type declaration"
call good "struct {struct {int v;} n;} s={{8}};int main(){return s.n.v;}",8,"","nested anonymous type"
call good "struct T{int a; int b;int c;};int main(){struct T x={.b=3,4};return x.a+x.b+x.c;}",7,"","member designator cursor and zero fill"
call good "int a[]={[4]=7,[0]=2,3};int main(){return sizeof(a)==20 && a[0]==2 && a[1]==3 && a[2]==0 && a[4]==7;}",1,"","inferred sparse array"
call good "struct T{int a;int b;};int main(){struct T v[3]={[2]={.b=3},[0]={.a=4}};return v[0].a+v[1].a+v[2].b;}",7,"","nested array/member designators"
call good "int x; int x=7; int x; int main(){return x;}",7,"","tentative declarations share cell"
call good "int x,x=6,x;int main(){return x;}",6,"","same declaration tentative merge"
call good "extern int x;int x;int main(){return x;}",0,"","extern resolved by tentative"
call good "extern int unused;int main(){return 0;}",0,"","unreferenced extern no storage"
call good "extern int x=8;int main(){return x;}",8,"","extern initialized definition"
call bad "int x=1;int x=2;int main(){return x;}","duplicate initialized definition"
call bad "int x;long x;int main(){return 0;}","conflicting object declaration"
call bad "extern int missing;int main(){return missing;}","NAME"
call bad "struct T;struct T x;int main(){return 0;}","incomplete struct object"
call bad "struct T{struct T x;};int main(){return 0;}","incomplete struct object"
call bad "int main(){struct T{int a;} x={1};{struct T{int a;} y={2};x=y;}return 0;}","TYPE: incompatible struct"
call bad "int main(){struct T{int x;} a={.nope=2};return 0;}","unknown initializer member"
call bad "int main(){int a[2]={[2]=1};return 0;}","outside bounds"
call good "int main(){int a[2]={[0]=1,[0]=2};return a[0];}",2,"","repeated designator: the later initializer wins (v0.40)"
call bad "int main(){int x;int x;return 0;}","DECL: duplicate"
call good "struct T{int a;};int main(){struct T x={3};switch(1){case 1:;struct T{int b;} y={4};x.a+=y.b;break;}struct T z={2};return x.a+z.a;}",9,"","switch scope restores outer tag"
call bad "struct T;int main(){struct T *p=0;return sizeof(p->a);}","TYPE: incomplete struct"
say count "checks," failures "failures"
exit (failures>0)
good: procedure expose count failures
 use strict arg src,want,out,label
 count+=1; e=.CEngine~new
 signal on syntax name failedGood
 got=e~run(src)
 if got=want & e~output==out then say "PASS" label
 else do; say "FAIL" label got c2x(e~output); failures+=1; end
 return
failedGood:
 say "FAIL" label condition("O")~message
 failures+=1; return
bad: procedure expose count failures
 use strict arg src,want,input=""
 count+=1; e=.CEngine~new; e~input=input
 signal on syntax name failedBad
 v=e~run(src); say "FAIL expected" want; failures+=1; return
failedBad:
 msg=condition("O")~message
 if pos(want,msg)>0 then say "PASS" want
 else do; say "FAIL expected" want "got" msg; failures+=1; end
 return
::requires "src/CInterpreter.cls"
