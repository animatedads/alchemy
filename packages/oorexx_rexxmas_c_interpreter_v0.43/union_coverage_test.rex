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
call good 'union U{int a;};int main(){union U *p=malloc(sizeof(union U));p->a=1;int v=p->a;free(p);return v;}',1,"heap typed union view"
call good 'union U{int *p;int a;};int main(){return 0;}',0,"pointer member declaration"
call good 'union U{int a[2];int b;};int main(){return 0;}',0,"array member declaration"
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
call good 'union U{unsigned int n;unsigned char b[4];};int main(){union U u={0x12345678U};return u.b[0]+u.b[1]*256;}',22136,"array overlays scalar LE"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};return u.s.x*10+u.s.y;}',37,"struct overlays array"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};u.s.y=9;return u.a[0]*10+u.a[1];}',39,"nested field write preserves sibling"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={.s={3,7}};u.a[0]=9;return u.s.x*10+u.s.y;}',97,"array write preserves sibling"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={.s={3}};return u.a[0]*10+u.a[1];}',30,"partial structure initializer zeroes omitted field"
call good 'union U{int a[3];struct S{int x,y,z;} s;};int main(){union U u={{[2]=7}};return u.s.x+u.s.y+u.s.z;}',7,"designated array zero initialization"
call good 'union U{char s[4];unsigned int n;};int main(){union U u={.s="abc"};return u.s[0]+u.s[3];}',97,"string initialization"
call good 'union U{int a[2][2];int b[4];};int main(){union U u={{{1,2},{3,4}}};u.a[1][0]=9;return u.b[2]*10+u.b[3];}',94,"multidimensional array overlay"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};int *p=u.a;*++p=9;return u.s.y;}',9,"array decay and pointer arithmetic"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};return &u.a[0]==&u.s.x && &u.a[1]==&u.s.y && (void*)&u==(void*)u.a;}',1,"array and field address alias"
call good 'union U{int a[2][2];int b[4];};int main(){union U u={{{1,2},{3,4}}};return &u.a[1][0]==&u.b[2];}',1,"nested array address alias"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};struct S *p=&u.s;p->y=9;return u.a[1];}',9,"addressable structure member"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};struct S *p=(struct S*)&u;return p->y;}',7,"cast union to struct member"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};struct S p={5,9};u.s=p;return u.a[0]*10+u.a[1];}',59,"struct value assignment to overlay"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};struct S p=u.s;p.y=9;return p.y*10+u.a[1];}',97,"struct value copy out independent"
call good 'union U{int a[2];struct S{int x,y;} s;};struct S f(struct S s){s.y++;return s;}int main(){union U u={{3,7}};struct S p=f(u.s);return p.y*10+u.a[1];}',87,"structure argument and return"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}},v;v=u;v.a[1]=9;return u.s.y*10+v.s.y;}',79,"union copy deep independent"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}},v;memcpy(v.a,u.a,sizeof u.a);return v.s.y;}',7,"array representation memcpy"
call good 'union U{unsigned int n;struct S{unsigned char a,b,c,d;} s;};int main(){union U u={0x12345678U};unsigned char *p=(unsigned char*)&u.s;p[1]=9;return u.n==0x12340978U;}',1,"struct character byte view"
call good 'union U{int *p[2];struct S{int *x,*y;} s;};int main(){int a=3,b=7;union U u={{&a,&b}};*u.s.y=9;return a*10+b;}',39,"pointer array provenance"
call good 'union U{int *p[2];struct S{int *x,*y;} s;};int main(){int a=3,b=7;struct S s={&a,&b};union U u;u.s=s;return *u.p[1];}',7,"struct assignment carries pointer provenance"
call good 'union U{int *p[2];struct S{int *x,*y;} s;};int main(){int a=3,b=7;union U u={{&a,&b}},v;memcpy(&v,&u,sizeof u);return *v.s.y;}',7,"memcpy carries aggregate pointer provenance"
call good 'union U{struct S{char c;int n;} s;unsigned char b[8];};int main(){union U u={.s={1,0x12345678}};return u.b[4];}',120,"aligned structure member byte offset"
call good 'union U{struct S{int a;union V{int x,y;} v;} s;int b[2];};int main(){union U u={.s={3,{7}}};u.s.v.y=9;return u.b[0]*10+u.b[1];}',39,"nested union shares enclosing bytes"
call good 'union U{union V{int x,y;} v;int b;};int main(){union U u={{7}};return u.v.y==u.b && (void*)&u.v.x==(void*)&u;}',1,"nested union address identity"
call good 'union U{int a[2];struct S{int x,y;} s;};static union U u;int main(){return u.s.x+u.s.y;}',0,"static array member zero initialization"
call bad 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u;u.a[0]=3;return u.s.y;}',"UB_UNINITIALIZED","uninitialized aggregate sibling"
call bad 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};return u.a[2];}',"UB_BOUNDS","array member bounds"
call bad 'union U{int a[2];struct S{int x,y;} s;};int main(){int *p;{union U u={{3,7}};p=u.a;}return p[0];}',"UB_DANGLING","array member lifetime"
call bad 'union U{int a[2];struct S{int x,y;} s;};int main(){int *p;{union U u={{3,7}};p=&u.s.y;}return *p;}',"UB_DANGLING","struct member lifetime"
call bad 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};return u.a[0]++ + u.s.x;}',"UB_UNSEQUENCED","aggregate alias unsequenced"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};return u.a[0]++ + u.s.y;}',10,"disjoint aggregate fields sequenced independently"
call bad 'union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};memcpy(&u.s,u.a,sizeof u.a);return 0;}',"UB_OVERLAP","overlapping aggregate memcpy"
call bad 'union U{struct S{char c;int n;} s;unsigned char b[8];};int main(){union U u={.s={1,7}};return u.b[1];}',"UB_UNINITIALIZED","indeterminate padding not invented"
call bad 'union U{int *p[2];unsigned long n[2];};int main(){union U u={.n={1,2}};return *u.p[1];}',"UB_POINTER_REPR","aggregate forged pointer"
call bad 'union U{int a[2];int b;};int main(){union U u={{3,7}};u.b=1;return u.a[1];}',"UB_UNINITIALIZED","narrow direct store invalidates trailing bytes"
call good 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;int v=p->b;free(p);return v;}',7,"heap scalar overlay"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U *p=malloc(sizeof *p);p->a[0]=3;p->s.y=7;int n=p->a[1]+p->s.x;free(p);return n;}',10,"heap aggregate overlay"
call good 'union U{int a[2];struct S{int x,y;} s;};int main(){union U *p=malloc(sizeof *p);p->a[0]=3;p->a[1]=7;int *q=p->a;int *r=p->a+1;int n=r-q;free(p);return n;}',1,"stable heap array region pointer difference"
call good 'union U{int a,b;};int main(){union U *p=malloc(2*sizeof *p);p[0].a=3;p[1].b=7;int n=p[0].b*10+p[1].a;free(p);return n;}',37,"heap array of unions"
call good 'union U{int a,b;};int main(){union U *p=calloc(1,sizeof *p);int n=p->b;free(p);return n;}',0,"heap calloc union"
call good 'union U{int *a,*b;};int main(){union U *p=malloc(sizeof *p);int x=7;p->a=&x;*p->b=9;free(p);return x;}',9,"heap pointer provenance"
call good 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);union U x={7};*p=x;p->b++;int n=p->a*10+x.b;free(p);return n;}',87,"declared to heap union assignment"
call good 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->b=7;union U x=*p;free(p);return x.a;}',7,"heap to declared union assignment"
call good 'union U{int *a,*b;};int main(){int x=7;union U *p=malloc(sizeof *p),u={&x};memcpy(p,&u,sizeof u);union U v;memcpy(&v,p,sizeof v);free(p);return *v.b;}',7,"heap memcpy pointer representation"
call good 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;int *q=(int*)p;*q=9;int n=p->b;free(p);return n;}',9,"heap union member explicit cast"
call good 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;int *q=&p->b;int n=(void*)q==(void*)p;free(p);return n;}',1,"heap member address identity"
call good 'struct S{int k;union U{int a,b;} u;};int main(){struct S *p=malloc(sizeof *p);p->k=3;p->u.b=7;int n=p->k*10+p->u.a;free(p);return n;}',37,"heap struct with nested union"
call good 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;p=realloc(p,2*sizeof *p);p[1].a=9;int n=p[0].b*10+p[1].b;free(p);return n;}',79,"heap realloc copies union representation"
call bad 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);return p->b;}',"UB_UNINITIALIZED","uninitialized heap union"
call bad 'union U{int a,b;};int main(){union U *p=malloc(1);return p->a;}',"UB_BOUNDS","undersized heap union"
call bad 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;int *q=&p->b;free(p);return *q;}',"UB_DANGLING","heap member after free"
call bad 'union U{int a[2];int b;};int main(){union U *p=malloc(sizeof *p);p->a[0]=7;int *q=p->a;free(p);return q[0];}',"UB_DANGLING","heap array member after free"
call bad 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;return p->a++ + p->b;}',"UB_UNSEQUENCED","heap alias conflict"
call bad 'union U{int a,b;};int main(){union U *p=malloc(sizeof *p);p->a=7;unsigned char *q=(unsigned char*)p;return (p->b=9)+q[0];}',"UB_UNSEQUENCED","heap typed/raw byte conflict"
call good 'struct S{union{int a,b;};int c;};int main(){struct S s={{3},7};s.b=9;return s.a*10+s.c;}',97,"anonymous union promoted scalar"
call good 'union U{struct{int a,b;};int c[2];};int main(){union U u={{3,7}};u.b=9;return u.c[1];}',9,"anonymous struct promotion"
call good 'struct S{union{struct{int a,b;};int c[2];};};int main(){struct S s={{{3,7}}};s.b=9;return s.c[1];}',9,"recursive anonymous promotion"
call good 'struct S{union{int a,b;};int c;};int main(){struct S s={.b=7,.c=9};return s.a*10+s.c;}',79,"promoted designated initializer"
call good 'union U{struct{int a,b;};int c[2];};int main(){union U u={.b=7};return u.c[0]+u.c[1];}',7,"anonymous struct promoted designated initializer"
call good 'struct S{union{int a,b;};int c;};int main(){struct S *s=malloc(sizeof *s);s->a=7;s->c=9;int n=s->b*10+s->c;free(s);return n;}',79,"heap anonymous union"
call good 'struct S{union{int a,b;};};int main(){struct S s={{3}};return sizeof(s.a)+sizeof(s);}',8,"promoted sizeof expression"
call bad 'struct S{union{int a,b;};int a;};int main(){return 0;}',"duplicate member","duplicate direct promoted name"
call bad 'struct S{union{int a,b;};union{int a,c;};};int main(){return 0;}',"duplicate promoted member","duplicate anonymous names"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s={3,7};return s.a*10+s.b;}',37,"packed bitfields initialize and read"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s={3,7};s.a=9;return s.a*10+s.b;}',17,"unsigned truncation preserves sibling"
call good 'struct S{signed int a:4;unsigned int b:4;};int main(){struct S s={-3,7};return s.a*10+s.b;}',-23,"signed bitfield sign extension"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s={3,7};return sizeof s;}',4,"int allocation-unit alignment"
call good 'struct S{unsigned a:3;char b;};int main(){struct S s={3,7};return sizeof s;}',4,"next ordinary field at next available byte"
call good 'struct S{char c;unsigned a:3,b:5;int n;};int main(){struct S s={1,3,7,9};return sizeof s+s.n;}',17,"mixed ordinary and packed fields"
call good 'struct S{unsigned a:3;unsigned :0;unsigned b:3;};int main(){struct S s={3,7};return sizeof s;}',8,"zero width boundary"
call good 'struct S{unsigned a:3;unsigned :2;unsigned b:3;};int main(){struct S s={3,7};return s.a*10+s.b;}',37,"unnamed bit padding"
call good 'struct S{unsigned a:31,b:2;};int main(){struct S s={3,2};return sizeof s;}',8,"bitfield cannot cross allocation unit"
call good 'union U{unsigned a:4;unsigned b:4;};int main(){union U u={.a=7};return u.b;}',7,"union bitfield overlap"
call good 'union U{struct S{unsigned a:3,b:5;} s;unsigned char bytes[4];};int main(){union U u={.s={3,7}};return u.bytes[0];}',59,"bitfield little endian packed representation"
call good 'union U{struct S{unsigned a:3,b:5;} s;unsigned char bytes[4];};int main(){union U u={.s={3,7}};u.bytes[0]=0xBD;return u.s.a*100+u.s.b;}',523,"ordinary byte write visible through fields"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s={3,7};unsigned char *p=(unsigned char*)&s;return p[0];}',59,"declared structure representation"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s={3,7},t=s;t.a++;return s.a*10+t.a;}',34,"bitfield structure copy"
call good 'union U{unsigned a:3;unsigned b:3;};int main(){union U u={3},v=u;return v.b;}',3,"union partial bit state copy"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S *s=malloc(sizeof *s);s->a=3;s->b=7;int n=s->a*10+s->b;free(s);return n;}',37,"heap bitfield struct"
call good 'union U{unsigned a:3,b:3;};int main(){union U *u=malloc(sizeof *u);u->a=3;int n=u->b;free(u);return n;}',3,"heap union bitfields"
call bad 'struct S{unsigned a:3,b:5;};int main(){struct S s;s.a=3;return s.b;}',"UB_UNINITIALIZED","uninitialized adjacent bits refused"
call bad 'struct S{unsigned a:3,b:5;};int main(){struct S s;s.a=3;unsigned char *p=(unsigned char*)&s;return *p;}',"UB_UNINITIALIZED","partial byte refused"
call bad 'struct S{unsigned a:3;};int main(){struct S s={3};unsigned int *p=&s.a;return 0;}',"BITFIELD","no address of bitfield"
call bad 'struct S{unsigned a:0;};int main(){return 0;}',"BITFIELD","named zero width rejected"
call bad 'struct S{unsigned a:33;};int main(){return 0;}',"BITFIELD","oversize field rejected"
call bad 'struct S{long a:3;};int main(){return 0;}',"BITFIELD","unmodeled long bitfield refused"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s,t;s.a=3;memcpy(&t,&s,sizeof s);t.b=7;return t.a*10+t.b;}',37,"partial bit copy through memcpy"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S *s=malloc(sizeof *s);s->a=3;s=realloc(s,2*sizeof *s);s->b=7;int n=s->a*10+s->b;free(s);return n;}',37,"partial bit state through realloc"
call good 'struct S{unsigned a:3,b:5;};int main(){struct S s,t;s.a=3;t=s;t.b=7;return t.a*10+t.b;}',37,"partial bit state structure assignment"
call bad 'struct S{unsigned a:3;};int main(){struct S s={3};return sizeof(s.a);}',"BITFIELD","sizeof bitfield refused"
call good 'struct S{unsigned a:32;};int main(){struct S s={4294967295U};return s.a==4294967295U;}',1,"full-width unsigned bitfield"
call good 'struct S{signed a:32;};int main(){struct S s={-2147483647-1};return s.a==(-2147483647-1);}',1,"full-width signed bitfield"
call good 'struct S{union{unsigned a:3;unsigned b:3;};};int main(){struct S s={.b=5};return s.a;}',5,"anonymous bitfield union"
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
call good 'union U{unsigned int n;unsigned char a[4];};int main(){union U u={0x12345678U};u.a[1]=9;return u.n==0x12095678U;}',1,"AIX64 aggregate byte order"
call good 'union U{char a[4];int n;};int main(){union U u={.a="abc"};return u.a[1];}',98,"AIX64 character array initialization"
call good 'union U{int *a[2];struct S{int *x,*y;} s;};int main(){int x=7,y=9;union U u={{&x,&y}},v;memcpy(&v,&u,sizeof v);return *v.s.y;}',9,"AIX64 nested pointer provenance"
opts["MODE"]="32"; e~dialect=.CDialectAix~new(opts)
call good 'union U{unsigned int n;unsigned char a[4];};int main(){union U u={0x12345678U};u.a[1]=9;return u.n==0x12095678U;}',1,"AIX32 aggregate byte order"
call good 'union U{int *a[2];struct S{int *x,*y;} s;};int main(){int x=7,y=9;union U u={{&x,&y}},v;memcpy(&v,&u,sizeof v);return *v.s.y;}',9,"AIX32 nested pointer provenance"
call good 'union U{struct S{unsigned a:3,b:5;} s;unsigned char b[4];};int main(){union U u={.s={3,7}};return u.b[0];}',103,"AIX packed bit order"
r=.CWorkerRecipe~create('union U{int a[2];struct S{int x,y;} s;};int main(){union U u={{3,7}};u.a[1]=9;return u.s.y;}')
c=.CWorkerRecipe~run(r); found=0
do row over c["audit"]
 if row[3]=="READ" & pos(".unionByte[",row[4])>0 & row[9]>0 then do
   w=c["audit"][row[9]]
   if w[3]=="WRITE" & w[4]==row[4] then found=1
 end
end
call check c["result"]=9 & found,"aggregate overlay physical writer linkage"
call check .CRecordingEnvelope~freeze(c)==.CRecordingEnvelope~freeze(.CWorkerRecipe~run(r)),"aggregate overlay cold replay"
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
