/* Declared union integer subset. Architecture: Tom Dyer. */
numeric digits 40
checks=0; e=.CEngine~new
call good 'int main(){union {int a;int b;} u;u.a=1;u.b=3;return u.a+u.b;}',6,"same storage for two names"
call good 'union U{unsigned int u;int i;};int main(){union U x;x.u=4294967295U;return x.i==-1;}',1,"signed interpretation"
call good 'union U{unsigned int u;unsigned char b;};int main(){union U x;x.u=0x12345678U;return x.b;}',120,"little-endian overlay"
call good 'union U{unsigned char b;long l;};int main(){return sizeof(union U)+_Alignof(union U);}',16,"maximum size and alignment"
call good 'struct S{char c;union U{int x;long y;} u;char d;};int main(){return sizeof(struct S);}',24,"nested union alignment"
call good 'union U{int a;int b;};union U u={15};int main(){return u.b;}',15,"first-member initializer"
call good 'union U{int a;int b;};union U u={.b=16};int main(){return u.a;}',16,"designated member"
call good 'union U{int a;int b;};union U u;int main(){return u.b;}',0,"static first-member zero"
call good 'union U{int a;int b;};int main(){union U u[2]={3,5};u[0].b++;return u[0].a+u[1].b;}',9,"inferred flat grouping and array alias"
call good 'union U{int a;int b;};int main(){union U u={3},v={9};v=u;v.a++;return u.b*10+v.b;}',34,"value copy independent"
call good 'union U{int a;int b;};union U f(union U x){x.b+=2;return x;}int main(){union U u={3};union U v=f(u);return u.a*10+v.a;}',35,"parameter and return value copy"
call good 'union U{int a;int b;};int main(){union U x={3};union U *p=&x;p->b=7;return x.a;}',7,"pointer to declared union"
call good 'union U{unsigned int u;unsigned char b;};int main(){union U x;x.u=0x12345678U;unsigned char *p=(unsigned char*)&x;p[0]=9;return x.u==0x12345609U && x.b==9;}',1,"character representation write aliases member"
call good 'union U{int a;int b;};int main(){union U x={7},y;memcpy(&y,&x,sizeof(x));return y.b;}',7,"memcpy union representation"
call good 'union U{int a;int b;};int main(){union U u;u.a=2;u.b+=3;return u.a;}',5,"compound assignment overlay"
call bad 'int main(){union {int a;int b;} u;return u.a;}',"UB_UNINITIALIZED","uninitialized member"
call bad 'int main(){union {unsigned int a;unsigned char b;} u;u.b=1;return u.a;}',"UB_UNINITIALIZED","partial representation refused"
call bad 'int main(){union {unsigned int a;unsigned char b;} u;u.a=0x12345678U;u.b=1;return u.a;}',"UB_UNINITIALIZED","narrow store invalidates unspecified other bytes"
call bad 'int main(){union {unsigned char a;_Bool b;} u;u.a=2;return u.b;}',"UB_BOOL_REPR","invalid Boolean representation"
call bad 'int main(){union {int a;int b;} u;u.a=1;return u.a++ + u.b;}',"UB_UNSEQUENCED","unsequenced overlap via two names"
call bad 'int main(){union {int a;int b;} u;u.a=1;unsigned char *p=(unsigned char*)&u;return (u.a=3)+p[0];}',"UB_UNSEQUENCED","unsequenced byte alias"
call bad 'union U{int a;int b;};int main(){union U u={1,2};return 0;}',"DECL: too many","excess union initializer"
call bad 'union U{int a;int b;};int main(){union U u={.z=1};return 0;}',"absent union member","unknown designator"
call good 'union U{int a;};int main(){union U u={2};int *p=&u.a;return *p;}',2,"member address"
call bad 'union U{int a;};int main(){union U *p=malloc(sizeof(union U));p->a=1;return 0;}',"UNSUPPORTED_UNION","heap typed view explicitly refused"
call good 'union U{int *p;int a;};int main(){return 0;}',0,"pointer member declaration"
call bad 'union U{int a[2];int b;};int main(){return 0;}',"UNSUPPORTED_UNION","array member not guessed"
call bad 'union U{int a;};struct U{int x;};int main(){return 0;}',"tag kind mismatch","shared nominal tag namespace"
call bad 'union U;int main(){union U x;return 0;}',"incomplete struct","incomplete union storage"
call good 'union U;union U{int a;int b;};int main(){union U x;x.a=8;return x.b;}',8,"completed forward union tag"
call good 'union U{int a;};int main(){union U x={1};{union U{long b;};union U y={2};x.a+=sizeof(y);}return x.a;}',9,"lexical union tag shadow"
call bad 'union U{int a;};int main(){union U *p;{union U u={4};p=&u;}return p->a;}',"UB_DANGLING","expired union refused"
call good 'union U{int a;int b;};int main(){union U u={2};int *p=&u.a;*p=9;return u.b;}',9,"member pointer writes overlay"
call good 'union U{int a;int b;};int main(){union U u={2};return &u.a==&u.b && (void*)&u.a==(void*)&u;}',1,"member and union addresses coincide"
call good 'union U{int a;int b;};int main(){union U u[2]={2,3};return (void*)&u[1].b==(void*)&u[1] && &u[0].a!=&u[1].a;}',1,"array union member address identity"
call good 'union U{int a;int b;};int main(){union U u={2};int *p=&u.a;return (p+1)-p;}',1,"member one past difference"
call bad 'union U{int a;int b;};int main(){union U u={2};int *p=&u.a;return p[1];}',"UB_BOUNDS","member one past dereference"
call bad 'union U{int a;int b;};int main(){int *p;{union U u={2};p=&u.b;}return *p;}',"UB_DANGLING","member pointer lifetime"
call bad 'union U{int a;int b;};int main(){union U u={2};int *p=&u.a;return (*p)++ + u.b;}',"UB_UNSEQUENCED","member pointer conflicting access"
call good 'union U{unsigned int a;unsigned char b;};int main(){union U u={0x12345678U};unsigned char *p=(unsigned char*)&u.a;p[1]=9;return u.a==0x12340978U;}',1,"member character view writes physical bytes"
call good 'union U{int a;int b;};int main(){union U u={2};int *p=(int*)&u;*p=8;union U *q=(union U*)p;return q->b;}',8,"explicit union/member pointer round trip"
call good 'union U{int *p;int *q;};int main(){int a=4;union U u={&a};*u.q=9;return a;}',9,"pointer overlay retains provenance"
call good 'union U{int *p;int *q;};int main(){union U u={0};return u.q==0;}',1,"null pointer overlay"
call good 'union U{int *p;int *q;};int main(){int a=7;union U u={&a},v;v=u;return *v.q;}',7,"union copy preserves pointer provenance"
call good 'union U{int *p;int *q;};int main(){int a=7;union U u={&a},v;memcpy(&v,&u,sizeof u);return *v.q;}',7,"memcpy preserves pointer provenance"
call good 'union U{int *p;int *q;};int main(){int a=3;union U u={&a};int **pp=&u.q;**pp=7;return a;}',7,"addressable symbolic pointer member"
call bad 'union U{int *p;unsigned long n;};int main(){union U u;u.n=1;return *u.p;}',"UB_POINTER_REPR","integer cannot forge pointer through union"
call bad 'union U{int *p;unsigned char b;};int main(){int a=1;union U u={&a};unsigned char *p=(unsigned char*)&u;p[0]=2;return *u.p;}',"UB_POINTER_REPR","changed byte loses pointer provenance"
call bad 'union U{int *p;int *q;};int main(){union U u;{int a=2;u.p=&a;}return *u.q;}',"UB_DANGLING","pointer overlay cannot resurrect expired target"
call bad 'union U{int a;int b;};int main(){union U u={2};memcpy(&u.a,&u.b,sizeof(int));return 0;}',"UB_OVERLAP","overlap across member addresses"
call good 'union U{int a;int b;};int main(){union U u[2]={2,3};int *p=(int*)&u[1];*p=8;return u[1].b;}',8,"array element union-to-member pointer conversion"
call good 'union U{int a;int b;};int main(){union U u[2]={2,3};int *p=(int*)&u[1];union U *q=(union U*)p;return q==&u[1] && q->b==3;}',1,"array element member-to-union conversion"
call bad 'union U{int a;int b;};int main(){union U u[2]={2,3};int *p=(int*)&u[1];return p[1];}',"UB_BOUNDS","converted member retains scalar extent"
e~input="A"
call good 'union U{int a;int b;};int main(){union U u;u.a=getchar();return u.b;}',65,"input value survives alias"
r=.CWorkerRecipe~create('union U{int a;int b;};int main(){union U u;u.a=getchar();return u.b;}')
r["input"]="A"; c=.CWorkerRecipe~run(r)
call check c["result"]=65,"worker union result"
found=0
do row over c["audit"]
 if row[3]=="READ" & pos(".unionByte[",row[4])>0 & row[9]>0 then do
   w=c["audit"][row[9]]
   if w[3]=="WRITE" & w[4]==row[4] then found=1
 end
