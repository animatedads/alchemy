numeric digits 40
checks=0
e=.CEngine~new
call result 'struct S{int a;int b;};struct S *p=&(struct S){1,2};int main(){return p->a+p->b;}',3,"file-scope compound literal"
call result 'struct S{int a;int b;};int main(){struct S *p=&(struct S){.b=7};p->a=3;return p->a+p->b;}',10,"compound literal designated initialization and mutable lvalue"
call result 'struct S{int a;};int main(){return (struct S){42}.a;}',42,"compound postfix member"
call result 'int main(){return (int){4}+(int){5};}',9,"scalar compound literal"
call result 'int main(){int *p=(int[]){1,2,3};return p[2];}',3,"inferred array compound"
call result 'int main(){return (int[2]){4,9}[1];}',9,"compound postfix index"
call result 'int main(){int *p=(int[4]){[2]=7};return p[0]+p[2]+p[3];}',7,"compound array designator"
call result 'int main(){return sizeof((int[]){1,2,3});}',12,"sizeof compound array"
call result 'int main(){int i=0;int n=sizeof((int){i++});return n+i;}',4,"sizeof does not evaluate compound initializer"
call result 'int main(){char *p=(char[]){"abc"};return strlen(p);}',3,"inferred string compound array"
call result 'int main(){int *p=&(int){4};*p=9;return *p;}',9,"scalar compound address writable"
call bad 'int main(){int *p;{p=&(int){4};}return *p;}',"UB_DANGLING"
call bad 'int *f(){return &(int){2};}int main(){return *f();}',"UB_DANGLING"
call bad 'int main(){int *p=0;if(1)p=&(int){4};return *p;}',"UB_DANGLING"
call bad 'int main(){int *p=0;for(int i=0;i<1;i++)p=&(int){4};return *p;}',"UB_DANGLING"
call bad 'int main(){int *p=0;while((p=&(int){0}),*p){}return *p;}',"UB_DANGLING"
call result 'int main(){int *p=0,*q=0;int i=0;again:q=p;p=&(int){i++};if(i<2)goto again;return p==q&&*p==1;}',1,"same compound object within block through goto"
call result 'int main(){int a[2][3]={{1,2,3},{4,5,6}};int (*p)[3]=a;return p[1][2];}',6,"pointer to multidimensional array"
call result 'int main(){int a[2][3]={{1,2,3},{4,5,6}};int (*p)[3]=a;return sizeof(*p)+(p+1-p);}',13,"pointer to array stride and sizeof"
call result 'int f(int (*p)[2]){return p[1][0];}int main(){int a[2][2]={{1,2},{3,4}};return f(a);}',3,"pointer to array parameter"
call result 'int main(){int a[2][2]={{1,2},{3,4}};int (*p[2])[2]={a,a+1};return p[1][0][1];}',4,"array of pointers to arrays"
call bad 'int main(){int a[2][2];int (*p)[2]=a;return p[2][0];}',"UB_BOUNDS"
call bad 'int main(){int a[2][2];int (*p)[3]=a;return 0;}',"TYPE: incompatible implicit pointer"
call result 'int main(){char a[2][4]={"abc","d"};return a[0][2]+a[1][0]+a[1][3];}',199,"nested character array string init"
call result 'struct S{char s[4];};int main(){struct S a={"xy"};return a.s[0]+a.s[2];}',120,"struct member char array string init"
call result 'int main(){char a[]={"abc"};return sizeof(a)+strlen(a);}',7,"braced string inferred length"
call result 'int main(){char a[2][2]={{"ab"},{"c"}};return a[0][1]+a[1][1];}',98,"nested exact size string and zero padding"
call bad 'int main(){char a[2][1]={"ab","c"};return 0;}',"DECL: string initializer exceeds array extent"
call result 'int main(){int a={3};int b[2]={{4},{5}};return a+b[0]+b[1];}',12,"scalar brace initialization"
call result 'struct S{int a;};int main(){struct S s={{7}};return s.a;}',7,"scalar member brace initialization"
call bad 'int main(){int a={1,2};return a;}',"scalar requires exactly one initializer"
call bad 'int main(){int *p=(int[2]){1,2,3};return p[0];}',"DECL: too many initializers"
call bad 'int main(){static int *p=&(int){2};return *p;}',"compound literal in local static initializer"
r=.CWorkerRecipe~create('struct S{int a;};int main(){struct S *p=&(struct S){3};p->a=9;return p->a;}')
c=.CWorkerRecipe~run(r)
if c["status"]\=="RETURN" | c["result"]\=9 then do; say "FAIL compound recording"; exit 1; end
writer=0; verified=0
do row over c["audit"]
  if pos("$literal",row[4])>0 & row[3]=="WRITE" & row[8]=="9" then writer=row[1]
  if pos("$literal",row[4])>0 & row[3]=="READ" & writer>0 then if row[9]==writer then verified=1
end
if \verified then do; say "FAIL compound last writer"; exit 1; end
checks+=1; say "PASS compound literal last-writer provenance"
f=.CRecordingEnvelope~freeze(c)
again=.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"])
if .CRecordingEnvelope~freeze(again)\==f then do; say "FAIL compound cold replay"; exit 1; end
checks+=1; say "PASS compound literal deterministic cold replay"
say checks "aggregate coverage assertions"
exit 0
result: procedure expose checks e
use arg source,want,label
signal on syntax name error
got=e~run(source)
if got\=want then do; say "FAIL" label got want; exit 1; end
checks+=1; say "PASS" label
return
error:
say "FAIL" label condition("O")~message
exit 1
bad: procedure expose checks e
use arg source,want
signal on syntax name caught
v=e~run(source)
say "FAIL expected refusal" want; exit 1
caught:
if pos(want,condition("O")~message)=0 then do; say "FAIL wrong refusal" want condition("O")~message; exit 1; end
checks+=1; say "PASS refusal" want
return
::requires "src/CInterpreter.cls"