end
call check found,"union read links physical byte writer"
call check .CRecordingEnvelope~freeze(c)==.CRecordingEnvelope~freeze(.CWorkerRecipe~run(r)),"cold replay evidence identical"
opts=.directory~new; opts["MODE"]="32"; e~dialect=.CDialectAix~new(opts)
call good 'union U{unsigned int u;unsigned char b;};int main(){union U x;x.u=0x12345678U;return x.b;}',18,"AIX32 big-endian overlay"
call good 'union U{char c;long l;};int main(){return sizeof(union U)+_Alignof(union U);}',8,"AIX32 union size and alignment"
call good 'union U{int *p;int *q;};int main(){int n=7;union U u={&n},v;memcpy(&v,&u,sizeof v);return *v.q;}',7,"AIX32 pointer overlay and copy"
call bad 'union U{int *p;unsigned long n;};int main(){union U u;u.n=1;return *u.p;}',"UB_POINTER_REPR","AIX32 forged pointer refused"
opts["MODE"]="64"; e~dialect=.CDialectAix~new(opts)
call good 'union U{unsigned int u;unsigned char b;};int main(){union U x;x.u=0x12345678U;return x.b;}',18,"AIX64 big-endian overlay"
call good 'union U{char c;long l;};int main(){return sizeof(union U)+_Alignof(union U);}',16,"AIX64 union size and alignment"
call good 'union U{int *p;int *q;};int main(){int n=7;union U u={&n},v;memcpy(&v,&u,sizeof v);return *v.q;}',7,"AIX64 pointer overlay and copy"
call bad 'union U{int *p;unsigned long n;};int main(){union U u;u.n=1;return *u.p;}',"UB_POINTER_REPR","AIX64 forged pointer refused"
say checks "union coverage assertions"; exit 0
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
check: procedure expose checks
use arg ok,label
if \ok then do; say "FAIL" label; exit 1; end
checks+=1; say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
