/* Minimal JVM witness for RexxOS uMI v0.1-dev12. Architecture: Tom Dyer.
   Written by Muse (Muse Spark 1.3). Bytecode interpreter subset:
   int arithmetic, branches, recursion, int arrays, objects/fields,
   virtual dispatch, strings (length/concat), exceptions with handler
   tables (athrow, catch matching, frame unwinding, ArithmeticException
   on idiv/irem by zero, ArrayIndexOutOfBoundsException). Mark-sweep GC, inheritance. */
#include <stdint.h>
#include <stddef.h>

/* Freestanding memory functions: newer gcc emits calls to these for
   loop idioms even with -fno-builtin (Autobuild dev33/dev35 FAIL:
   undefined memset/memcpy at link). Provide them; do not rely on
   the compiler not emitting them. */
/* dev42 audit: with -ftree-loop-distribute-patterns (pin removed) gcc
   turned memset/strlen bodies into self-calls; dev42's 8 KiB JString
   allocations make alloc's zeroing emit a real memset call, so the
   recursion is now reachable. Pin the attribute on the functions
   themselves, not only in build.sh. */
#define NO_LOOP_IDIOM __attribute__((optimize("no-tree-loop-distribute-patterns")))
NO_LOOP_IDIOM void*memset(void*d,int c,unsigned long n){unsigned char*p=d;while(n--)*p++=(unsigned char)c;return d;}
NO_LOOP_IDIOM void*memcpy(void*d,const void*s,unsigned long n){unsigned char*p=d;const unsigned char*q=s;while(n--)*p++=*q++;return d;}
NO_LOOP_IDIOM void*memmove(void*d,const void*s,unsigned long n){unsigned char*p=d;const unsigned char*q=s;
 if(p<q){while(n--)*p++=*q++;}else{p+=n;q+=n;while(n--)*--p=*--q;}return d;}
NO_LOOP_IDIOM unsigned long strlen(const char*s){unsigned long n=0;while(s[n])n++;return n;}
NO_LOOP_IDIOM int memcmp(const void*a,const void*b,unsigned long n){const unsigned char*p=a,*q=b;
 while(n--){if(*p!=*q)return *p-*q;p++;q++;}return 0;}

static void outb(uint16_t p,uint8_t v){__asm__ volatile("outb %0,%1"::"a"(v),"Nd"(p));}
static uint8_t inb(uint16_t p){uint8_t v;__asm__ volatile("inb %1,%0":"=a"(v):"Nd"(p));return v;}
static char logbuf[65536]; static int loglen;
/* dev43: DOWN string input, for main(String[]) jobs: RexxStream.pull and
   Files.readAllBytes read it (the grid request line). No filesystem. */
static char reqbuf[262144]; static int reqlen;
static void sputc(char c){
 if(loglen<65535)logbuf[loglen++]=c;
 while(!(inb(0x3fd)&0x20)){} outb(0x3f8,(uint8_t)c);
}
static void sputs(const char*s){while(*s)sputc(*s++);}
static int finish_line; static void sputi(int64_t n){char b[24];int i=0;uint64_t u;if(n<0){sputc('-');u=(uint64_t)(-(n+1))+1;}else u=(uint64_t)n;if(!u){sputc('0');return;}while(u){b[i++]='0'+u%10;u/=10;}while(i)sputc(b[--i]);}
__attribute__((noreturn)) static void finish(uint32_t v){if(v!=16){sputs("FINISH ");sputi(v);sputs(" line ");sputi(finish_line);sputc(10);}while(!(inb(0x3fd)&0x40)){} __asm__ volatile("outl %0,$0xf4"::"a"(v):"memory");for(;;)__asm__ volatile("cli; hlt");}
#define finish(v) do{finish_line=__LINE__;finish(v);}while(0)
static uint8_t arena[17*1024*1024]; /* dev61: 17 MiB so a 1 MiB service echo (two byte arrays at 8 B/elem) fits; Class table shrunk below to keep BSS in the 40 MiB template */ static size_t arena_used;
static void* pending_exc;
static int64_t default_ueh; /* dev57: Thread default UncaughtExceptionHandler */
static int64_t rounding_modes[8]; static int64_t dec_consts[3]; static int64_t big_consts[4]; /* dev68 singletons, dev74 TWO */
static int64_t mc_consts[4]; /* dev69 MathContext singletons */
static int64_t thread_objs_fwd[8]; static int64_t*thread_objs_p=thread_objs_fwd; static int64_t group_objs_fwd[32]; static int64_t*group_objs_p=group_objs_fwd; static int group_count_fwd; static int*group_count_p=&group_count_fwd; /* dev63: GC roots, storage below */
typedef struct Block{uint64_t magic;size_t size;int mark;struct Block*next;struct Block*free_next;} Block;
static Block* all_blocks; static Block* free_blocks; static int gc_count; static int64_t gc_reclaimed;
typedef struct Method Method;
typedef struct Frame{int64_t*locals;int64_t*stack;int*sp;struct Frame*next;Method*m;uint32_t*pc;int tid;} Frame;
static Frame* frame_chain;
static int64_t temp_roots[16]; static int temp_root_count;
static void gc(void); static void mark_statics(void);
/* dev43: native call_ref code holds popped args in C locals the GC
   cannot see; inhibit collection there, re-enable for slot bytecode. */
static int gc_inhibit;
/* dev71: split an oversized free block, returning the remainder
   to the free list. Before, reuse shrank the block to the exact
   size (dev43, is_jstring relies on it) and discarded the rest,
   so a proof allocating many varied sizes (exact divide, sqrt
   at precision 1500/2000) fragmented the 17 MiB arena and died
   ALLOCFAIL with most of it free in small pieces. The allocated
   part still records the exact size. */
static void* alloc_from_free(size_t n){
 for(Block**pp=&free_blocks;*pp;pp=&(*pp)->free_next){
  if((*pp)->size>=n){Block*b=*pp;*pp=b->free_next;b->mark=0;
   if(b->size>=n+sizeof(Block)+16){
    Block*r=(Block*)((uint8_t*)(b+1)+n);
    r->magic=0x4a564d474331ULL;r->size=b->size-n-sizeof(Block);
    r->mark=0;r->next=all_blocks;all_blocks=r;
    r->free_next=free_blocks;free_blocks=r;}
   b->size=n;
   uint8_t*p=(uint8_t*)(b+1);for(size_t i=0;i<n;i++)p[i]=0;return p;}
 }
 return 0;}
static long alloc_count; static void* alloc(size_t n){alloc_count++;
 n=(n+15)&~15ULL;
 /* dev71: collect periodically once the arena passes 4 MiB,
    not only when the free list is empty; after the first
    collection free_blocks stayed nonempty, no further GC ran,
    and native-heavy work bumped the arena to full. */
 static size_t gc_watermark;
 if(!gc_inhibit&&arena_used>4*1024*1024
    &&arena_used>gc_watermark+1024*1024){gc();gc_watermark=arena_used;}
 void*p=alloc_from_free(n);if(p)return p;
 if(arena_used+sizeof(Block)+n>sizeof(arena)){gc();
  p=alloc_from_free(n);if(p)return p;
  sputs("ALLOCFAIL n=");sputi(n);sputs(" used=");sputi(arena_used);sputs(" gc=");sputi(gc_count);sputs(" inhib=");sputi(gc_inhibit);sputc(10);finish(17);}
 Block*b=(Block*)&arena[arena_used];arena_used+=sizeof(Block)+n;
 b->magic=0x4a564d474331ULL;b->size=n;b->mark=0;b->next=all_blocks;all_blocks=b;
 uint8_t*q=(uint8_t*)(b+1);for(size_t i=0;i<n;i++)q[i]=0;return q;
}
static void mark_value(int64_t v){
 uintptr_t a=(uintptr_t)v;
 if(a<(uintptr_t)arena+sizeof(Block)||a>=(uintptr_t)arena+arena_used)return;
 Block*b=((Block*)a)-1;
 if(b->magic!=0x4a564d474331ULL){
  /* array references point one word into the payload (length
     word), or two for dev62 typed arrays (type+length words) */
  b=(Block*)(a-8-sizeof(Block));
  if(b->magic!=0x4a564d474331ULL)b=(Block*)(a-16-sizeof(Block));
  if(b->magic!=0x4a564d474331ULL)b=(Block*)(a-24-sizeof(Block)); /* dev64 */
  if(b->magic!=0x4a564d474331ULL)return;
 }
 if(b->mark)return;
 /* verify b is a real block start */
 int real=0;for(Block*x=all_blocks;x;x=x->next)if(x==b){real=1;break;}
 if(!real)return;
 b->mark=1;
 /* scan payload words as potential references (objects hold fields) */
 int64_t*words=(int64_t*)(b+1);
 for(size_t i=0;i<b->size/8;i++)mark_value(words[i]);
}
static void gc(void){
 gc_count++;
 for(Block*b=all_blocks;b;b=b->next)b->mark=0;
 if(pending_exc)mark_value((int64_t)(uintptr_t)pending_exc);
 if(default_ueh)mark_value(default_ueh);
 for(int i=0;i<8;i++)if(rounding_modes[i])mark_value(rounding_modes[i]); /* dev68 */
 for(int i=0;i<3;i++)if(dec_consts[i])mark_value(dec_consts[i]);
 for(int i=0;i<4;i++)if(big_consts[i])mark_value(big_consts[i]); /* dev74 */
 for(int i=0;i<4;i++)if(mc_consts[i])mark_value(mc_consts[i]); /* dev69 */
 for(int i=0;i<8;i++)if(thread_objs_p[i])mark_value(thread_objs_p[i]); /* dev63 */
 for(int i=0;i<*group_count_p;i++)mark_value(group_objs_p[i]);
 for(int i=0;i<temp_root_count;i++)mark_value(temp_roots[i]);
 mark_statics();
 for(Frame*f=frame_chain;f;f=f->next){
  for(int i=0;i<512;i++)mark_value(f->locals[i]);
  for(int i=0;i<*f->sp;i++)mark_value(f->stack[i]);
 }
 free_blocks=0;
 for(Block*b=all_blocks;b;b=b->next)if(!b->mark){b->free_next=free_blocks;free_blocks=b;gc_reclaimed+=b->size;}
}
extern const uint8_t jobs_class[]; extern const unsigned jobs_class_len;
extern const uint8_t counter_class[]; extern const unsigned counter_class_len;
extern const uint8_t boom_class[]; extern const unsigned boom_class_len;
extern const uint8_t fastcounter_class[]; extern const unsigned fastcounter_class_len;
typedef struct{const uint8_t*utf;uint16_t ulen;uint16_t a,b;uint8_t tag;int64_t ival;} CP;
typedef struct Class Class;
typedef struct{uint16_t start,end,handler,catch_type;} ExcHandler;
struct Method{const uint8_t*name;uint16_t nlen;const uint8_t*desc;uint16_t dlen;const uint8_t*code;uint32_t clen;Class*cls;ExcHandler exc[32]; /* dev61: was 64; shipped classes max 14 */int exc_count;uint16_t access;const uint8_t*ann;int ann_count;const uint8_t*ann_default;const uint8_t*param_ann;const uint8_t*lines;int line_count;};
typedef struct{const uint8_t*name;uint16_t nlen;int offset;const uint8_t*desc;uint16_t dlen;uint16_t access;const uint8_t*ann;int ann_count;} Field;
struct Class{const uint8_t*name;uint16_t nlen;const uint8_t*super_name;uint16_t super_nlen;CP cp[1536]; /* dev61: was 2048; shipped max 1304 (Rexx) */int cp_count;Method methods[288]; /* dev61: was 320; shipped max 261 (Rexx) */int method_count;Field fields[96]; /* dev61: was 128; shipped max 55 */int field_count;int64_t static_values[96];const uint8_t*iface_names[8];uint16_t iface_nlens[8];int iface_count;int clinit_done;int clinit_running;uint16_t access;const uint8_t*ann;int ann_count;const uint8_t*src;uint16_t src_len;uint16_t boot_recipe[16];uint16_t boot_impl[16];int boot_count;};
static Class classes[64]; static int class_count;
typedef struct{Class*cls;const uint8_t*exc_name;uint16_t exc_nlen;int64_t f[128];} Object;
/* dev50: JString bound 65536 bytes, matching CRX STRING_MAX (was
   8191 dev42, 1023 before). Variable-length allocation: header
   magic/len/cap + cap bytes. String allocates exact; StringBuilder/
   StringBuffer/Rexx allocate full JS_MAX capacity because append
   mutates in place and references cannot be reseated. Exceeding the
   bound fails loud (finish 17), never truncates. */
#define JS_MAX 65536
#define JS_MAGIC 0x4a535452494e4731ULL /* "JSTRING1" */
typedef struct{uint64_t magic;int64_t len;int64_t cap;char data[1];} JString;
static uint16_t rd16(const uint8_t*p){return (p[0]<<8)|p[1];}
static uint32_t rd32(const uint8_t*p){return (p[0]<<24)|(p[1]<<16)|(p[2]<<8)|p[3];}
static int eq(const uint8_t*a,uint16_t n,const uint8_t*b,uint16_t m){if(n!=m)return 0;for(int i=0;i<n;i++)if(a[i]!=b[i])return 0;return 1;}
static int eqs(const uint8_t*a,uint16_t n,const char*b){int i=0;while(b[i]){if(i>=n||a[i]!=(uint8_t)b[i])return 0;i++;}return i==n;}
static void mark_statics(void){
 for(int i=0;i<class_count;i++)
  for(int j=0;j<classes[i].field_count;j++)
   mark_value(classes[i].static_values[classes[i].fields[j].offset]);
}
static Class* parse(const uint8_t*base){
 Class*cl=&classes[class_count++];
 const uint8_t*p=base;
 if(rd32(p)!=0xcafebabe)finish(17);
 p+=8; cl->cp_count=rd16(p); p+=2; if(cl->cp_count>1536)finish(17); /* dev61 bound */
 for(int i=1;i<cl->cp_count;i++){CP*e=&cl->cp[i];e->tag=*p++;
  switch(e->tag){
   case 1: e->ulen=rd16(p); e->utf=p+2; p+=2+e->ulen; break;
   case 7: case 8: e->a=rd16(p); p+=2; break;
   case 9: case 10: case 11: case 12: e->a=rd16(p); e->b=rd16(p+2); p+=4; break;
   case 3: e->ival=(int32_t)rd32(p); p+=4; break;
   case 4: e->ival=(uint32_t)rd32(p); p+=4; break;
   case 5: case 6: e->ival=(int64_t)(((uint64_t)rd32(p)<<32)|rd32(p+4)); p+=8; i++; break;
   case 15: e->a=p[0]; e->b=rd16(p+1); p+=3; break;
   case 16: case 19: case 20: e->a=rd16(p); p+=2; break;
   case 17: case 18: e->a=rd16(p); e->b=rd16(p+2); p+=4; break;
   default: finish(17);
  }}
 cl->access=rd16(p); p+=2; uint16_t this_i=rd16(p); uint16_t super_i=rd16(p+2); p+=4;
 CP*tc=&cl->cp[this_i]; cl->name=cl->cp[tc->a].utf; cl->nlen=cl->cp[tc->a].ulen;
 if(super_i){CP*sc=&cl->cp[super_i]; cl->super_name=cl->cp[sc->a].utf; cl->super_nlen=cl->cp[sc->a].ulen;}
 {int ni=rd16(p); p+=2; cl->iface_count=ni;
  for(int i=0;i<ni;i++){uint16_t ii=rd16(p);p+=2;CP*ic=&cl->cp[ii];cl->iface_names[i]=cl->cp[ic->a].utf;cl->iface_nlens[i]=cl->cp[ic->a].ulen;}}
 cl->field_count=rd16(p); p+=2; if(cl->field_count>96)finish(17);
 for(int i=0;i<cl->field_count;i++){
  Field*f=&cl->fields[i];
  f->access=rd16(p); p+=2; uint16_t ni=rd16(p),di=rd16(p+2); p+=4;
  f->name=cl->cp[ni].utf; f->nlen=cl->cp[ni].ulen; f->offset=i;
  f->desc=cl->cp[di].utf; f->dlen=cl->cp[di].ulen;
  int at=rd16(p); p+=2;
  for(int j=0;j<at;j++){uint16_t an=rd16(p);uint32_t al=rd32(p+2);p+=6;
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"RuntimeVisibleAnnotations")){f->ann=p;f->ann_count=rd16(p);}
   p+=al;}
 }
 cl->method_count=rd16(p); p+=2; if(cl->method_count>288)finish(17);
 for(int i=0;i<cl->method_count;i++){
  Method*m=&cl->methods[i]; m->cls=cl;
  m->access=rd16(p); p+=2; uint16_t ni=rd16(p),di=rd16(p+2); p+=4;
  m->name=cl->cp[ni].utf; m->nlen=cl->cp[ni].ulen;
  m->desc=cl->cp[di].utf; m->dlen=cl->cp[di].ulen;
  int at=rd16(p); p+=2;
  for(int j=0;j<at;j++){uint16_t an=rd16(p);uint32_t al=rd32(p+2);p+=6;
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"RuntimeVisibleAnnotations")){m->ann=p;m->ann_count=rd16(p);}
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"AnnotationDefault")){m->ann_default=p;}
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"RuntimeVisibleParameterAnnotations")){m->param_ann=p;}
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"Code")){m->clen=rd32(p+4);m->code=p+8;const uint8_t*q=p+8+m->clen;m->exc_count=rd16(q);q+=2;if(m->exc_count>32)finish(17); /* dev61 bound, loud */for(int e=0;e<m->exc_count;e++){m->exc[e].start=rd16(q);m->exc[e].end=rd16(q+2);m->exc[e].handler=rd16(q+4);m->exc[e].catch_type=rd16(q+6);q+=8;}
   int ca=rd16(q);q+=2;for(int e=0;e<ca;e++){uint16_t cn2=rd16(q);uint32_t cl2=rd32(q+2);q+=6;
    if(eqs(cl->cp[cn2].utf,cl->cp[cn2].ulen,"LineNumberTable")){m->line_count=rd16(q);m->lines=q+2;}
    q+=cl2;}}
   p+=al;}
 }
 {int at=rd16(p); p+=2;
  for(int j=0;j<at;j++){uint16_t an=rd16(p);uint32_t al=rd32(p+2);p+=6;
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"RuntimeVisibleAnnotations")){cl->ann=p;cl->ann_count=rd16(p);}
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"SourceFile")){CP*se=&cl->cp[rd16(p)];cl->src=se->utf;cl->src_len=se->ulen;}
   if(eqs(cl->cp[an].utf,cl->cp[an].ulen,"BootstrapMethods")){
    int nb=rd16(p); cl->boot_count=nb; const uint8_t*q=p+2;
    for(int b=0;b<nb&&b<16;b++){q+=2;int na2=rd16(q);q+=2;
     cl->boot_recipe[b]=na2?rd16(q):0;
     cl->boot_impl[b]=na2>1?rd16(q+2):0; q+=2*na2;}
   }
   p+=al;}}
 return cl;
}
static Class* find_class(const uint8_t*name,uint16_t nlen){
 for(int i=0;i<class_count;i++)if(eq(classes[i].name,classes[i].nlen,name,nlen))return &classes[i];
 return 0;
}
static Method* find_method(Class*cl,const uint8_t*name,uint16_t nlen,const uint8_t*desc,uint16_t dlen){
 for(int i=0;i<cl->method_count;i++){Method*m=&cl->methods[i];
  if(eq(m->name,m->nlen,name,nlen)&&(!desc||eq(m->desc,m->dlen,desc,dlen)))return m;}
 return 0;
}
static int arg_count(const uint8_t*desc,uint16_t dlen){
 int n=0; for(int i=1;i<dlen&&desc[i]!=')';i++){n++; if(desc[i]=='L'){while(desc[i]!=';')i++;} if(desc[i]=='[')n--;}
 return n;
}
static JString* js_alloc_cap(int64_t n,int64_t cap){
 if(n<0||n>JS_MAX||cap<n||cap>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
 JString*j=alloc(sizeof(JString)+cap); j->magic=JS_MAGIC; j->len=n; j->cap=cap; j->data[n]=0; return j;
}
static JString* js_alloc(int64_t n){return js_alloc_cap(n,n);}
static JString* js_alloc_builder(void){return js_alloc_cap(0,JS_MAX);}
static int is_jstring(int64_t v); /* dev50: header magic check */
static JString* make_string(const uint8_t*s,int n){
 JString*j=js_alloc(n); for(int i=0;i<n;i++)j->data[i]=s[i]; return j;
}
static int64_t invoke(Method*m,int64_t*args,int nargs);
static int64_t svc_call(JString*op,int64_t data,int string_mode); /* dev61 */
static void run_clinit(Class*cl){
 if(!cl||cl->clinit_done||cl->clinit_running)return;
 cl->clinit_running=1;
 if(cl->super_name){Class*sup=find_class(cl->super_name,cl->super_nlen);if(sup)run_clinit(sup);}
 for(int i=0;i<cl->method_count;i++)
  if(eqs(cl->methods[i].name,cl->methods[i].nlen,"<clinit>")){invoke(&cl->methods[i],0,0);break;}
 cl->clinit_running=0;cl->clinit_done=1;
}
static int64_t capture_trace(Object*o,int skip_ctor);
static void raise_named(const char*name){
 Object*o=alloc(sizeof(Object)); int n=0; while(name[n])n++;
 o->exc_name=(const uint8_t*)name; o->exc_nlen=n; pending_exc=o;
 capture_trace(o,0); /* dev59: implicit exceptions carry a trace */
}
/* dev56: exception carrying a cause (f1, as getCause reads it), and
   the TSC clock the timed waits use. nanoTime is TSC/3, an assumed
   3 GHz TSC: timeouts are approximate, stated in README/PROFILE. */
static void raise_cause(const char*name,int64_t cause){
 raise_named(name); ((Object*)pending_exc)->f[1]=cause;
}
static int64_t tsc_ns(void){
 uint32_t lo,hi;__asm__ volatile("rdtsc":"=a"(lo),"=d"(hi));
 return (int64_t)(((uint64_t)hi<<32|lo)/3);
}
/* TimeUnit object: f0 = nanoseconds per unit (0 = null unit, treated
   as milliseconds, the pre-dev56 proof passed null). */
static int64_t unit_ns(int64_t u){
 if(!u)return 1000000;
 int64_t v=((Object*)(uintptr_t)u)->f[0];
 return v>0?v:1000000;
}
static int exc_matches(Method*m,ExcHandler*h){
 if(!h->catch_type)return 1; /* catch-all (finally) */
 CP*cc=&m->cls->cp[h->catch_type];
 const uint8_t*cn=m->cls->cp[cc->a].utf; uint16_t cnn=m->cls->cp[cc->a].ulen;
 Object*o=(Object*)pending_exc;
 if(o->cls){ /* slot exception: walk the superclass chain */
  for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
   if(eq(c->name,c->nlen,cn,cnn))return 1;
  /* chain ends at a native superclass (e.g. RuntimeException) */
  const uint8_t*sn=0;uint16_t snl=0;
  for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
   if(c->super_name){sn=c->super_name;snl=c->super_nlen;}
  if(sn){o=(Object*)pending_exc; /* fall through with native name below */
   if(eq(sn,snl,cn,cnn))return 1;
   if(eqs(sn,snl,"java/lang/RuntimeException"))
    return eqs(cn,cnn,"java/lang/Exception")||eqs(cn,cnn,"java/lang/Throwable");
   if(eqs(sn,snl,"java/lang/Exception")||eqs(sn,snl,"java/io/IOException"))
    return eqs(cn,cnn,"java/lang/Exception")||eqs(cn,cnn,"java/lang/Throwable");
  }
  return eqs(cn,cnn,"java/lang/Throwable");
 }
 if(o->exc_name){
  if(eq(o->exc_name,o->exc_nlen,cn,cnn))return 1;
  if(eqs(cn,cnn,"java/lang/Throwable"))return 1;
  /* native hierarchy, the part jobs catch on */
  int runtime=eqs(o->exc_name,o->exc_nlen,"java/lang/RuntimeException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/NullPointerException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/ArithmeticException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/ClassCastException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/IndexOutOfBoundsException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/ArrayIndexOutOfBoundsException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/NegativeArraySizeException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/IllegalArgumentException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/NumberFormatException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/IllegalStateException")||
   eqs(o->exc_name,o->exc_nlen,"java/lang/IllegalThreadStateException");
  if(runtime&&(eqs(cn,cnn,"java/lang/RuntimeException")||eqs(cn,cnn,"java/lang/Exception")))return 1;
  if(eqs(o->exc_name,o->exc_nlen,"java/lang/NumberFormatException")&&
     eqs(cn,cnn,"java/lang/IllegalArgumentException"))return 1;
  if(eqs(o->exc_name,o->exc_nlen,"java/util/concurrent/CancellationException")&&
     (eqs(cn,cnn,"java/lang/IllegalStateException")||
      eqs(cn,cnn,"java/lang/RuntimeException")))return 1;
  if(eqs(cn,cnn,"java/lang/Exception"))return 1; /* every other native exc is an Exception */
  if(eqs(o->exc_name,o->exc_nlen,"java/io/UnsupportedEncodingException")&&
     eqs(cn,cnn,"java/io/IOException"))return 1;
  if(eqs(o->exc_name,o->exc_nlen,"java/lang/reflect/InvocationTargetException")&&
     eqs(cn,cnn,"java/lang/ReflectiveOperationException"))return 1;
 }
 return 0;
}
/* returns handler pc, or -1 to unwind; on handler, stack reset to [exc] */
static int dispatch_exc(Method*m,uint32_t instr_pc,int64_t*stack,int*sp){
 for(int i=0;i<m->exc_count;i++){ExcHandler*h=&m->exc[i];
  if(instr_pc>=h->start&&instr_pc<h->end&&exc_matches(m,h)){
   stack[0]=(int64_t)(uintptr_t)pending_exc; *sp=1; pending_exc=0; return h->handler;}}
 return -1;
}

/* Green threads: cooperative + bytecode-count preemption, own stacks.
   Native API umi/Thread.start(String,int)->id, join(id), yield(). */
extern void ctx_switch(uint64_t*old_rsp,uint64_t new_rsp);
typedef struct{uint64_t rsp;int state;Method*m;int64_t arg;int64_t result;int64_t target;int interrupted;uint8_t stack[131072];} GThread; /* dev58: interrupt flag */ /* dev50: JS_MAX stack buffers */
static GThread gthreads[8]; static int64_t*thread_objs=thread_objs_fwd; /* dev60: Thread object per green thread */ static int lock_owner=-1; static int lock_count=0;
/* dev63: ThreadGroup. Group object layout: f0 name, f1 parent,
   f2 maxPriority, f3 daemon flag; exc_name tag "threadgroup".
   Thread object f6 is its group. Registry holds every group so
   activeCount/enumerate can walk subgroups; root "system" and
   "main" are created lazily, as the host JVM shapes them. */
static int gcurrent; static int64_t*group_objs=group_objs_fwd; static int*group_count_ptr=&group_count_fwd;
#define group_count (*group_count_ptr)
static int64_t root_group, main_group;
static int is_group_obj(int64_t v){
 if(!v||is_jstring(v))return 0;
 Object*o=(Object*)(uintptr_t)v;
 return o->exc_nlen==11&&eqs(o->exc_name,11,"threadgroup");}
static int64_t make_group(const char*name,int64_t parent){
 Object*g=alloc(sizeof(Object));
 g->exc_name=(const uint8_t*)"threadgroup";g->exc_nlen=11;
 int n=0;while(name[n])n++;
 g->f[0]=(int64_t)(uintptr_t)make_string((const uint8_t*)name,n);
 g->f[1]=parent;g->f[2]=10;
 int64_t v=(int64_t)(uintptr_t)g;
 if(group_count<32)group_objs[group_count++]=v;
 return v;}
static void ensure_groups(void){
 if(main_group)return;
 root_group=make_group("system",0);
 main_group=make_group("main",root_group);}
static int64_t current_group(void){
 ensure_groups();
 if(thread_objs[gcurrent]){
  int64_t g=((Object*)(uintptr_t)thread_objs[gcurrent])->f[6];
  if(g)return g;}
 return main_group;}
static int group_contains(int64_t group,int64_t sub){
 for(int64_t g=sub;g;g=((Object*)(uintptr_t)g)->f[1])
  if(g==group)return 1;
 return 0;}
static int64_t thread_group_of(int id){
 if(thread_objs[id]){
  int64_t g=((Object*)(uintptr_t)thread_objs[id])->f[6];
  if(g)return g;}
 ensure_groups();return main_group;}
static int thread_daemon_of(int id){
 return thread_objs[id]&&((Object*)(uintptr_t)thread_objs[id])->f[4];}
typedef struct{int64_t obj;int owner;int count;int waiters[8];int wcount;} Monitor;
static Monitor monitors[64]; static int monitor_count;
static Monitor* monitor_for(int64_t obj){
 for(int i=0;i<monitor_count;i++)if(monitors[i].obj==obj)return &monitors[i];
 Monitor*m=&monitors[monitor_count++];m->obj=obj;m->owner=-1;m->count=0;m->wcount=0;return m;} static int gthread_count=1; static int main_state_init=0;
static void thread_trampoline(void);
static void schedule(void){
 if(!main_state_init){gthreads[0].state=1;main_state_init=1;}
 int n=gthread_count;
 for(int k=1;k<=n;k++){
  int nxt=(gcurrent+k)%n;
  if(gthreads[nxt].state==1&&nxt!=gcurrent){
   int prev=gcurrent; gcurrent=nxt;
   ctx_switch(&gthreads[prev].rsp,gthreads[nxt].rsp);
   return;
  }
 }
}
/* dev58: thread interruption. interrupt_thread sets the flag and
   wakes a state-3 waiter (monitor wait / latch / semaphore); the
   blocking point then clears the flag and raises
   InterruptedException, as Java specifies. Synchronized entry is
   NOT interruptible and does not consult the flag. */
static void interrupt_thread(int id){
 if(id<0||id>=gthread_count||gthreads[id].state==2)return;
 gthreads[id].interrupted=1;
 if(gthreads[id].state==3)gthreads[id].state=1;
}
static int check_interrupt(void){
 if(!gthreads[gcurrent].interrupted)return 0;
 gthreads[gcurrent].interrupted=0;
 raise_named("java/lang/InterruptedException");return 1;
}
static void monitor_enter(int64_t obj){
 Monitor*m=monitor_for(obj);
 while(m->owner!=-1&&m->owner!=gcurrent)schedule();
 m->owner=gcurrent;m->count++;}
static void monitor_exit(int64_t obj){
 Monitor*m=monitor_for(obj);
 if(m->owner==gcurrent&&--m->count<=0){m->owner=-1;m->count=0;}}
static void monitor_wait(int64_t obj,int64_t timeout_ms){
 Monitor*m=monitor_for(obj);
 int saved=m->count;m->owner=-1;m->count=0;
 m->waiters[m->wcount++]=gcurrent;
 int64_t deadline=timeout_ms>0?tsc_ns()+timeout_ms*1000000:0;
 for(;;){
  int listed=0;for(int i=0;i<m->wcount;i++)if(m->waiters[i]==gcurrent)listed=1;
  if(!listed)break; /* notified */
  if(gthreads[gcurrent].interrupted)break;
  if(deadline&&tsc_ns()>=deadline)break;
  if(deadline){schedule();}
  else{gthreads[gcurrent].state=3;schedule();}
 }
 /* remove ourselves if still listed (interrupt/timeout path) */
 for(int i=0;i<m->wcount;i++)if(m->waiters[i]==gcurrent){
  for(int j=i;j<m->wcount-1;j++)m->waiters[j]=m->waiters[j+1];m->wcount--;break;}
 gthreads[gcurrent].state=1;
 monitor_enter(obj);m->count=saved;
 check_interrupt();}
static void monitor_notify(int64_t obj,int all){
 Monitor*m=monitor_for(obj);
 int n=all?m->wcount:(m->wcount?1:0);
 for(int i=0;i<n;i++)gthreads[m->waiters[i]].state=1;
 for(int i=n;i<m->wcount;i++)m->waiters[i-n]=m->waiters[i];
 m->wcount-=n;}
/* dev57/dev63: deliver an uncaught exception as Java does:
   the thread's own handler first, else its ThreadGroup (a slot
   subclass overriding uncaughtException wins; the default group
   behaviour delegates to the parent group, and the root group to
   the default handler). No handler anywhere: dropped, stated
   limit (Java prints to stderr; no stderr channel in the frame).
   A handler that itself throws: dropped too, as Java drops it. */
static void invoke_ueh(int64_t handler,int64_t thread,int64_t exc){
 Object*h=(Object*)(uintptr_t)handler; Method*m=0;
 if(h->cls)for(Class*c=h->cls;c&&!m;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
  m=find_method(c,(const uint8_t*)"uncaughtException",17,0,0);
 if(!m)return;
 int64_t a[3]={handler,thread,exc};
 invoke(m,a,3);
 if(pending_exc)pending_exc=0;}
static void call_ueh_thread(int64_t thread,int64_t exc){
 if(!exc)return;
 ensure_groups();
 if(!thread){Object*t=alloc(sizeof(Object));t->f[2]=gcurrent;t->f[5]=5;
  t->f[6]=current_group();thread=(int64_t)(uintptr_t)t;}
 Object*to=(Object*)(uintptr_t)thread;
 if(to->f[3]){invoke_ueh(to->f[3],thread,exc);return;}
 for(int64_t g=to->f[6]?to->f[6]:main_group;g;
     g=((Object*)(uintptr_t)g)->f[1]){
  Object*go=(Object*)(uintptr_t)g;
  if(go->cls){ /* slot subclass override */
   Method*m=0;
   for(Class*c=go->cls;c&&!m;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
    m=find_method(c,(const uint8_t*)"uncaughtException",17,0,0);
   if(m){int64_t a[3]={g,thread,exc};invoke(m,a,3);
    if(pending_exc)pending_exc=0;return;}}
  if(!go->f[1]){ /* root: default handler */
   if(default_ueh)invoke_ueh(default_ueh,thread,exc);
   return;}}}
static void call_ueh(int64_t exc){
 call_ueh_thread(thread_objs[gcurrent],exc);}
/* dev63: job completion waits for live non-daemon threads, as a
   JVM waits before exit; daemon threads do not block it. The
   invoking (main) thread is excluded. A non-daemon thread parked
   forever hangs the job to its deadline, exactly as Java hangs. */
static void wait_non_daemon(void){
 for(;;){
  int live=0;
  for(int id=1;id<gthread_count;id++)
   if(gthreads[id].state!=2&&gthreads[id].state!=0&&
      !thread_daemon_of(id))live=1;
  if(!live)return;
  schedule();}}
/* ExecutorService worker: target is the executor Object, m is NULL.
   Layout: f0 workers, f1 queued, f2 ring head, f3 shutdown,
   tasks f[10..41], futures f[42..73], kinds f[74..105] (0 Runnable,
   1 Callable), worker thread ids f[110..117]. Queue holds 32. */
static void executor_worker(int64_t exptr){
 Object*ex=(Object*)(uintptr_t)exptr;
 for(;;){
  if(!ex->f[1]){
   if(ex->f[3])return;
   schedule(); continue;
  }
  int slot=(int)ex->f[2];
  int64_t task=ex->f[10+slot]; int64_t fut=ex->f[42+slot]; int64_t kind=ex->f[74+slot];
  ex->f[10+slot]=0; ex->f[42+slot]=0;
  ex->f[2]=(slot+1)%32; ex->f[1]--;
  Object*to=(Object*)(uintptr_t)task; Method*m=0;
  const char*mn=kind?"call":"run"; int mnl=kind?4:3;
  if(to&&to->cls)for(Class*c=to->cls;c&&!m;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
   m=find_method(c,(const uint8_t*)mn,mnl,0,0);
  Object*fo=fut?(Object*)(uintptr_t)fut:0;
  if(fo&&fo->f[4]){fo->f[0]=1;continue;} /* cancelled while queued: never runs */
  if(fo){fo->f[5]=1;fo->f[7]=gcurrent;} /* dev58: runner for cancel(true) */
  gthreads[gcurrent].interrupted=0; /* worker flag cleared between tasks */
  int64_t r=0;
  if(m)r=invoke(m,&task,1);
  gthreads[gcurrent].interrupted=0;
  if(fo&&fo->f[4]){ /* dev58: cancelled while running; discard outcome */
   if(pending_exc)pending_exc=0; fo->f[5]=0; fo->f[0]=1;
  } else if(fo&&fo->f[6]){ /* dev57 execute(): no Future, handler gets it */
   if(pending_exc){int64_t e=(int64_t)(uintptr_t)pending_exc;pending_exc=0;call_ueh(e);}
   fo->f[5]=0; fo->f[0]=1;
  } else if(fo){
   if(pending_exc){fo->f[2]=(int64_t)(uintptr_t)pending_exc;pending_exc=0;}
   else if(!fo->f[3])fo->f[1]=r;
   fo->f[5]=0; fo->f[0]=1;
  } else if(pending_exc)pending_exc=0;
 }
}
static void thread_trampoline(void){
 GThread*t=&gthreads[gcurrent];
 if(!t->m){executor_worker(t->target);t->state=2;schedule();finish(17);}
 if(t->target)t->result=invoke(t->m,&t->target,1);else t->result=invoke(t->m,&t->arg,1);
 if(pending_exc){int64_t e=(int64_t)(uintptr_t)pending_exc;pending_exc=0;call_ueh(e);} /* dev57 */
 t->state=2;
 schedule();
 finish(17);
}
static int thread_start_target(Method*m,int64_t target);
static int thread_start(Method*m,int64_t arg){
 if(gthread_count>=8)finish(17);
 int id=gthread_count++;
 GThread*t=&gthreads[id];
 t->m=m;t->arg=arg;t->state=1;t->result=0;t->interrupted=0;t->target=0;
 uint64_t*sp=(uint64_t*)(((uintptr_t)t->stack+sizeof(t->stack))&~15ULL);
 *--sp=0;
 *--sp=(uint64_t)thread_trampoline;
 for(int i=0;i<6;i++)*--sp=0;
 t->rsp=(uint64_t)sp;
 return id;
}
static int thread_start_target(Method*m,int64_t target){
 int id=thread_start(m,0);gthreads[id].target=target;return id;
}
static int thread_start_executor(int64_t ex){
 int id=thread_start(0,0);gthreads[id].target=ex;return id;
}
static int64_t thread_join(int id){
 while(gthreads[id].state!=2){if(check_interrupt())return 0;schedule();}
 return gthreads[id].result;
}


/* NetRexx runtime personality (native): Rexx/RexxIO/RexxDate subset
   sufficient for testdate.class. Date/time from CMOS RTC. */
static int rtc_read(int reg){outb(0x70,reg);return inb(0x71);}
static int bcd(int v){return (v>>4)*10+(v&15);}
static void rtc_now(int*Y,int*M,int*D,int*h,int*m,int*sec){
 while(rtc_read(0x0a)&0x80){}
 *sec=bcd(rtc_read(0));*m=bcd(rtc_read(2));*h=bcd(rtc_read(4));
 *D=bcd(rtc_read(7));*M=bcd(rtc_read(8));*Y=2000+bcd(rtc_read(9));
}
static int is_leap(int y){return y%4==0&&(y%100!=0||y%400==0);}
static const int mdays[12]={31,28,31,30,31,30,31,31,30,31,30,31};
static int64_t days_from_civil(int y,int m,int d){
 /* days since 0001-01-01 (that day = 1, Rexx base) */
 int64_t days=0;
 for(int yy=1;yy<y;yy++)days+=is_leap(yy)?366:365;
 for(int mm=1;mm<m;mm++)days+=mdays[mm-1]+(mm==2&&is_leap(y)?1:0);
 return days+d;
}
static void civil_from_days(int64_t days,int*y,int*m,int*d){
 int yy=1;
 while(1){int dy=is_leap(yy)?366:365;if(days<=dy)break;days-=dy;yy++;}
 int mm=1;
 while(1){int dm=mdays[mm-1]+(mm==2&&is_leap(yy)?1:0);if(days<=dm)break;days-=dm;mm++;}
 *y=yy;*m=mm;*d=(int)days;
}
static const char* month_names[12]={"January","February","March","April","May","June","July","August","September","October","November","December"};
static const char* day_names[7]={"Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"};
static int day_of_year(int y,int m,int d){int n=d;for(int mm=1;mm<m;mm++)n+=mdays[mm-1]+(mm==2&&is_leap(y)?1:0);return n;}
static void fmt_int(char*buf,int*pos,int64_t v,int width){
 /* dev74: magnitude in uint64 so Long.MIN_VALUE formats instead
    of overflowing on negation (proof74 caught the garble) */
 char tmp[24];int ti=0;uint64_t u;
 if(v<0){buf[(*pos)++]='-';u=(uint64_t)(-(v+1))+1;}else u=(uint64_t)v;
 if(!u)tmp[ti++]='0';while(u){tmp[ti++]='0'+u%10;u/=10;}
 for(int i=ti;i<width;i++)buf[(*pos)++]='0';
 while(ti)buf[(*pos)++]=tmp[--ti];
}
static void fmt_str(char*buf,int*pos,const char*s){while(*s)buf[(*pos)++]=*s++;}
static JString* rexx_from_buf(char*buf,int len){return make_string((const uint8_t*)buf,len);}
static int parse_int_str(JString*j,int*pos){
 int v=0;while(*pos<j->len&&(j->data[*pos]<'0'||j->data[*pos]>'9'))(*pos)++;
 while(*pos<j->len&&j->data[*pos]>='0'&&j->data[*pos]<='9'){v=v*10+(j->data[*pos]-'0');(*pos)++;}
 return v;
}
static int month_from_name(JString*j){
 const char*abbr[12]={"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
 for(int i=0;i<j->len-2;i++)for(int m=0;m<12;m++)
  if(j->data[i]==abbr[m][0]&&j->data[i+1]==abbr[m][1]&&j->data[i+2]==abbr[m][2])return m+1;
 return 1;
}
static void parse_date_input(JString*in,char fmt,int*y,int*m,int*d){
 int pos=0;
 if(fmt=='b'||fmt=='B'){civil_from_days(parse_int_str(in,&pos)+1,y,m,d);return;}
 if(fmt=='c'||fmt=='C'){int64_t base=days_from_civil(2000,1,1)-1;civil_from_days(base+parse_int_str(in,&pos),y,m,d);return;}
 if(fmt=='s'||fmt=='S'){int v=parse_int_str(in,&pos);*y=v/10000;*m=(v/100)%100;*d=v%100;return;}
 if(fmt=='j'||fmt=='J'){int v=parse_int_str(in,&pos);*y=v/1000;int doy=v%1000;civil_from_days(days_from_civil(*y,1,1)+doy-1,y,m,d);return;}
 /* normal: d Mon yyyy */
 *d=parse_int_str(in,&pos);*m=month_from_name(in);*y=parse_int_str(in,&pos);
 if(*y<100)*y+=2000;
}
static JString* rexx_date(JString*opt,JString*in,JString*infmt,JString*sep){
 int y,mo,d,h,mi,se; rtc_now(&y,&mo,&d,&h,&mi,&se);
 if(in)parse_date_input(in,infmt?infmt->data[0]:'n',&y,&mo,&d);
 char o=opt?opt->data[0]:'N';
 char buf[128];int pos=0;
 int64_t base=days_from_civil(y,mo,d);
 char s1=sep?sep->data[0]:0;
 switch(o){
  case 'N': case 'n': fmt_int(buf,&pos,d,2);fmt_str(buf,&pos," ");fmt_str(buf,&pos,month_names[mo-1]);buf[pos-1]=0;pos-=1; /* trim to abbrev below */
    /* rebuild properly */
    pos=0;fmt_int(buf,&pos,d,0);buf[pos++]=' ';
    for(int i=0;i<3;i++)buf[pos++]=month_names[mo-1][i];
    buf[pos++]=' ';fmt_int(buf,&pos,y,4);break;
  case 'S': case 's': fmt_int(buf,&pos,y,4);if(s1)buf[pos++]=s1;fmt_int(buf,&pos,mo,2);if(s1)buf[pos++]=s1;fmt_int(buf,&pos,d,2);break;
  case 'E': case 'e': fmt_int(buf,&pos,d,2);buf[pos++]='/';fmt_int(buf,&pos,mo,2);buf[pos++]='/';fmt_int(buf,&pos,y%100,2);break;
  case 'O': case 'o': fmt_int(buf,&pos,y%100,2);buf[pos++]='/';fmt_int(buf,&pos,mo,2);buf[pos++]='/';fmt_int(buf,&pos,d,2);break;
  case 'U': case 'u': fmt_int(buf,&pos,mo,2);buf[pos++]='/';fmt_int(buf,&pos,d,2);buf[pos++]='/';fmt_int(buf,&pos,y%100,2);break;
  case 'J': case 'j': fmt_int(buf,&pos,y,4);fmt_int(buf,&pos,day_of_year(y,mo,d),3);break;
  case 'D': case 'd': fmt_int(buf,&pos,day_of_year(y,mo,d),0);break;
  case 'B': case 'b': fmt_int(buf,&pos,base-1,0);break;
  case 'C': case 'c': fmt_int(buf,&pos,base-(days_from_civil(2000,1,1)-1),0);break;
  case 'I': case 'i': fmt_int(buf,&pos,base-days_from_civil(1970,1,1),0);break;
  case 'M': case 'm': fmt_str(buf,&pos,month_names[mo-1]);break;
  case 'W': case 'w': fmt_str(buf,&pos,day_names[(base-1)%7]);break;
  default:
   if(opt&&opt->len>1){fmt_str(buf,&pos,day_names[(base-1)%7]);}
   else {pos=0;fmt_int(buf,&pos,d,0);buf[pos++]=' ';for(int i=0;i<3;i++)buf[pos++]=month_names[mo-1][i];buf[pos++]=' ';fmt_int(buf,&pos,y,4);}
   break;
 }
 return rexx_from_buf(buf,pos);
}
static JString* rexx_time(char o){
 int y,mo,d,h,mi,se; rtc_now(&y,&mo,&d,&h,&mi,&se);
 char buf[64];int pos=0;
 switch(o){
  case 'C': case 'c': {int hh=h%12;if(!hh)hh=12;fmt_int(buf,&pos,hh,0);buf[pos++]=':';fmt_int(buf,&pos,mi,2);fmt_str(buf,&pos,h<12?"am":"pm");break;}
  case 'H': case 'h': fmt_int(buf,&pos,h,0);break;
  case 'M': case 'm': fmt_int(buf,&pos,h*60+mi,0);break;
  case 'S': case 's': fmt_int(buf,&pos,h*3600+mi*60+se,0);break;
  case 'L': case 'l': fmt_int(buf,&pos,h,2);buf[pos++]=':';fmt_int(buf,&pos,mi,2);buf[pos++]=':';fmt_int(buf,&pos,se,2);fmt_str(buf,&pos,".000000");break;
  case 'E': case 'e': case 'R': case 'r': fmt_str(buf,&pos,"0.000000");break;
  case 'O': case 'o': fmt_int(buf,&pos,h,2);buf[pos++]=':';fmt_int(buf,&pos,mi,2);buf[pos++]=':';fmt_int(buf,&pos,se,2);break;
  default: fmt_int(buf,&pos,h,2);buf[pos++]=':';fmt_int(buf,&pos,mi,2);buf[pos++]=':';fmt_int(buf,&pos,se,2);break;
 }
 return rexx_from_buf(buf,pos);
}

static void print_unresolved(const char*what,const uint8_t*cname,uint16_t cnlen,const uint8_t*mname,uint16_t mnlen,const uint8_t*desc,uint16_t dlen){
 sputs(what);sputc(' ');for(int i=0;i<cnlen;i++)sputc(cname[i]);sputc('.');
 for(int i=0;i<mnlen;i++)sputc(mname[i]);for(int i=0;i<dlen;i++)sputc(desc[i]);sputc(10);
}

/* java/lang core subset (native) */
static JString* js_from(const char*s){int n=0;while(s[n])n++;return make_string((const uint8_t*)s,n);}
/* dev66: native-built arrays carry the same typed header as
   bytecode arrays (magic+atype, component descriptor or 0,
   length), so instanceof/checkcast/aastore/getClass verify them
   too. Data pointer is header+3; length is still data[-1], so
   existing native readers are unchanged. atype 4..11 primitive,
   12 reference; comp is a descriptor ("Ljava/lang/String;"). */
static int64_t* alloc_typed_array(int64_t n,int atype,const char*comp){
 JString*cs=comp?js_from(comp):0;
 if(cs)temp_roots[temp_root_count++]=(int64_t)(uintptr_t)cs;
 int64_t*a=alloc((n+3)*8);
 if(cs)temp_root_count--;
 a[0]=0x4152525459504500LL+atype;
 a[1]=cs?(int64_t)(uintptr_t)cs:0; a[2]=n;
 return a+3;}
static int64_t* alloc_ref_array(int64_t n,const char*comp){
 return alloc_typed_array(n,12,comp);}
/* dev67: component descriptor already a JString (annotation and
   enum array types are known only at run time). */
static int64_t* alloc_ref_array_js(int64_t n,JString*comp){
 if(comp)temp_roots[temp_root_count++]=(int64_t)(uintptr_t)comp;
 int64_t*a=alloc((n+3)*8);
 if(comp)temp_root_count--;
 a[0]=0x4152525459504500LL+12;
 a[1]=comp?(int64_t)(uintptr_t)comp:0; a[2]=n;
 return a+3;}
static int prim_atype(uint8_t c){
 return c=='Z'?4:c=='C'?5:c=='F'?6:c=='D'?7:c=='B'?8:c=='S'?9:
  c=='I'?10:c=='J'?11:0;}
static JString* js_slice(JString*a,int from,int to){
 if(from<0)from=0;if(to>a->len)to=a->len;if(to<from)to=from;
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)a;
 JString*j=js_alloc(to-from);temp_root_count--;for(int i=0;i<j->len;i++)j->data[i]=a->data[from+i];
 return j;
}
static int js_eq(JString*a,JString*b){
 /* dev60: non-String keys (Thread in getAllStackTraces) must not
    compare equal through the len offset; identity only. */
 if(!a||!b)return a==b;
 if(a->magic!=JS_MAGIC||b->magic!=JS_MAGIC)return a==b;
 if(a->len!=b->len)return 0;
 for(int i=0;i<a->len;i++)if(a->data[i]!=b->data[i])return 0;return 1;
}
/* dev49: UTF-16 semantics. Storage stays canonical UTF-8 (WTF-8 for
   lone surrogates) so wire/log/JSON boundaries are byte-identical;
   every Java-visible operation works in UTF-16 code units. */
/* dev50: shared scratch (was per-site static/stack JS_MAX buffers;
   BSS must fit the 40 MiB template). Same non-reentrancy class as
   u16buf already was: native string ops do not yield, and nested
   value_to_string/format use distinct buffers below. */
static uint16_t u16buf[JS_MAX+2]; static uint16_t ubuf[JS_MAX+2]; static uint16_t obuf[JS_MAX+2];
static uint16_t rbuf[JS_MAX+2]; /* dev51: regex replacement units */
static char cbuf1[JS_MAX+1]; static char cbuf2[JS_MAX+1]; static char cbuf3[JS_MAX+1];
static int u8_dec(const uint8_t*s,int n,int pos,uint32_t*cp){
 uint8_t c=s[pos];
 if(c<0x80){*cp=c;return 1;}
 if((c&0xe0)==0xc0&&pos+1<n&&(s[pos+1]&0xc0)==0x80){*cp=((c&31)<<6)|(s[pos+1]&63);return 2;}
 if((c&0xf0)==0xe0&&pos+2<n&&(s[pos+1]&0xc0)==0x80&&(s[pos+2]&0xc0)==0x80){*cp=((c&15)<<12)|((s[pos+1]&63)<<6)|(s[pos+2]&63);return 3;}
 if((c&0xf8)==0xf0&&pos+3<n&&(s[pos+1]&0xc0)==0x80&&(s[pos+2]&0xc0)==0x80&&(s[pos+3]&0xc0)==0x80){*cp=((c&7)<<18)|((s[pos+1]&63)<<12)|((s[pos+2]&63)<<6)|(s[pos+3]&63);return 4;}
 *cp=0xfffd;return 1;}
static int u8_enc(char*out,uint32_t cp){
 if(cp<0x80){out[0]=cp;return 1;}
 if(cp<0x800){out[0]=0xc0|(cp>>6);out[1]=0x80|(cp&63);return 2;}
 if(cp<0x10000){out[0]=0xe0|(cp>>12);out[1]=0x80|((cp>>6)&63);out[2]=0x80|(cp&63);return 3;}
 out[0]=0xf0|(cp>>18);out[1]=0x80|((cp>>12)&63);out[2]=0x80|((cp>>6)&63);out[3]=0x80|(cp&63);return 4;}
static int js_units(JString*j,uint16_t*buf){
 int n=0,pos=0;if(!j)return 0;
 while(pos<j->len){uint32_t cp;int adv=u8_dec((uint8_t*)j->data,j->len,pos,&cp);pos+=adv;
  if(cp>=0x10000){cp-=0x10000;buf[n++]=0xd800+(cp>>10);buf[n++]=0xdc00+(cp&1023);}
  else buf[n++]=cp;}
 return n;}
static int js_u16len(JString*j){return js_units(j,u16buf);}
static JString* js_from_units(const uint16_t*u,int n){
 char*buf=cbuf1;int oi=0;
 for(int i=0;i<n;i++){
  if(u[i]>=0xd800&&u[i]<=0xdbff&&i+1<n&&u[i+1]>=0xdc00&&u[i+1]<=0xdfff){
   uint32_t cp=0x10000+(((uint32_t)u[i]-0xd800)<<10)+(u[i+1]-0xdc00);i++;
   if(oi+4>JS_MAX){sputs("JString bound exceeded\n");finish(17);}oi+=u8_enc(buf+oi,cp);}
  else {if(oi+3>JS_MAX){sputs("JString bound exceeded\n");finish(17);}oi+=u8_enc(buf+oi,u[i]);}}
 return rexx_from_buf(buf,oi);}
static JString* make_string_mutf8(const uint8_t*s,int n){
 /* classfile modified UTF-8: NUL as C0 80, astral as surrogate pair
    of 3-byte sequences. Decode to units, re-encode canonical. */
 uint16_t*u=ubuf;int un=0,pos=0;
 while(pos<n&&un<=JS_MAX){uint32_t cp;int adv=u8_dec(s,n,pos,&cp);pos+=adv;
  if(cp>=0x10000){cp-=0x10000;u[un++]=0xd800+(cp>>10);u[un++]=0xdc00+(cp&1023);}
  else u[un++]=cp;}
 return js_from_units(u,un);}
static int32_t js_hash(JString*j){int n=js_units(j,u16buf);uint32_t h=0;
 for(int i=0;i<n;i++)h=h*31+u16buf[i];return (int32_t)h;}
/* dev79: full simple case mapping for every code point, plus
   String full (multi-char) special casing. Tables generated by
   querying host JDK 21 Character.toUpperCase/toLowerCase/
   toTitleCase(int) and String.toUpperCase/toLowerCase(Locale.ROOT)
   over 0..0x10FFFF (make_char79.py records the queries):
   684 upper + 668 lower delta ranges, titlecase = uppercase
   except 58 exceptions (digraphs, Georgian
   Mtavruli), 102 full-uppercase and 1 full-lowercase
   special mappings. Architecture: Tom Dyer. */
static const int32_t uc_case_upper[][3]={
{97,122,-32},{181,181,743},{224,246,-32},{248,254,-32},{255,255,121},
{257,257,-1},{259,259,-1},{261,261,-1},{263,263,-1},{265,265,-1},
{267,267,-1},{269,269,-1},{271,271,-1},{273,273,-1},{275,275,-1},
{277,277,-1},{279,279,-1},{281,281,-1},{283,283,-1},{285,285,-1},
{287,287,-1},{289,289,-1},{291,291,-1},{293,293,-1},{295,295,-1},
{297,297,-1},{299,299,-1},{301,301,-1},{303,303,-1},{305,305,-232},
{307,307,-1},{309,309,-1},{311,311,-1},{314,314,-1},{316,316,-1},
{318,318,-1},{320,320,-1},{322,322,-1},{324,324,-1},{326,326,-1},
{328,328,-1},{331,331,-1},{333,333,-1},{335,335,-1},{337,337,-1},
{339,339,-1},{341,341,-1},{343,343,-1},{345,345,-1},{347,347,-1},
{349,349,-1},{351,351,-1},{353,353,-1},{355,355,-1},{357,357,-1},
{359,359,-1},{361,361,-1},{363,363,-1},{365,365,-1},{367,367,-1},
{369,369,-1},{371,371,-1},{373,373,-1},{375,375,-1},{378,378,-1},
{380,380,-1},{382,382,-1},{383,383,-300},{384,384,195},{387,387,-1},
{389,389,-1},{392,392,-1},{396,396,-1},{402,402,-1},{405,405,97},
{409,409,-1},{410,410,163},{414,414,130},{417,417,-1},{419,419,-1},
{421,421,-1},{424,424,-1},{429,429,-1},{432,432,-1},{436,436,-1},
{438,438,-1},{441,441,-1},{445,445,-1},{447,447,56},{453,453,-1},
{454,454,-2},{456,456,-1},{457,457,-2},{459,459,-1},{460,460,-2},
{462,462,-1},{464,464,-1},{466,466,-1},{468,468,-1},{470,470,-1},
{472,472,-1},{474,474,-1},{476,476,-1},{477,477,-79},{479,479,-1},
{481,481,-1},{483,483,-1},{485,485,-1},{487,487,-1},{489,489,-1},
{491,491,-1},{493,493,-1},{495,495,-1},{498,498,-1},{499,499,-2},
{501,501,-1},{505,505,-1},{507,507,-1},{509,509,-1},{511,511,-1},
{513,513,-1},{515,515,-1},{517,517,-1},{519,519,-1},{521,521,-1},
{523,523,-1},{525,525,-1},{527,527,-1},{529,529,-1},{531,531,-1},
{533,533,-1},{535,535,-1},{537,537,-1},{539,539,-1},{541,541,-1},
{543,543,-1},{547,547,-1},{549,549,-1},{551,551,-1},{553,553,-1},
{555,555,-1},{557,557,-1},{559,559,-1},{561,561,-1},{563,563,-1},
{572,572,-1},{575,576,10815},{578,578,-1},{583,583,-1},{585,585,-1},
{587,587,-1},{589,589,-1},{591,591,-1},{592,592,10783},{593,593,10780},
{594,594,10782},{595,595,-210},{596,596,-206},{598,599,-205},{601,601,-202},
{603,603,-203},{604,604,42319},{608,608,-205},{609,609,42315},
{611,611,-207},{613,613,42280},{614,614,42308},{616,616,-209},
{617,617,-211},{618,618,42308},{619,619,10743},{620,620,42305},
{623,623,-211},{625,625,10749},{626,626,-213},{629,629,-214},
{637,637,10727},{640,640,-218},{642,642,42307},{643,643,-218},
{647,647,42282},{648,648,-218},{649,649,-69},{650,651,-217},{652,652,-71},
{658,658,-219},{669,669,42261},{670,670,42258},{837,837,84},{881,881,-1},
{883,883,-1},{887,887,-1},{891,893,130},{940,940,-38},{941,943,-37},
{945,961,-32},{962,962,-31},{963,971,-32},{972,972,-64},{973,974,-63},
{976,976,-62},{977,977,-57},{981,981,-47},{982,982,-54},{983,983,-8},
{985,985,-1},{987,987,-1},{989,989,-1},{991,991,-1},{993,993,-1},
{995,995,-1},{997,997,-1},{999,999,-1},{1001,1001,-1},{1003,1003,-1},
{1005,1005,-1},{1007,1007,-1},{1008,1008,-86},{1009,1009,-80},{1010,1010,7},
{1011,1011,-116},{1013,1013,-96},{1016,1016,-1},{1019,1019,-1},
{1072,1103,-32},{1104,1119,-80},{1121,1121,-1},{1123,1123,-1},
{1125,1125,-1},{1127,1127,-1},{1129,1129,-1},{1131,1131,-1},{1133,1133,-1},
{1135,1135,-1},{1137,1137,-1},{1139,1139,-1},{1141,1141,-1},{1143,1143,-1},
{1145,1145,-1},{1147,1147,-1},{1149,1149,-1},{1151,1151,-1},{1153,1153,-1},
{1163,1163,-1},{1165,1165,-1},{1167,1167,-1},{1169,1169,-1},{1171,1171,-1},
{1173,1173,-1},{1175,1175,-1},{1177,1177,-1},{1179,1179,-1},{1181,1181,-1},
{1183,1183,-1},{1185,1185,-1},{1187,1187,-1},{1189,1189,-1},{1191,1191,-1},
{1193,1193,-1},{1195,1195,-1},{1197,1197,-1},{1199,1199,-1},{1201,1201,-1},
{1203,1203,-1},{1205,1205,-1},{1207,1207,-1},{1209,1209,-1},{1211,1211,-1},
{1213,1213,-1},{1215,1215,-1},{1218,1218,-1},{1220,1220,-1},{1222,1222,-1},
{1224,1224,-1},{1226,1226,-1},{1228,1228,-1},{1230,1230,-1},{1231,1231,-15},
{1233,1233,-1},{1235,1235,-1},{1237,1237,-1},{1239,1239,-1},{1241,1241,-1},
{1243,1243,-1},{1245,1245,-1},{1247,1247,-1},{1249,1249,-1},{1251,1251,-1},
{1253,1253,-1},{1255,1255,-1},{1257,1257,-1},{1259,1259,-1},{1261,1261,-1},
{1263,1263,-1},{1265,1265,-1},{1267,1267,-1},{1269,1269,-1},{1271,1271,-1},
{1273,1273,-1},{1275,1275,-1},{1277,1277,-1},{1279,1279,-1},{1281,1281,-1},
{1283,1283,-1},{1285,1285,-1},{1287,1287,-1},{1289,1289,-1},{1291,1291,-1},
{1293,1293,-1},{1295,1295,-1},{1297,1297,-1},{1299,1299,-1},{1301,1301,-1},
{1303,1303,-1},{1305,1305,-1},{1307,1307,-1},{1309,1309,-1},{1311,1311,-1},
{1313,1313,-1},{1315,1315,-1},{1317,1317,-1},{1319,1319,-1},{1321,1321,-1},
{1323,1323,-1},{1325,1325,-1},{1327,1327,-1},{1377,1414,-48},
{4304,4346,3008},{4349,4351,3008},{5112,5117,-8},{7296,7296,-6254},
{7297,7297,-6253},{7298,7298,-6244},{7299,7300,-6242},{7301,7301,-6243},
{7302,7302,-6236},{7303,7303,-6181},{7304,7304,35266},{7545,7545,35332},
{7549,7549,3814},{7566,7566,35384},{7681,7681,-1},{7683,7683,-1},
{7685,7685,-1},{7687,7687,-1},{7689,7689,-1},{7691,7691,-1},{7693,7693,-1},
{7695,7695,-1},{7697,7697,-1},{7699,7699,-1},{7701,7701,-1},{7703,7703,-1},
{7705,7705,-1},{7707,7707,-1},{7709,7709,-1},{7711,7711,-1},{7713,7713,-1},
{7715,7715,-1},{7717,7717,-1},{7719,7719,-1},{7721,7721,-1},{7723,7723,-1},
{7725,7725,-1},{7727,7727,-1},{7729,7729,-1},{7731,7731,-1},{7733,7733,-1},
{7735,7735,-1},{7737,7737,-1},{7739,7739,-1},{7741,7741,-1},{7743,7743,-1},
{7745,7745,-1},{7747,7747,-1},{7749,7749,-1},{7751,7751,-1},{7753,7753,-1},
{7755,7755,-1},{7757,7757,-1},{7759,7759,-1},{7761,7761,-1},{7763,7763,-1},
{7765,7765,-1},{7767,7767,-1},{7769,7769,-1},{7771,7771,-1},{7773,7773,-1},
{7775,7775,-1},{7777,7777,-1},{7779,7779,-1},{7781,7781,-1},{7783,7783,-1},
{7785,7785,-1},{7787,7787,-1},{7789,7789,-1},{7791,7791,-1},{7793,7793,-1},
{7795,7795,-1},{7797,7797,-1},{7799,7799,-1},{7801,7801,-1},{7803,7803,-1},
{7805,7805,-1},{7807,7807,-1},{7809,7809,-1},{7811,7811,-1},{7813,7813,-1},
{7815,7815,-1},{7817,7817,-1},{7819,7819,-1},{7821,7821,-1},{7823,7823,-1},
{7825,7825,-1},{7827,7827,-1},{7829,7829,-1},{7835,7835,-59},{7841,7841,-1},
{7843,7843,-1},{7845,7845,-1},{7847,7847,-1},{7849,7849,-1},{7851,7851,-1},
{7853,7853,-1},{7855,7855,-1},{7857,7857,-1},{7859,7859,-1},{7861,7861,-1},
{7863,7863,-1},{7865,7865,-1},{7867,7867,-1},{7869,7869,-1},{7871,7871,-1},
{7873,7873,-1},{7875,7875,-1},{7877,7877,-1},{7879,7879,-1},{7881,7881,-1},
{7883,7883,-1},{7885,7885,-1},{7887,7887,-1},{7889,7889,-1},{7891,7891,-1},
{7893,7893,-1},{7895,7895,-1},{7897,7897,-1},{7899,7899,-1},{7901,7901,-1},
{7903,7903,-1},{7905,7905,-1},{7907,7907,-1},{7909,7909,-1},{7911,7911,-1},
{7913,7913,-1},{7915,7915,-1},{7917,7917,-1},{7919,7919,-1},{7921,7921,-1},
{7923,7923,-1},{7925,7925,-1},{7927,7927,-1},{7929,7929,-1},{7931,7931,-1},
{7933,7933,-1},{7935,7935,-1},{7936,7943,8},{7952,7957,8},{7968,7975,8},
{7984,7991,8},{8000,8005,8},{8017,8017,8},{8019,8019,8},{8021,8021,8},
{8023,8023,8},{8032,8039,8},{8048,8049,74},{8050,8053,86},{8054,8055,100},
{8056,8057,128},{8058,8059,112},{8060,8061,126},{8064,8071,8},{8080,8087,8},
{8096,8103,8},{8112,8113,8},{8115,8115,9},{8126,8126,-7205},{8131,8131,9},
{8144,8145,8},{8160,8161,8},{8165,8165,7},{8179,8179,9},{8526,8526,-28},
{8560,8575,-16},{8580,8580,-1},{9424,9449,-26},{11312,11359,-48},
{11361,11361,-1},{11365,11365,-10795},{11366,11366,-10792},{11368,11368,-1},
{11370,11370,-1},{11372,11372,-1},{11379,11379,-1},{11382,11382,-1},
{11393,11393,-1},{11395,11395,-1},{11397,11397,-1},{11399,11399,-1},
{11401,11401,-1},{11403,11403,-1},{11405,11405,-1},{11407,11407,-1},
{11409,11409,-1},{11411,11411,-1},{11413,11413,-1},{11415,11415,-1},
{11417,11417,-1},{11419,11419,-1},{11421,11421,-1},{11423,11423,-1},
{11425,11425,-1},{11427,11427,-1},{11429,11429,-1},{11431,11431,-1},
{11433,11433,-1},{11435,11435,-1},{11437,11437,-1},{11439,11439,-1},
{11441,11441,-1},{11443,11443,-1},{11445,11445,-1},{11447,11447,-1},
{11449,11449,-1},{11451,11451,-1},{11453,11453,-1},{11455,11455,-1},
{11457,11457,-1},{11459,11459,-1},{11461,11461,-1},{11463,11463,-1},
{11465,11465,-1},{11467,11467,-1},{11469,11469,-1},{11471,11471,-1},
{11473,11473,-1},{11475,11475,-1},{11477,11477,-1},{11479,11479,-1},
{11481,11481,-1},{11483,11483,-1},{11485,11485,-1},{11487,11487,-1},
{11489,11489,-1},{11491,11491,-1},{11500,11500,-1},{11502,11502,-1},
{11507,11507,-1},{11520,11557,-7264},{11559,11559,-7264},
{11565,11565,-7264},{42561,42561,-1},{42563,42563,-1},{42565,42565,-1},
{42567,42567,-1},{42569,42569,-1},{42571,42571,-1},{42573,42573,-1},
{42575,42575,-1},{42577,42577,-1},{42579,42579,-1},{42581,42581,-1},
{42583,42583,-1},{42585,42585,-1},{42587,42587,-1},{42589,42589,-1},
{42591,42591,-1},{42593,42593,-1},{42595,42595,-1},{42597,42597,-1},
{42599,42599,-1},{42601,42601,-1},{42603,42603,-1},{42605,42605,-1},
{42625,42625,-1},{42627,42627,-1},{42629,42629,-1},{42631,42631,-1},
{42633,42633,-1},{42635,42635,-1},{42637,42637,-1},{42639,42639,-1},
{42641,42641,-1},{42643,42643,-1},{42645,42645,-1},{42647,42647,-1},
{42649,42649,-1},{42651,42651,-1},{42787,42787,-1},{42789,42789,-1},
{42791,42791,-1},{42793,42793,-1},{42795,42795,-1},{42797,42797,-1},
{42799,42799,-1},{42803,42803,-1},{42805,42805,-1},{42807,42807,-1},
{42809,42809,-1},{42811,42811,-1},{42813,42813,-1},{42815,42815,-1},
{42817,42817,-1},{42819,42819,-1},{42821,42821,-1},{42823,42823,-1},
{42825,42825,-1},{42827,42827,-1},{42829,42829,-1},{42831,42831,-1},
{42833,42833,-1},{42835,42835,-1},{42837,42837,-1},{42839,42839,-1},
{42841,42841,-1},{42843,42843,-1},{42845,42845,-1},{42847,42847,-1},
{42849,42849,-1},{42851,42851,-1},{42853,42853,-1},{42855,42855,-1},
{42857,42857,-1},{42859,42859,-1},{42861,42861,-1},{42863,42863,-1},
{42874,42874,-1},{42876,42876,-1},{42879,42879,-1},{42881,42881,-1},
{42883,42883,-1},{42885,42885,-1},{42887,42887,-1},{42892,42892,-1},
{42897,42897,-1},{42899,42899,-1},{42900,42900,48},{42903,42903,-1},
{42905,42905,-1},{42907,42907,-1},{42909,42909,-1},{42911,42911,-1},
{42913,42913,-1},{42915,42915,-1},{42917,42917,-1},{42919,42919,-1},
{42921,42921,-1},{42933,42933,-1},{42935,42935,-1},{42937,42937,-1},
{42939,42939,-1},{42941,42941,-1},{42943,42943,-1},{42945,42945,-1},
{42947,42947,-1},{42952,42952,-1},{42954,42954,-1},{42961,42961,-1},
{42967,42967,-1},{42969,42969,-1},{42998,42998,-1},{43859,43859,-928},
{43888,43967,-38864},{65345,65370,-32},{66600,66639,-40},{66776,66811,-40},
{66967,66977,-39},{66979,66993,-39},{66995,67001,-39},{67003,67004,-39},
{68800,68850,-64},{71872,71903,-32},{93792,93823,-32},{125218,125251,-34},
};
static const int32_t uc_case_lower[][3]={
{65,90,32},{192,214,32},{216,222,32},{256,256,1},{258,258,1},{260,260,1},
{262,262,1},{264,264,1},{266,266,1},{268,268,1},{270,270,1},{272,272,1},
{274,274,1},{276,276,1},{278,278,1},{280,280,1},{282,282,1},{284,284,1},
{286,286,1},{288,288,1},{290,290,1},{292,292,1},{294,294,1},{296,296,1},
{298,298,1},{300,300,1},{302,302,1},{304,304,-199},{306,306,1},{308,308,1},
{310,310,1},{313,313,1},{315,315,1},{317,317,1},{319,319,1},{321,321,1},
{323,323,1},{325,325,1},{327,327,1},{330,330,1},{332,332,1},{334,334,1},
{336,336,1},{338,338,1},{340,340,1},{342,342,1},{344,344,1},{346,346,1},
{348,348,1},{350,350,1},{352,352,1},{354,354,1},{356,356,1},{358,358,1},
{360,360,1},{362,362,1},{364,364,1},{366,366,1},{368,368,1},{370,370,1},
{372,372,1},{374,374,1},{376,376,-121},{377,377,1},{379,379,1},{381,381,1},
{385,385,210},{386,386,1},{388,388,1},{390,390,206},{391,391,1},
{393,394,205},{395,395,1},{398,398,79},{399,399,202},{400,400,203},
{401,401,1},{403,403,205},{404,404,207},{406,406,211},{407,407,209},
{408,408,1},{412,412,211},{413,413,213},{415,415,214},{416,416,1},
{418,418,1},{420,420,1},{422,422,218},{423,423,1},{425,425,218},{428,428,1},
{430,430,218},{431,431,1},{433,434,217},{435,435,1},{437,437,1},
{439,439,219},{440,440,1},{444,444,1},{452,452,2},{453,453,1},{455,455,2},
{456,456,1},{458,458,2},{459,459,1},{461,461,1},{463,463,1},{465,465,1},
{467,467,1},{469,469,1},{471,471,1},{473,473,1},{475,475,1},{478,478,1},
{480,480,1},{482,482,1},{484,484,1},{486,486,1},{488,488,1},{490,490,1},
{492,492,1},{494,494,1},{497,497,2},{498,498,1},{500,500,1},{502,502,-97},
{503,503,-56},{504,504,1},{506,506,1},{508,508,1},{510,510,1},{512,512,1},
{514,514,1},{516,516,1},{518,518,1},{520,520,1},{522,522,1},{524,524,1},
{526,526,1},{528,528,1},{530,530,1},{532,532,1},{534,534,1},{536,536,1},
{538,538,1},{540,540,1},{542,542,1},{544,544,-130},{546,546,1},{548,548,1},
{550,550,1},{552,552,1},{554,554,1},{556,556,1},{558,558,1},{560,560,1},
{562,562,1},{570,570,10795},{571,571,1},{573,573,-163},{574,574,10792},
{577,577,1},{579,579,-195},{580,580,69},{581,581,71},{582,582,1},
{584,584,1},{586,586,1},{588,588,1},{590,590,1},{880,880,1},{882,882,1},
{886,886,1},{895,895,116},{902,902,38},{904,906,37},{908,908,64},
{910,911,63},{913,929,32},{931,939,32},{975,975,8},{984,984,1},{986,986,1},
{988,988,1},{990,990,1},{992,992,1},{994,994,1},{996,996,1},{998,998,1},
{1000,1000,1},{1002,1002,1},{1004,1004,1},{1006,1006,1},{1012,1012,-60},
{1015,1015,1},{1017,1017,-7},{1018,1018,1},{1021,1023,-130},{1024,1039,80},
{1040,1071,32},{1120,1120,1},{1122,1122,1},{1124,1124,1},{1126,1126,1},
{1128,1128,1},{1130,1130,1},{1132,1132,1},{1134,1134,1},{1136,1136,1},
{1138,1138,1},{1140,1140,1},{1142,1142,1},{1144,1144,1},{1146,1146,1},
{1148,1148,1},{1150,1150,1},{1152,1152,1},{1162,1162,1},{1164,1164,1},
{1166,1166,1},{1168,1168,1},{1170,1170,1},{1172,1172,1},{1174,1174,1},
{1176,1176,1},{1178,1178,1},{1180,1180,1},{1182,1182,1},{1184,1184,1},
{1186,1186,1},{1188,1188,1},{1190,1190,1},{1192,1192,1},{1194,1194,1},
{1196,1196,1},{1198,1198,1},{1200,1200,1},{1202,1202,1},{1204,1204,1},
{1206,1206,1},{1208,1208,1},{1210,1210,1},{1212,1212,1},{1214,1214,1},
{1216,1216,15},{1217,1217,1},{1219,1219,1},{1221,1221,1},{1223,1223,1},
{1225,1225,1},{1227,1227,1},{1229,1229,1},{1232,1232,1},{1234,1234,1},
{1236,1236,1},{1238,1238,1},{1240,1240,1},{1242,1242,1},{1244,1244,1},
{1246,1246,1},{1248,1248,1},{1250,1250,1},{1252,1252,1},{1254,1254,1},
{1256,1256,1},{1258,1258,1},{1260,1260,1},{1262,1262,1},{1264,1264,1},
{1266,1266,1},{1268,1268,1},{1270,1270,1},{1272,1272,1},{1274,1274,1},
{1276,1276,1},{1278,1278,1},{1280,1280,1},{1282,1282,1},{1284,1284,1},
{1286,1286,1},{1288,1288,1},{1290,1290,1},{1292,1292,1},{1294,1294,1},
{1296,1296,1},{1298,1298,1},{1300,1300,1},{1302,1302,1},{1304,1304,1},
{1306,1306,1},{1308,1308,1},{1310,1310,1},{1312,1312,1},{1314,1314,1},
{1316,1316,1},{1318,1318,1},{1320,1320,1},{1322,1322,1},{1324,1324,1},
{1326,1326,1},{1329,1366,48},{4256,4293,7264},{4295,4295,7264},
{4301,4301,7264},{5024,5103,38864},{5104,5109,8},{7312,7354,-3008},
{7357,7359,-3008},{7680,7680,1},{7682,7682,1},{7684,7684,1},{7686,7686,1},
{7688,7688,1},{7690,7690,1},{7692,7692,1},{7694,7694,1},{7696,7696,1},
{7698,7698,1},{7700,7700,1},{7702,7702,1},{7704,7704,1},{7706,7706,1},
{7708,7708,1},{7710,7710,1},{7712,7712,1},{7714,7714,1},{7716,7716,1},
{7718,7718,1},{7720,7720,1},{7722,7722,1},{7724,7724,1},{7726,7726,1},
{7728,7728,1},{7730,7730,1},{7732,7732,1},{7734,7734,1},{7736,7736,1},
{7738,7738,1},{7740,7740,1},{7742,7742,1},{7744,7744,1},{7746,7746,1},
{7748,7748,1},{7750,7750,1},{7752,7752,1},{7754,7754,1},{7756,7756,1},
{7758,7758,1},{7760,7760,1},{7762,7762,1},{7764,7764,1},{7766,7766,1},
{7768,7768,1},{7770,7770,1},{7772,7772,1},{7774,7774,1},{7776,7776,1},
{7778,7778,1},{7780,7780,1},{7782,7782,1},{7784,7784,1},{7786,7786,1},
{7788,7788,1},{7790,7790,1},{7792,7792,1},{7794,7794,1},{7796,7796,1},
{7798,7798,1},{7800,7800,1},{7802,7802,1},{7804,7804,1},{7806,7806,1},
{7808,7808,1},{7810,7810,1},{7812,7812,1},{7814,7814,1},{7816,7816,1},
{7818,7818,1},{7820,7820,1},{7822,7822,1},{7824,7824,1},{7826,7826,1},
{7828,7828,1},{7838,7838,-7615},{7840,7840,1},{7842,7842,1},{7844,7844,1},
{7846,7846,1},{7848,7848,1},{7850,7850,1},{7852,7852,1},{7854,7854,1},
{7856,7856,1},{7858,7858,1},{7860,7860,1},{7862,7862,1},{7864,7864,1},
{7866,7866,1},{7868,7868,1},{7870,7870,1},{7872,7872,1},{7874,7874,1},
{7876,7876,1},{7878,7878,1},{7880,7880,1},{7882,7882,1},{7884,7884,1},
{7886,7886,1},{7888,7888,1},{7890,7890,1},{7892,7892,1},{7894,7894,1},
{7896,7896,1},{7898,7898,1},{7900,7900,1},{7902,7902,1},{7904,7904,1},
{7906,7906,1},{7908,7908,1},{7910,7910,1},{7912,7912,1},{7914,7914,1},
{7916,7916,1},{7918,7918,1},{7920,7920,1},{7922,7922,1},{7924,7924,1},
{7926,7926,1},{7928,7928,1},{7930,7930,1},{7932,7932,1},{7934,7934,1},
{7944,7951,-8},{7960,7965,-8},{7976,7983,-8},{7992,7999,-8},{8008,8013,-8},
{8025,8025,-8},{8027,8027,-8},{8029,8029,-8},{8031,8031,-8},{8040,8047,-8},
{8072,8079,-8},{8088,8095,-8},{8104,8111,-8},{8120,8121,-8},{8122,8123,-74},
{8124,8124,-9},{8136,8139,-86},{8140,8140,-9},{8152,8153,-8},
{8154,8155,-100},{8168,8169,-8},{8170,8171,-112},{8172,8172,-7},
{8184,8185,-128},{8186,8187,-126},{8188,8188,-9},{8486,8486,-7517},
{8490,8490,-8383},{8491,8491,-8262},{8498,8498,28},{8544,8559,16},
{8579,8579,1},{9398,9423,26},{11264,11311,48},{11360,11360,1},
{11362,11362,-10743},{11363,11363,-3814},{11364,11364,-10727},
{11367,11367,1},{11369,11369,1},{11371,11371,1},{11373,11373,-10780},
{11374,11374,-10749},{11375,11375,-10783},{11376,11376,-10782},
{11378,11378,1},{11381,11381,1},{11390,11391,-10815},{11392,11392,1},
{11394,11394,1},{11396,11396,1},{11398,11398,1},{11400,11400,1},
{11402,11402,1},{11404,11404,1},{11406,11406,1},{11408,11408,1},
{11410,11410,1},{11412,11412,1},{11414,11414,1},{11416,11416,1},
{11418,11418,1},{11420,11420,1},{11422,11422,1},{11424,11424,1},
{11426,11426,1},{11428,11428,1},{11430,11430,1},{11432,11432,1},
{11434,11434,1},{11436,11436,1},{11438,11438,1},{11440,11440,1},
{11442,11442,1},{11444,11444,1},{11446,11446,1},{11448,11448,1},
{11450,11450,1},{11452,11452,1},{11454,11454,1},{11456,11456,1},
{11458,11458,1},{11460,11460,1},{11462,11462,1},{11464,11464,1},
{11466,11466,1},{11468,11468,1},{11470,11470,1},{11472,11472,1},
{11474,11474,1},{11476,11476,1},{11478,11478,1},{11480,11480,1},
{11482,11482,1},{11484,11484,1},{11486,11486,1},{11488,11488,1},
{11490,11490,1},{11499,11499,1},{11501,11501,1},{11506,11506,1},
{42560,42560,1},{42562,42562,1},{42564,42564,1},{42566,42566,1},
{42568,42568,1},{42570,42570,1},{42572,42572,1},{42574,42574,1},
{42576,42576,1},{42578,42578,1},{42580,42580,1},{42582,42582,1},
{42584,42584,1},{42586,42586,1},{42588,42588,1},{42590,42590,1},
{42592,42592,1},{42594,42594,1},{42596,42596,1},{42598,42598,1},
{42600,42600,1},{42602,42602,1},{42604,42604,1},{42624,42624,1},
{42626,42626,1},{42628,42628,1},{42630,42630,1},{42632,42632,1},
{42634,42634,1},{42636,42636,1},{42638,42638,1},{42640,42640,1},
{42642,42642,1},{42644,42644,1},{42646,42646,1},{42648,42648,1},
{42650,42650,1},{42786,42786,1},{42788,42788,1},{42790,42790,1},
{42792,42792,1},{42794,42794,1},{42796,42796,1},{42798,42798,1},
{42802,42802,1},{42804,42804,1},{42806,42806,1},{42808,42808,1},
{42810,42810,1},{42812,42812,1},{42814,42814,1},{42816,42816,1},
{42818,42818,1},{42820,42820,1},{42822,42822,1},{42824,42824,1},
{42826,42826,1},{42828,42828,1},{42830,42830,1},{42832,42832,1},
{42834,42834,1},{42836,42836,1},{42838,42838,1},{42840,42840,1},
{42842,42842,1},{42844,42844,1},{42846,42846,1},{42848,42848,1},
{42850,42850,1},{42852,42852,1},{42854,42854,1},{42856,42856,1},
{42858,42858,1},{42860,42860,1},{42862,42862,1},{42873,42873,1},
{42875,42875,1},{42877,42877,-35332},{42878,42878,1},{42880,42880,1},
{42882,42882,1},{42884,42884,1},{42886,42886,1},{42891,42891,1},
{42893,42893,-42280},{42896,42896,1},{42898,42898,1},{42902,42902,1},
{42904,42904,1},{42906,42906,1},{42908,42908,1},{42910,42910,1},
{42912,42912,1},{42914,42914,1},{42916,42916,1},{42918,42918,1},
{42920,42920,1},{42922,42922,-42308},{42923,42923,-42319},
{42924,42924,-42315},{42925,42925,-42305},{42926,42926,-42308},
{42928,42928,-42258},{42929,42929,-42282},{42930,42930,-42261},
{42931,42931,928},{42932,42932,1},{42934,42934,1},{42936,42936,1},
{42938,42938,1},{42940,42940,1},{42942,42942,1},{42944,42944,1},
{42946,42946,1},{42948,42948,-48},{42949,42949,-42307},{42950,42950,-35384},
{42951,42951,1},{42953,42953,1},{42960,42960,1},{42966,42966,1},
{42968,42968,1},{42997,42997,1},{65313,65338,32},{66560,66599,40},
{66736,66771,40},{66928,66938,39},{66940,66954,39},{66956,66962,39},
{66964,66965,39},{68736,68786,64},{71840,71871,32},{93760,93791,32},
{125184,125217,34},
};
static const uint32_t uc_title_exc[][2]={
{452,453},{453,453},{454,453},{455,456},{456,456},{457,456},{458,459},
{459,459},{460,459},{497,498},{498,498},{499,498},{4304,4304},{4305,4305},
{4306,4306},{4307,4307},{4308,4308},{4309,4309},{4310,4310},{4311,4311},
{4312,4312},{4313,4313},{4314,4314},{4315,4315},{4316,4316},{4317,4317},
{4318,4318},{4319,4319},{4320,4320},{4321,4321},{4322,4322},{4323,4323},
{4324,4324},{4325,4325},{4326,4326},{4327,4327},{4328,4328},{4329,4329},
{4330,4330},{4331,4331},{4332,4332},{4333,4333},{4334,4334},{4335,4335},
{4336,4336},{4337,4337},{4338,4338},{4339,4339},{4340,4340},{4341,4341},
{4342,4342},{4343,4343},{4344,4344},{4345,4345},{4346,4346},{4349,4349},
{4350,4350},{4351,4351},
};
static const int32_t uc_full_upper[][5]={
{223,2,83,83,0},{329,2,700,78,0},{496,2,74,780,0},{912,3,921,776,769},
{944,3,933,776,769},{1415,2,1333,1362,0},{7830,2,72,817,0},
{7831,2,84,776,0},{7832,2,87,778,0},{7833,2,89,778,0},{7834,2,65,702,0},
{8016,2,933,787,0},{8018,3,933,787,768},{8020,3,933,787,769},
{8022,3,933,787,834},{8064,2,7944,921,0},{8065,2,7945,921,0},
{8066,2,7946,921,0},{8067,2,7947,921,0},{8068,2,7948,921,0},
{8069,2,7949,921,0},{8070,2,7950,921,0},{8071,2,7951,921,0},
{8072,2,7944,921,0},{8073,2,7945,921,0},{8074,2,7946,921,0},
{8075,2,7947,921,0},{8076,2,7948,921,0},{8077,2,7949,921,0},
{8078,2,7950,921,0},{8079,2,7951,921,0},{8080,2,7976,921,0},
{8081,2,7977,921,0},{8082,2,7978,921,0},{8083,2,7979,921,0},
{8084,2,7980,921,0},{8085,2,7981,921,0},{8086,2,7982,921,0},
{8087,2,7983,921,0},{8088,2,7976,921,0},{8089,2,7977,921,0},
{8090,2,7978,921,0},{8091,2,7979,921,0},{8092,2,7980,921,0},
{8093,2,7981,921,0},{8094,2,7982,921,0},{8095,2,7983,921,0},
{8096,2,8040,921,0},{8097,2,8041,921,0},{8098,2,8042,921,0},
{8099,2,8043,921,0},{8100,2,8044,921,0},{8101,2,8045,921,0},
{8102,2,8046,921,0},{8103,2,8047,921,0},{8104,2,8040,921,0},
{8105,2,8041,921,0},{8106,2,8042,921,0},{8107,2,8043,921,0},
{8108,2,8044,921,0},{8109,2,8045,921,0},{8110,2,8046,921,0},
{8111,2,8047,921,0},{8114,2,8122,921,0},{8115,2,913,921,0},
{8116,2,902,921,0},{8118,2,913,834,0},{8119,3,913,834,921},
{8124,2,913,921,0},{8130,2,8138,921,0},{8131,2,919,921,0},
{8132,2,905,921,0},{8134,2,919,834,0},{8135,3,919,834,921},
{8140,2,919,921,0},{8146,3,921,776,768},{8147,3,921,776,769},
{8150,2,921,834,0},{8151,3,921,776,834},{8162,3,933,776,768},
{8163,3,933,776,769},{8164,2,929,787,0},{8166,2,933,834,0},
{8167,3,933,776,834},{8178,2,8186,921,0},{8179,2,937,921,0},
{8180,2,911,921,0},{8182,2,937,834,0},{8183,3,937,834,921},
{8188,2,937,921,0},{64256,2,70,70,0},{64257,2,70,73,0},{64258,2,70,76,0},
{64259,3,70,70,73},{64260,3,70,70,76},{64261,2,83,84,0},{64262,2,83,84,0},
{64275,2,1348,1350,0},{64276,2,1348,1333,0},{64277,2,1348,1339,0},
{64278,2,1358,1350,0},{64279,2,1348,1341,0},
};
static const int32_t uc_full_lower[][5]={
{304,2,105,775,0},
};
static uint32_t cp_case_map(const int32_t t[][3],int n,uint32_t c){
 int lo2=0,hi=n-1;
 while(lo2<=hi){int mid=(lo2+hi)/2;
  if(c<(uint32_t)t[mid][0])hi=mid-1;
  else if(c>(uint32_t)t[mid][1])lo2=mid+1;
  else return (uint32_t)((int32_t)c+t[mid][2]);}
 return c;}
static uint32_t cp_upper(uint32_t c){
 if(c>0x10ffff)return c;
 return cp_case_map(uc_case_upper,
  (int)(sizeof(uc_case_upper)/sizeof(uc_case_upper[0])),c);}
static uint32_t cp_lower(uint32_t c){
 if(c>0x10ffff)return c;
 return cp_case_map(uc_case_lower,
  (int)(sizeof(uc_case_lower)/sizeof(uc_case_lower[0])),c);}
static uint32_t cp_title(uint32_t c){
 if(c>0x10ffff)return c;
 for(unsigned i=0;i<sizeof(uc_title_exc)/sizeof(uc_title_exc[0]);i++)
  if(uc_title_exc[i][0]==c)return uc_title_exc[i][1];
 return cp_upper(c);}
static const int32_t* cp_full_case(const int32_t t[][5],int n,uint32_t c){
 int lo2=0,hi=n-1;
 while(lo2<=hi){int mid=(lo2+hi)/2;
  if(c<(uint32_t)t[mid][0])hi=mid-1;
  else if(c>(uint32_t)t[mid][0])lo2=mid+1;
  else return t[mid];}
 return 0;}
/* BMP simple mappings stay in the BMP (verified over all BMP
   code points against JDK 21), so the char forms are exact. */
static uint16_t u16_lower(uint16_t c){return (uint16_t)cp_lower(c);}
static uint16_t u16_upper(uint16_t c){return (uint16_t)cp_upper(c);}
static int js_eq_icase(JString*a,JString*b){
 if(!a||!b)return a==b;uint16_t*ub=ubuf;
 int na=js_units(a,u16buf);int nb=js_units(b,ub);if(na!=nb)return 0;
 for(int i=0;i<na;i++)if(u16_lower(u16buf[i])!=u16_lower(ub[i]))return 0;return 1;}
static int js_compare(JString*a,JString*b,int icase){
 uint16_t*ub=ubuf;int na=js_units(a,u16buf);int nb=js_units(b,ub);
 int n=na<nb?na:nb;
 for(int i=0;i<n;i++){uint16_t x=u16buf[i],y=ub[i];
  if(icase){x=u16_lower(x);y=u16_lower(y);}
  if(x!=y)return (int)x-(int)y;}
 return na-nb;}
static void js_set_from_units(JString*recv,const uint16_t*u,int n){
 JString*t=js_from_units(u,n);
 if(t->len>recv->cap){sputs("JString bound exceeded\n");finish(17);}
 recv->len=t->len;
 for(int i=0;i<t->len;i++)recv->data[i]=t->data[i];}
static int charset_kind(JString*cs){ /* 0 utf8 1 utf16be 2 utf16le 3 utf16(bom,be out) 4 latin1 5 ascii */
 if(!cs)return 0;
 if(js_eq_icase(cs,js_from("UTF-8"))||js_eq_icase(cs,js_from("UTF8")))return 0;
 if(js_eq_icase(cs,js_from("UTF-16BE")))return 1;
 if(js_eq_icase(cs,js_from("UTF-16LE")))return 2;
 if(js_eq_icase(cs,js_from("UTF-16")))return 3;
 if(js_eq_icase(cs,js_from("ISO-8859-1"))||js_eq_icase(cs,js_from("ISO8859-1"))||js_eq_icase(cs,js_from("LATIN1")))return 4;
 if(js_eq_icase(cs,js_from("US-ASCII"))||js_eq_icase(cs,js_from("ASCII")))return 5;
 return -1;}
static JString* js_from_bytes(const uint8_t*s,int n,int kind){
 uint16_t*u=ubuf;int un=0;
 if(kind==1||kind==2||kind==3){
  int pos=0,le=(kind==2);
  if(kind==3&&n>=2){if(s[0]==0xfe&&s[1]==0xff){pos=2;le=0;}else if(s[0]==0xff&&s[1]==0xfe){pos=2;le=1;}}
  for(;pos+1<n&&un<=JS_MAX;pos+=2)u[un++]=le?(s[pos]|(s[pos+1]<<8)):((s[pos]<<8)|s[pos+1]);
  if(pos<n&&un<=JS_MAX)u[un++]=0xfffd;
 } else if(kind==4||kind==5){
  for(int i=0;i<n&&un<=JS_MAX;i++)u[un++]=(kind==5&&s[i]>=0x80)?0xfffd:s[i];
 } else { /* utf8, invalid -> U+FFFD per Java decoder */
  int pos=0;while(pos<n&&un<=JS_MAX){uint32_t cp;int adv=u8_dec(s,n,pos,&cp);
   /* reject overlong/surrogate encodings in strict UTF-8 */
   if(cp>=0xd800&&cp<=0xdfff)cp=0xfffd;
   pos+=adv;
   if(cp>=0x10000){cp-=0x10000;u[un++]=0xd800+(cp>>10);u[un++]=0xdc00+(cp&1023);}
   else u[un++]=cp;}}
 return js_from_units(u,un);}
static int64_t js_parse_int(JString*a){
 int i=0,neg=0;int64_t v=0;
 while(i<a->len&&(a->data[i]==' '||a->data[i]=='+'))i++;
 if(i<a->len&&a->data[i]=='-'){neg=1;i++;}
 for(;i<a->len&&a->data[i]>='0'&&a->data[i]<='9';i++)v=v*10+(a->data[i]-'0');
 return neg?-v:v;
}
static JString* js_from_int(int64_t v){char buf[32];int pos=0;fmt_int(buf,&pos,v,0);return rexx_from_buf(buf,pos);}
static void print_value(int64_t v,const uint8_t*desc){
 /* desc of arg if known else guess string */
 JString*j=(JString*)(uintptr_t)v;
 if(is_jstring(v)){
  for(int i=0;i<j->len;i++)sputc(j->data[i]);
 } else sputi(v);
}


/* dev23: apply a lambda object (or SAM-implementing object) from native code */
static int64_t apply_fn(int64_t fn,int64_t a,int64_t b,int n){
 Object*recv=(Object*)(uintptr_t)fn;
 if(!recv)finish(17);
 if(!is_jstring((int64_t)(uintptr_t)recv)&&recv->exc_nlen==6&&eqs(recv->exc_name,6,"lambda")){
  JString*cn=(JString*)(uintptr_t)recv->f[0];
  JString*mn=(JString*)(uintptr_t)recv->f[1];
  JString*ds=(JString*)(uintptr_t)recv->f[2];
  int64_t*cap=(int64_t*)(uintptr_t)recv->f[3];
  Class*tc=find_class((const uint8_t*)cn->data,cn->len);
  Method*tm=tc?find_method(tc,(const uint8_t*)mn->data,mn->len,(const uint8_t*)ds->data,ds->len):0;
  if(!tm)finish(17);
  int64_t cargs[64];int ci=0;
  for(int i=0;i<recv->f[4];i++)cargs[ci++]=cap[i];
  if(n>0)cargs[ci++]=a;
  if(n>1)cargs[ci++]=b;
  return invoke(tm,cargs,ci);
 }
 if(recv->cls){
  const char*sams[]={"test","apply","accept","get","compare","applyAsInt","test","accept"};
  for(int i=0;i<8;i++){
   int ln=0;while(sams[i][ln])ln++;
   for(Class*c=recv->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0){
    Method*tm=find_method(c,(const uint8_t*)sams[i],ln,0,0);
    if(tm){int64_t cargs[3]={fn,a,b};return invoke(tm,cargs,1+n);}
   }
  }
 }
 finish(17); return 0;
}
static int64_t wrap_val(int64_t v){
 Object*o=alloc(sizeof(Object));o->exc_name=(const uint8_t*)"wrapper";o->exc_nlen=7;o->f[0]=v;
 return (int64_t)(uintptr_t)o;}
static int64_t unwrap_val(int64_t v){
 if(v>=(int64_t)(uintptr_t)arena&&v<(int64_t)(uintptr_t)(arena+sizeof(arena))){
  Object*o=(Object*)(uintptr_t)v;
  if(!is_jstring(v)&&o->exc_nlen==7&&eqs(o->exc_name,7,"wrapper"))return o->f[0];}
 return v;}
/* dev43: reflection for Marc Remes's NetRexx grid worker. A Class object
   is an Object tagged "class" with f0 = dotted name JString; a Method
   object f0/f1/f2/f3 = class dotted name, method name, descriptor,
   access flags; a Constructor object f0/f1 = class, descriptor.
   Wrappers carry their type name in f1 so getClass/isInstance tell
   Integer from Long (dev42 wrapped untyped and isInstance always 1). */
static int is_jstring(int64_t v){
 uintptr_t a=(uintptr_t)v;
 if(a<(uintptr_t)arena+sizeof(Block)||a>=(uintptr_t)arena+arena_used)return 0;
 Block*b=((Block*)a)-1;
 if(b->magic!=0x4a564d474331ULL)return 0;
 if(b->size<sizeof(JString))return 0;
 JString*j=(JString*)a;
 return j->magic==JS_MAGIC&&j->len>=0&&j->len<=JS_MAX&&j->cap>=j->len&&j->cap<=JS_MAX
   &&b->size>=sizeof(JString)+(size_t)j->cap;
}
static JString* dotted_of(const uint8_t*s,int n){
 JString*j=js_alloc(n);for(int i=0;i<n;i++)j->data[i]=s[i]=='/'?'.':s[i];return j;}
static JString* slashed_of(JString*s){
 JString*j=js_alloc(s->len);for(int i=0;i<s->len;i++)j->data[i]=s->data[i]=='.'?'/':s->data[i];return j;}

/* dev59: stack traces. Frame carries Method + pc + green-thread id
   (frame_chain is global across threads, so capture filters by tid;
   the per-thread subsequence keeps call order). A trace is an array
   of StackTraceElement objects in Throwable f[2]: f0 class name
   (dotted String), f1 method name, f2 file name or null, f3 line
   (-2 native, -1 unknown). Captured at Throwable <init> (leading
   exception-hierarchy constructor frames trimmed, as Java) and at
   raise_named for implicit exceptions; fillInStackTrace recaptures.
   Suppressed exceptions in f[3]. */
static int line_of(Method*m,uint32_t pc){
 int line=-1;
 for(int i=0;i<m->line_count;i++){uint32_t sp2=rd16(m->lines+4*i);
  if(sp2<=pc)line=rd16(m->lines+4*i+2); else break;}
 return line;}
static int64_t ste_obj(JString*cls,JString*meth,JString*file,int64_t line){
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)cls;
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)meth;
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)file;
 Object*o=alloc(sizeof(Object)); temp_root_count-=3;
 o->exc_name=(const uint8_t*)"stacktraceelement"; o->exc_nlen=17;
 o->f[0]=(int64_t)(uintptr_t)cls; o->f[1]=(int64_t)(uintptr_t)meth;
 o->f[2]=(int64_t)(uintptr_t)file; o->f[3]=line;
 return (int64_t)(uintptr_t)o;}
static int exc_ctor_frame(Object*o,Frame*f){
 if(!f->m||!eqs(f->m->name,f->m->nlen,"<init>"))return 0;
 if(o&&o->cls){for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
   if(c==f->m->cls)return 1;
  return 0;}
 return 1;}
static int64_t capture_trace_tid(Object*o,int skip_ctor,int tid){
 int count=0,skipping=skip_ctor;
 for(Frame*f=frame_chain;f;f=f->next){
  if(f->tid!=tid||!f->m)continue;
  if(skipping&&exc_ctor_frame(o,f))continue;
  skipping=0; count++;}
 int64_t*arr=alloc_ref_array(count,"Ljava/lang/StackTraceElement;");
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
 if(o)temp_roots[temp_root_count++]=(int64_t)(uintptr_t)o;
 int i=0; skipping=skip_ctor;
 for(Frame*f=frame_chain;f&&i<count;f=f->next){
  if(f->tid!=tid||!f->m)continue;
  if(skipping&&exc_ctor_frame(o,f))continue;
  skipping=0;
  Method*m=f->m;
  JString*cls=dotted_of(m->cls->name,m->cls->nlen);
  JString*meth=make_string(m->name,m->nlen);
  JString*file=m->cls->src?make_string(m->cls->src,m->cls->src_len):0;
  arr[i++]=ste_obj(cls,meth,file,line_of(m,f->pc?*f->pc:0));}
 if(o)temp_root_count--;
 temp_root_count--;
 if(o)o->f[2]=(int64_t)(uintptr_t)arr;
 return (int64_t)(uintptr_t)arr;}
static int64_t capture_trace(Object*o,int skip_ctor){
 return capture_trace_tid(o,skip_ctor,gcurrent);}
static JString* ste_to_string(Object*o){
 JString*cls=(JString*)(uintptr_t)o->f[0];
 JString*meth=(JString*)(uintptr_t)o->f[1];
 JString*file=(JString*)(uintptr_t)o->f[2];
 int64_t line=o->f[3];
 char buf[1024]; int pos=0;
 for(int i=0;cls&&i<cls->len&&pos<1000;i++)buf[pos++]=cls->data[i];
 buf[pos++]='.';
 for(int i=0;meth&&i<meth->len&&pos<1000;i++)buf[pos++]=meth->data[i];
 buf[pos++]='(';
 if(line==-2){const char*t="Native Method";while(*t)buf[pos++]=*t++;}
 else if(!file){const char*t="Unknown Source";while(*t)buf[pos++]=*t++;}
 else{for(int i=0;i<file->len&&pos<1000;i++)buf[pos++]=file->data[i];
  if(line>=0){buf[pos++]=':';char nb[24];int ni=0;int64_t v=line;
   if(!v)nb[ni++]='0'; while(v){nb[ni++]='0'+v%10;v/=10;}
   while(ni)buf[pos++]=nb[--ni];}}
 buf[pos++]=')';
 return make_string((const uint8_t*)buf,pos);}
static void print_trace(Object*o,const char*prefix,int depth){
 if(!o||depth>8)return;
 sputs(prefix);
 JString*cn=o->cls?dotted_of(o->cls->name,o->cls->nlen)
   :dotted_of(o->exc_name,o->exc_nlen);
 for(int i=0;i<cn->len;i++)sputc(cn->data[i]);
 JString*msg=(JString*)(uintptr_t)o->f[0];
 if(msg&&is_jstring(o->f[0])){sputs(": ");
  for(int i=0;i<msg->len;i++)sputc(msg->data[i]);}
 sputc(10);
 int64_t*arr=(int64_t*)(uintptr_t)o->f[2];
 if(arr){int n=(int)arr[-1];
  for(int i=0;i<n;i++){Object*el=(Object*)(uintptr_t)arr[i];
   if(!el)continue; sputs("\tat ");
   JString*st=ste_to_string(el);
   for(int j=0;j<st->len;j++)sputc(st->data[j]);
   sputc(10);}}
 int64_t*sup=(int64_t*)(uintptr_t)o->f[3];
 if(sup){int n=(int)sup[-1];
  for(int i=0;i<n;i++)print_trace((Object*)(uintptr_t)sup[i],"\tSuppressed: ",depth+1);}
 if(o->f[1])print_trace((Object*)(uintptr_t)o->f[1],"Caused by: ",depth+1);}

static int64_t copy_ref_array(int64_t v,const char*comp){
 if(!v){int64_t*a=alloc_ref_array(0,comp);return (int64_t)(uintptr_t)a;}
 int64_t*src=(int64_t*)(uintptr_t)v; int n=(int)src[-1];
 temp_roots[temp_root_count++]=v;
 int64_t*a=alloc_ref_array(n,comp); temp_root_count--;
 for(int i=0;i<n;i++)a[i]=src[i];
 return (int64_t)(uintptr_t)a;}
/* dev59: Throwable methods shared by the java/* native dispatch and
   the slot-exception fallback (MyEx.getStackTrace() names the slot
   class, not java/lang/Throwable). Returns -1 sentinel via *handled. */
static int64_t throwable_method(Object*o,const uint8_t*mname,uint16_t mnlen,
                                int64_t*args,int na,int*handled){
 *handled=1;
 if(eqs(mname,mnlen,"getMessage")||eqs(mname,mnlen,"getLocalizedMessage"))
  return o->f[0]?o->f[0]:0;
 if(eqs(mname,mnlen,"getCause"))return o->f[1];
 if(eqs(mname,mnlen,"initCause")){o->f[1]=args[1];return args[0];}
 if(eqs(mname,mnlen,"getStackTrace"))return copy_ref_array(o->f[2],"Ljava/lang/StackTraceElement;");
 if(eqs(mname,mnlen,"setStackTrace")){
  if(!args[1]){raise_named("java/lang/NullPointerException");return 0;}
  o->f[2]=copy_ref_array(args[1],"Ljava/lang/StackTraceElement;");return 0;}
 if(eqs(mname,mnlen,"fillInStackTrace")){capture_trace(o,0);return args[0];}
 if(eqs(mname,mnlen,"printStackTrace")){print_trace(o,"",0);return 0;}
 if(eqs(mname,mnlen,"addSuppressed")){
  if(args[1]==args[0]){
   raise_named("java/lang/IllegalArgumentException");
   ((Object*)pending_exc)->f[0]=(int64_t)(uintptr_t)
     js_from("Self-suppression not permitted");
   return 0;}
  if(!args[1]){raise_named("java/lang/NullPointerException");return 0;}
  int64_t*old=(int64_t*)(uintptr_t)o->f[3]; int n=old?(int)old[-1]:0;
  int64_t*a=alloc_ref_array(n+1,"Ljava/lang/Throwable;");
  for(int i=0;i<n;i++)a[i]=old[i];
  a[n]=args[1]; o->f[3]=(int64_t)(uintptr_t)a; return 0;}
 if(eqs(mname,mnlen,"getSuppressed"))return copy_ref_array(o->f[3],"Ljava/lang/Throwable;");
 *handled=0; return 0;}
static int64_t class_obj(JString*dotted){
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)dotted;
 Object*o=alloc(sizeof(Object));temp_root_count--;
 o->exc_name=(const uint8_t*)"class";o->exc_nlen=5;o->f[0]=(int64_t)(uintptr_t)dotted;
 return (int64_t)(uintptr_t)o;}
static JString* class_name_of(int64_t v){ /* Class object or bare name string */
 if(!v)return 0;
 if(is_jstring(v))return (JString*)(uintptr_t)v;
 Object*o=(Object*)(uintptr_t)v;
 if(o->f[0]&&is_jstring(o->f[0]))return (JString*)(uintptr_t)o->f[0];
 return 0;}
static int64_t wrap_typed(int64_t v,const char*type){
 Object*o=alloc(sizeof(Object));o->exc_name=(const uint8_t*)"wrapper";o->exc_nlen=7;
 o->f[0]=v;o->f[1]=(int64_t)(uintptr_t)js_from(type);
 return (int64_t)(uintptr_t)o;}
static JString* array_component(int64_t v); /* dev64 fwd */
static int is_object_block(int64_t v);
static JString* value_class_name(int64_t v){
 if(!v)return js_from("null");
 if(is_jstring(v))return js_from("java.lang.String");
 { /* dev64: typed array class name is its descriptor */
  uintptr_t a=(uintptr_t)v;
  if(a>=(uintptr_t)arena+sizeof(Block)+24&&a<(uintptr_t)arena+arena_used&&
     (((int64_t*)a)[-3]&~0xffLL)==0x4152525459504500LL){
   int at=(int)(((int64_t*)a)[-3]&0xff);
   JString*comp=array_component(v);
   if(comp){JString*j=js_alloc(comp->len+1);j->data[0]='[';
    /* dev65: Class.getName() is dotted even for array
       descriptors ([[Ljava.lang.String;, not slashed) */
    for(int i=0;i<comp->len;i++)j->data[1+i]=comp->data[i]=='/'?'.':comp->data[i];return j;}
   const char*pd=at==4?"[Z":at==5?"[C":at==6?"[F":at==7?"[D":at==8?"[B":
     at==9?"[S":at==10?"[I":at==11?"[J":"[Ljava.lang.Object;";
   return js_from(pd);}}
 Object*o=(Object*)(uintptr_t)v;
 if(o->exc_nlen==7&&eqs(o->exc_name,7,"wrapper")&&o->f[1])return (JString*)(uintptr_t)o->f[1];
 if(o->cls)return dotted_of(o->cls->name,o->cls->nlen);
 if(o->exc_nlen==5&&eqs(o->exc_name,5,"class"))return js_from("java.lang.Class");
 if(o->exc_nlen==10&&eqs(o->exc_name,10,"annotation")&&o->f[0])return class_name_of(o->f[0]);
 /* dev69: native tags name their real class (getClass().getName()
    answered "bigdec"/"mathcontext" before) */
 if(o->exc_name){
  static const char*tags[][2]={{"bigdec","java.math.BigDecimal"},
   {"bigint","java.math.BigInteger"},
   {"roundingmode","java.math.RoundingMode"},
   {"mathcontext","java.math.MathContext"},
   {"timeunit","java.util.concurrent.TimeUnit"},
   {"threadgroup","java.lang.ThreadGroup"},
   {"stacktraceelement","java.lang.StackTraceElement"},0};
  for(int i=0;tags[i][0];i++){int n=0;while(tags[i][0][n])n++;
   if(o->exc_nlen==n&&eqs(o->exc_name,n,tags[i][0]))
    return js_from(tags[i][1]);}
  return dotted_of(o->exc_name,o->exc_nlen);}
 return js_from("java.lang.Object");}
static int name_is(JString*j,const char*s){int n=0;while(s[n])n++;
 return j&&j->len==n&&eqs((const uint8_t*)j->data,n,s);}
/* dev45/46: runtime annotations. The parser keeps a pointer to the
   RuntimeVisibleAnnotations attribute (method, class, field level);
   reflection parses it on demand. An annotation object carries
   f[0]=annotation type Class, f[1]=annotation bytes in the
   classfile, f[2]=owning Class (for its constant pool). Those raw
   pointers live outside the GC arena, so marking ignores them.
   Element values: primitives/String/Class/array/nested are real;
   enum elements return the real enum constant when the enum class
   is aboard (dev46), else the constant NAME as a String (stated
   fallback). dev46 also reads field annotations and
   RuntimeVisibleParameterAnnotations. CLASS-retention not
   read (RuntimeInvisibleAnnotations ignored, as on a real JVM
   they are invisible to reflection too). */
static void ann_skip_value(const uint8_t**pp){
 const uint8_t*p=*pp; uint8_t tag=*p++;
 if(tag=='e')p+=4;
 else if(tag=='@'){p+=2;int np=rd16(p);p+=2;
  for(int i=0;i<np;i++){p+=2;ann_skip_value(&p);}}
 else if(tag=='['){int nv=rd16(p);p+=2;
  for(int i=0;i<nv;i++)ann_skip_value(&p);}
 else p+=2;
 *pp=p;}
static const uint8_t* ann_next(const uint8_t*p){ /* one annotation -> next */
 p+=2; int np=rd16(p); p+=2;
 for(int i=0;i<np;i++){p+=2;ann_skip_value(&p);}
 return p;}
static JString* ann_type_dotted(Class*owner,const uint8_t*ann){
 CP*e=&owner->cp[rd16(ann)];
 const uint8_t*d=e->utf; int n=e->ulen;
 if(n>2&&d[0]=='L'&&d[n-1]==';')return dotted_of(d+1,n-2);
 return dotted_of(d,n);}
static int64_t ann_obj(Class*owner,const uint8_t*ann){
 JString*tn=ann_type_dotted(owner,ann);
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)tn;
 Object*o=alloc(sizeof(Object)); temp_root_count--;
 o->exc_name=(const uint8_t*)"annotation"; o->exc_nlen=10;
 o->f[0]=class_obj(tn);
 o->f[1]=(int64_t)(uintptr_t)ann;
 o->f[2]=(int64_t)(uintptr_t)owner;
 return (int64_t)(uintptr_t)o;}
static const uint8_t* ann_find(Class*owner,const uint8_t*ann,int count,JString*want){
 if(!ann||!want)return 0;
 const uint8_t*p=ann+2;
 for(int i=0;i<count;i++){
  JString*tn=ann_type_dotted(owner,p);
  if(js_eq(tn,want))return p;
  p=ann_next(p);}
 return 0;}
static int64_t ann_array(Class*owner,const uint8_t*ann,int count){
 /* dev67: Annotation[], not an untyped native array */
 int64_t*arr=alloc_ref_array(count,"Ljava/lang/annotation/Annotation;");
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
 const uint8_t*p=ann?ann+2:0;
 for(int i=0;i<count;i++){arr[i]=ann_obj(owner,p);p=ann_next(p);}
 temp_root_count--;
 return (int64_t)(uintptr_t)arr;}
/* dev67: hint/hlen is the declared component descriptor when the
   annotation element returns an array (from the annotation type,
   when aboard), so even an empty array is typed as declared.
   Without it the first element's tag names the type; an empty
   array with neither answers Object[] (stated limit). */
static int64_t ann_value(Class*owner,const uint8_t**pp,
 const uint8_t*hint,int hlen){
 const uint8_t*p=*pp; uint8_t tag=*p++;
 int64_t r=0;
 if(tag=='s'){CP*e=&owner->cp[rd16(p)];p+=2;
  r=(int64_t)(uintptr_t)make_string_mutf8(e->utf,e->ulen);}
 else if(tag=='c'){CP*e=&owner->cp[rd16(p)];p+=2;
  const uint8_t*d=e->utf;int n=e->ulen;
  JString*tn=(n>2&&d[0]=='L'&&d[n-1]==';')?dotted_of(d+1,n-2):dotted_of(d,n);
  r=class_obj(tn);}
 else if(tag=='e'){CP*te=&owner->cp[rd16(p)];p+=2;CP*e=&owner->cp[rd16(p)];p+=2;
  /* dev46: real enum constant when the enum class is aboard as a
     slot (run its clinit, return the static); name String only as
     the documented fallback when it is not. */
  const uint8_t*d=te->utf;int n=te->ulen;
  Class*ec=(n>2&&d[0]=='L'&&d[n-1]==';')?find_class(d+1,n-2):0;
  if(ec){run_clinit(ec);
   for(int i=0;i<ec->field_count;i++)
    if(eq(ec->fields[i].name,ec->fields[i].nlen,e->utf,e->ulen))
     r=ec->static_values[ec->fields[i].offset];}
  if(!r)r=(int64_t)(uintptr_t)make_string_mutf8(e->utf,e->ulen);}
 else if(tag=='@'){const uint8_t*a=p;p=ann_next(p);r=ann_obj(owner,a);}
 else if(tag=='['){int nv=rd16(p);p+=2;
  int atype=12; JString*comp=0;
  if(hint&&hlen==1&&prim_atype(hint[0]))atype=prim_atype(hint[0]);
  else if(hint&&hlen>1)comp=make_string(hint,hlen);
  else if(nv>0){uint8_t et=*p;
   if(prim_atype(et))atype=prim_atype(et);
   else if(et=='s')comp=js_from("Ljava/lang/String;");
   else if(et=='c')comp=js_from("Ljava/lang/Class;");
   else if(et=='e'||et=='@'){CP*te=&owner->cp[rd16(p+1)];
    comp=make_string(te->utf,te->ulen);}
   else comp=js_from("Ljava/lang/Object;");}
  else comp=js_from("Ljava/lang/Object;");
  int64_t*arr=atype==12?alloc_ref_array_js(nv,comp):
   alloc_typed_array(nv,atype,0);
  temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
  for(int i=0;i<nv;i++)arr[i]=ann_value(owner,&p,0,0);
  temp_root_count--;r=(int64_t)(uintptr_t)arr;}
 else {CP*e=&owner->cp[rd16(p)];p+=2;r=e->ival;
  if(tag=='Z')r=r!=0; if(tag=='C')r=r&0xffff;
  if(tag=='B')r=(int8_t)r; if(tag=='S')r=(int16_t)r;}
 *pp=p; return r;}
static int64_t ann_element(Object*ao,const uint8_t*mname,uint16_t mnlen){
 Class*owner=(Class*)(uintptr_t)ao->f[2];
 const uint8_t*ann=(const uint8_t*)(uintptr_t)ao->f[1];
 /* dev67: declared return type of the element, for array typing */
 const uint8_t*hint=0; int hlen=0; Class*ac=0; Method*em=0;
 JString*tn=class_name_of(ao->f[0]);
 if(tn){JString*sl=slashed_of(tn);
  ac=find_class((const uint8_t*)sl->data,sl->len);
  if(ac){em=find_method(ac,mname,mnlen,0,0);
   if(em){int i=0;while(i<em->dlen&&em->desc[i]!=')')i++;
    if(i+2<em->dlen&&em->desc[i+1]=='['){
     hint=em->desc+i+2; hlen=em->dlen-(i+2);}}}}
 const uint8_t*p=ann+2; int np=rd16(p); p+=2;
 for(int i=0;i<np;i++){
  CP*ne=&owner->cp[rd16(p)]; p+=2;
  if(eq(ne->utf,ne->ulen,mname,mnlen))return ann_value(owner,&p,hint,hlen);
  ann_skip_value(&p);}
 /* absent: AnnotationDefault on the annotation type, if aboard */
 if(em&&em->ann_default){const uint8_t*q=em->ann_default;
  return ann_value(ac,&q,hint,hlen);}
 return 0;}

static int is_instance_of(JString*cn,int64_t v){ /* cn dotted */
 if(!v||!cn)return 0;
 if(name_is(cn,"java.lang.Object"))return 1;
 if(name_is(cn,"java.lang.annotation.Annotation")){
  Object*ao=(Object*)(uintptr_t)v;
  if(!is_jstring(v)&&ao->exc_nlen==10&&eqs(ao->exc_name,10,"annotation"))return 1;}
 if(!is_jstring(v)&&!is_object_block(v))return 0; /* native array: unverified */
 JString*vn=value_class_name(v);
 if(js_eq(vn,cn))return 1;
 if(is_jstring(v))return name_is(cn,"java.lang.CharSequence")||name_is(cn,"java.lang.Comparable")||
   name_is(cn,"java.io.Serializable");
 Object*o=(Object*)(uintptr_t)v;
 if(o->exc_name&&o->exc_nlen>5&&eqs(o->exc_name,5,"java/")){
  /* dev62: native class tag -> its interfaces, common cases */
  const uint8_t*en=o->exc_name;uint16_t el=o->exc_nlen;
  int ismap=eqs(en,el,"java/util/HashMap")||eqs(en,el,"java/util/Hashtable")||
   eqs(en,el,"java/util/LinkedHashMap")||eqs(en,el,"java/util/TreeMap")||
   eqs(en,el,"java/util/concurrent/ConcurrentHashMap");
  int islist=eqs(en,el,"java/util/ArrayList")||eqs(en,el,"java/util/Vector")||
   eqs(en,el,"java/util/LinkedList")||eqs(en,el,"java/util/concurrent/CopyOnWriteArrayList");
  int isset=eqs(en,el,"java/util/HashSet")||eqs(en,el,"java/util/LinkedHashSet")||
   eqs(en,el,"java/util/TreeSet");
  if(ismap&&name_is(cn,"java.util.Map"))return 1;
  if(islist&&(name_is(cn,"java.util.List")||name_is(cn,"java.util.Collection")||
     name_is(cn,"java.lang.Iterable")))return 1;
  if(isset&&(name_is(cn,"java.util.Set")||name_is(cn,"java.util.Collection")||
     name_is(cn,"java.lang.Iterable")))return 1;
  if((ismap||islist||isset)&&name_is(cn,"java.io.Serializable"))return 1;
 }
 if(o->exc_nlen==8&&eqs(o->exc_name,8,"mapentry"))
  return name_is(cn,"java.util.Map$Entry");
 if(o->exc_nlen==7&&eqs(o->exc_name,7,"wrapper"))
  return name_is(cn,"java.lang.Number")&&!name_is(vn,"java.lang.Boolean")&&!name_is(vn,"java.lang.Character");
 if(o->cls){
  JString*sl=slashed_of(cn);
  for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0){
   if(eq(c->name,c->nlen,(const uint8_t*)sl->data,sl->len))return 1;
   for(int i=0;i<c->iface_count;i++)
    if(eq(c->iface_names[i],c->iface_nlens[i],(const uint8_t*)sl->data,sl->len))return 1;
  }
  if(o->cls->super_name&&eq(o->cls->super_name,o->cls->super_nlen,(const uint8_t*)sl->data,sl->len))return 1;
  return 0;
 }
 return 0;}
static int64_t dec_to_string(Object*a); /* dev68 */
static int64_t mc_to_string(Object*a); /* dev69 */
static int64_t big_to_string(Object*a);
static const char*rounding_names_fwd[8];
static int64_t value_to_string(int64_t v){
 if(!v)return (int64_t)(uintptr_t)js_from("null");
 if(is_jstring(v))return v;
 Object*o=(Object*)(uintptr_t)v;
 if(o->cls&&(o->cls->access&0x4000)){
  for(int i=0;i<o->cls->field_count;i++)
   if((o->cls->fields[i].access&0x4000)&&
      o->cls->static_values[o->cls->fields[i].offset]==v)
    return (int64_t)(uintptr_t)make_string(o->cls->fields[i].name,
      o->cls->fields[i].nlen);}
 if(o->exc_nlen==6&&eqs(o->exc_name,6,"bigdec"))return dec_to_string(o); /* dev68: append(Object) was printing the tag */
 if(o->exc_nlen==6&&eqs(o->exc_name,6,"bigint"))return big_to_string(o);
 if(o->exc_nlen==12&&eqs(o->exc_name,12,"roundingmode"))
  return (int64_t)(uintptr_t)js_from(rounding_names_fwd[o->f[0]&7]);
 if(o->exc_nlen==11&&eqs(o->exc_name,11,"mathcontext"))return mc_to_string(o); /* dev69 */
 if(o->exc_nlen==17&&eqs(o->exc_name,17,"stacktraceelement"))
  return (int64_t)(uintptr_t)ste_to_string(o); /* dev59 */
 if(o->exc_nlen==7&&eqs(o->exc_name,7,"wrapper")){
  JString*tn=o->f[1]?(JString*)(uintptr_t)o->f[1]:0;
  if(tn&&name_is(tn,"java.lang.Boolean"))return (int64_t)(uintptr_t)js_from(o->f[0]?"true":"false");
  if(tn&&name_is(tn,"java.lang.Character")){uint16_t u[1]={(uint16_t)o->f[0]};
   return (int64_t)(uintptr_t)js_from_units(u,1);}
  if(tn&&(name_is(tn,"java.lang.Double")||name_is(tn,"java.lang.Float"))){
   double d;int64_t raw=o->f[0];__builtin_memcpy(&d,&raw,8);
   char buf[40];int bp=0;fmt_int(buf,&bp,(int64_t)d,0);buf[bp++]='.';
   double frac=d-(int64_t)d;if(frac<0)frac=-frac;
   for(int k=0;k<6;k++){frac*=10;int digit=(int)frac;buf[bp++]='0'+digit;frac-=digit;}
   while(bp>2&&buf[bp-1]=='0')bp--; if(buf[bp-1]=='.')buf[bp++]='0';
   return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
  return (int64_t)(uintptr_t)js_from_int(o->f[0]);}
 if(o->cls){ /* slot object: its own toString if it has one */
  for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0){
   Method*tm=find_method(c,(const uint8_t*)"toString",8,(const uint8_t*)"()Ljava/lang/String;",20);
   if(tm){int64_t a=v;gc_inhibit--;int64_t r=invoke(tm,&a,1);gc_inhibit++;return r;}}
  JString*cn=value_class_name(v);
  if(o->f[0]&&is_jstring(o->f[0])){ /* exception message in f0 */
   JString*msg=(JString*)(uintptr_t)o->f[0];
   temp_roots[temp_root_count++]=v;
   JString*j=js_alloc(cn->len+2+msg->len);temp_root_count--;
   int i=0;for(int k=0;k<cn->len;k++)j->data[i++]=cn->data[k];
   j->data[i++]=':';j->data[i++]=' ';
   for(int k=0;k<msg->len;k++)j->data[i++]=msg->data[k];
   return (int64_t)(uintptr_t)j;}
  return (int64_t)(uintptr_t)cn;}
 if(o->exc_name){ /* native exception / tagged object */
  JString*cn=value_class_name(v);
  if(o->f[0]&&is_jstring(o->f[0])){
   JString*msg=(JString*)(uintptr_t)o->f[0];
   temp_roots[temp_root_count++]=v;
   JString*j=js_alloc(cn->len+2+msg->len);temp_root_count--;
   int i=0;for(int k=0;k<cn->len;k++)j->data[i++]=cn->data[k];
   j->data[i++]=':';j->data[i++]=' ';
   for(int k=0;k<msg->len;k++)j->data[i++]=msg->data[k];
   return (int64_t)(uintptr_t)j;}
  return (int64_t)(uintptr_t)cn;}
 return (int64_t)(uintptr_t)js_from("java.lang.Object");}


/* dev27: BigInteger base-1e9 limbs: Object f0=sign f1=limbs(array) f2=n */
static int64_t big_make(int sign,int64_t*limbs,int n){
 while(n>0&&limbs[n-1]==0)n--;
 if(n==0)sign=0;
 int64_t*a=alloc((n+1)*8);a[0]=n;
 for(int i=0;i<n;i++)a[i+1]=limbs[i];
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)(a+1);
 Object*o=alloc(sizeof(Object));temp_root_count--;
 o->exc_name=(const uint8_t*)"bigint";o->exc_nlen=6;
 o->f[0]=sign;o->f[1]=(int64_t)(uintptr_t)(a+1);o->f[2]=n;
 return (int64_t)(uintptr_t)o;}
static int64_t big_from_int(int64_t v){
 int sign=v<0?-1:v>0?1:0;uint64_t u=v<0?-v:v;
 int64_t limbs[3];int n=0;
 while(u){limbs[n++]=u%1000000000;u/=1000000000;}
 return big_make(sign,limbs,n);}
static int big_cmp_abs(Object*a,Object*b){
 if(a->f[2]!=b->f[2])return a->f[2]<b->f[2]?-1:1;
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];int64_t*lb=(int64_t*)(uintptr_t)b->f[1];
 for(int i=(int)a->f[2]-1;i>=0;i--)if(la[i]!=lb[i])return la[i]<lb[i]?-1:1;
 return 0;}
static int64_t big_add_abs(Object*a,Object*b,int sign){
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];int64_t*lb=(int64_t*)(uintptr_t)b->f[1];
 int n=(a->f[2]>b->f[2]?a->f[2]:b->f[2])+1;
 int64_t limbs[512];uint64_t carry=0;
 for(int i=0;i<n;i++){
  uint64_t t=carry+(i<a->f[2]?la[i]:0)+(i<b->f[2]?lb[i]:0);
  limbs[i]=t%1000000000;carry=t/1000000000;}
 return big_make(sign,limbs,n);}
static int64_t big_sub_abs(Object*a,Object*b,int sign){
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];int64_t*lb=(int64_t*)(uintptr_t)b->f[1];
 int64_t limbs[512];int64_t borrow=0;
 for(int i=0;i<a->f[2];i++){
  int64_t t=la[i]-borrow-(i<b->f[2]?lb[i]:0);
  if(t<0){t+=1000000000;borrow=1;}else borrow=0;
  limbs[i]=t;}
 return big_make(sign,limbs,(int)a->f[2]);}
static int64_t big_add(Object*a,Object*b){
 if(a->f[0]==0)return (int64_t)(uintptr_t)b;
 if(b->f[0]==0)return (int64_t)(uintptr_t)a;
 if(a->f[0]==b->f[0])return big_add_abs(a,b,(int)a->f[0]);
 int c=big_cmp_abs(a,b);
 if(c==0)return big_from_int(0);
 if(c>0)return big_sub_abs(a,b,(int)a->f[0]);
 return big_sub_abs(b,a,(int)b->f[0]);}
static int64_t big_mul(Object*a,Object*b){
 if(!a->f[0]||!b->f[0])return big_from_int(0);
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];int64_t*lb=(int64_t*)(uintptr_t)b->f[1];
 int n=(int)(a->f[2]+b->f[2]);
 int64_t limbs[512];for(int i=0;i<n;i++)limbs[i]=0;
 for(int i=0;i<a->f[2];i++){uint64_t carry=0;
  for(int j=0;j<b->f[2];j++){
   uint64_t t=limbs[i+j]+(uint64_t)la[i]*lb[j]+carry;
   limbs[i+j]=t%1000000000;carry=t/1000000000;}
  limbs[i+b->f[2]]+=carry;}
 return big_make((int)(a->f[0]*b->f[0]),limbs,n);}
static int64_t big_divmod(Object*a,Object*b,int want_mod){
 if(!b->f[0])return big_from_int(0);
 /* dev71: single-limb divisor fast path, stack only. The decimal
    long division below allocates per digit; factoring 2^200 in
    exact divide (200 divisions) and sqrt at precision 2000
    (4000-digit quotient) churned the arena under gc_inhibit and
    timed out the wave wait. */
 if(b->f[2]==1){
  uint64_t bv=(uint64_t)((int64_t*)(uintptr_t)b->f[1])[0];
  int64_t*la=(int64_t*)(uintptr_t)a->f[1];
  int64_t qlimbs[512];uint64_t rem=0;
  for(int i=(int)a->f[2]-1;i>=0;i--){
   uint64_t cur=rem*1000000000ULL+(uint64_t)la[i];
   qlimbs[i]=(int64_t)(cur/bv);rem=cur%bv;}
  if(want_mod)return big_from_int(a->f[0]<0?-(int64_t)rem:(int64_t)rem);
  return big_make((int)(a->f[0]*b->f[0]),qlimbs,(int)a->f[2]);}
 /* long division by repeated subtraction on shifted divisor: simple, small sizes */
 Object*rem=(Object*)(uintptr_t)big_make(1,(int64_t*)(uintptr_t)a->f[1],(int)a->f[2]);
 if(a->f[0]==0)rem->f[0]=0;
 int64_t qlimbs[256];int qn=0;
 /* process via decimal string long division */
 char digits[4608];int dn=0;
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];
 for(int i=(int)a->f[2]-1;i>=0;i--){
  char tmp[16];int tp=0;int64_t v=la[i];
  if(i==(int)a->f[2]-1){char rev[16];int rp=0;
   if(!v)rev[rp++]='0';while(v){rev[rp++]='0'+v%10;v/=10;}
   while(rp)tmp[tp++]=rev[--rp];}
  else{for(int k=8;k>=0;k--){tmp[k]='0'+v%10;v/=10;}tp=9;}
  for(int k=0;k<tp;k++)digits[dn++]=tmp[k];}
 digits[dn]=0;
 Object*cur=(Object*)(uintptr_t)big_from_int(0);
 char qdigits[4608];int qdn=0;
 for(int i=0;i<dn;i++){
  cur=(Object*)(uintptr_t)big_add(
    (Object*)(uintptr_t)big_mul(cur,(Object*)(uintptr_t)big_from_int(10)),
    (Object*)(uintptr_t)big_from_int(digits[i]-'0'));
  int qd=0;
  while(big_cmp_abs(cur,b)>=0&&cur->f[0]!=0){
   cur=(Object*)(uintptr_t)big_sub_abs(cur,b,1);qd++;}
  qdigits[qdn++]='0'+qd;
 }
 qdigits[qdn]=0;
 if(want_mod){
  if(cur->f[0])cur->f[0]=a->f[0];
  return (int64_t)(uintptr_t)cur;}
 /* parse quotient digits */
 Object*q=(Object*)(uintptr_t)big_from_int(0);
 for(int i=0;i<qdn;i++)
  q=(Object*)(uintptr_t)big_add(
    (Object*)(uintptr_t)big_mul(q,(Object*)(uintptr_t)big_from_int(10)),
    (Object*)(uintptr_t)big_from_int(qdigits[i]-'0'));
 if(q->f[0])q->f[0]=a->f[0]*b->f[0];
 (void)rem;(void)qlimbs;(void)qn;
 return (int64_t)(uintptr_t)q;}
static int64_t big_to_string(Object*a){
 char buf[4608];int bp=0;
 if(a->f[0]<0)buf[bp++]='-';
 if(a->f[0]==0)buf[bp++]='0';
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];
 for(int i=(int)a->f[2]-1;i>=0;i--){
  char tmp[16];int tp=0;int64_t v=la[i];
  if(i==(int)a->f[2]-1){char rev[16];int rp=0;
   if(!v)rev[rp++]='0';while(v){rev[rp++]='0'+v%10;v/=10;}
   while(rp)tmp[tp++]=rev[--rp];}
  else{for(int k=8;k>=0;k--){tmp[k]='0'+v%10;v/=10;}tp=9;}
  for(int k=0;k<tp;k++)buf[bp++]=tmp[k];}
 return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}

/* dev28: BigDecimal: Object f0=unscaled BigInteger ptr f1=scale */
static int64_t dec_make(int64_t unscaled,int64_t scale){
 temp_roots[temp_root_count++]=unscaled;
 Object*o=alloc(sizeof(Object));temp_root_count--;
 o->exc_name=(const uint8_t*)"bigdec";o->exc_nlen=6;
 o->f[0]=unscaled;o->f[1]=scale;
 return (int64_t)(uintptr_t)o;}
static Object*dec_unscaled(Object*d){return (Object*)(uintptr_t)d->f[0];}
static int64_t dec_align(Object*d,int64_t scale){
 Object*u=dec_unscaled(d);
 if(!u->f[0])return (int64_t)(uintptr_t)u; /* dev76: aligning
    zero to a scale billions away (add at scale extremes)
    looped multiplying zero by ten; zero aligned is zero */
 for(int64_t i=d->f[1];i<scale;i++)
  u=(Object*)(uintptr_t)big_mul(u,(Object*)(uintptr_t)big_from_int(10));
 return (int64_t)(uintptr_t)u;}
static int64_t dec_plain_string(Object*a){
 JString*digits=(JString*)(uintptr_t)big_to_string(dec_unscaled(a));
 char buf[2400];int bp=0;int neg=digits->len&&digits->data[0]=='-';
 int dstart=neg?1:0;int dlen=digits->len-dstart;
 if(neg)buf[bp++]='-';
 if(a->f[1]<=0){
  for(int i=0;i<dlen;i++)buf[bp++]=digits->data[dstart+i];
  /* dev69: zero with negative scale is plain "0", not "000" */
  if(dec_unscaled(a)->f[0])
   for(int64_t i=0;i<-a->f[1];i++)buf[bp++]='0';
 } else if(dlen>a->f[1]){
  for(int i=0;i<dlen-a->f[1];i++)buf[bp++]=digits->data[dstart+i];
  buf[bp++]='.';
  for(int i=(int)(dlen-a->f[1]);i<dlen;i++)buf[bp++]=digits->data[dstart+i];
 } else {
  buf[bp++]='0';buf[bp++]='.';
  for(int64_t i=0;i<a->f[1]-dlen;i++)buf[bp++]='0';
  for(int i=0;i<dlen;i++)buf[bp++]=digits->data[dstart+i];
 }
 return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
/* dev69: toString is scientific when scale<0 or the adjusted
   exponent is below -6 (dev68 answered plain always, so 1E+2
   printed 100 and 0.0000001 printed in full); toEngineeringString
   puts the exponent on a multiple of three. Both follow the
   host JDK 21 forms, zero included (0E+2, 0.0E+3 engineering). */
static void dec_exp(char*buf,int*bp,int64_t e){
 buf[(*bp)++]='E';buf[(*bp)++]=e<0?'-':'+';if(e<0)e=-e;
 char rev[24];int rp=0;if(!e)rev[rp++]='0';
 while(e){rev[rp++]='0'+e%10;e/=10;}
 while(rp)buf[(*bp)++]=rev[--rp];}
static int64_t dec_sci_string(Object*a,int engineering){
 JString*digits=(JString*)(uintptr_t)big_to_string(dec_unscaled(a));
 char buf[2400];int bp=0;int neg=digits->len&&digits->data[0]=='-';
 int dstart=neg?1:0;int dlen=digits->len-dstart;
 int64_t scale=a->f[1];int64_t adj=(int64_t)dlen-1-scale;
 if(scale>=0&&adj>=-6)return dec_plain_string(a);
 if(neg)buf[bp++]='-';
 if(!engineering){
  buf[bp++]=digits->data[dstart];
  if(dlen>1){buf[bp++]='.';
   for(int i=1;i<dlen;i++)buf[bp++]=digits->data[dstart+i];}
  dec_exp(buf,&bp,adj);
  return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
 if(dec_unscaled(a)->f[0]==0){
  /* zero: exponent is -scale rounded up to a multiple of 3,
     coefficient 0 with that many fractional zeros (0E+1 ->
     0.00E+3, 0E-7 -> 0.0E-6) */
  int64_t e=-scale;int64_t r=((e%3)+3)%3;if(r)e+=3-r;
  int64_t frac=e+scale;
  buf[bp++]='0';
  if(frac>0){buf[bp++]='.';for(int64_t i=0;i<frac;i++)buf[bp++]='0';}
  dec_exp(buf,&bp,e);
  return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
 int64_t e=adj-(((adj%3)+3)%3); /* floor to multiple of 3 */
 int64_t shift=adj-e; /* 0..2 digits before the point, minus 1 */
 for(int64_t i=0;i<=shift;i++)
  buf[bp++]=i<dlen?digits->data[dstart+i]:'0';
 if(dlen>shift+1){buf[bp++]='.';
  for(int64_t i=shift+1;i<dlen;i++)buf[bp++]=digits->data[dstart+i];}
 if(e)dec_exp(buf,&bp,e);
 return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
static int64_t dec_to_string(Object*a){return dec_sci_string(a,0);}
/* dev68: RoundingMode native enum, ordinal in f0, singletons so ==
   holds; BigDecimal/BigInteger ZERO/ONE/TEN likewise. Rounding
   modes 0..7 = UP DOWN CEILING FLOOR HALF_UP HALF_DOWN HALF_EVEN
   UNNECESSARY, the legacy BigDecimal.ROUND_* ints are the same. */
static const char*rounding_names_fwd[8]={"UP","DOWN","CEILING","FLOOR",
 "HALF_UP","HALF_DOWN","HALF_EVEN","UNNECESSARY"};
static int64_t rounding_mode_obj(int64_t ord){
 if(ord<0||ord>7)ord=1;
 if(!rounding_modes[ord]){Object*o=alloc(sizeof(Object));
  o->exc_name=(const uint8_t*)"roundingmode";o->exc_nlen=12;o->f[0]=ord;
  rounding_modes[ord]=(int64_t)(uintptr_t)o;}
 return rounding_modes[ord];}
static int64_t dec_const(int i){
 if(!dec_consts[i])dec_consts[i]=dec_make(big_from_int(i==2?10:i),0);
 return dec_consts[i];}
static int64_t big_const(int i){ /* 0 ZERO 1 ONE 2 TEN 3 TWO (dev74) */
 if(!big_consts[i])big_consts[i]=big_from_int(i==2?10:i==3?2:i);
 return big_consts[i];}
/* dev68: truncated quotient of num/den adjusted by rounding mode.
   Sets *err (caller raises ArithmeticException) for division by
   zero, UNNECESSARY with a remainder, or an unknown mode. */
static int64_t dec_round_div(Object*num,Object*den,int64_t mode,int*err){
 *err=0;
 if(!den->f[0]||mode<0||mode>7){*err=1;return 0;}
 Object*q=(Object*)(uintptr_t)big_divmod(num,den,0);
 Object*r=(Object*)(uintptr_t)big_divmod(num,den,1);
 if(!r->f[0])return (int64_t)(uintptr_t)q;
 if(mode==7){*err=1;return 0;}
 int sign=(int)(num->f[0]*den->f[0]);int inc=0;
 if(mode==0)inc=1;
 else if(mode==2)inc=sign>0;
 else if(mode==3)inc=sign<0;
 else if(mode>=4){
  Object*twice=(Object*)(uintptr_t)big_mul(
   (Object*)(uintptr_t)big_make(1,(int64_t*)(uintptr_t)r->f[1],(int)r->f[2]),
   (Object*)(uintptr_t)big_from_int(2));
  Object*aden=(Object*)(uintptr_t)big_make(1,(int64_t*)(uintptr_t)den->f[1],(int)den->f[2]);
  int c=big_cmp_abs(twice,aden);
  if(c>0)inc=1;
  else if(c==0){if(mode==4)inc=1;
   else if(mode==6&&q->f[2]>0&&((int64_t*)(uintptr_t)q->f[1])[0]%2)inc=1;}}
 if(inc)q=(Object*)(uintptr_t)big_add(q,(Object*)(uintptr_t)big_from_int(sign));
 return (int64_t)(uintptr_t)q;}
/* dev68: a/b at the given result scale with a rounding mode.
   Unscaled quotient = a.unscaled * 10^(b.scale+scale-a.scale)
   / b.unscaled; a negative exponent scales the denominator
   instead. (The pre-dev68 alignment double-counted a.scale, so
   5.00/3 at scale 2 answered 166.67.) */
static int64_t dec_divide_scaled(Object*a,Object*b,int64_t scale,
 int64_t mode,int*err){
 int64_t exp=b->f[1]+scale-a->f[1];
 Object*num=dec_unscaled(a);Object*den=dec_unscaled(b);
 if(exp>=0){for(int64_t i=0;i<exp;i++)
   num=(Object*)(uintptr_t)big_mul(num,(Object*)(uintptr_t)big_from_int(10));}
 else{for(int64_t i=0;i<-exp;i++)
   den=(Object*)(uintptr_t)big_mul(den,(Object*)(uintptr_t)big_from_int(10));}
 int64_t q=dec_round_div(num,den,mode,err);
 if(*err)return 0;
 return dec_make(q,scale);}
static int desc_has(const uint8_t*desc,uint16_t dlen,const char*sub){
 int n=0;while(sub[n])n++;
 for(int i=0;i+n<=dlen;i++){int j=0;while(j<n&&desc[i+j]==(uint8_t)sub[j])j++;
  if(j==n)return 1;}
 return 0;}

/* dev69: MathContext native (f0 precision, f1 rounding ordinal),
   DECIMAL32/64/128/UNLIMITED singletons, and the BigDecimal
   MathContext overloads dev68 refused. Rounding to a precision
   drops digits through dec_round_div, so every mode including
   UNNECESSARY (ArithmeticException on a discarded remainder)
   behaves as in divide/setScale. */
static int64_t mc_make(int64_t prec,int64_t mode){
 Object*o=alloc(sizeof(Object));
 o->exc_name=(const uint8_t*)"mathcontext";o->exc_nlen=11;
 o->f[0]=prec;o->f[1]=mode;
 return (int64_t)(uintptr_t)o;}
static int64_t mc_const(int i){
 static const int64_t spec[4][2]={{7,6},{16,6},{34,6},{0,4}};
 if(!mc_consts[i])mc_consts[i]=mc_make(spec[i][0],spec[i][1]);
 return mc_consts[i];}
static int64_t mc_to_string(Object*a){
 char buf[96];int bp=0;const char*pre="precision=";
 while(pre[bp]){buf[bp]=pre[bp];bp++;}
 char rev[24];int rp=0;int64_t v=a->f[0];
 if(!v)rev[rp++]='0';while(v){rev[rp++]='0'+v%10;v/=10;}
 while(rp)buf[bp++]=rev[--rp];
 const char*mid=" roundingMode=";for(int i=0;mid[i];i++)buf[bp++]=mid[i];
 const char*rn=rounding_names_fwd[a->f[1]&7];
 for(int i=0;rn[i];i++)buf[bp++]=rn[i];
 return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
static int64_t big_digits(Object*u){ /* decimal digits, zero -> 1 */
 if(!u->f[0])return 1;
 int64_t*la=(int64_t*)(uintptr_t)u->f[1];
 int64_t top=la[u->f[2]-1];int d=0;while(top){d++;top/=10;}
 return (u->f[2]-1)*9+d;}
static int64_t big_mul_pow10(Object*u,int64_t k){ /* dev70 chunked */
 while(k>=18){u=(Object*)(uintptr_t)big_mul(u,
   (Object*)(uintptr_t)big_from_int(1000000000000000000LL));k-=18;}
 if(k>=9){u=(Object*)(uintptr_t)big_mul(u,
   (Object*)(uintptr_t)big_from_int(1000000000));k-=9;}
 if(k){int64_t f=1;while(k--)f*=10;
  u=(Object*)(uintptr_t)big_mul(u,(Object*)(uintptr_t)big_from_int(f));}
 return (int64_t)(uintptr_t)u;}
/* dev71: multiply by base^exp in chunks (2^30 / 5^13 fit a limb
   product), so exact divide by 2^x*5^y does not churn the arena
   one small factor at a time under gc_inhibit. */
static int64_t big_mul_pow_small(Object*u,int64_t base,int64_t exp){
 int64_t chunk=base==2?30:13;int64_t cf=1;
 for(int64_t i=0;i<chunk;i++)cf*=base;
 while(exp>=chunk){u=(Object*)(uintptr_t)big_mul(u,
   (Object*)(uintptr_t)big_from_int(cf));exp-=chunk;}
 if(exp){int64_t f=1;while(exp--)f*=base;
  u=(Object*)(uintptr_t)big_mul(u,(Object*)(uintptr_t)big_from_int(f));}
 return (int64_t)(uintptr_t)u;}
/* dev71: BigInteger.hashCode as the JDK computes it -- the
   base-2^32 magnitude words, big-endian, h=31*h+word, times the
   signum. Before dev71 BigInteger/BigDecimal fell through to the
   identity hash, so equal values hashed differently and HashMap
   lookups by an equal key missed. Stack conversion only. */
static int64_t big_hash_code(Object*u){
 if(!u->f[0])return 0;
 int64_t work[1024];int n=(int)u->f[2];
 if(n>1024)n=1024;
 int64_t*la=(int64_t*)(uintptr_t)u->f[1];
 for(int i=0;i<n;i++)work[i]=la[i];
 uint32_t mag[1024];int mn=0;
 while(n>0&&mn<1024){
  uint64_t rem=0;
  for(int i=n-1;i>=0;i--){
   uint64_t cur=rem*1000000000ULL+(uint64_t)work[i];
   work[i]=(int64_t)(cur/4294967296ULL);rem=cur%4294967296ULL;}
  mag[mn++]=(uint32_t)rem;
  while(n>0&&work[n-1]==0)n--;}
 uint32_t h=0;
 for(int i=mn-1;i>=0;i--)h=h*31u+mag[i];
 return (int32_t)(h*(uint32_t)(int32_t)u->f[0]);}
/* dev72: BigInteger bitwise and modular completion. The limb
   base is 1e9, so bitwise work converts magnitude to base-2^32
   words on the stack (as big_hash_code does), operates there,
   and converts back; modular work is stack word arithmetic too,
   because big_divmod's decimal long division allocates per digit
   and a modPow loop through it would churn the arena under
   gc_inhibit (each Object is over 1 KiB). Negative values use
   infinite two's complement semantics, as the JDK: the word
   form of a negative is ~(magnitude-1) sign-extended. */
#define BW_MAX 512
static int w_norm(uint32_t*w,int n){while(n>0&&!w[n-1])n--;return n;}
static int big_words(Object*a,uint32_t*w){ /* magnitude words */
 int64_t work[BW_MAX];int n=(int)a->f[2];if(n>BW_MAX)n=BW_MAX;
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];
 for(int i=0;i<n;i++)work[i]=la[i];
 int mn=0;
 while(n>0&&mn<BW_MAX){
  uint64_t rem=0;
  for(int i=n-1;i>=0;i--){
   uint64_t cur=rem*1000000000ULL+(uint64_t)work[i];
   work[i]=(int64_t)(cur/4294967296ULL);rem=cur%4294967296ULL;}
  w[mn++]=(uint32_t)rem;
  while(n>0&&work[n-1]==0)n--;}
 return w_norm(w,mn);}
static int64_t big_from_words(int sign,uint32_t*w,int n){
 n=w_norm(w,n);if(!n)return big_from_int(0);
 uint32_t work[BW_MAX];for(int i=0;i<n;i++)work[i]=w[i];
 int64_t limbs[BW_MAX];int ln=0;
 while(n>0&&ln<BW_MAX){
  uint64_t rem=0;
  for(int i=n-1;i>=0;i--){
   uint64_t cur=(rem<<32)|work[i];
   work[i]=(uint32_t)(cur/1000000000ULL);rem=cur%1000000000ULL;}
  limbs[ln++]=(int64_t)rem;
  n=w_norm(work,n);}
 return big_make(sign,limbs,ln);}
static int w_bits(uint32_t*w,int n){
 n=w_norm(w,n);if(!n)return 0;
 uint32_t top=w[n-1];int b=(n-1)*32;
 while(top){b++;top>>=1;}
 return b;}
static int big_magm1_words(Object*a,uint32_t*w){ /* |a|-1, a != 0 */
 int n=big_words(a,w);int i=0;
 while(i<n&&w[i]==0){w[i]=0xffffffffu;i++;}
 if(i<n)w[i]--;
 return w_norm(w,n);}
static int big_bit_length(Object*a){
 if(!a->f[0])return 0;
 uint32_t w[BW_MAX];
 int n=a->f[0]>0?big_words(a,w):big_magm1_words(a,w);
 return w_bits(w,n);}
static int big_bit_count(Object*a){
 if(!a->f[0])return 0;
 uint32_t w[BW_MAX];
 int n=a->f[0]>0?big_words(a,w):big_magm1_words(a,w);
 int c=0;
 for(int i=0;i<n;i++){uint32_t x=w[i];while(x){c+=x&1u;x>>=1;}}
 return c;}
static int big_lowest_set_bit(Object*a){
 if(!a->f[0])return -1;
 uint32_t w[BW_MAX];int n=big_words(a,w);
 for(int i=0;i<n;i++)if(w[i]){
  int b=i*32;uint32_t x=w[i];
  while(!(x&1u)){b++;x>>=1;}
  return b;}
 return -1;}
static int big_test_bit(Object*a,int64_t idx){
 uint32_t w[BW_MAX];
 int n=a->f[0]<0?big_magm1_words(a,w):big_words(a,w);
 int64_t wi=idx/32;
 int bit=wi<n?((w[wi]>>(idx%32))&1u):0;
 return a->f[0]<0?!bit:bit;}
static int64_t big_bitwise(Object*a,Object*b,int op){ /* 0 and 1 or 2 xor 3 andNot (dev73) */
 uint32_t wa[BW_MAX],wb[BW_MAX];
 int na=a->f[0]<0?big_magm1_words(a,wa):big_words(a,wa);
 int nb=b->f[0]<0?big_magm1_words(b,wb):big_words(b,wb);
 int mn=(na>nb?na:nb)+1; /* one sign word past both magnitudes */
 uint32_t r[BW_MAX+2];
 for(int i=0;i<mn;i++){
  uint32_t xa=a->f[0]<0?~(i<na?wa[i]:0):(i<na?wa[i]:0);
  uint32_t xb=b->f[0]<0?~(i<nb?wb[i]:0):(i<nb?wb[i]:0);
  r[i]=op==0?xa&xb:op==1?xa|xb:op==2?xa^xb:xa&~xb;}
 if(!(r[mn-1]>>31))return big_from_words(1,r,mn);
 /* negative: magnitude is ~r+1 over the same width */
 uint64_t carry=1;
 for(int i=0;i<mn;i++){
  uint64_t t=(uint64_t)(~r[i])+carry;
  r[i]=(uint32_t)t;carry=t>>32;}
 return big_from_words(-1,r,mn);}
static int w_cmp(uint32_t*a,int an,uint32_t*b,int bn){
 an=w_norm(a,an);bn=w_norm(b,bn);
 if(an!=bn)return an<bn?-1:1;
 for(int i=an-1;i>=0;i--)if(a[i]!=b[i])return a[i]<b[i]?-1:1;
 return 0;}
static int w_sub(uint32_t*out,uint32_t*a,int an,uint32_t*b,int bn){
 int64_t borrow=0;
 for(int i=0;i<an;i++){
  int64_t t=(int64_t)a[i]-borrow-(i<bn?(int64_t)b[i]:0);
  if(t<0){t+=4294967296LL;borrow=1;}else borrow=0;
  out[i]=(uint32_t)t;}
 return w_norm(out,an);}
static int w_add(uint32_t*out,uint32_t*a,int an,uint32_t*b,int bn){
 int n=(an>bn?an:bn)+1;uint64_t carry=0;
 for(int i=0;i<n;i++){
  uint64_t t=carry+(i<an?a[i]:0)+(i<bn?b[i]:0);
  out[i]=(uint32_t)t;carry=t>>32;}
 return w_norm(out,n);}
static int w_mul(uint32_t*out,uint32_t*a,int an,uint32_t*b,int bn){
 if(!an||!bn)return 0;
 for(int i=0;i<an+bn;i++)out[i]=0;
 for(int i=0;i<an;i++){uint64_t carry=0;
  for(int j=0;j<bn;j++){
   uint64_t t=out[i+j]+(uint64_t)a[i]*b[j]+carry;
   out[i+j]=(uint32_t)t;carry=t>>32;}
  out[i+bn]=(uint32_t)carry;}
 return w_norm(out,an+bn);}
/* Bit-by-bit long division: O(bits x words) stack work, no heap.
   Sizes here are proof-scale (hundreds of bits); a multi-thousand
   bit modulus is cubic word work and slow under TCG, stated in
   README/PROFILE rather than capped. */
static void w_divmod(uint32_t*q,int*qn,uint32_t*r,int*rn,
                     uint32_t*a,int an,uint32_t*b,int bn){
 uint32_t rem[BW_MAX+2];int rnn=0;
 for(int i=0;i<an;i++)q[i]=0;
 for(int bit=w_bits(a,an)-1;bit>=0;bit--){
  uint32_t carry=(a[bit/32]>>(bit%32))&1u;
  for(int i=0;i<rnn;i++){
   uint32_t nc=rem[i]>>31;rem[i]=(rem[i]<<1)|carry;carry=nc;}
  if(carry)rem[rnn++]=carry;
  if(w_cmp(rem,rnn,b,bn)>=0){
   rnn=w_sub(rem,rem,rnn,b,bn);
   q[bit/32]|=1u<<(bit%32);}}
 *qn=w_norm(q,an);
 for(int i=0;i<rnn;i++)r[i]=rem[i];
 *rn=rnn;}
static int w_mod(uint32_t*r,uint32_t*a,int an,uint32_t*b,int bn){
 uint32_t q[BW_MAX*2];int qn,rn;
 w_divmod(q,&qn,r,&rn,a,an,b,bn);
 return rn;}
/* a mod m in [0,m), m > 0, as words; returns word count. */
static int big_mod_words(Object*a,uint32_t*m,int mn,uint32_t*r){
 uint32_t wa[BW_MAX];int na=big_words(a,wa);
 int rn=w_mod(r,wa,na,m,mn);
 if(a->f[0]<0&&rn)rn=w_sub(r,m,mn,r,rn);
 return rn;}
static int64_t big_mod_pos(Object*a,Object*m){ /* JDK mod, m > 0 */
 uint32_t mw[BW_MAX];int mn=big_words(m,mw);
 uint32_t r[BW_MAX];int rn=big_mod_words(a,mw,mn,r);
 return big_from_words(1,r,rn);}
/* Extended Euclid on words; *err set when gcd(a,m) != 1. m > 0. */
static int64_t big_mod_inverse(Object*a,Object*m,int*err){
 *err=0;
 uint32_t mw[BW_MAX];int mn=big_words(m,mw);
 if(mn==1&&mw[0]==1)return big_from_int(0); /* JDK: mod 1 is 0 */
 uint32_t old_r[BW_MAX],r[BW_MAX];
 int old_rn=big_mod_words(a,mw,mn,old_r);
 int rn=mn;for(int i=0;i<mn;i++)r[i]=mw[i];
 uint32_t old_s[BW_MAX],s[BW_MAX];
 int old_sn=1,old_ss=1,sn=0,ss=0;old_s[0]=1;
 while(rn){
  uint32_t q[BW_MAX],rem[BW_MAX];int qn,remn;
  w_divmod(q,&qn,rem,&remn,old_r,old_rn,r,rn);
  /* new_s = old_s - q*s, signed */
  uint32_t qs[BW_MAX*2];int qsn=w_mul(qs,q,qn,s,sn);
  uint32_t ns[BW_MAX*2];int nsn,nss;
  if(!old_ss){for(int i=0;i<qsn;i++)ns[i]=qs[i];nsn=qsn;nss=qsn?-ss:0;}
  else if(!qsn){for(int i=0;i<old_sn;i++)ns[i]=old_s[i];
   nsn=old_sn;nss=old_ss;}
  else if(old_ss==-ss){ /* old_s and -q*s share a sign: add */
   nsn=w_add(ns,old_s,old_sn,qs,qsn);nss=old_ss;}
  else{
   int c=w_cmp(old_s,old_sn,qs,qsn);
   if(!c){nsn=0;nss=0;}
   else if(c>0){nsn=w_sub(ns,old_s,old_sn,qs,qsn);nss=old_ss;}
   else{nsn=w_sub(ns,qs,qsn,old_s,old_sn);nss=-old_ss;}}
  old_rn=rn;for(int i=0;i<rn;i++)old_r[i]=r[i];
  rn=remn;for(int i=0;i<remn;i++)r[i]=rem[i];
  old_sn=sn;old_ss=ss;for(int i=0;i<sn;i++)old_s[i]=s[i];
  sn=nsn;ss=nss;for(int i=0;i<nsn;i++)s[i]=ns[i];}
 if(!(old_rn==1&&old_r[0]==1)){*err=1;return 0;}
 /* inverse is old_s reduced into [0,m) */
 uint32_t inv[BW_MAX*2];int invn=old_sn;
 for(int i=0;i<invn;i++)inv[i]=old_s[i];
 if(old_ss<0){
  uint32_t t[BW_MAX*2];
  invn=w_sub(t,mw,mn,inv,invn);
  for(int i=0;i<invn;i++)inv[i]=t[i];
  while(w_cmp(inv,invn,mw,mn)>=0)invn=w_sub(inv,inv,invn,mw,mn);}
 else{
  invn=w_mod(inv,inv,invn,mw,mn);}
 return big_from_words(1,inv,invn);}
/* base^exp mod m, exp magnitude object, m > 1 (caller handles
   m == 1 and negative exponents through the inverse). */
static int64_t big_mod_pow(Object*base,Object*exp,Object*m){
 uint32_t mw[BW_MAX];int mn=big_words(m,mw);
 uint32_t bw[BW_MAX];int bn=big_mod_words(base,mw,mn,bw);
 uint32_t ew[BW_MAX];int en=big_words(exp,ew);
 uint32_t res[BW_MAX];int rn=1;res[0]=1;
 while(en){
  if(ew[0]&1u){
   uint32_t prod[BW_MAX*2];int pn=w_mul(prod,res,rn,bw,bn);
   rn=w_mod(res,prod,pn,mw,mn);}
  /* exp >>= 1 */
  for(int i=0;i<en;i++){
   ew[i]=(ew[i]>>1)|((i+1<en?(ew[i+1]&1u):0u)<<31);}
  en=w_norm(ew,en);
  if(en){
   uint32_t prod[BW_MAX*2];int pn=w_mul(prod,bw,bn,bw,bn);
   bn=w_mod(bw,prod,pn,mw,mn);}}
 return big_from_words(1,res,rn);}
/* dev73: BigInteger byte/radix completion -- andNot (above, op 3),
   toByteArray, the byte[] and signum/magnitude constructors,
   divideAndRemainder, toString(radix) and the String/radix
   constructor, plus strict validation of the plain String
   constructor (before dev73 it silently stopped at the first
   non-digit, so "12a" parsed as 12 and "" as 0). All stack word
   work as in dev72; the inherited 512-limb buffers bound sizes,
   and a significant magnitude over 1900 bytes (or a radix value
   over 512 words) refuses NumberFormatException rather than
   truncating -- a stated deviation, see README. */
static int64_t big_from_mag_bytes(int sign,const uint8_t*bytes,int len){
 /* unsigned big-endian magnitude bytes to a BigInteger */
 uint32_t w[BW_MAX];int wn=0;
 for(int i=len-1;i>=0;i-=4){
  uint32_t word=0;
  for(int k=i-3<0?0:i-3;k<=i;k++)word=(word<<8)|bytes[k];
  w[wn++]=word;}
 return big_from_words(sign,w,wn);}
static int64_t big_from_twos_bytes(int64_t*arr,int64_t len,int*err){
 /* BigInteger(byte[]): two's complement, empty refuses (JDK) */
 *err=0;
 if(len<=0){*err=1;return 0;}
 int neg=(arr[0]&0x80)!=0;
 int64_t start=0;
 while(start+1<len&&((arr[start]&0xff)==(neg?0xff:0))&&
       (((arr[start+1]&0x80)!=0)==neg))start++;
 int64_t n=len-start;
 if(n>1900){*err=1;return 0;}
 uint8_t mag[1900];
 for(int64_t i=0;i<n;i++)mag[i]=(uint8_t)(arr[start+i]&0xff);
 if(neg){ /* magnitude is ~bytes+1 over the same width */
  int carry=1;
  for(int64_t i=n-1;i>=0;i--){
   int t=(~mag[i]&0xff)+carry;mag[i]=(uint8_t)t;carry=t>>8;}}
 return big_from_mag_bytes(neg?-1:1,mag,(int)n);}
static int64_t big_from_sign_mag(int64_t signum,int64_t*arr,int64_t len,int*err){
 /* BigInteger(int, byte[]): signum -1/0/1, signum 0 needs a zero
    magnitude, leading zero bytes fine, empty magnitude is zero
    for any valid signum (all as the JDK) */
 *err=0;
 if(signum<-1||signum>1){*err=1;return 0;}
 int64_t start=0;
 while(start<len&&(arr[start]&0xff)==0)start++;
 if(signum==0){
  if(start<len){*err=1;return 0;}
  return big_from_int(0);}
 if(len-start>1900){*err=1;return 0;}
 uint8_t mag[1900];
 for(int64_t i=start;i<len;i++)mag[i-start]=(uint8_t)(arr[i]&0xff);
 return big_from_mag_bytes((int)signum,mag,(int)(len-start));}
static int64_t big_to_byte_array(Object*a){
 /* minimal two's-complement big-endian, typed byte[] (atype 8);
    zero is [0] */
 if(!a->f[0]){
  int64_t*arr=alloc_typed_array(1,8,0);arr[0]=0;
  return (int64_t)(uintptr_t)arr;}
 int len=(big_bit_length(a)+8)/8;
 uint32_t w[BW_MAX];int wn=big_words(a,w);
 uint8_t bytes[2048];
 for(int i=0;i<len;i++){
  int bitpos=(len-1-i)*8;
  bytes[i]=(uint8_t)(bitpos/32<wn?(w[bitpos/32]>>(bitpos%32))&0xff:0);}
 if(a->f[0]<0){ /* two's complement over len bytes: ~mag+1 */
  int carry=1;
  for(int i=len-1;i>=0;i--){
   int t=(~bytes[i]&0xff)+carry;bytes[i]=(uint8_t)t;carry=t>>8;}}
 int64_t*arr=alloc_typed_array(len,8,0);
 for(int i=0;i<len;i++)
  arr[i]=bytes[i]<128?bytes[i]:(int64_t)bytes[i]-256;
 return (int64_t)(uintptr_t)arr;}
static int64_t big_parse_radix(JString*j,int64_t radix,int*err){
 /* BigInteger(String, radix) and, at radix 10, the plain String
    constructor: optional leading + or -, at least one digit,
    every digit valid in the radix, nothing else (JDK). ASCII
    digits only; the JDK also accepts some non-ASCII digits via
    Character.digit, a stated limit. */
 *err=0;
 if(radix<2||radix>36||!j||j->len==0){*err=1;return 0;}
 int i=0,neg=0;
 if(j->data[i]=='-'||j->data[i]=='+'){neg=j->data[i]=='-';i++;}
 if(i>=j->len){*err=1;return 0;}
 uint32_t w[BW_MAX];int wn=0;
 for(;i<j->len;i++){
  uint8_t c=j->data[i];int d;
  if(c>='0'&&c<='9')d=c-'0';
  else if(c>='a'&&c<='z')d=c-'a'+10;
  else if(c>='A'&&c<='Z')d=c-'A'+10;
  else{*err=1;return 0;}
  if(d>=radix){*err=1;return 0;}
  uint64_t carry=(uint64_t)d;
  for(int k=0;k<wn;k++){
   uint64_t t=(uint64_t)w[k]*(uint64_t)radix+carry;
   w[k]=(uint32_t)t;carry=t>>32;}
  if(carry){
   if(wn>=BW_MAX){*err=1;return 0;}
   w[wn++]=(uint32_t)carry;}}
 return big_from_words(neg?-1:1,w,wn);}
static int64_t big_to_radix_string(Object*a,int64_t radix){
 /* toString(radix): an out-of-range radix defaults to 10, as the
    JDK (verified on host JDK 21); digits are lowercase */
 if(radix<2||radix>36)radix=10;
 if(!a->f[0])return (int64_t)(uintptr_t)js_from("0");
 uint32_t w[BW_MAX];int wn=big_words(a,w);
 char rev[17000];int rn=0;
 while(wn){
  uint64_t rem=0;
  for(int i=wn-1;i>=0;i--){
   uint64_t cur=(rem<<32)|w[i];
   w[i]=(uint32_t)(cur/(uint64_t)radix);rem=cur%(uint64_t)radix;}
  rev[rn++]=(char)(rem<10?'0'+rem:'a'+rem-10);
  wn=w_norm(w,wn);}
 char buf[17001];int bp=0;
 if(a->f[0]<0)buf[bp++]='-';
 while(rn)buf[bp++]=rev[--rn];
 return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}

/* dev74: BigInteger sqrt, exact values, primality and the Random
   constructors -- closing the dev73 named gap (the Random ctors
   refused UnsupportedOperationException). All stack word work as
   in dev72/73. Primality is Miller-Rabin with the first primes as
   bases: deterministic at proof sizes and far beyond, with the
   round count rising with certainty; it is not the JDK's exact
   base selection, so a value the JDK calls prime with certainty
   c could in principle differ at the margins -- in practice the
   first-prime bases are the stronger test. Random draws advance
   the guest Random state (xorshift64*, as java/util/Random here);
   a SecureRandom argument (marker in f2, dev35) draws fresh
   RDRAND and fails closed without it, never degrading to the
   xorshift. Seeded values therefore differ from the JDK's LCG
   sequence: shape and distribution match, the stream does not.
   Sizes over 8192 bits refuse rather than truncating. */
static int rdrand64(uint64_t*out); /* defined below, dev74 */
static int w_shr1(uint32_t*w,int n){
 for(int i=0;i<n;i++)w[i]=(w[i]>>1)|((i+1<n?(w[i+1]&1u):0u)<<31);
 return w_norm(w,n);}
static int w_add_small(uint32_t*w,int n,uint32_t v){
 uint64_t carry=v;int i=0;
 while(carry){uint64_t t=(uint64_t)(i<n?w[i]:0)+carry;
  w[i]=(uint32_t)t;carry=t>>32;i++;if(i>n)n=i;}
 return w_norm(w,n);}
static uint32_t w_mod_small(uint32_t*w,int n,uint32_t m){
 uint64_t rem=0;
 for(int i=n-1;i>=0;i--){uint64_t cur=(rem<<32)|w[i];rem=cur%m;}
 return (uint32_t)rem;}
static int w_powmod(uint32_t*out,uint32_t*base,int bn,
                    uint32_t*exp,int en,uint32_t*mod,int mn){
 uint32_t bw[BW_MAX];int bwn=w_mod(bw,base,bn,mod,mn);
 uint32_t ew[BW_MAX];for(int i=0;i<en;i++)ew[i]=exp[i];
 uint32_t res[BW_MAX];int rn=1;res[0]=1;
 if(mn==1&&mod[0]==1){res[0]=0;rn=0;}
 while(en){
  if(ew[0]&1u){uint32_t prod[BW_MAX*2];int pn=w_mul(prod,res,rn,bw,bwn);
   rn=w_mod(res,prod,pn,mod,mn);}
  en=w_shr1(ew,en);
  if(en){uint32_t prod[BW_MAX*2];int pn=w_mul(prod,bw,bwn,bw,bwn);
   bwn=w_mod(bw,prod,pn,mod,mn);}}
 for(int i=0;i<rn;i++)out[i]=res[i];
 return rn;}
static const uint32_t small_primes[]={2,3,5,7,11,13,17,19,23,29,31,37,
 41,43,47,53,59,61,67,71,73,79,83,89,97};
static int w_is_probable_prime(uint32_t*w,int n,int64_t certainty){
 /* magnitude words; certainty <= 0 is true, as the JDK */
 if(certainty<=0)return 1;
 n=w_norm(w,n);
 if(!n||(n==1&&w[0]<2))return 0;
 for(unsigned i=0;i<sizeof(small_primes)/sizeof(uint32_t);i++){
  uint32_t pr=small_primes[i];
  if(n==1&&w[0]==pr)return 1;
  if(w_mod_small(w,n,pr)==0)return 0;}
 /* n-1 = d * 2^s, d odd */
 uint32_t d[BW_MAX];for(int i=0;i<n;i++)d[i]=w[i];
 int dn=w_sub(d,d,n,(uint32_t[]){1},1);
 int s=0;while(!(d[0]&1u)){dn=w_shr1(d,dn);s++;}
 uint32_t nm1[BW_MAX];int nm1n=w_sub(nm1,w,n,(uint32_t[]){1},1);
 int64_t rounds=(certainty+1)/2;
 if(rounds<16)rounds=16;
 if(rounds>64)rounds=64;
 for(int64_t r=0;r<rounds;r++){
  uint32_t base;
  if(r<(int64_t)(sizeof(small_primes)/sizeof(uint32_t)))
   base=small_primes[r];
  else base=(uint32_t)(101+2*(r-25)); /* further odd bases */
  uint32_t bw[1]={base};
  if(w_mod_small(w,n,base)==0)continue;
  uint32_t x[BW_MAX];int xn=w_powmod(x,bw,1,d,dn,w,n);
  if((xn==1&&x[0]==1)||w_cmp(x,xn,nm1,nm1n)==0)continue;
  int witness=1;
  for(int i=1;i<s;i++){
   uint32_t prod[BW_MAX*2];int pn=w_mul(prod,x,xn,x,xn);
   xn=w_mod(x,prod,pn,w,n);
   if(w_cmp(x,xn,nm1,nm1n)==0){witness=0;break;}}
  if(witness)return 0;}
 return 1;}
static int64_t big_next_probable_prime(Object*a,int*err){
 /* caller has refused a < 0 (JDK ArithmeticException) */
 *err=0;
 if(a->f[0]<=0||(a->f[0]>0&&big_bit_length(a)<=1))
  return big_from_int(2);
 uint32_t w[BW_MAX+2];int n=big_words(a,w);
 n=w_add_small(w,n,1);
 if(!(w[0]&1u))n=w_add_small(w,n,1);
 while(!w_is_probable_prime(w,n,100)){
  n=w_add_small(w,n,2);
  if(w_bits(w,n)>8192){*err=1;return 0;}}
 return big_from_words(1,w,n);}
static int rnd_next64(Object*rnd,uint64_t*out){
 /* 0 ok, 1 secure source unavailable (fail closed, dev35) */
 if(rnd->f[2]==0x5ec0de35LL){
  uint64_t x;if(!rdrand64(&x))return 1;
  x^=(uint64_t)rnd->f[0]+0x9e3779b97f4a7c15ULL*(uint64_t)(++rnd->f[1]);
  rnd->f[0]=(int64_t)(x^(x>>29));*out=x;return 0;}
 uint64_t x=(uint64_t)rnd->f[0];if(!x)x=88172645463325252ULL;
 x^=x>>12;x^=x<<25;x^=x>>27;rnd->f[0]=(int64_t)x;
 *out=x*2685821657736338717ULL;return 0;}
static int64_t big_random_bits(int64_t num_bits,Object*rnd,int*err){
 /* uniform in [0, 2^num_bits); err 1 entropy, 2 too large */
 *err=0;
 if(num_bits>8192){*err=2;return 0;}
 uint32_t w[BW_MAX];int wn=(int)((num_bits+31)/32);
 for(int i=0;i<wn;i+=2){
  uint64_t v;if(rnd_next64(rnd,&v)){*err=1;return 0;}
  w[i]=(uint32_t)v;if(i+1<wn)w[i+1]=(uint32_t)(v>>32);}
 if(num_bits%32&&wn)w[wn-1]&=(1u<<(num_bits%32))-1;
 return big_from_words(1,w,wn);}
static int64_t big_probable_prime_gen(int64_t bit_length,
                                      int64_t certainty,Object*rnd,
                                      int*err){
 /* exactly bit_length bits, probable prime; caller checked >= 2 */
 *err=0;
 if(bit_length>8192){*err=2;return 0;}
 int64_t eff=certainty<10?10:certainty;
 for(;;){
  int64_t v=big_random_bits(bit_length,rnd,err);
  if(*err)return 0;
  Object*o=(Object*)(uintptr_t)v;
  uint32_t w[BW_MAX+2];int n=big_words(o,w);
  int wn=(int)((bit_length+31)/32);
  for(int i=n;i<wn;i++)w[i]=0;
  n=wn;
  w[(bit_length-1)/32]|=1u<<((bit_length-1)%32); /* top bit */
  w[0]|=1u;                                      /* odd */
  n=w_norm(w,n);
  while(w_bits(w,n)==bit_length){
   if(w_is_probable_prime(w,n,eff))
    return big_from_words(1,w,n);
   n=w_add_small(w,n,2);}
  /* ran past the top: draw again, as the JDK does */}}
static int w_sqrt(uint32_t*out,uint32_t*a,int an,
                  uint32_t*rem,int*rem_n){
 /* floor(sqrt(a)) by the bit method; rem is a - out^2 */
 uint32_t n[BW_MAX+2];for(int i=0;i<an;i++)n[i]=a[i];
 int nn=an;
 uint32_t res[BW_MAX+2]={0};int rn=0;
 int bits=w_bits(a,an);
 if(!bits){*rem_n=0;return 0;}
 int bitpos=(bits-1)&~1;
 uint32_t bit[BW_MAX+2]={0};
 bit[bitpos/32]=1u<<(bitpos%32);
 int bn=bitpos/32+1;
 while(bn){
  uint32_t t[BW_MAX+3];int tn=w_add(t,res,rn,bit,bn);
  rn=w_shr1(res,rn);
  if(w_cmp(n,nn,t,tn)>=0){
   nn=w_sub(n,n,nn,t,tn);
   rn=w_add(res,res,rn,bit,bn);}
  /* bit >>= 2 */
  for(int i=0;i<bn;i++)
   bit[i]=(bit[i]>>2)|((i+1<bn?(bit[i+1]&3u):0u)<<30);
  bn=w_norm(bit,bn);}
 for(int i=0;i<rn;i++)out[i]=res[i];
 for(int i=0;i<nn;i++)rem[i]=n[i];
 *rem_n=nn;
 return rn;}
static int big_exact(Object*a,int bits,int64_t*out){
 /* byte/short/int/longValueExact: 1 if it fits, else 0 */
 uint32_t w[BW_MAX];int n=big_words(a,w);
 int bl=w_bits(w,n);
 if(a->f[0]>=0){if(bl>bits-1)return 0;}
 else{
  if(bl>bits)return 0;
  if(bl==bits){ /* only -2^(bits-1) itself */
   int ones=0;for(int i=0;i<n;i++){uint32_t x=w[i];
    while(x){ones+=x&1u;x>>=1;}}
   if(ones!=1)return 0;}}
 uint64_t v=0;
 for(int i=n-1;i>=0;i--)v=(v<<32)|w[i];
 *out=a->f[0]<0?(int64_t)(0-v):(int64_t)v;
 return 1;}
/* dev71: map/list key equality for the native value types.
   HashMap put/get/remove/contains compared keys by identity or
   String equality only, so an equal BigDecimal/BigInteger key
   never found its entry even with a correct hashCode. */
static int key_eq(int64_t av,int64_t bv){
 if(av==bv)return 1;
 if(!av||!bv)return 0;
 if(is_jstring(av)||is_jstring(bv))
  return is_jstring(av)&&is_jstring(bv)&&
   js_eq((JString*)(uintptr_t)av,(JString*)(uintptr_t)bv);
 Object*a=(Object*)(uintptr_t)av;Object*b=(Object*)(uintptr_t)bv;
 if(!a->exc_name||!b->exc_name)return 0;
 if(a->exc_nlen!=b->exc_nlen||!eq(a->exc_name,a->exc_nlen,b->exc_name,b->exc_nlen))
  return 0;
 if(eqs(a->exc_name,a->exc_nlen,"bigdec"))
  return a->f[1]==b->f[1]&&dec_unscaled(a)->f[0]==dec_unscaled(b)->f[0]&&
   big_cmp_abs(dec_unscaled(a),dec_unscaled(b))==0;
 if(eqs(a->exc_name,a->exc_nlen,"bigint"))
  return a->f[0]==b->f[0]&&big_cmp_abs(a,b)==0;
 if(eqs(a->exc_name,a->exc_nlen,"mathcontext"))
  return a->f[0]==b->f[0]&&a->f[1]==b->f[1];
 if(eqs(a->exc_name,a->exc_nlen,"wrapper")){
  JString*ta=a->f[1]?(JString*)(uintptr_t)a->f[1]:0;
  JString*tb=b->f[1]?(JString*)(uintptr_t)b->f[1]:0;
  return ta&&tb&&js_eq(ta,tb)&&a->f[0]==b->f[0];}
 return 0;}
static int64_t dec_apply_mc(Object*a,Object*mc,int*err){
 *err=0;
 int64_t prec=mc->f[0];
 if(!prec)return (int64_t)(uintptr_t)a; /* UNLIMITED */
 Object*u=dec_unscaled(a);int64_t scale=a->f[1];
 int64_t digits=big_digits(u);
 if(digits<=prec)return (int64_t)(uintptr_t)a;
 int64_t drop=digits-prec;
 Object*den=(Object*)(uintptr_t)big_mul_pow10(
  (Object*)(uintptr_t)big_from_int(1),drop); /* dev70 chunked */
 int64_t q=dec_round_div(u,den,mc->f[1],err);
 if(*err)return 0;
 scale-=drop;
 /* rounding up can carry to prec+1 digits (999 -> 10 at prec 2):
    drop one more, exactly, as the quotient is a power of ten */
 if(big_digits((Object*)(uintptr_t)q)>prec){
  q=big_divmod((Object*)(uintptr_t)q,(Object*)(uintptr_t)big_from_int(10),0);
  scale--;}
 return dec_make(q,scale);}
/* dev69: a/b rounded to the MathContext precision in one rounding
   from the exact rational (recomputing at an adjusted scale if
   the digit estimate is off, never rounding twice). An exact
   quotient keeps the preferred scale where it can (1.00/2 at
   precision 10 is 0.50, 1/8 is 0.125). Caller has refused a zero
   divisor and handled precision 0 as exact divide. */
static int64_t dec_divide_mc(Object*a,Object*b,Object*mc,int*err){
 *err=0;
 int64_t prec=mc->f[0];int64_t pref=a->f[1]-b->f[1];
 if(!dec_unscaled(a)->f[0])return dec_make(big_from_int(0),pref);
 int64_t adj=(big_digits(dec_unscaled(a))-1-a->f[1])
            -(big_digits(dec_unscaled(b))-1-b->f[1]);
 int64_t scale=prec-1-adj;
 for(int tries=0;tries<4;tries++){
  int64_t exp=b->f[1]+scale-a->f[1];
  Object*num=dec_unscaled(a);Object*den=dec_unscaled(b);
  if(exp>=0){for(int64_t i=0;i<exp;i++)
    num=(Object*)(uintptr_t)big_mul(num,(Object*)(uintptr_t)big_from_int(10));}
  else{for(int64_t i=0;i<-exp;i++)
    den=(Object*)(uintptr_t)big_mul(den,(Object*)(uintptr_t)big_from_int(10));}
  Object*r=(Object*)(uintptr_t)big_divmod(num,den,1);
  int64_t q=dec_round_div(num,den,mc->f[1],err);
  if(*err)return 0;
  int64_t digits=big_digits((Object*)(uintptr_t)q);
  if(!r->f[0]){
   /* exact: strip trailing zeros down to the preferred scale */
   Object*u=(Object*)(uintptr_t)q;
   while(scale>pref&&u->f[0]){
    Object*rr=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(10),1);
    if(rr->f[0])break;
    u=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(10),0);
    scale--;}
   return dec_make((int64_t)(uintptr_t)u,scale);}
  if(digits==prec)return dec_make(q,scale);
  scale+=prec-digits; /* estimate off by the carry; redo exact */
 }
 *err=1;return 0;}


/* dev70: exact double constructor, canonical valueOf(double),
   char[] constructors and sqrt(MathContext) -- the dev69 headline
   limits. The double constructor is the exact binary expansion
   (0.1 -> 0.1000000000000000055511151231257827...), NaN/Infinity
   refuse NumberFormatException. valueOf(double) is the canonical
   Double.toString form: the shortest decimal that round-trips,
   found by rounding the exact expansion to 1..17 significant
   digits (half-even, at least 2 for subnormals as the JDK does)
   and testing the candidate against the exact midpoint interval
   to the neighbouring doubles, then formatting as Double.toString
   does and parsing that back, so scale matches (1.0E7, 0.00010).
   sqrt is exact integer arithmetic: integer square root of the
   scaled unscaled value, rounding decided by comparing 4P with
   Q*(2N+1)^2 (never a double approximation); precision 0 is
   exact-or-ArithmeticException, preferred scale is scale/2. */
/* dev75: BigDecimal exact/integral completion -- ulp,
   scaleByPowerOfTen, divideToIntegralValue (plain and
   MathContext), remainder (plain and MathContext; plain was
   absent too), toBigInteger/toBigIntegerExact and the
   byte/short/int/longValueExact family. Semantics checked
   against host JDK 21, scale rules included:
   - ulp is 1 at this scale, zero included (0E+2 -> 1E+2).
   - scaleByPowerOfTen(n) is the same unscaled value at scale
     scale-n; a result scale outside the int range refuses
     ArithmeticException (JDK Overflow/Underflow), so
     1.scaleByPowerOfTen(Integer.MAX_VALUE) is 1E+2147483647
     and 1.00.scaleByPowerOfTen(Integer.MIN_VALUE) refuses.
   - divideToIntegralValue truncates toward zero; the result
     scale is the preferred scale this.scale-divisor.scale,
     raised to -trailingZeros(quotient) when the preferred
     scale is more negative than the quotient can carry
     (100/3.00 is 33 scale 0, 1000/1.00 is 1.0E+3 scale -2,
     0/3.00 is 0E+2). With a MathContext of precision p>0 the
     quotient must fit p digits after stripping trailing
     zeros, else ArithmeticException (JDK "Division
     impossible": 12300/1 at p3 is 1.23E+4, 12345/10 at p3
     refuses); the rounding mode never rounds the quotient.
   - remainder is this - quotient*divisor with that quotient,
     so its scale follows (0%3.00 is 0 scale 0, 1.00%2 is
     1.00, 1000%0.1 is 0); the MathContext form refuses
     exactly when the integral quotient does and does not
     round the remainder itself (1.2345%0.1 at p2 is 0.0345).
   - toBigInteger truncates toward zero; the Exact forms
     refuse ArithmeticException on any discarded fraction or
     (valueExact) on overflow past the named width.
   New-code cap, stated: an intermediate or result over 4500
   decimal digits refuses ArithmeticException rather than
   overrunning the inherited 512-limb buffers, where the JDK
   would allocate it (1E+100000.toBigInteger() included). */
static int64_t big_tz10(Object*u){ /* trailing decimal zeros, u != 0 */
 int64_t*la=(int64_t*)(uintptr_t)u->f[1];int i=0;
 while(i<u->f[2]&&la[i]==0)i++;
 int64_t tz=(int64_t)i*9;int64_t v=i<u->f[2]?la[i]:0;
 while(v&&v%10==0){tz++;v/=10;}
 return tz;}
static int64_t big_div_pow10(Object*u,int64_t k){
 /* exact-or-truncating division by 10^k in 10^8 chunks (a
    single limb), so a scale in the thousands does not churn
    the arena one digit at a time under gc_inhibit. */
 while(k>=8&&u->f[0]){
  u=(Object*)(uintptr_t)big_divmod(u,
   (Object*)(uintptr_t)big_from_int(100000000),0);k-=8;}
 if(k>0&&u->f[0]){int64_t f=1;while(k--)f*=10;
  u=(Object*)(uintptr_t)big_divmod(u,
   (Object*)(uintptr_t)big_from_int(f),0);}
 return (int64_t)(uintptr_t)u;}
static int64_t dec_to_bigint(Object*a,int exact,int*err){
 *err=0;Object*u=dec_unscaled(a);int64_t scale=a->f[1];
 if(!u->f[0])return big_from_int(0);
 if(scale<=0){
  if(big_digits(u)-scale>4500){*err=1;return 0;}
  return big_mul_pow10(u,-scale);}
 /* scale > 0: discard scale digits, chunked; exact refuses
    if any discarded digit is nonzero. Stops once u is zero,
    so a huge scale (scaleByPowerOfTen) stays cheap. */
 int64_t k=scale;
 while(k>=8&&u->f[0]){
  Object*r=(Object*)(uintptr_t)big_divmod(u,
   (Object*)(uintptr_t)big_from_int(100000000),1);
  if(exact&&r->f[0]){*err=1;return 0;}
  u=(Object*)(uintptr_t)big_divmod(u,
   (Object*)(uintptr_t)big_from_int(100000000),0);k-=8;}
 if(k>0&&u->f[0]){int64_t f=1;int64_t kk=k;while(kk--)f*=10;
  Object*r=(Object*)(uintptr_t)big_divmod(u,
   (Object*)(uintptr_t)big_from_int(f),1);
  if(exact&&r->f[0]){*err=1;return 0;}
  u=(Object*)(uintptr_t)big_divmod(u,
   (Object*)(uintptr_t)big_from_int(f),0);}
 return (int64_t)(uintptr_t)u;}
static int64_t dec_integral_quotient(Object*a,Object*b,int*err){
 /* trunc(a/b) as a BigInteger; caller refused a zero divisor. */
 *err=0;Object*ua=dec_unscaled(a);Object*ub=dec_unscaled(b);
 if(!ua->f[0])return big_from_int(0);
 int64_t adj_a=big_digits(ua)-1-a->f[1];
 int64_t adj_b=big_digits(ub)-1-b->f[1];
 if(adj_a<adj_b)return big_from_int(0); /* |a| < |b| */
 if(adj_a-adj_b+1>4500){*err=1;return 0;}
 int64_t e=b->f[1]-a->f[1];
 Object*num=ua;Object*den=ub;
 if(e>0){if(big_digits(ua)+e>4500){*err=1;return 0;}
  num=(Object*)(uintptr_t)big_mul_pow10(ua,e);}
 else if(e<0){if(big_digits(ub)-e>4500){*err=1;return 0;}
  den=(Object*)(uintptr_t)big_mul_pow10(ub,-e);}
 return big_divmod(num,den,0);}
static int64_t dec_divide_integral(Object*a,Object*b,Object*mc,
 int*err){
 int64_t q=dec_integral_quotient(a,b,err);
 if(*err)return 0;
 int64_t s0=a->f[1]-b->f[1];
 /* dev76: preferred scale clamps to the int range, as the
    JDK (0.00/1E+2147483647 is 0E-2147483647, a zero at scale
    Integer.MIN_VALUE over a scale-Integer.MAX_VALUE divisor
    is 0E+2147483648); unclamped it left the int range. */
 if(s0>2147483647LL)s0=2147483647LL;
 if(s0<-2147483648LL)s0=-2147483648LL;
 Object*u=(Object*)(uintptr_t)q;
 if(!u->f[0])return dec_make(q,s0);
 int64_t s=s0;int64_t floor_s=-big_tz10(u);
 if(s<floor_s)s=floor_s;
 int64_t unscaled;
 if(s>0){
  if(big_digits(u)+s>4500){*err=1;return 0;}
  unscaled=big_mul_pow10(u,s);}
 else if(s<0)unscaled=big_div_pow10(u,-s);
 else unscaled=q;
 if(mc&&mc->f[0]>0){
  Object*uu=(Object*)(uintptr_t)unscaled;
  int64_t digits=big_digits(uu);
  if(digits>mc->f[0]){
   int64_t drop=digits-mc->f[0];
   if(drop>big_tz10(uu)){*err=1;return 0;}
   unscaled=big_div_pow10(uu,drop);s-=drop;}}
 return dec_make(unscaled,s);}
static int64_t dec_remainder(Object*a,Object*b,Object*mc,int*err){
 int64_t q=dec_divide_integral(a,b,mc,err);
 if(*err)return 0;
 Object*qd=(Object*)(uintptr_t)q;
 Object*qu=dec_unscaled(qd);Object*ub=dec_unscaled(b);
 int64_t prod_scale=qd->f[1]+b->f[1];
 int64_t sr=a->f[1]>prod_scale?a->f[1]:prod_scale;
 Object*ua=dec_unscaled(a);
 int64_t term1;
 if(!ua->f[0])term1=big_from_int(0);
 else{
  if(big_digits(ua)+(sr-a->f[1])>4500){*err=1;return 0;}
  term1=big_mul_pow10(ua,sr-a->f[1]);}
 int64_t prod;
 if(!qu->f[0]||!ub->f[0])prod=big_from_int(0);
 else{
  if(qu->f[2]+ub->f[2]>512||
     big_digits(qu)+big_digits(ub)+(sr-prod_scale)>4500){
   *err=1;return 0;}
  Object*p=(Object*)(uintptr_t)big_mul(qu,ub);
  prod=big_mul_pow10(p,sr-prod_scale);}
 Object*np=(Object*)(uintptr_t)prod;
 Object*neg=(Object*)(uintptr_t)big_make((int)-np->f[0],
  (int64_t*)(uintptr_t)np->f[1],(int)np->f[2]);
 return dec_make(big_add((Object*)(uintptr_t)term1,neg),sr);}

/* dev76: BigDecimal compare without aligning scales first.
   The old compareTo aligned to the larger scale, so comparing
   1E+2147483647 with 1E-2147483647 would try to build a
   billions-of-digits unscaled value; sign, then adjusted
   exponent (digits-1-scale), decides unless those tie, and
   on a tie the scale difference is the digit-count
   difference, so alignment is bounded by the operands. */
static int dec_compare(Object*a,Object*b){
 Object*ua=dec_unscaled(a);Object*ub=dec_unscaled(b);
 if(ua->f[0]!=ub->f[0])return ua->f[0]<ub->f[0]?-1:1;
 if(!ua->f[0])return 0;
 int64_t adj_a=big_digits(ua)-1-a->f[1];
 int64_t adj_b=big_digits(ub)-1-b->f[1];
 if(adj_a!=adj_b){
  int c=adj_a<adj_b?-1:1;return ua->f[0]<0?-c:c;}
 int64_t scale=a->f[1]>b->f[1]?a->f[1]:b->f[1];
 Object*x=(Object*)(uintptr_t)dec_align(a,scale);
 Object*y=(Object*)(uintptr_t)dec_align(b,scale);
 int c=big_cmp_abs(x,y);return ua->f[0]<0?-c:c;}

/* dev70 digit-array helpers: the exact-expansion, valueOf and
   sqrt paths run under gc_inhibit in native dispatch, so they
   must not churn the arena with per-digit heap allocations
   (the first dev70 proof exhausted it: FINISH 17). Digits are
   little-endian base-10 in stack buffers; only the final
   BigInteger/BigDecimal objects are allocated. */
static int dig_mul_small(uint8_t*d,int len,uint32_t f){
 uint64_t carry=0;
 for(int i=0;i<len;i++){uint64_t t=(uint64_t)d[i]*f+carry;
  d[i]=t%10;carry=t/10;}
 while(carry){d[len++]=carry%10;carry/=10;}
 return len;}
static int dig_from_u64(uint8_t*d,uint64_t v){
 int len=0;if(!v)d[len++]=0;
 while(v){d[len++]=v%10;v/=10;}
 return len;}
static int64_t big_from_digits_le(const uint8_t*d,int len,int sign){
 while(len>1&&d[len-1]==0)len--;
 if(len==1&&d[0]==0)sign=0;
 int64_t limbs[512];int n=0;
 for(int i=0;i<len;i+=9){int64_t limb=0,mult=1;
  for(int j=0;j<9&&i+j<len;j++){limb+=d[i+j]*mult;mult*=10;}
  limbs[n++]=limb;}
 return big_make(sign,limbs,n);}
/* exact digits of mant * 2^e (mant>0): returns digit count,
   *scale_out is the BigDecimal scale (value = digits * 10^-scale) */
static int dig_exact_double(uint8_t*d,uint64_t mant,int e,
 int64_t*scale_out){
 int len=dig_from_u64(d,mant);
 if(e>=0){*scale_out=0;
  while(e>=30){len=dig_mul_small(d,len,1u<<30);e-=30;}
  if(e)len=dig_mul_small(d,len,1u<<e);}
 else{int k=-e;*scale_out=k;
  while(k>=13){len=dig_mul_small(d,len,1220703125u);k-=13;}
  if(k){uint32_t f=1;while(k--)f*=5;len=dig_mul_small(d,len,f);}}
 return len;}
static int64_t dec_parse_buf(const char*buf,int len,int*err){
 *err=0;int i=0,neg=0,seen_dot=0,any=0;int64_t exp=0,scale=0;
 if(i<len&&(buf[i]=='-'||buf[i]=='+')){neg=buf[i]=='-';i++;}
 uint8_t dig[1200];int dn=0; /* big-endian digit chars as values */
 for(;i<len;i++){
  if(buf[i]=='.'){if(seen_dot)break;seen_dot=1;continue;}
  if(buf[i]=='e'||buf[i]=='E'){
   i++;int eneg=0;
   if(i<len&&(buf[i]=='-'||buf[i]=='+')){eneg=buf[i]=='-';i++;}
   int eany=0;
   for(;i<len&&buf[i]>='0'&&buf[i]<='9';i++){
    exp=exp*10+(buf[i]-'0');eany=1;if(exp>100000)*err=1;}
   if(!eany)any=0;
   if(eneg)exp=-exp;
   break;}
  if(buf[i]<'0'||buf[i]>'9')break;
  any=1;
  if(dn<1199)dig[dn++]=buf[i]-'0';else *err=1;
  if(seen_dot)scale++;}
 if(!any||i<len)*err=1;
 if(*err)return 0;
 scale-=exp;
 uint8_t le[1200];for(int j=0;j<dn;j++)le[j]=dig[dn-1-j];
 return dec_make(big_from_digits_le(le,dn,neg?-1:1),scale);}
static int64_t dec_from_double_bits(uint64_t bits,int*err){
 *err=0;
 int sign=(bits>>63)?-1:1;
 int exp=(int)((bits>>52)&0x7ff);
 uint64_t frac=bits&((1ULL<<52)-1);
 if(exp==0x7ff){*err=1;return 0;} /* NaN / Infinity */
 uint64_t mant=exp?frac+(1ULL<<52):frac;
 if(!mant)return dec_make(big_from_int(0),0);
 int e=exp?exp-1075:-1074;
 uint8_t dig[1200];int64_t scale;
 int len=dig_exact_double(dig,mant,e,&scale);
 /* strip trailing zero digits down to scale 0, as the JDK:
    1.5 is scale 1, not mantissa*5^52 at scale 52 */
 while(scale>0&&len>1&&dig[0]==0){
  for(int i=0;i<len-1;i++)dig[i]=dig[i+1];
  len--;scale--;}
 return dec_make(big_from_digits_le(dig,len,sign),scale);}
/* compare |a-b| with lim, all positive digit values big-endian
   with adjusted exponents; returns -1/0/1 for diff vs lim */
static int dig_diff_cmp(const uint8_t*a,int alen,int64_t aadj,
 const uint8_t*b,int blen,int64_t badj,
 const uint8_t*lim,int llen,int64_t ladj){
 int64_t pmin=aadj-alen+1;
 if(badj-blen+1<pmin)pmin=badj-blen+1;
 static uint8_t da[2400],db[2400],diff[2400];
 int n=0;
 int64_t top=aadj>badj?aadj:badj;
 n=(int)(top-pmin+1);
 for(int i=0;i<n;i++){da[i]=0;db[i]=0;}
 for(int i=0;i<alen;i++)da[(int)(top-(aadj-i))]=a[i];
 for(int i=0;i<blen;i++)db[(int)(top-(badj-i))]=b[i];
 int cmp=0;
 for(int i=0;i<n;i++)if(da[i]!=db[i]){cmp=da[i]>db[i]?1:-1;break;}
 if(!cmp)return -1; /* diff zero, lim positive */
 const uint8_t*big=cmp>0?da:db,*small=cmp>0?db:da;
 int borrow=0;
 for(int i=n-1;i>=0;i--){int t=big[i]-borrow-small[i];
  if(t<0){t+=10;borrow=1;}else borrow=0;diff[i]=t;}
 int start=0;while(start<n-1&&diff[start]==0)start++;
 int64_t dadj=top-start;int dlen=n-start;
 if(dadj!=ladj)return dadj>ladj?1:-1;
 int m=dlen>llen?dlen:llen;
 for(int i=0;i<m;i++){
  int dv=i<dlen?diff[start+i]:0,lv=i<llen?lim[i]:0;
  if(dv!=lv)return dv>lv?1:-1;}
 return 0;}
static int64_t dec_valueof_double(uint64_t bits,int*err){
 *err=0;
 int sign=(bits>>63)?-1:1;
 int exp=(int)((bits>>52)&0x7ff);
 uint64_t frac=bits&((1ULL<<52)-1);
 if(exp==0x7ff){*err=1;return 0;}
 uint64_t mant=exp?frac+(1ULL<<52):frac;
 if(!mant)return dec_make(big_from_int(0),1); /* 0.0, even -0.0 */
 int e=exp?exp-1075:-1074;
 uint8_t le[1200];int64_t scale;
 int len=dig_exact_double(le,mant,e,&scale);
 uint8_t dig[1200];for(int i=0;i<len;i++)dig[i]=le[len-1-i];
 int64_t adj=(int64_t)len-1-scale;
 /* half-ulp digits: 2^(e-1); lower midpoint 2^(e-2) when mant
    is the smallest normal mantissa */
 uint8_t hle[1200],half[1200];int64_t hscale;
 int hlen=dig_exact_double(hle,1,e-1,&hscale);
 for(int i=0;i<hlen;i++)half[i]=hle[hlen-1-i];
 int64_t hadj=(int64_t)hlen-1-hscale;
 uint8_t lle[1200],lowhalf[1200];int64_t lscale;
 int llen=dig_exact_double(lle,1,e-2,&lscale);
 for(int i=0;i<llen;i++)lowhalf[i]=lle[llen-1-i];
 int64_t ladj=(int64_t)llen-1-lscale;
 int even=(mant&1)==0;
 for(int prec=exp?1:2;prec<=17;prec++){
  uint8_t cand[24];int clen;int64_t cadj=adj;
  if(len<=prec){clen=len;for(int i=0;i<len;i++)cand[i]=dig[i];}
  else{
   clen=prec;for(int i=0;i<prec;i++)cand[i]=dig[i];
   int next=dig[prec],sticky=0;
   for(int i=prec+1;i<len;i++)if(dig[i])sticky=1;
   int inc=next>5||(next==5&&(sticky||(cand[prec-1]&1)));
   if(inc){int i=prec-1;
    while(i>=0&&cand[i]==9)cand[i--]=0;
    if(i<0){cand[0]=1;for(int j=1;j<prec;j++)cand[j]=0;cadj=adj+1;}
    else cand[i]++;}}
  /* which side of exact is the candidate? compare adj/digits */
  int side=0;
  if(cadj!=adj)side=cadj>adj?1:-1;
  else{int m=clen>len?clen:len;
   for(int i=0;i<m;i++){int cv=i<clen?cand[i]:0,
     dv=i<len?dig[i]:0;
    if(cv!=dv){side=cv>dv?1:-1;break;}}}
  int dc=side<0
   ?dig_diff_cmp(cand,clen,cadj,dig,len,adj,
      (frac==0&&exp>1)?lowhalf:half,
      (frac==0&&exp>1)?llen:hlen,
      (frac==0&&exp>1)?ladj:hadj)
   :dig_diff_cmp(cand,clen,cadj,dig,len,adj,half,hlen,hadj);
  if(dc<0||(dc==0&&even)){
   char buf[64];int bp=0;
   if(sign<0)buf[bp++]='-';
   if(cadj>=-3&&cadj<7){
    if(cadj>=0){
     for(int64_t i=0;i<=cadj;i++)
      buf[bp++]=i<clen?'0'+cand[i]:'0';
     buf[bp++]='.';
     if(clen>cadj+1){for(int i=(int)cadj+1;i<clen;i++)
       buf[bp++]='0'+cand[i];}
     else buf[bp++]='0';}
    else{buf[bp++]='0';buf[bp++]='.';
     for(int64_t i=0;i<-cadj-1;i++)buf[bp++]='0';
     for(int i=0;i<clen;i++)buf[bp++]='0'+cand[i];}}
   else{
    buf[bp++]='0'+cand[0];buf[bp++]='.';
    if(clen>1){for(int i=1;i<clen;i++)buf[bp++]='0'+cand[i];}
    else buf[bp++]='0';
    buf[bp++]='E';
    int64_t ea=cadj;
    if(ea<0){buf[bp++]='-';ea=-ea;}
    char rev[24];int rp=0;
    if(!ea)rev[rp++]='0';
    while(ea){rev[rp++]='0'+(int)(ea%10);ea/=10;}
    while(rp)buf[bp++]=rev[--rp];}
   return dec_parse_buf(buf,bp,err);}}
 *err=1;return 0;}
/* floor sqrt of a positive BigInteger by decimal digit pairs,
   stack digit arrays only (Newton through big_divmod churned
   the arena under gc_inhibit) */
static int64_t big_isqrt(Object*n){
 if(!n->f[0])return big_from_int(0);
 static uint8_t dig[4400];int dn=0; /* big-endian digits */
 int64_t*la=(int64_t*)(uintptr_t)n->f[1];
 for(int i=(int)n->f[2]-1;i>=0;i--){
  char tmp[16];int tp=0;int64_t v=la[i];
  if(i==(int)n->f[2]-1){char rev[16];int rp=0;
   while(v){rev[rp++]='0'+v%10;v/=10;}
   while(rp)tmp[tp++]=rev[--rp];}
  else{for(int k=8;k>=0;k--){tmp[k]='0'+v%10;v/=10;}tp=9;}
  for(int k=0;k<tp;k++)dig[dn++]=tmp[k]-'0';}
 static uint8_t rem[4400],root[2200],trial[4400];
 int rlen=1;rem[0]=0;int rootlen=1;root[0]=0; /* little-endian */
 int first=dn%2?1:2;
 for(int pos=0;pos<dn;){
  int take=pos==0?first:2;
  int pair=dig[pos++];
  if(take==2)pair=pair*10+dig[pos++];
  /* rem = rem*100 + pair */
  for(int i=rlen-1;i>=0;i--)rem[i+2]=rem[i];
  rem[0]=0;rem[1]=0;rlen+=2;
  int carry=pair;
  for(int i=0;carry;i++){int t=rem[i]+carry;
   rem[i]=t%10;carry=t/10;if(i+1>=rlen&&carry)rlen=i+2;}
  while(rlen>1&&rem[rlen-1]==0)rlen--;
  /* dev71: digit by binary search, trial=(20*root+d)*d built in
     one pass as root*(20d)+d*d; the dev70 form tried 9..1 with
     three passes each and sqrt at precision 2000 timed out the
     60s wave wait under TCG. */
  int chosen=0;static uint8_t best[4400];int blen=1;best[0]=0;
  int lo=0,hi=9;
  while(lo<hi){
   int d=(lo+hi+1)/2;
   int tlen=rootlen;uint64_t c=(uint64_t)d*d;
   for(int i=0;i<rootlen;i++){uint64_t t=(uint64_t)root[i]*(20*d)+c;
    trial[i]=t%10;c=t/10;}
   while(c){trial[tlen++]=c%10;c/=10;}
   while(tlen>1&&trial[tlen-1]==0)tlen--;
   int cmp=tlen!=rlen?(tlen>rlen?1:-1):0;
   if(!cmp)for(int i=tlen-1;i>=0;i--)
    if(trial[i]!=rem[i]){cmp=trial[i]>rem[i]?1:-1;break;}
   if(cmp<=0){chosen=d;lo=d;blen=tlen;
    for(int i=0;i<tlen;i++)best[i]=trial[i];}
   else hi=d-1;}
  if(chosen){
   int borrow=0;
   for(int i=0;i<rlen;i++){int t=rem[i]-borrow-
     (i<blen?best[i]:0);
    if(t<0){t+=10;borrow=1;}else borrow=0;rem[i]=t;}
   while(rlen>1&&rem[rlen-1]==0)rlen--;}
  /* root = root*10 + chosen */
  for(int i=rootlen-1;i>=0;i--)root[i+1]=root[i];
  root[0]=chosen;rootlen++;
  while(rootlen>1&&root[rootlen-1]==0)rootlen--;}
 return big_from_digits_le(root,rootlen,1);}
static int64_t dec_sqrt_mc(Object*a,Object*mc,int*err){
 *err=0;
 Object*u=dec_unscaled(a);int64_t s=a->f[1];
 if(u->f[0]<0){*err=1;return 0;}
 int64_t pref=s/2; /* trunc toward zero, as the JDK */
 if(!u->f[0])return dec_make(big_from_int(0),pref);
 int64_t prec=mc->f[0];int64_t mode=mc->f[1];
 if(prec>2000){*err=1;return 0;} /* dev71: was 900, buffers doubled */
 int64_t t;
 if(!prec)t=pref;
 else{int64_t adj=big_digits(u)-1-s;
  int64_t adjr=adj>=0?adj/2:-((-adj+1)/2); /* floor(adj/2) */
  t=prec-1-adjr;}
 int64_t exp2=2*t-s;
 Object*P;Object*Q;
 if(exp2>=0){P=(Object*)(uintptr_t)big_mul_pow10(u,exp2);
  Q=(Object*)(uintptr_t)big_from_int(1);}
 else{P=u;Q=(Object*)(uintptr_t)big_mul_pow10(
   (Object*)(uintptr_t)big_from_int(1),-exp2);}
 Object*n=(Object*)(uintptr_t)big_isqrt(
  (Object*)(uintptr_t)big_divmod(P,Q,0));
 Object*nsq=(Object*)(uintptr_t)big_mul(n,n);
 Object*nsqQ=(Object*)(uintptr_t)big_mul(nsq,Q);
 int exact=big_cmp_abs(nsqQ,P)==0;
 if(exact){
  if(!prec)return dec_make((int64_t)(uintptr_t)n,t);
  while(t>pref&&n->f[0]){
   Object*r=(Object*)(uintptr_t)big_divmod(n,
    (Object*)(uintptr_t)big_from_int(10),1);
   if(r->f[0])break;
   n=(Object*)(uintptr_t)big_divmod(n,
    (Object*)(uintptr_t)big_from_int(10),0);t--;}
  return dec_make((int64_t)(uintptr_t)n,t);}
 if(!prec||mode==7){*err=1;return 0;} /* UNLIMITED/UNNECESSARY */
 int inc=0;
 if(mode==0||mode==2)inc=1; /* UP / CEILING, root positive */
 else if(mode>=4){
  Object*two_n1=(Object*)(uintptr_t)big_add(
   (Object*)(uintptr_t)big_mul(n,(Object*)(uintptr_t)big_from_int(2)),
   (Object*)(uintptr_t)big_from_int(1));
  Object*rhs=(Object*)(uintptr_t)big_mul(
   (Object*)(uintptr_t)big_mul(two_n1,two_n1),Q);
  Object*lhs=(Object*)(uintptr_t)big_mul(P,
   (Object*)(uintptr_t)big_from_int(4));
  int c=big_cmp_abs(lhs,rhs); /* root vs n+1/2 */
  if(c>0)inc=1;
  else if(c==0){
   if(mode==4)inc=1;
   else if(mode==6&&n->f[2]>0&&
    ((int64_t*)(uintptr_t)n->f[1])[0]%2)inc=1;}}
 if(inc){n=(Object*)(uintptr_t)big_add(n,
   (Object*)(uintptr_t)big_from_int(1));
  if(big_digits(n)>prec){
   n=(Object*)(uintptr_t)big_divmod(n,
    (Object*)(uintptr_t)big_from_int(10),0);t--;}}
 return dec_make((int64_t)(uintptr_t)n,t);}

/* dev64: Number dispatch by receiver kind. Before, a call naming
   java/lang/Number (Number n=Integer.valueOf(3); n.doubleValue())
   missed every native branch, and Integer.doubleValue returned the
   integer bits, not double bits. Wrappers, BigInteger, BigDecimal
   and AtomicInteger/Long all answer here; byte/short follow Java
   (narrowing of intValue, so Double 300.9 -> byte 44). */
static double big_as_double(Object*a){
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];double v=0;
 for(int i=(int)a->f[2]-1;i>=0;i--)v=v*1000000000+la[i];
 return a->f[0]*v;}
static int64_t big_as_long(Object*a){
 int64_t*la=(int64_t*)(uintptr_t)a->f[1];uint64_t v=0;
 for(int i=(int)a->f[2]-1;i>=0;i--)v=v*1000000000+(uint64_t)la[i];
 return a->f[0]<0?-(int64_t)v:(int64_t)v;}
static int number_kind(int64_t v,double*dout,int64_t*lout){
 /* dev64: static Double.isNaN(double) reaches here with raw
    double bits in args[0]; only arena pointers are receivers. */
 if(v<(int64_t)(uintptr_t)arena||v>=(int64_t)(uintptr_t)(arena+arena_used))return 0;
 if(is_jstring(v))return 0;
 Object*o=(Object*)(uintptr_t)v;
 if(o->exc_nlen==7&&eqs(o->exc_name,7,"wrapper")){
  JString*tn=o->f[1]?(JString*)(uintptr_t)o->f[1]:0;
  if(tn&&name_is(tn,"java.lang.Double")){__builtin_memcpy(dout,&o->f[0],8);*lout=(int64_t)*dout;return 1;}
  if(tn&&name_is(tn,"java.lang.Float")){int32_t b=(int32_t)o->f[0];float f;__builtin_memcpy(&f,&b,4);*dout=f;*lout=(int64_t)f;return 1;}
  if(tn&&(name_is(tn,"java.lang.Boolean")||name_is(tn,"java.lang.Character")))return 0;
  *lout=o->f[0];*dout=(double)o->f[0];return 1;}
 if(o->exc_nlen==6&&eqs(o->exc_name,6,"bigint")){*dout=big_as_double(o);*lout=big_as_long(o);return 1;}
 if(o->exc_nlen==6&&eqs(o->exc_name,6,"bigdec")){
  double d=big_as_double(dec_unscaled(o));
  for(int64_t i=0;i<o->f[1];i++)d/=10;
  for(int64_t i=0;i<-o->f[1];i++)d*=10;
  *dout=d;
  Object*u=dec_unscaled(o);
  if(o->f[1]>=0){for(int64_t i=0;i<o->f[1];i++)u=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(10),0);
   *lout=big_as_long(u);}
  else{int64_t v=big_as_long(u);for(int64_t i=0;i<-o->f[1];i++)v*=10;*lout=v;}
  return 1;}
 if(o->exc_name&&(eqs(o->exc_name,o->exc_nlen,"java/util/concurrent/atomic/AtomicInteger")||
    eqs(o->exc_name,o->exc_nlen,"java/util/concurrent/atomic/AtomicLong"))){
  *lout=o->f[0];*dout=(double)o->f[0];return 1;}
 return 0;}
static int number_method(int64_t v,const uint8_t*mname,uint16_t mnlen,int64_t*out){
 /* dev71: name first. number_kind on a BigDecimal computes
    longValue by dividing the unscaled value by 10^scale, so
    calling it unconditionally made every BigDecimal method --
    toString of a scale-1499 sqrt result included -- allocate
    thousands of intermediate BigIntegers and exhaust the arena. */
 if(!eqs(mname,mnlen,"doubleValue")&&!eqs(mname,mnlen,"floatValue")&&
    !eqs(mname,mnlen,"longValue")&&!eqs(mname,mnlen,"intValue")&&
    !eqs(mname,mnlen,"shortValue")&&!eqs(mname,mnlen,"byteValue"))
  return 0;
 double d;int64_t l;
 if(!number_kind(v,&d,&l))return 0;
 if(eqs(mname,mnlen,"doubleValue")){__builtin_memcpy(out,&d,8);return 1;}
 if(eqs(mname,mnlen,"floatValue")){float f=(float)d;int32_t b;__builtin_memcpy(&b,&f,4);*out=b;return 1;}
 if(eqs(mname,mnlen,"longValue")){*out=l;return 1;}
 if(eqs(mname,mnlen,"intValue")){*out=(int32_t)l;return 1;}
 if(eqs(mname,mnlen,"shortValue")){*out=(int16_t)(int32_t)l;return 1;}
 if(eqs(mname,mnlen,"byteValue")){*out=(int8_t)(int32_t)l;return 1;}
 return 0;}
/* dev64: reference-array component descriptor (JString, e.g.
   "Ljava/lang/String;" or "[I") in header word -2 of bytecode
   arrays; native-built arrays carry none (stated limit). */
static int array_atype(int64_t v){ /* dev66: 0 untyped, else 4..12 */
 uintptr_t a=(uintptr_t)v;
 if(a<(uintptr_t)arena+sizeof(Block)+24||a>=(uintptr_t)arena+arena_used)return 0;
 int64_t*w=(int64_t*)a;
 if((w[-3]&~0xffLL)!=0x4152525459504500LL)return 0;
 Block*b=(Block*)(a-24-sizeof(Block));
 if(b->magic!=0x4a564d474331ULL)return 0;
 return (int)(w[-3]&0xff);}
static JString* array_component(int64_t v){
 if(array_atype(v)!=12)return 0;
 int64_t*w=(int64_t*)(uintptr_t)v;
 return w[-2]&&is_jstring(w[-2])?(JString*)(uintptr_t)w[-2]:0;}
/* dev65: real nested multianewarray. desc is the full array
   descriptor ("[[I", "[[[Ljava/lang/String;"); dims[0..ndims-1]
   are the given dimensions (ndims may be less than the depth,
   leaving null sub-arrays, as Java specifies). Every level is a
   dev64 typed array: primitive innermost levels carry their
   atype, reference levels their component descriptor, so
   instanceof/checkcast/aastore verify at every depth. Caller
   has already refused negative dimensions. */
static int64_t alloc_multi(const uint8_t*desc,int dlen,int64_t*dims,int ndims,int level){
 const uint8_t*comp=desc+1; int clen=dlen-1;
 int64_t n=dims[level];
 int atype=12;
 if(clen==1)atype=comp[0]=='Z'?4:comp[0]=='C'?5:comp[0]=='F'?6:
  comp[0]=='D'?7:comp[0]=='B'?8:comp[0]=='S'?9:comp[0]=='I'?10:
  comp[0]=='J'?11:12;
 JString*cs=0;
 if(atype==12)cs=make_string(comp,clen);
 if(cs)temp_roots[temp_root_count++]=(int64_t)(uintptr_t)cs;
 int64_t*a=alloc((n+3)*8);
 if(cs)temp_root_count--;
 a[0]=0x4152525459504500LL+atype;
 a[1]=cs?(int64_t)(uintptr_t)cs:0; a[2]=n;
 int64_t self=(int64_t)(uintptr_t)(a+3);
 if(level+1<ndims){
  temp_roots[temp_root_count++]=self;
  for(int64_t i=0;i<n;i++)
   a[3+i]=alloc_multi(comp,clen,dims,ndims,level+1);
  temp_root_count--;}
 return self;}
static int desc_is_prim(const uint8_t*d,int n){
 return n==1&&(d[0]=='Z'||d[0]=='B'||d[0]=='C'||d[0]=='S'||d[0]=='I'||d[0]=='J'||d[0]=='F'||d[0]=='D');}
static int name_assignable(const uint8_t*cn,int clen,const uint8_t*tn,int tlen);
static int desc_assignable(const uint8_t*cd,int cl,const uint8_t*td,int tl){
 if(cl==tl&&eq(cd,cl,td,tl))return 1;
 if(desc_is_prim(cd,cl)||desc_is_prim(td,tl))return 0;
 if(cd[0]=='['){
  if(td[0]=='[')return desc_assignable(cd+1,cl-1,td+1,tl-1);
  return eqs(td,tl,"Ljava/lang/Object;")||eqs(td,tl,"Ljava/lang/Cloneable;")||
         eqs(td,tl,"Ljava/io/Serializable;");}
 if(td[0]=='[')return 0;
 /* both L...; */
 return name_assignable(cd+1,cl-2,td+1,tl-2);}
static int name_assignable(const uint8_t*cn,int clen,const uint8_t*tn,int tlen){
 if(clen==tlen&&eq(cn,clen,tn,tlen))return 1;
 if(eqs(tn,tlen,"java/lang/Object"))return 1;
 static const char*chain[][3]={
  {"java/lang/Integer","java/lang/Number",0},{"java/lang/Long","java/lang/Number",0},
  {"java/lang/Short","java/lang/Number",0},{"java/lang/Byte","java/lang/Number",0},
  {"java/lang/Double","java/lang/Number",0},{"java/lang/Float","java/lang/Number",0},
  {"java/math/BigInteger","java/lang/Number",0},{"java/math/BigDecimal","java/lang/Number",0},
  {"java/math/RoundingMode","java/lang/Enum",0},
  {"java/math/MathContext",0,0},
  {"java/util/concurrent/atomic/AtomicInteger","java/lang/Number",0},
  {"java/util/concurrent/atomic/AtomicLong","java/lang/Number",0},
  {"java/lang/String","java/lang/CharSequence","java/lang/Comparable"},
  {"java/lang/StringBuilder","java/lang/CharSequence",0},
  {"java/lang/StringBuffer","java/lang/CharSequence",0},
  {"java/util/ArrayList","java/util/List","java/util/Collection"},
  {"java/util/Vector","java/util/List","java/util/Collection"},
  {"java/util/HashMap","java/util/Map",0},{"java/util/Hashtable","java/util/Map",0},
  {"java/util/HashSet","java/util/Set","java/util/Collection"},0};
 for(int i=0;chain[i][0];i++)if(eqs(cn,clen,chain[i][0])){
  for(int j=1;j<3;j++)if(chain[i][j]){
   int n=0;while(chain[i][j][n])n++;
   if(eqs(tn,tlen,chain[i][j]))return 1;
   if(name_assignable((const uint8_t*)chain[i][j],n,tn,tlen))return 1;}
  if(eqs(tn,tlen,"java/io/Serializable"))return 1;}
 Class*tc=find_class(cn,clen);
 if(tc)for(Class*c=tc;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0){
  if(eq(c->name,c->nlen,tn,tlen))return 1;
  for(int i=0;i<c->iface_count;i++)
   if(eq(c->iface_names[i],c->iface_nlens[i],tn,tlen))return 1;
  if(c->super_name&&eq(c->super_name,c->super_nlen,tn,tlen))return 1;}
 return 0;}
static int is_object_block(int64_t v){ /* dev64 */
 uintptr_t a=(uintptr_t)v;
 if(a<(uintptr_t)arena+sizeof(Block)||a>=(uintptr_t)arena+arena_used)return 0;
 Block*b=(Block*)(a-sizeof(Block));
 if(b->magic!=0x4a564d474331ULL)return 0;
 for(Block*x=all_blocks;x;x=x->next)if(x==b)return 1;
 return 0;}
static int64_t value_desc(int64_t v,JString**out){
 {int at=array_atype(v); /* dev66: primitive/Object native arrays */
  if(at&&at!=12){const char*pd=at==4?"[Z":at==5?"[C":at==6?"[F":at==7?"[D":
    at==8?"[B":at==9?"[S":at==10?"[I":"[J";*out=js_from(pd);return 1;}
  if(at==12&&!array_component(v)){*out=js_from("[Ljava/lang/Object;");return 1;}}
 JString*comp=array_component(v);
 if(comp){JString*j=js_alloc(comp->len+1);j->data[0]='[';
  for(int i=0;i<comp->len;i++)j->data[1+i]=comp->data[i];*out=j;return 1;}
 Object*o=(Object*)(uintptr_t)v;
 if(o&&!is_jstring(v)&&o->exc_nlen==6&&eqs(o->exc_name,6,"bigint")){*out=js_from("Ljava/math/BigInteger;");return 1;}
 if(o&&!is_jstring(v)&&o->exc_nlen==6&&eqs(o->exc_name,6,"bigdec")){*out=js_from("Ljava/math/BigDecimal;");return 1;}
 /* dev64: native tagged objects name their real class */
 if(o&&!is_jstring(v)&&o->exc_name){
  static const char*tags[][2]={{"stacktraceelement","Ljava/lang/StackTraceElement;"},
   {"class","Ljava/lang/Class;"},{"threadgroup","Ljava/lang/ThreadGroup;"},
   {"mapentry","Ljava/util/Map$Entry;"},{"timeunit","Ljava/util/concurrent/TimeUnit;"},
   {"roundingmode","Ljava/math/RoundingMode;"},
   {"mathcontext","Ljava/math/MathContext;"},0};
  for(int i=0;tags[i][0];i++){int n=0;while(tags[i][0][n])n++;
   if(o->exc_nlen==n&&eqs(o->exc_name,n,tags[i][0])){*out=js_from(tags[i][1]);return 1;}}
  if(o->exc_nlen>5&&eqs(o->exc_name,5,"java/")){
   JString*j=js_alloc(o->exc_nlen+2);j->data[0]='L';
   for(int i=0;i<o->exc_nlen;i++)j->data[1+i]=o->exc_name[i];
   j->data[o->exc_nlen+1]=';';*out=j;return 1;}}
 if(!is_jstring(v)&&!is_object_block(v))return 0; /* native array: unverified */
 JString*vn=value_class_name(v);
 if(!vn||name_is(vn,"null"))return 0;
 JString*sl=slashed_of(vn);
 JString*j=js_alloc(sl->len+2);j->data[0]='L';
 for(int i=0;i<sl->len;i++)j->data[1+i]=sl->data[i];
 j->data[sl->len+1]=';';*out=j;return 1;}

/* dev31: SHA-256 */
static const uint32_t sha_k[64]={
0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2};
#define ROR(x,n) (((x)>>(n))|((x)<<(32-(n))))
static void sha256(const uint8_t*data,int len,uint8_t out[32]){
 uint32_t h[8]={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19};
 int total=((len+9+63)/64)*64;
 for(int block=0;block<total;block+=64){
  uint32_t w[64];
  for(int i=0;i<16;i++){
   uint32_t v=0;
   for(int j=0;j<4;j++){
    int idx=block+i*4+j;uint8_t byte=0;
    if(idx<len)byte=data[idx];
    else if(idx==len)byte=0x80;
    else if(idx>=total-8)byte=(uint8_t)(((uint64_t)len*8)>>((total-1-idx)*8));
    v=(v<<8)|byte;}
   w[i]=v;}
  for(int i=16;i<64;i++){
   uint32_t s0=ROR(w[i-15],7)^ROR(w[i-15],18)^(w[i-15]>>3);
   uint32_t s1=ROR(w[i-2],17)^ROR(w[i-2],19)^(w[i-2]>>10);
   w[i]=w[i-16]+s0+w[i-7]+s1;}
  uint32_t a=h[0],b=h[1],c=h[2],d=h[3],e=h[4],f=h[5],g=h[6],hh=h[7];
  for(int i=0;i<64;i++){
   uint32_t S1=ROR(e,6)^ROR(e,11)^ROR(e,25);
   uint32_t ch=(e&f)^(~e&g);
   uint32_t t1=hh+S1+ch+sha_k[i]+w[i];
   uint32_t S0=ROR(a,2)^ROR(a,13)^ROR(a,22);
   uint32_t maj=(a&b)^(a&c)^(b&c);
   uint32_t t2=S0+maj;
   hh=g;g=f;f=e;e=d+t1;d=c;c=b;b=a;a=t1+t2;}
  h[0]+=a;h[1]+=b;h[2]+=c;h[3]+=d;h[4]+=e;h[5]+=f;h[6]+=g;h[7]+=hh;}
 for(int i=0;i<8;i++)for(int j=0;j<4;j++)out[i*4+j]=(h[i]>>(24-j*8))&0xff;}
static uint32_t crc32_of(const uint8_t*data,int len){
 uint32_t crc=0xffffffff;
 for(int i=0;i<len;i++){
  crc^=data[i];
  for(int j=0;j<8;j++)crc=(crc>>1)^(0xedb88320&-(int32_t)(crc&1));}
 return crc^0xffffffff;}

/* dev32: SHA-1 and MD5 */
static void sha1(const uint8_t*data,int len,uint8_t out[20]){
 uint32_t h[5]={0x67452301,0xefcdab89,0x98badcfe,0x10325476,0xc3d2e1f0};
 int total=((len+9+63)/64)*64;
 for(int block=0;block<total;block+=64){
  uint32_t w[80];
  for(int i=0;i<16;i++){
   uint32_t v=0;
   for(int j=0;j<4;j++){
    int idx=block+i*4+j;uint8_t byte=0;
    if(idx<len)byte=data[idx];
    else if(idx==len)byte=0x80;
    else if(idx>=total-8)byte=(uint8_t)(((uint64_t)len*8)>>((total-1-idx)*8));
    v=(v<<8)|byte;}
   w[i]=v;}
  for(int i=16;i<80;i++){uint32_t x=w[i-3]^w[i-8]^w[i-14]^w[i-16];w[i]=(x<<1)|(x>>31);}
  uint32_t a=h[0],b=h[1],c=h[2],d=h[3],e=h[4];
  for(int i=0;i<80;i++){
   uint32_t f,k;
   if(i<20){f=(b&c)|(~b&d);k=0x5a827999;}
   else if(i<40){f=b^c^d;k=0x6ed9eba1;}
   else if(i<60){f=(b&c)|(b&d)|(c&d);k=0x8f1bbcdc;}
   else{f=b^c^d;k=0xca62c1d6;}
   uint32_t t=((a<<5)|(a>>27))+f+e+k+w[i];
   e=d;d=c;c=(b<<30)|(b>>2);b=a;a=t;}
  h[0]+=a;h[1]+=b;h[2]+=c;h[3]+=d;h[4]+=e;}
 for(int i=0;i<5;i++)for(int j=0;j<4;j++)out[i*4+j]=(h[i]>>(24-j*8))&0xff;}
static const uint32_t md5_k[64]={
0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391};
static const int md5_s[64]={
7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,
4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21};
static void md5(const uint8_t*data,int len,uint8_t out[16]){
 uint32_t a0=0x67452301,b0=0xefcdab89,c0=0x98badcfe,d0=0x10325476;
 int total=((len+9+63)/64)*64;
 for(int block=0;block<total;block+=64){
  uint32_t w[16];
  for(int i=0;i<16;i++){
   uint32_t v=0;
   for(int j=0;j<4;j++){
    int idx=block+i*4+j;uint8_t byte=0;
    if(idx<len)byte=data[idx];
    else if(idx==len)byte=0x80;
    else if(idx>=total-8)byte=(uint8_t)(((uint64_t)len*8)>>((idx-(total-8))*8)); /* MD5 length little-endian */
    v|=((uint32_t)byte)<<(j*8);}
   w[i]=v;}
  uint32_t a=a0,b=b0,c=c0,d=d0;
  for(int i=0;i<64;i++){
   uint32_t f;int g;
   if(i<16){f=(b&c)|(~b&d);g=i;}
   else if(i<32){f=(d&b)|(~d&c);g=(5*i+1)%16;}
   else if(i<48){f=b^c^d;g=(3*i+5)%16;}
   else{f=c^(b|~d);g=(7*i)%16;}
   uint32_t t=d;d=c;c=b;
   uint32_t x=a+f+md5_k[i]+w[g];
   b=b+((x<<md5_s[i])|(x>>(32-md5_s[i])));
   a=t;}
  a0+=a;b0+=b;c0+=c;d0+=d;}
 uint32_t h[4]={a0,b0,c0,d0};
 for(int i=0;i<4;i++)for(int j=0;j<4;j++)out[i*4+j]=(h[i]>>(j*8))&0xff;}
static int digest_algo(JString*name){
 if(!name)return 256;
 if(name->len>=3&&name->data[0]=='M')return 5;
 if(name->len>=5&&name->data[4]=='1')return 1;
 if(name->len>=7&&name->data[4]=='5')return 512;
 return 256;}

static int rdrand64(uint64_t*out){
 uint32_t a,b,c,d;
 __asm__ volatile("cpuid":"=a"(a),"=b"(b),"=c"(c),"=d"(d):"a"(1));
 if(!(c&(1u<<30)))return 0;
 for(int i=0;i<10;i++){
  uint64_t v;uint8_t ok;
  __asm__ volatile("rdrand %0; setc %1":"=r"(v),"=qm"(ok));
  if(ok){*out=v;return 1;}}
 return 0;}
static uint64_t entropy64(void){ /* ordinary randomness only */
 uint64_t v; if(rdrand64(&v))return v;
 uint64_t x;__asm__ volatile("rdtsc":"=A"(x));
 return x^0x9e3779b97f4a7c15ULL;}
/* dev51: regex over Unicode code points (was UTF-8 bytes, dev24).
   Java semantics: a surrogate pair is one matching unit ("." matches
   an astral character whole), while match/group/start/end indices
   are UTF-16 code-unit offsets. Pattern and subject are decoded to
   code points; re_off maps code-point index -> unit offset.
   Supported: . * + ? {n} {n,} {n,m} (greedy and lazy), [..] [^..]
   ranges, ^ $ (MULTILINE aware), alternation, capturing and
   non-capturing groups (<=9 captures), \d\D\w\W\s\S (ASCII, as
   Java by default), \n\r\t\f\a\e, \xHH, \x{...}, \uXXXX (a code
   unit, so a lone-surrogate escape does not match half a pair),
   escaped literals, flags CASE_INSENSITIVE/DOTALL/MULTILINE via
   Pattern.compile(String,int) or a leading (?ims) group.
   dev53 adds lookahead (?= (?!, lookbehind (?<= (?<!, backrefs
   \1-\9 (unmatched group fails, as Java; quantified backrefs
   repeat the captured text) and \b/\B (ASCII word, as Java by
   default; before dev53 \b wrongly matched a literal b).
   Captures from a positive lookaround are kept, from a negative
   one discarded, as Java.
   dev54 adds possessive quantifiers (a*+ a++ a?+ a{n,m}+, also on
   groups and backreferences: take the maximum, never give back),
   atomic groups (?>...), named capturing groups (?<name>...) with
   \k<name> backreferences, Matcher.group/start/end(String) and
   ${name} replacement references, and scoped/bare flag groups
   (?i:...) (?-i:...) (?i) (?-i) for i/m/s.
   dev55 adds \p{...}/\P{...} and \pL: Unicode general categories
   (major and minor, Cn by complement; table generated by
   make_unicode_tables.py from Unicode 15.0), POSIX names (ASCII,
   Unicode variants under (?U)), a named subset of script/block
   properties (IsLatin, IsGreek, InGreekandCoptic, ...; block-
   approximate ranges, not the full Script property), IsWhite_Space
   and Alphabetic approximations, nested-class union and && 
   intersection, (?x) comments mode (whitespace and #-comments
   ignored everywhere outside \Q..\E, as Java, classes included),
   \Q..\E literal quoting, (?U) Unicode \d\w\s and \b, (?d)
   UNIX_LINES for '.' and '$', and bare flag groups carrying
   across a following '|' in the same group (a lexical rewrite in
   re_prepare: (?i) becomes (?i: <rest of enclosing group>)).
   Limits, plainly: an unknown \p name never matches where Java
   throws PatternSyntaxException; script/block ranges are the
   named subset only; lookbehind of unbounded length is accepted
   here where Java rejects it at compile time; duplicate group
   names keep the first (Java rejects them) and an unknown
   \k<name> simply never matches; quantified group repetitions
   capped at 1023; case folding is the dev49 simple ranges. */
#define RE_F_D 1
#define RE_F_I 2
#define RE_F_X 4
#define RE_F_M 8
#define RE_F_S 32
#define RE_F_UC 64
#define RE_F_U 256
static uint32_t re_pat[JS_MAX*2+64]; static int re_pat_n;
static uint32_t re_pat2[JS_MAX*2+64];
static uint32_t re_str[JS_MAX+2]; static int re_str_n;
static int re_off[JS_MAX+2];
static uint16_t re_units[JS_MAX+2]; static int re_units_n;
static int re_flags; static int re_real_send;
static int re_caps[10][2]; static int re_ncap; static int re_groups;
/* dev54: named groups: group index, pattern start, name length */
static int re_names[10][3]; static int re_nnames;
static int re_is_named(int pi,int pend){
 return pi+3<pend&&re_pat[pi]=='('&&re_pat[pi+1]=='?'&&re_pat[pi+2]=='<'
  &&re_pat[pi+3]!='='&&re_pat[pi+3]!='!';}
static int re_name_end(int pi,int pend){
 int j=pi+3;while(j<pend&&re_pat[j]!='>')j++;return j;}
static int re_name_index(int start,int len){
 for(int i=0;i<re_nnames;i++){
  if(re_names[i][2]!=len)continue;
  int eq=1;
  for(int j=0;j<len;j++)if(re_pat[start+j]!=re_pat[re_names[i][1]+j])eq=0;
  if(eq)return re_names[i][0];}
 return 0;}
/* dev54: (?flags<term> / (?-flags<term> / (?flags-flags<term> at pi,
   term ')' (bare) or ':' (scoped). Returns index past term or -1,
   *out = resulting flags (dev55: x/U/d/u are real flag bits). */
static int re_flag_group(int pi,int pend,int term,int*out){
 if(pi+2>=pend||re_pat[pi]!='('||re_pat[pi+1]!='?')return -1;
 int j=pi+2,add=0,sub=0,seen=0,minus=0;
 while(j<pend&&re_pat[j]!=(uint32_t)term){
  uint32_t c=re_pat[j];
  if(c=='-'&&!minus){minus=1;j++;continue;}
  int bit=c=='i'?RE_F_I:c=='m'?RE_F_M:c=='s'?RE_F_S:c=='x'?RE_F_X
   :c=='U'?RE_F_U:c=='d'?RE_F_D:c=='u'?RE_F_UC:0;
  if(!bit)return -1;
  seen=1;if(minus)sub|=bit;else add|=bit;j++;}
 if(j>=pend||!seen)return -1;
 *out=(re_flags|add)&~sub;return j+1;}
static int re_is_term(uint32_t c){
 if(re_flags&RE_F_D)return c=='\n';
 return c=='\n'||c=='\r'||c==0x85||c==0x2028||c==0x2029;}
static uint32_t re_fold(uint32_t c){
 if(!(re_flags&RE_F_I))return c;
 return cp_lower(c);}
/* generated by make_unicode_tables.py, Unicode 15.0.0, do not hand-edit */
static const uint32_t re_uc_ranges[][2]={
{65,90},{192,214},{216,222},{256,256},{258,258},{260,260},{262,262},
{264,264},{266,266},{268,268},{270,270},{272,272},{274,274},{276,276},
{278,278},{280,280},{282,282},{284,284},{286,286},{288,288},{290,290},
{292,292},{294,294},{296,296},{298,298},{300,300},{302,302},{304,304},
{306,306},{308,308},{310,310},{313,313},{315,315},{317,317},{319,319},
{321,321},{323,323},{325,325},{327,327},{330,330},{332,332},{334,334},
{336,336},{338,338},{340,340},{342,342},{344,344},{346,346},{348,348},
{350,350},{352,352},{354,354},{356,356},{358,358},{360,360},{362,362},
{364,364},{366,366},{368,368},{370,370},{372,372},{374,374},{376,377},
{379,379},{381,381},{385,386},{388,388},{390,391},{393,395},{398,401},
{403,404},{406,408},{412,413},{415,416},{418,418},{420,420},{422,423},
{425,425},{428,428},{430,431},{433,435},{437,437},{439,440},{444,444},
{452,452},{455,455},{458,458},{461,461},{463,463},{465,465},{467,467},
{469,469},{471,471},{473,473},{475,475},{478,478},{480,480},{482,482},
{484,484},{486,486},{488,488},{490,490},{492,492},{494,494},{497,497},
{500,500},{502,504},{506,506},{508,508},{510,510},{512,512},{514,514},
{516,516},{518,518},{520,520},{522,522},{524,524},{526,526},{528,528},
{530,530},{532,532},{534,534},{536,536},{538,538},{540,540},{542,542},
{544,544},{546,546},{548,548},{550,550},{552,552},{554,554},{556,556},
{558,558},{560,560},{562,562},{570,571},{573,574},{577,577},{579,582},
{584,584},{586,586},{588,588},{590,590},{880,880},{882,882},{886,886},
{895,895},{902,902},{904,906},{908,908},{910,911},{913,929},{931,939},
{975,975},{978,980},{984,984},{986,986},{988,988},{990,990},{992,992},
{994,994},{996,996},{998,998},{1000,1000},{1002,1002},{1004,1004},
{1006,1006},{1012,1012},{1015,1015},{1017,1018},{1021,1071},{1120,1120},
{1122,1122},{1124,1124},{1126,1126},{1128,1128},{1130,1130},{1132,1132},
{1134,1134},{1136,1136},{1138,1138},{1140,1140},{1142,1142},{1144,1144},
{1146,1146},{1148,1148},{1150,1150},{1152,1152},{1162,1162},{1164,1164},
{1166,1166},{1168,1168},{1170,1170},{1172,1172},{1174,1174},{1176,1176},
{1178,1178},{1180,1180},{1182,1182},{1184,1184},{1186,1186},{1188,1188},
{1190,1190},{1192,1192},{1194,1194},{1196,1196},{1198,1198},{1200,1200},
{1202,1202},{1204,1204},{1206,1206},{1208,1208},{1210,1210},{1212,1212},
{1214,1214},{1216,1217},{1219,1219},{1221,1221},{1223,1223},{1225,1225},
{1227,1227},{1229,1229},{1232,1232},{1234,1234},{1236,1236},{1238,1238},
{1240,1240},{1242,1242},{1244,1244},{1246,1246},{1248,1248},{1250,1250},
{1252,1252},{1254,1254},{1256,1256},{1258,1258},{1260,1260},{1262,1262},
{1264,1264},{1266,1266},{1268,1268},{1270,1270},{1272,1272},{1274,1274},
{1276,1276},{1278,1278},{1280,1280},{1282,1282},{1284,1284},{1286,1286},
{1288,1288},{1290,1290},{1292,1292},{1294,1294},{1296,1296},{1298,1298},
{1300,1300},{1302,1302},{1304,1304},{1306,1306},{1308,1308},{1310,1310},
{1312,1312},{1314,1314},{1316,1316},{1318,1318},{1320,1320},{1322,1322},
{1324,1324},{1326,1326},{1329,1366},{4256,4293},{4295,4295},{4301,4301},
{5024,5109},{7312,7354},{7357,7359},{7680,7680},{7682,7682},{7684,7684},
{7686,7686},{7688,7688},{7690,7690},{7692,7692},{7694,7694},{7696,7696},
{7698,7698},{7700,7700},{7702,7702},{7704,7704},{7706,7706},{7708,7708},
{7710,7710},{7712,7712},{7714,7714},{7716,7716},{7718,7718},{7720,7720},
{7722,7722},{7724,7724},{7726,7726},{7728,7728},{7730,7730},{7732,7732},
{7734,7734},{7736,7736},{7738,7738},{7740,7740},{7742,7742},{7744,7744},
{7746,7746},{7748,7748},{7750,7750},{7752,7752},{7754,7754},{7756,7756},
{7758,7758},{7760,7760},{7762,7762},{7764,7764},{7766,7766},{7768,7768},
{7770,7770},{7772,7772},{7774,7774},{7776,7776},{7778,7778},{7780,7780},
{7782,7782},{7784,7784},{7786,7786},{7788,7788},{7790,7790},{7792,7792},
{7794,7794},{7796,7796},{7798,7798},{7800,7800},{7802,7802},{7804,7804},
{7806,7806},{7808,7808},{7810,7810},{7812,7812},{7814,7814},{7816,7816},
{7818,7818},{7820,7820},{7822,7822},{7824,7824},{7826,7826},{7828,7828},
{7838,7838},{7840,7840},{7842,7842},{7844,7844},{7846,7846},{7848,7848},
{7850,7850},{7852,7852},{7854,7854},{7856,7856},{7858,7858},{7860,7860},
{7862,7862},{7864,7864},{7866,7866},{7868,7868},{7870,7870},{7872,7872},
{7874,7874},{7876,7876},{7878,7878},{7880,7880},{7882,7882},{7884,7884},
{7886,7886},{7888,7888},{7890,7890},{7892,7892},{7894,7894},{7896,7896},
{7898,7898},{7900,7900},{7902,7902},{7904,7904},{7906,7906},{7908,7908},
{7910,7910},{7912,7912},{7914,7914},{7916,7916},{7918,7918},{7920,7920},
{7922,7922},{7924,7924},{7926,7926},{7928,7928},{7930,7930},{7932,7932},
{7934,7934},{7944,7951},{7960,7965},{7976,7983},{7992,7999},{8008,8013},
{8025,8025},{8027,8027},{8029,8029},{8031,8031},{8040,8047},{8120,8123},
{8136,8139},{8152,8155},{8168,8172},{8184,8187},{8450,8450},{8455,8455},
{8459,8461},{8464,8466},{8469,8469},{8473,8477},{8484,8484},{8486,8486},
{8488,8488},{8490,8493},{8496,8499},{8510,8511},{8517,8517},{8579,8579},
{11264,11311},{11360,11360},{11362,11364},{11367,11367},{11369,11369},
{11371,11371},{11373,11376},{11378,11378},{11381,11381},{11390,11392},
{11394,11394},{11396,11396},{11398,11398},{11400,11400},{11402,11402},
{11404,11404},{11406,11406},{11408,11408},{11410,11410},{11412,11412},
{11414,11414},{11416,11416},{11418,11418},{11420,11420},{11422,11422},
{11424,11424},{11426,11426},{11428,11428},{11430,11430},{11432,11432},
{11434,11434},{11436,11436},{11438,11438},{11440,11440},{11442,11442},
{11444,11444},{11446,11446},{11448,11448},{11450,11450},{11452,11452},
{11454,11454},{11456,11456},{11458,11458},{11460,11460},{11462,11462},
{11464,11464},{11466,11466},{11468,11468},{11470,11470},{11472,11472},
{11474,11474},{11476,11476},{11478,11478},{11480,11480},{11482,11482},
{11484,11484},{11486,11486},{11488,11488},{11490,11490},{11499,11499},
{11501,11501},{11506,11506},{42560,42560},{42562,42562},{42564,42564},
{42566,42566},{42568,42568},{42570,42570},{42572,42572},{42574,42574},
{42576,42576},{42578,42578},{42580,42580},{42582,42582},{42584,42584},
{42586,42586},{42588,42588},{42590,42590},{42592,42592},{42594,42594},
{42596,42596},{42598,42598},{42600,42600},{42602,42602},{42604,42604},
{42624,42624},{42626,42626},{42628,42628},{42630,42630},{42632,42632},
{42634,42634},{42636,42636},{42638,42638},{42640,42640},{42642,42642},
{42644,42644},{42646,42646},{42648,42648},{42650,42650},{42786,42786},
{42788,42788},{42790,42790},{42792,42792},{42794,42794},{42796,42796},
{42798,42798},{42802,42802},{42804,42804},{42806,42806},{42808,42808},
{42810,42810},{42812,42812},{42814,42814},{42816,42816},{42818,42818},
{42820,42820},{42822,42822},{42824,42824},{42826,42826},{42828,42828},
{42830,42830},{42832,42832},{42834,42834},{42836,42836},{42838,42838},
{42840,42840},{42842,42842},{42844,42844},{42846,42846},{42848,42848},
{42850,42850},{42852,42852},{42854,42854},{42856,42856},{42858,42858},
{42860,42860},{42862,42862},{42873,42873},{42875,42875},{42877,42878},
{42880,42880},{42882,42882},{42884,42884},{42886,42886},{42891,42891},
{42893,42893},{42896,42896},{42898,42898},{42902,42902},{42904,42904},
{42906,42906},{42908,42908},{42910,42910},{42912,42912},{42914,42914},
{42916,42916},{42918,42918},{42920,42920},{42922,42926},{42928,42932},
{42934,42934},{42936,42936},{42938,42938},{42940,42940},{42942,42942},
{42944,42944},{42946,42946},{42948,42951},{42953,42953},{42960,42960},
{42966,42966},{42968,42968},{42997,42997},{65313,65338},{66560,66599},
{66736,66771},{66928,66938},{66940,66954},{66956,66962},{66964,66965},
{68736,68786},{71840,71871},{93760,93791},{119808,119833},{119860,119885},
{119912,119937},{119964,119964},{119966,119967},{119970,119970},
{119973,119974},{119977,119980},{119982,119989},{120016,120041},
{120068,120069},{120071,120074},{120077,120084},{120086,120092},
{120120,120121},{120123,120126},{120128,120132},{120134,120134},
{120138,120144},{120172,120197},{120224,120249},{120276,120301},
{120328,120353},{120380,120405},{120432,120457},{120488,120512},
{120546,120570},{120604,120628},{120662,120686},{120720,120744},
{120778,120778},{125184,125217},
{97,122},{181,181},{223,246},{248,255},{257,257},{259,259},{261,261},
{263,263},{265,265},{267,267},{269,269},{271,271},{273,273},{275,275},
{277,277},{279,279},{281,281},{283,283},{285,285},{287,287},{289,289},
{291,291},{293,293},{295,295},{297,297},{299,299},{301,301},{303,303},
{305,305},{307,307},{309,309},{311,312},{314,314},{316,316},{318,318},
{320,320},{322,322},{324,324},{326,326},{328,329},{331,331},{333,333},
{335,335},{337,337},{339,339},{341,341},{343,343},{345,345},{347,347},
{349,349},{351,351},{353,353},{355,355},{357,357},{359,359},{361,361},
{363,363},{365,365},{367,367},{369,369},{371,371},{373,373},{375,375},
{378,378},{380,380},{382,384},{387,387},{389,389},{392,392},{396,397},
{402,402},{405,405},{409,411},{414,414},{417,417},{419,419},{421,421},
{424,424},{426,427},{429,429},{432,432},{436,436},{438,438},{441,442},
{445,447},{454,454},{457,457},{460,460},{462,462},{464,464},{466,466},
{468,468},{470,470},{472,472},{474,474},{476,477},{479,479},{481,481},
{483,483},{485,485},{487,487},{489,489},{491,491},{493,493},{495,496},
{499,499},{501,501},{505,505},{507,507},{509,509},{511,511},{513,513},
{515,515},{517,517},{519,519},{521,521},{523,523},{525,525},{527,527},
{529,529},{531,531},{533,533},{535,535},{537,537},{539,539},{541,541},
{543,543},{545,545},{547,547},{549,549},{551,551},{553,553},{555,555},
{557,557},{559,559},{561,561},{563,569},{572,572},{575,576},{578,578},
{583,583},{585,585},{587,587},{589,589},{591,659},{661,687},{881,881},
{883,883},{887,887},{891,893},{912,912},{940,974},{976,977},{981,983},
{985,985},{987,987},{989,989},{991,991},{993,993},{995,995},{997,997},
{999,999},{1001,1001},{1003,1003},{1005,1005},{1007,1011},{1013,1013},
{1016,1016},{1019,1020},{1072,1119},{1121,1121},{1123,1123},{1125,1125},
{1127,1127},{1129,1129},{1131,1131},{1133,1133},{1135,1135},{1137,1137},
{1139,1139},{1141,1141},{1143,1143},{1145,1145},{1147,1147},{1149,1149},
{1151,1151},{1153,1153},{1163,1163},{1165,1165},{1167,1167},{1169,1169},
{1171,1171},{1173,1173},{1175,1175},{1177,1177},{1179,1179},{1181,1181},
{1183,1183},{1185,1185},{1187,1187},{1189,1189},{1191,1191},{1193,1193},
{1195,1195},{1197,1197},{1199,1199},{1201,1201},{1203,1203},{1205,1205},
{1207,1207},{1209,1209},{1211,1211},{1213,1213},{1215,1215},{1218,1218},
{1220,1220},{1222,1222},{1224,1224},{1226,1226},{1228,1228},{1230,1231},
{1233,1233},{1235,1235},{1237,1237},{1239,1239},{1241,1241},{1243,1243},
{1245,1245},{1247,1247},{1249,1249},{1251,1251},{1253,1253},{1255,1255},
{1257,1257},{1259,1259},{1261,1261},{1263,1263},{1265,1265},{1267,1267},
{1269,1269},{1271,1271},{1273,1273},{1275,1275},{1277,1277},{1279,1279},
{1281,1281},{1283,1283},{1285,1285},{1287,1287},{1289,1289},{1291,1291},
{1293,1293},{1295,1295},{1297,1297},{1299,1299},{1301,1301},{1303,1303},
{1305,1305},{1307,1307},{1309,1309},{1311,1311},{1313,1313},{1315,1315},
{1317,1317},{1319,1319},{1321,1321},{1323,1323},{1325,1325},{1327,1327},
{1376,1416},{4304,4346},{4349,4351},{5112,5117},{7296,7304},{7424,7467},
{7531,7543},{7545,7578},{7681,7681},{7683,7683},{7685,7685},{7687,7687},
{7689,7689},{7691,7691},{7693,7693},{7695,7695},{7697,7697},{7699,7699},
{7701,7701},{7703,7703},{7705,7705},{7707,7707},{7709,7709},{7711,7711},
{7713,7713},{7715,7715},{7717,7717},{7719,7719},{7721,7721},{7723,7723},
{7725,7725},{7727,7727},{7729,7729},{7731,7731},{7733,7733},{7735,7735},
{7737,7737},{7739,7739},{7741,7741},{7743,7743},{7745,7745},{7747,7747},
{7749,7749},{7751,7751},{7753,7753},{7755,7755},{7757,7757},{7759,7759},
{7761,7761},{7763,7763},{7765,7765},{7767,7767},{7769,7769},{7771,7771},
{7773,7773},{7775,7775},{7777,7777},{7779,7779},{7781,7781},{7783,7783},
{7785,7785},{7787,7787},{7789,7789},{7791,7791},{7793,7793},{7795,7795},
{7797,7797},{7799,7799},{7801,7801},{7803,7803},{7805,7805},{7807,7807},
{7809,7809},{7811,7811},{7813,7813},{7815,7815},{7817,7817},{7819,7819},
{7821,7821},{7823,7823},{7825,7825},{7827,7827},{7829,7837},{7839,7839},
{7841,7841},{7843,7843},{7845,7845},{7847,7847},{7849,7849},{7851,7851},
{7853,7853},{7855,7855},{7857,7857},{7859,7859},{7861,7861},{7863,7863},
{7865,7865},{7867,7867},{7869,7869},{7871,7871},{7873,7873},{7875,7875},
{7877,7877},{7879,7879},{7881,7881},{7883,7883},{7885,7885},{7887,7887},
{7889,7889},{7891,7891},{7893,7893},{7895,7895},{7897,7897},{7899,7899},
{7901,7901},{7903,7903},{7905,7905},{7907,7907},{7909,7909},{7911,7911},
{7913,7913},{7915,7915},{7917,7917},{7919,7919},{7921,7921},{7923,7923},
{7925,7925},{7927,7927},{7929,7929},{7931,7931},{7933,7933},{7935,7943},
{7952,7957},{7968,7975},{7984,7991},{8000,8005},{8016,8023},{8032,8039},
{8048,8061},{8064,8071},{8080,8087},{8096,8103},{8112,8116},{8118,8119},
{8126,8126},{8130,8132},{8134,8135},{8144,8147},{8150,8151},{8160,8167},
{8178,8180},{8182,8183},{8458,8458},{8462,8463},{8467,8467},{8495,8495},
{8500,8500},{8505,8505},{8508,8509},{8518,8521},{8526,8526},{8580,8580},
{11312,11359},{11361,11361},{11365,11366},{11368,11368},{11370,11370},
{11372,11372},{11377,11377},{11379,11380},{11382,11387},{11393,11393},
{11395,11395},{11397,11397},{11399,11399},{11401,11401},{11403,11403},
{11405,11405},{11407,11407},{11409,11409},{11411,11411},{11413,11413},
{11415,11415},{11417,11417},{11419,11419},{11421,11421},{11423,11423},
{11425,11425},{11427,11427},{11429,11429},{11431,11431},{11433,11433},
{11435,11435},{11437,11437},{11439,11439},{11441,11441},{11443,11443},
{11445,11445},{11447,11447},{11449,11449},{11451,11451},{11453,11453},
{11455,11455},{11457,11457},{11459,11459},{11461,11461},{11463,11463},
{11465,11465},{11467,11467},{11469,11469},{11471,11471},{11473,11473},
{11475,11475},{11477,11477},{11479,11479},{11481,11481},{11483,11483},
{11485,11485},{11487,11487},{11489,11489},{11491,11492},{11500,11500},
{11502,11502},{11507,11507},{11520,11557},{11559,11559},{11565,11565},
{42561,42561},{42563,42563},{42565,42565},{42567,42567},{42569,42569},
{42571,42571},{42573,42573},{42575,42575},{42577,42577},{42579,42579},
{42581,42581},{42583,42583},{42585,42585},{42587,42587},{42589,42589},
{42591,42591},{42593,42593},{42595,42595},{42597,42597},{42599,42599},
{42601,42601},{42603,42603},{42605,42605},{42625,42625},{42627,42627},
{42629,42629},{42631,42631},{42633,42633},{42635,42635},{42637,42637},
{42639,42639},{42641,42641},{42643,42643},{42645,42645},{42647,42647},
{42649,42649},{42651,42651},{42787,42787},{42789,42789},{42791,42791},
{42793,42793},{42795,42795},{42797,42797},{42799,42801},{42803,42803},
{42805,42805},{42807,42807},{42809,42809},{42811,42811},{42813,42813},
{42815,42815},{42817,42817},{42819,42819},{42821,42821},{42823,42823},
{42825,42825},{42827,42827},{42829,42829},{42831,42831},{42833,42833},
{42835,42835},{42837,42837},{42839,42839},{42841,42841},{42843,42843},
{42845,42845},{42847,42847},{42849,42849},{42851,42851},{42853,42853},
{42855,42855},{42857,42857},{42859,42859},{42861,42861},{42863,42863},
{42865,42872},{42874,42874},{42876,42876},{42879,42879},{42881,42881},
{42883,42883},{42885,42885},{42887,42887},{42892,42892},{42894,42894},
{42897,42897},{42899,42901},{42903,42903},{42905,42905},{42907,42907},
{42909,42909},{42911,42911},{42913,42913},{42915,42915},{42917,42917},
{42919,42919},{42921,42921},{42927,42927},{42933,42933},{42935,42935},
{42937,42937},{42939,42939},{42941,42941},{42943,42943},{42945,42945},
{42947,42947},{42952,42952},{42954,42954},{42961,42961},{42963,42963},
{42965,42965},{42967,42967},{42969,42969},{42998,42998},{43002,43002},
{43824,43866},{43872,43880},{43888,43967},{64256,64262},{64275,64279},
{65345,65370},{66600,66639},{66776,66811},{66967,66977},{66979,66993},
{66995,67001},{67003,67004},{68800,68850},{71872,71903},{93792,93823},
{119834,119859},{119886,119892},{119894,119911},{119938,119963},
{119990,119993},{119995,119995},{119997,120003},{120005,120015},
{120042,120067},{120094,120119},{120146,120171},{120198,120223},
{120250,120275},{120302,120327},{120354,120379},{120406,120431},
{120458,120485},{120514,120538},{120540,120545},{120572,120596},
{120598,120603},{120630,120654},{120656,120661},{120688,120712},
{120714,120719},{120746,120770},{120772,120777},{120779,120779},
{122624,122633},{122635,122654},{122661,122666},{125218,125251},
{453,453},{456,456},{459,459},{498,498},{8072,8079},{8088,8095},{8104,8111},
{8124,8124},{8140,8140},{8188,8188},
{688,705},{710,721},{736,740},{748,748},{750,750},{884,884},{890,890},
{1369,1369},{1600,1600},{1765,1766},{2036,2037},{2042,2042},{2074,2074},
{2084,2084},{2088,2088},{2249,2249},{2417,2417},{3654,3654},{3782,3782},
{4348,4348},{6103,6103},{6211,6211},{6823,6823},{7288,7293},{7468,7530},
{7544,7544},{7579,7615},{8305,8305},{8319,8319},{8336,8348},{11388,11389},
{11631,11631},{11823,11823},{12293,12293},{12337,12341},{12347,12347},
{12445,12446},{12540,12542},{40981,40981},{42232,42237},{42508,42508},
{42623,42623},{42652,42653},{42775,42783},{42864,42864},{42888,42888},
{42994,42996},{43000,43001},{43471,43471},{43494,43494},{43632,43632},
{43741,43741},{43763,43764},{43868,43871},{43881,43881},{65392,65392},
{65438,65439},{67456,67461},{67463,67504},{67506,67514},{92992,92995},
{94099,94111},{94176,94177},{94179,94179},{110576,110579},{110581,110587},
{110589,110590},{122928,122989},{123191,123197},{124139,124139},
{125259,125259},
{170,170},{186,186},{443,443},{448,451},{660,660},{1488,1514},{1519,1522},
{1568,1599},{1601,1610},{1646,1647},{1649,1747},{1749,1749},{1774,1775},
{1786,1788},{1791,1791},{1808,1808},{1810,1839},{1869,1957},{1969,1969},
{1994,2026},{2048,2069},{2112,2136},{2144,2154},{2160,2183},{2185,2190},
{2208,2248},{2308,2361},{2365,2365},{2384,2384},{2392,2401},{2418,2432},
{2437,2444},{2447,2448},{2451,2472},{2474,2480},{2482,2482},{2486,2489},
{2493,2493},{2510,2510},{2524,2525},{2527,2529},{2544,2545},{2556,2556},
{2565,2570},{2575,2576},{2579,2600},{2602,2608},{2610,2611},{2613,2614},
{2616,2617},{2649,2652},{2654,2654},{2674,2676},{2693,2701},{2703,2705},
{2707,2728},{2730,2736},{2738,2739},{2741,2745},{2749,2749},{2768,2768},
{2784,2785},{2809,2809},{2821,2828},{2831,2832},{2835,2856},{2858,2864},
{2866,2867},{2869,2873},{2877,2877},{2908,2909},{2911,2913},{2929,2929},
{2947,2947},{2949,2954},{2958,2960},{2962,2965},{2969,2970},{2972,2972},
{2974,2975},{2979,2980},{2984,2986},{2990,3001},{3024,3024},{3077,3084},
{3086,3088},{3090,3112},{3114,3129},{3133,3133},{3160,3162},{3165,3165},
{3168,3169},{3200,3200},{3205,3212},{3214,3216},{3218,3240},{3242,3251},
{3253,3257},{3261,3261},{3293,3294},{3296,3297},{3313,3314},{3332,3340},
{3342,3344},{3346,3386},{3389,3389},{3406,3406},{3412,3414},{3423,3425},
{3450,3455},{3461,3478},{3482,3505},{3507,3515},{3517,3517},{3520,3526},
{3585,3632},{3634,3635},{3648,3653},{3713,3714},{3716,3716},{3718,3722},
{3724,3747},{3749,3749},{3751,3760},{3762,3763},{3773,3773},{3776,3780},
{3804,3807},{3840,3840},{3904,3911},{3913,3948},{3976,3980},{4096,4138},
{4159,4159},{4176,4181},{4186,4189},{4193,4193},{4197,4198},{4206,4208},
{4213,4225},{4238,4238},{4352,4680},{4682,4685},{4688,4694},{4696,4696},
{4698,4701},{4704,4744},{4746,4749},{4752,4784},{4786,4789},{4792,4798},
{4800,4800},{4802,4805},{4808,4822},{4824,4880},{4882,4885},{4888,4954},
{4992,5007},{5121,5740},{5743,5759},{5761,5786},{5792,5866},{5873,5880},
{5888,5905},{5919,5937},{5952,5969},{5984,5996},{5998,6000},{6016,6067},
{6108,6108},{6176,6210},{6212,6264},{6272,6276},{6279,6312},{6314,6314},
{6320,6389},{6400,6430},{6480,6509},{6512,6516},{6528,6571},{6576,6601},
{6656,6678},{6688,6740},{6917,6963},{6981,6988},{7043,7072},{7086,7087},
{7098,7141},{7168,7203},{7245,7247},{7258,7287},{7401,7404},{7406,7411},
{7413,7414},{7418,7418},{8501,8504},{11568,11623},{11648,11670},
{11680,11686},{11688,11694},{11696,11702},{11704,11710},{11712,11718},
{11720,11726},{11728,11734},{11736,11742},{12294,12294},{12348,12348},
{12353,12438},{12447,12447},{12449,12538},{12543,12543},{12549,12591},
{12593,12686},{12704,12735},{12784,12799},{13312,19903},{19968,40980},
{40982,42124},{42192,42231},{42240,42507},{42512,42527},{42538,42539},
{42606,42606},{42656,42725},{42895,42895},{42999,42999},{43003,43009},
{43011,43013},{43015,43018},{43020,43042},{43072,43123},{43138,43187},
{43250,43255},{43259,43259},{43261,43262},{43274,43301},{43312,43334},
{43360,43388},{43396,43442},{43488,43492},{43495,43503},{43514,43518},
{43520,43560},{43584,43586},{43588,43595},{43616,43631},{43633,43638},
{43642,43642},{43646,43695},{43697,43697},{43701,43702},{43705,43709},
{43712,43712},{43714,43714},{43739,43740},{43744,43754},{43762,43762},
{43777,43782},{43785,43790},{43793,43798},{43808,43814},{43816,43822},
{43968,44002},{44032,55203},{55216,55238},{55243,55291},{63744,64109},
{64112,64217},{64285,64285},{64287,64296},{64298,64310},{64312,64316},
{64318,64318},{64320,64321},{64323,64324},{64326,64433},{64467,64829},
{64848,64911},{64914,64967},{65008,65019},{65136,65140},{65142,65276},
{65382,65391},{65393,65437},{65440,65470},{65474,65479},{65482,65487},
{65490,65495},{65498,65500},{65536,65547},{65549,65574},{65576,65594},
{65596,65597},{65599,65613},{65616,65629},{65664,65786},{66176,66204},
{66208,66256},{66304,66335},{66349,66368},{66370,66377},{66384,66421},
{66432,66461},{66464,66499},{66504,66511},{66640,66717},{66816,66855},
{66864,66915},{67072,67382},{67392,67413},{67424,67431},{67584,67589},
{67592,67592},{67594,67637},{67639,67640},{67644,67644},{67647,67669},
{67680,67702},{67712,67742},{67808,67826},{67828,67829},{67840,67861},
{67872,67897},{67968,68023},{68030,68031},{68096,68096},{68112,68115},
{68117,68119},{68121,68149},{68192,68220},{68224,68252},{68288,68295},
{68297,68324},{68352,68405},{68416,68437},{68448,68466},{68480,68497},
{68608,68680},{68864,68899},{69248,69289},{69296,69297},{69376,69404},
{69415,69415},{69424,69445},{69488,69505},{69552,69572},{69600,69622},
{69635,69687},{69745,69746},{69749,69749},{69763,69807},{69840,69864},
{69891,69926},{69956,69956},{69959,69959},{69968,70002},{70006,70006},
{70019,70066},{70081,70084},{70106,70106},{70108,70108},{70144,70161},
{70163,70187},{70207,70208},{70272,70278},{70280,70280},{70282,70285},
{70287,70301},{70303,70312},{70320,70366},{70405,70412},{70415,70416},
{70419,70440},{70442,70448},{70450,70451},{70453,70457},{70461,70461},
{70480,70480},{70493,70497},{70656,70708},{70727,70730},{70751,70753},
{70784,70831},{70852,70853},{70855,70855},{71040,71086},{71128,71131},
{71168,71215},{71236,71236},{71296,71338},{71352,71352},{71424,71450},
{71488,71494},{71680,71723},{71935,71942},{71945,71945},{71948,71955},
{71957,71958},{71960,71983},{71999,71999},{72001,72001},{72096,72103},
{72106,72144},{72161,72161},{72163,72163},{72192,72192},{72203,72242},
{72250,72250},{72272,72272},{72284,72329},{72349,72349},{72368,72440},
{72704,72712},{72714,72750},{72768,72768},{72818,72847},{72960,72966},
{72968,72969},{72971,73008},{73030,73030},{73056,73061},{73063,73064},
{73066,73097},{73112,73112},{73440,73458},{73474,73474},{73476,73488},
{73490,73523},{73648,73648},{73728,74649},{74880,75075},{77712,77808},
{77824,78895},{78913,78918},{82944,83526},{92160,92728},{92736,92766},
{92784,92862},{92880,92909},{92928,92975},{93027,93047},{93053,93071},
{93952,94026},{94032,94032},{94208,100343},{100352,101589},{101632,101640},
{110592,110882},{110898,110898},{110928,110930},{110933,110933},
{110948,110951},{110960,111355},{113664,113770},{113776,113788},
{113792,113800},{113808,113817},{122634,122634},{123136,123180},
{123214,123214},{123536,123565},{123584,123627},{124112,124138},
{124896,124902},{124904,124907},{124909,124910},{124912,124926},
{124928,125124},{126464,126467},{126469,126495},{126497,126498},
{126500,126500},{126503,126503},{126505,126514},{126516,126519},
{126521,126521},{126523,126523},{126530,126530},{126535,126535},
{126537,126537},{126539,126539},{126541,126543},{126545,126546},
{126548,126548},{126551,126551},{126553,126553},{126555,126555},
{126557,126557},{126559,126559},{126561,126562},{126564,126564},
{126567,126570},{126572,126578},{126580,126583},{126585,126588},
{126590,126590},{126592,126601},{126603,126619},{126625,126627},
{126629,126633},{126635,126651},{131072,173791},{173824,177977},
{177984,178205},{178208,183969},{183984,191456},{194560,195101},
{196608,201546},{201552,205743},
{768,879},{1155,1159},{1425,1469},{1471,1471},{1473,1474},{1476,1477},
{1479,1479},{1552,1562},{1611,1631},{1648,1648},{1750,1756},{1759,1764},
{1767,1768},{1770,1773},{1809,1809},{1840,1866},{1958,1968},{2027,2035},
{2045,2045},{2070,2073},{2075,2083},{2085,2087},{2089,2093},{2137,2139},
{2200,2207},{2250,2273},{2275,2306},{2362,2362},{2364,2364},{2369,2376},
{2381,2381},{2385,2391},{2402,2403},{2433,2433},{2492,2492},{2497,2500},
{2509,2509},{2530,2531},{2558,2558},{2561,2562},{2620,2620},{2625,2626},
{2631,2632},{2635,2637},{2641,2641},{2672,2673},{2677,2677},{2689,2690},
{2748,2748},{2753,2757},{2759,2760},{2765,2765},{2786,2787},{2810,2815},
{2817,2817},{2876,2876},{2879,2879},{2881,2884},{2893,2893},{2901,2902},
{2914,2915},{2946,2946},{3008,3008},{3021,3021},{3072,3072},{3076,3076},
{3132,3132},{3134,3136},{3142,3144},{3146,3149},{3157,3158},{3170,3171},
{3201,3201},{3260,3260},{3263,3263},{3270,3270},{3276,3277},{3298,3299},
{3328,3329},{3387,3388},{3393,3396},{3405,3405},{3426,3427},{3457,3457},
{3530,3530},{3538,3540},{3542,3542},{3633,3633},{3636,3642},{3655,3662},
{3761,3761},{3764,3772},{3784,3790},{3864,3865},{3893,3893},{3895,3895},
{3897,3897},{3953,3966},{3968,3972},{3974,3975},{3981,3991},{3993,4028},
{4038,4038},{4141,4144},{4146,4151},{4153,4154},{4157,4158},{4184,4185},
{4190,4192},{4209,4212},{4226,4226},{4229,4230},{4237,4237},{4253,4253},
{4957,4959},{5906,5908},{5938,5939},{5970,5971},{6002,6003},{6068,6069},
{6071,6077},{6086,6086},{6089,6099},{6109,6109},{6155,6157},{6159,6159},
{6277,6278},{6313,6313},{6432,6434},{6439,6440},{6450,6450},{6457,6459},
{6679,6680},{6683,6683},{6742,6742},{6744,6750},{6752,6752},{6754,6754},
{6757,6764},{6771,6780},{6783,6783},{6832,6845},{6847,6862},{6912,6915},
{6964,6964},{6966,6970},{6972,6972},{6978,6978},{7019,7027},{7040,7041},
{7074,7077},{7080,7081},{7083,7085},{7142,7142},{7144,7145},{7149,7149},
{7151,7153},{7212,7219},{7222,7223},{7376,7378},{7380,7392},{7394,7400},
{7405,7405},{7412,7412},{7416,7417},{7616,7679},{8400,8412},{8417,8417},
{8421,8432},{11503,11505},{11647,11647},{11744,11775},{12330,12333},
{12441,12442},{42607,42607},{42612,42621},{42654,42655},{42736,42737},
{43010,43010},{43014,43014},{43019,43019},{43045,43046},{43052,43052},
{43204,43205},{43232,43249},{43263,43263},{43302,43309},{43335,43345},
{43392,43394},{43443,43443},{43446,43449},{43452,43453},{43493,43493},
{43561,43566},{43569,43570},{43573,43574},{43587,43587},{43596,43596},
{43644,43644},{43696,43696},{43698,43700},{43703,43704},{43710,43711},
{43713,43713},{43756,43757},{43766,43766},{44005,44005},{44008,44008},
{44013,44013},{64286,64286},{65024,65039},{65056,65071},{66045,66045},
{66272,66272},{66422,66426},{68097,68099},{68101,68102},{68108,68111},
{68152,68154},{68159,68159},{68325,68326},{68900,68903},{69291,69292},
{69373,69375},{69446,69456},{69506,69509},{69633,69633},{69688,69702},
{69744,69744},{69747,69748},{69759,69761},{69811,69814},{69817,69818},
{69826,69826},{69888,69890},{69927,69931},{69933,69940},{70003,70003},
{70016,70017},{70070,70078},{70089,70092},{70095,70095},{70191,70193},
{70196,70196},{70198,70199},{70206,70206},{70209,70209},{70367,70367},
{70371,70378},{70400,70401},{70459,70460},{70464,70464},{70502,70508},
{70512,70516},{70712,70719},{70722,70724},{70726,70726},{70750,70750},
{70835,70840},{70842,70842},{70847,70848},{70850,70851},{71090,71093},
{71100,71101},{71103,71104},{71132,71133},{71219,71226},{71229,71229},
{71231,71232},{71339,71339},{71341,71341},{71344,71349},{71351,71351},
{71453,71455},{71458,71461},{71463,71467},{71727,71735},{71737,71738},
{71995,71996},{71998,71998},{72003,72003},{72148,72151},{72154,72155},
{72160,72160},{72193,72202},{72243,72248},{72251,72254},{72263,72263},
{72273,72278},{72281,72283},{72330,72342},{72344,72345},{72752,72758},
{72760,72765},{72767,72767},{72850,72871},{72874,72880},{72882,72883},
{72885,72886},{73009,73014},{73018,73018},{73020,73021},{73023,73029},
{73031,73031},{73104,73105},{73109,73109},{73111,73111},{73459,73460},
{73472,73473},{73526,73530},{73536,73536},{73538,73538},{78912,78912},
{78919,78933},{92912,92916},{92976,92982},{94031,94031},{94095,94098},
{94180,94180},{113821,113822},{118528,118573},{118576,118598},
{119143,119145},{119163,119170},{119173,119179},{119210,119213},
{119362,119364},{121344,121398},{121403,121452},{121461,121461},
{121476,121476},{121499,121503},{121505,121519},{122880,122886},
{122888,122904},{122907,122913},{122915,122916},{122918,122922},
{123023,123023},{123184,123190},{123566,123566},{123628,123631},
{124140,124143},{125136,125142},{125252,125258},{917760,917999},
{2307,2307},{2363,2363},{2366,2368},{2377,2380},{2382,2383},{2434,2435},
{2494,2496},{2503,2504},{2507,2508},{2519,2519},{2563,2563},{2622,2624},
{2691,2691},{2750,2752},{2761,2761},{2763,2764},{2818,2819},{2878,2878},
{2880,2880},{2887,2888},{2891,2892},{2903,2903},{3006,3007},{3009,3010},
{3014,3016},{3018,3020},{3031,3031},{3073,3075},{3137,3140},{3202,3203},
{3262,3262},{3264,3268},{3271,3272},{3274,3275},{3285,3286},{3315,3315},
{3330,3331},{3390,3392},{3398,3400},{3402,3404},{3415,3415},{3458,3459},
{3535,3537},{3544,3551},{3570,3571},{3902,3903},{3967,3967},{4139,4140},
{4145,4145},{4152,4152},{4155,4156},{4182,4183},{4194,4196},{4199,4205},
{4227,4228},{4231,4236},{4239,4239},{4250,4252},{5909,5909},{5940,5940},
{6070,6070},{6078,6085},{6087,6088},{6435,6438},{6441,6443},{6448,6449},
{6451,6456},{6681,6682},{6741,6741},{6743,6743},{6753,6753},{6755,6756},
{6765,6770},{6916,6916},{6965,6965},{6971,6971},{6973,6977},{6979,6980},
{7042,7042},{7073,7073},{7078,7079},{7082,7082},{7143,7143},{7146,7148},
{7150,7150},{7154,7155},{7204,7211},{7220,7221},{7393,7393},{7415,7415},
{12334,12335},{43043,43044},{43047,43047},{43136,43137},{43188,43203},
{43346,43347},{43395,43395},{43444,43445},{43450,43451},{43454,43456},
{43567,43568},{43571,43572},{43597,43597},{43643,43643},{43645,43645},
{43755,43755},{43758,43759},{43765,43765},{44003,44004},{44006,44007},
{44009,44010},{44012,44012},{69632,69632},{69634,69634},{69762,69762},
{69808,69810},{69815,69816},{69932,69932},{69957,69958},{70018,70018},
{70067,70069},{70079,70080},{70094,70094},{70188,70190},{70194,70195},
{70197,70197},{70368,70370},{70402,70403},{70462,70463},{70465,70468},
{70471,70472},{70475,70477},{70487,70487},{70498,70499},{70709,70711},
{70720,70721},{70725,70725},{70832,70834},{70841,70841},{70843,70846},
{70849,70849},{71087,71089},{71096,71099},{71102,71102},{71216,71218},
{71227,71228},{71230,71230},{71340,71340},{71342,71343},{71350,71350},
{71456,71457},{71462,71462},{71724,71726},{71736,71736},{71984,71989},
{71991,71992},{71997,71997},{72000,72000},{72002,72002},{72145,72147},
{72156,72159},{72164,72164},{72249,72249},{72279,72280},{72343,72343},
{72751,72751},{72766,72766},{72873,72873},{72881,72881},{72884,72884},
{73098,73102},{73107,73108},{73110,73110},{73461,73462},{73475,73475},
{73524,73525},{73534,73535},{73537,73537},{94033,94087},{94192,94193},
{119141,119142},{119149,119154},
{1160,1161},{6846,6846},{8413,8416},{8418,8420},{42608,42610},
{48,57},{1632,1641},{1776,1785},{1984,1993},{2406,2415},{2534,2543},
{2662,2671},{2790,2799},{2918,2927},{3046,3055},{3174,3183},{3302,3311},
{3430,3439},{3558,3567},{3664,3673},{3792,3801},{3872,3881},{4160,4169},
{4240,4249},{6112,6121},{6160,6169},{6470,6479},{6608,6617},{6784,6793},
{6800,6809},{6992,7001},{7088,7097},{7232,7241},{7248,7257},{42528,42537},
{43216,43225},{43264,43273},{43472,43481},{43504,43513},{43600,43609},
{44016,44025},{65296,65305},{66720,66729},{68912,68921},{69734,69743},
{69872,69881},{69942,69951},{70096,70105},{70384,70393},{70736,70745},
{70864,70873},{71248,71257},{71360,71369},{71472,71481},{71904,71913},
{72016,72025},{72784,72793},{73040,73049},{73120,73129},{73552,73561},
{92768,92777},{92864,92873},{93008,93017},{120782,120831},{123200,123209},
{123632,123641},{124144,124153},{125264,125273},{130032,130041},
{5870,5872},{8544,8578},{8581,8584},{12295,12295},{12321,12329},
{12344,12346},{42726,42735},{65856,65908},{66369,66369},{66378,66378},
{66513,66517},{74752,74862},
{178,179},{185,185},{188,190},{2548,2553},{2930,2935},{3056,3058},
{3192,3198},{3416,3422},{3440,3448},{3882,3891},{4969,4988},{6128,6137},
{6618,6618},{8304,8304},{8308,8313},{8320,8329},{8528,8543},{8585,8585},
{9312,9371},{9450,9471},{10102,10131},{11517,11517},{12690,12693},
{12832,12841},{12872,12879},{12881,12895},{12928,12937},{12977,12991},
{43056,43061},{65799,65843},{65909,65912},{65930,65931},{66273,66299},
{66336,66339},{67672,67679},{67705,67711},{67751,67759},{67835,67839},
{67862,67867},{68028,68029},{68032,68047},{68050,68095},{68160,68168},
{68221,68222},{68253,68255},{68331,68335},{68440,68447},{68472,68479},
{68521,68527},{68858,68863},{69216,69246},{69405,69414},{69457,69460},
{69573,69579},{69714,69733},{70113,70132},{71482,71483},{71914,71922},
{72794,72812},{73664,73684},{93019,93025},{93824,93846},{119488,119507},
{119520,119539},{119648,119672},{125127,125135},{126065,126123},
{126125,126127},{126129,126132},{126209,126253},{126255,126269},
{127232,127244},
{95,95},{8255,8256},{8276,8276},{65075,65076},{65101,65103},{65343,65343},
{45,45},{1418,1418},{1470,1470},{5120,5120},{6150,6150},{8208,8213},
{11799,11799},{11802,11802},{11834,11835},{11840,11840},{11869,11869},
{12316,12316},{12336,12336},{12448,12448},{65073,65074},{65112,65112},
{65123,65123},{65293,65293},{69293,69293},
{40,40},{91,91},{123,123},{3898,3898},{3900,3900},{5787,5787},{8218,8218},
{8222,8222},{8261,8261},{8317,8317},{8333,8333},{8968,8968},{8970,8970},
{9001,9001},{10088,10088},{10090,10090},{10092,10092},{10094,10094},
{10096,10096},{10098,10098},{10100,10100},{10181,10181},{10214,10214},
{10216,10216},{10218,10218},{10220,10220},{10222,10222},{10627,10627},
{10629,10629},{10631,10631},{10633,10633},{10635,10635},{10637,10637},
{10639,10639},{10641,10641},{10643,10643},{10645,10645},{10647,10647},
{10712,10712},{10714,10714},{10748,10748},{11810,11810},{11812,11812},
{11814,11814},{11816,11816},{11842,11842},{11861,11861},{11863,11863},
{11865,11865},{11867,11867},{12296,12296},{12298,12298},{12300,12300},
{12302,12302},{12304,12304},{12308,12308},{12310,12310},{12312,12312},
{12314,12314},{12317,12317},{64831,64831},{65047,65047},{65077,65077},
{65079,65079},{65081,65081},{65083,65083},{65085,65085},{65087,65087},
{65089,65089},{65091,65091},{65095,65095},{65113,65113},{65115,65115},
{65117,65117},{65288,65288},{65339,65339},{65371,65371},{65375,65375},
{65378,65378},
{41,41},{93,93},{125,125},{3899,3899},{3901,3901},{5788,5788},{8262,8262},
{8318,8318},{8334,8334},{8969,8969},{8971,8971},{9002,9002},{10089,10089},
{10091,10091},{10093,10093},{10095,10095},{10097,10097},{10099,10099},
{10101,10101},{10182,10182},{10215,10215},{10217,10217},{10219,10219},
{10221,10221},{10223,10223},{10628,10628},{10630,10630},{10632,10632},
{10634,10634},{10636,10636},{10638,10638},{10640,10640},{10642,10642},
{10644,10644},{10646,10646},{10648,10648},{10713,10713},{10715,10715},
{10749,10749},{11811,11811},{11813,11813},{11815,11815},{11817,11817},
{11862,11862},{11864,11864},{11866,11866},{11868,11868},{12297,12297},
{12299,12299},{12301,12301},{12303,12303},{12305,12305},{12309,12309},
{12311,12311},{12313,12313},{12315,12315},{12318,12319},{64830,64830},
{65048,65048},{65078,65078},{65080,65080},{65082,65082},{65084,65084},
{65086,65086},{65088,65088},{65090,65090},{65092,65092},{65096,65096},
{65114,65114},{65116,65116},{65118,65118},{65289,65289},{65341,65341},
{65373,65373},{65376,65376},{65379,65379},
{171,171},{8216,8216},{8219,8220},{8223,8223},{8249,8249},{11778,11778},
{11780,11780},{11785,11785},{11788,11788},{11804,11804},{11808,11808},
{187,187},{8217,8217},{8221,8221},{8250,8250},{11779,11779},{11781,11781},
{11786,11786},{11789,11789},{11805,11805},{11809,11809},
{33,35},{37,39},{42,42},{44,44},{46,47},{58,59},{63,64},{92,92},{161,161},
{167,167},{182,183},{191,191},{894,894},{903,903},{1370,1375},{1417,1417},
{1472,1472},{1475,1475},{1478,1478},{1523,1524},{1545,1546},{1548,1549},
{1563,1563},{1565,1567},{1642,1645},{1748,1748},{1792,1805},{2039,2041},
{2096,2110},{2142,2142},{2404,2405},{2416,2416},{2557,2557},{2678,2678},
{2800,2800},{3191,3191},{3204,3204},{3572,3572},{3663,3663},{3674,3675},
{3844,3858},{3860,3860},{3973,3973},{4048,4052},{4057,4058},{4170,4175},
{4347,4347},{4960,4968},{5742,5742},{5867,5869},{5941,5942},{6100,6102},
{6104,6106},{6144,6149},{6151,6154},{6468,6469},{6686,6687},{6816,6822},
{6824,6829},{7002,7008},{7037,7038},{7164,7167},{7227,7231},{7294,7295},
{7360,7367},{7379,7379},{8214,8215},{8224,8231},{8240,8248},{8251,8254},
{8257,8259},{8263,8273},{8275,8275},{8277,8286},{11513,11516},{11518,11519},
{11632,11632},{11776,11777},{11782,11784},{11787,11787},{11790,11798},
{11800,11801},{11803,11803},{11806,11807},{11818,11822},{11824,11833},
{11836,11839},{11841,11841},{11843,11855},{11858,11860},{12289,12291},
{12349,12349},{12539,12539},{42238,42239},{42509,42511},{42611,42611},
{42622,42622},{42738,42743},{43124,43127},{43214,43215},{43256,43258},
{43260,43260},{43310,43311},{43359,43359},{43457,43469},{43486,43487},
{43612,43615},{43742,43743},{43760,43761},{44011,44011},{65040,65046},
{65049,65049},{65072,65072},{65093,65094},{65097,65100},{65104,65106},
{65108,65111},{65119,65121},{65128,65128},{65130,65131},{65281,65283},
{65285,65287},{65290,65290},{65292,65292},{65294,65295},{65306,65307},
{65311,65312},{65340,65340},{65377,65377},{65380,65381},{65792,65794},
{66463,66463},{66512,66512},{66927,66927},{67671,67671},{67871,67871},
{67903,67903},{68176,68184},{68223,68223},{68336,68342},{68409,68415},
{68505,68508},{69461,69465},{69510,69513},{69703,69709},{69819,69820},
{69822,69825},{69952,69955},{70004,70005},{70085,70088},{70093,70093},
{70107,70107},{70109,70111},{70200,70205},{70313,70313},{70731,70735},
{70746,70747},{70749,70749},{70854,70854},{71105,71127},{71233,71235},
{71264,71276},{71353,71353},{71484,71486},{71739,71739},{72004,72006},
{72162,72162},{72255,72262},{72346,72348},{72350,72354},{72448,72457},
{72769,72773},{72816,72817},{73463,73464},{73539,73551},{73727,73727},
{74864,74868},{77809,77810},{92782,92783},{92917,92917},{92983,92987},
{92996,92996},{93847,93850},{94178,94178},{113823,113823},{121479,121483},
{125278,125279},
{43,43},{60,62},{124,124},{126,126},{172,172},{177,177},{215,215},{247,247},
{1014,1014},{1542,1544},{8260,8260},{8274,8274},{8314,8316},{8330,8332},
{8472,8472},{8512,8516},{8523,8523},{8592,8596},{8602,8603},{8608,8608},
{8611,8611},{8614,8614},{8622,8622},{8654,8655},{8658,8658},{8660,8660},
{8692,8959},{8992,8993},{9084,9084},{9115,9139},{9180,9185},{9655,9655},
{9665,9665},{9720,9727},{9839,9839},{10176,10180},{10183,10213},
{10224,10239},{10496,10626},{10649,10711},{10716,10747},{10750,11007},
{11056,11076},{11079,11084},{64297,64297},{65122,65122},{65124,65126},
{65291,65291},{65308,65310},{65372,65372},{65374,65374},{65506,65506},
{65513,65516},{120513,120513},{120539,120539},{120571,120571},
{120597,120597},{120629,120629},{120655,120655},{120687,120687},
{120713,120713},{120745,120745},{120771,120771},{126704,126705},
{36,36},{162,165},{1423,1423},{1547,1547},{2046,2047},{2546,2547},
{2555,2555},{2801,2801},{3065,3065},{3647,3647},{6107,6107},{8352,8384},
{43064,43064},{65020,65020},{65129,65129},{65284,65284},{65504,65505},
{65509,65510},{73693,73696},{123647,123647},{126128,126128},
{94,94},{96,96},{168,168},{175,175},{180,180},{184,184},{706,709},{722,735},
{741,747},{749,749},{751,767},{885,885},{900,901},{2184,2184},{8125,8125},
{8127,8129},{8141,8143},{8157,8159},{8173,8175},{8189,8190},{12443,12444},
{42752,42774},{42784,42785},{42889,42890},{43867,43867},{43882,43883},
{64434,64450},{65342,65342},{65344,65344},{65507,65507},{127995,127999},
{166,166},{169,169},{174,174},{176,176},{1154,1154},{1421,1422},{1550,1551},
{1758,1758},{1769,1769},{1789,1790},{2038,2038},{2554,2554},{2928,2928},
{3059,3064},{3066,3066},{3199,3199},{3407,3407},{3449,3449},{3841,3843},
{3859,3859},{3861,3863},{3866,3871},{3892,3892},{3894,3894},{3896,3896},
{4030,4037},{4039,4044},{4046,4047},{4053,4056},{4254,4255},{5008,5017},
{5741,5741},{6464,6464},{6622,6655},{7009,7018},{7028,7036},{8448,8449},
{8451,8454},{8456,8457},{8468,8468},{8470,8471},{8478,8483},{8485,8485},
{8487,8487},{8489,8489},{8494,8494},{8506,8507},{8522,8522},{8524,8525},
{8527,8527},{8586,8587},{8597,8601},{8604,8607},{8609,8610},{8612,8613},
{8615,8621},{8623,8653},{8656,8657},{8659,8659},{8661,8691},{8960,8967},
{8972,8991},{8994,9000},{9003,9083},{9085,9114},{9140,9179},{9186,9254},
{9280,9290},{9372,9449},{9472,9654},{9656,9664},{9666,9719},{9728,9838},
{9840,10087},{10132,10175},{10240,10495},{11008,11055},{11077,11078},
{11085,11123},{11126,11157},{11159,11263},{11493,11498},{11856,11857},
{11904,11929},{11931,12019},{12032,12245},{12272,12283},{12292,12292},
{12306,12307},{12320,12320},{12342,12343},{12350,12351},{12688,12689},
{12694,12703},{12736,12771},{12800,12830},{12842,12871},{12880,12880},
{12896,12927},{12938,12976},{12992,13311},{19904,19967},{42128,42182},
{43048,43051},{43062,43063},{43065,43065},{43639,43641},{64832,64847},
{64975,64975},{65021,65023},{65508,65508},{65512,65512},{65517,65518},
{65532,65533},{65847,65855},{65913,65929},{65932,65934},{65936,65948},
{65952,65952},{66000,66044},{67703,67704},{68296,68296},{71487,71487},
{73685,73692},{73697,73713},{92988,92991},{92997,92997},{113820,113820},
{118608,118723},{118784,119029},{119040,119078},{119081,119140},
{119146,119148},{119171,119172},{119180,119209},{119214,119274},
{119296,119361},{119365,119365},{119552,119638},{120832,121343},
{121399,121402},{121453,121460},{121462,121475},{121477,121478},
{123215,123215},{126124,126124},{126254,126254},{126976,127019},
{127024,127123},{127136,127150},{127153,127167},{127169,127183},
{127185,127221},{127245,127405},{127462,127490},{127504,127547},
{127552,127560},{127568,127569},{127584,127589},{127744,127994},
{128000,128727},{128732,128748},{128752,128764},{128768,128886},
{128891,128985},{128992,129003},{129008,129008},{129024,129035},
{129040,129095},{129104,129113},{129120,129159},{129168,129197},
{129200,129201},{129280,129619},{129632,129645},{129648,129660},
{129664,129672},{129680,129725},{129727,129733},{129742,129755},
{129760,129768},{129776,129784},{129792,129938},{129940,129994},
{32,32},{160,160},{5760,5760},{8192,8202},{8239,8239},{8287,8287},
{12288,12288},
{8232,8232},
{8233,8233},
{0,31},{127,159},
{173,173},{1536,1541},{1564,1564},{1757,1757},{1807,1807},{2192,2193},
{2274,2274},{6158,6158},{8203,8207},{8234,8238},{8288,8292},{8294,8303},
{65279,65279},{65529,65531},{69821,69821},{69837,69837},{78896,78911},
{113824,113827},{119155,119162},{917505,917505},{917536,917631},
{55296,57343},
{57344,63743},{983040,1048573},{1048576,1114109},
};
static const int re_uc_off[][2]={{0,646},{646,658},{1304,10},{1314,71},{1385,510},{1895,346},{2241,182},{2423,5},{2428,64},{2492,12},{2504,72},{2576,6},{2582,19},{2601,79},{2680,76},{2756,11},{2767,10},{2777,187},{2964,64},{3028,21},{3049,31},{3080,184},{3264,7},{3271,1},{3272,1},{3273,2},{3275,21},{3296,1},{3297,3}};
/* 3300 ranges over 29 categories */

/* dev55 \p{...}: property ids. 1..29 minor categories in table
   order, 100+major (L M N P S Z C), 200+ POSIX, 300+ script/block,
   400 White_Space, 401 Alphabetic, 402 Join_Control. 0 = unknown,
   which never matches (Java throws; stated limit). */
static const char*re_uc_names[29]={
 "Lu","Ll","Lt","Lm","Lo","Mn","Mc","Me","Nd","Nl","No","Pc","Pd",
 "Ps","Pe","Pi","Pf","Po","Sm","Sc","Sk","So","Zs","Zl","Zp","Cc",
 "Cf","Cs","Co"};
static int re_uc_in(int cat,uint32_t c){
 int lo=re_uc_off[cat][0],hi=lo+re_uc_off[cat][1]-1;
 while(lo<=hi){int mid=(lo+hi)/2;
  if(c<re_uc_ranges[mid][0])hi=mid-1;
  else if(c>re_uc_ranges[mid][1])lo=mid+1;
  else return 1;}
 return 0;}
static int re_uc_major(int m,uint32_t c){ /* 0 L 1 M 2 N 3 P 4 S 5 Z 6 C */
 static const int span[7][2]={{0,5},{5,3},{8,3},{11,7},{18,4},{22,3},{25,4}};
 for(int i=0;i<span[m][1];i++)if(re_uc_in(span[m][0]+i,c))return 1;
 if(m==6){ /* Cn: unassigned = in no assigned category */
  for(int i=0;i<29;i++)if(re_uc_in(i,c))return 0;
  return 1;}
 return 0;}
static int re_white_space(uint32_t c){
 return (c>=9&&c<=13)||c==32||c==0x85||c==0xa0||c==0x1680
  ||(c>=0x2000&&c<=0x200a)||c==0x2028||c==0x2029||c==0x202f
  ||c==0x205f||c==0x3000;}
/* script/block subset: block-approximate ranges, named in README */
static const struct{const char*name;uint32_t lo[4],hi[4];}re_scripts[]={
 {"Latin",{65,0xc0,0x100,0x1e00},{90,0x24f,0x17f,0x1eff}},
 {"Greek",{0x370,0x1f00,0,0},{0x3ff,0x1fff,0,0}},
 {"Cyrillic",{0x400,0x500,0x2de0,0xa640},{0x4ff,0x52f,0x2dff,0xa69f}},
 {"Hebrew",{0x590,0xfb1d,0,0},{0x5ff,0xfb4f,0,0}},
 {"Arabic",{0x600,0x750,0xfb50,0xfe70},{0x6ff,0x77f,0xfdff,0xfeff}},
 {"Armenian",{0x530,0xfb13,0,0},{0x58f,0xfb17,0,0}},
 {"Georgian",{0x10a0,0x2d00,0,0},{0x10ff,0x2d2f,0,0}},
 {"Devanagari",{0x900,0xa8e0,0,0},{0x97f,0xa8ff,0,0}},
 {"Bengali",{0x980,0,0,0},{0x9ff,0,0,0}},
 {"Tamil",{0xb80,0,0,0},{0xbff,0,0,0}},
 {"Thai",{0xe00,0,0,0},{0xe7f,0,0,0}},
 {"Han",{0x4e00,0x3400,0x20000,0xf900},{0x9fff,0x4dbf,0x2a6df,0xfaff}},
 {"Hiragana",{0x3040,0x1b001,0,0},{0x309f,0x1b11f,0,0}},
 {"Katakana",{0x30a0,0x31f0,0xff66,0},{0x30ff,0x31ff,0xff9d,0}},
 {"Hangul",{0xac00,0x1100,0x3130,0xa960},{0xd7af,0x11ff,0x318f,0xa97f}},
 {"BasicLatin",{0,0,0,0},{0x7f,0,0,0}},
 {"Latin1Supplement",{0x80,0,0,0},{0xff,0,0,0}},
 {"LatinExtendedA",{0x100,0,0,0},{0x17f,0,0,0}},
 {"LatinExtendedB",{0x180,0,0,0},{0x24f,0,0,0}},
 {"GreekandCoptic",{0x370,0,0,0},{0x3ff,0,0,0}},
 {"CJKUnifiedIdeographs",{0x4e00,0,0,0},{0x9fff,0,0,0}},
 {"HangulSyllables",{0xac00,0,0,0},{0xd7af,0,0,0}},
 {0,{0},{0}}};
static int re_prop_match(int id,uint32_t c){
 if(id>=1&&id<=29)return re_uc_in(id-1,c);
 if(id>=100&&id<107)return re_uc_major(id-100,c);
 if(id==130){ /* Cn alone */
  for(int i=0;i<29;i++)if(re_uc_in(i,c))return 0;
  return 1;}
 if(id>=200&&id<220){ /* POSIX; Unicode variants under (?U) */
  int uni=(re_flags&RE_F_U)!=0;
  switch(id){
   case 200:return uni?re_uc_major(0,c)
     :(c>='A'&&c<='Z')||(c>='a'&&c<='z'); /* Alpha */
   case 201:return uni?re_uc_in(1,c):c>='a'&&c<='z'; /* Lower */
   case 202:return uni?re_uc_in(0,c):c>='A'&&c<='Z'; /* Upper */
   case 203:return uni?re_uc_in(8,c):c>='0'&&c<='9'; /* Digit */
   case 204:return re_prop_match(200,c)||re_prop_match(203,c); /* Alnum */
   case 205:return (c>='0'&&c<='9')||(c>='a'&&c<='f')
     ||(c>='A'&&c<='F'); /* XDigit */
   case 206:return c>=33&&c<=126&&!re_prop_match(204,c); /* Punct */
   case 207:return c>=33&&c<=126; /* Graph */
   case 208:return c>=32&&c<=126; /* Print */
   case 209:return c==' '||c=='\t'; /* Blank */
   case 210:return c<32||c==127; /* Cntrl */
   case 211:return uni?re_white_space(c)
     :c==' '||c=='\t'||c=='\n'||c==0x0b||c=='\f'||c=='\r'; /* Space */
   case 212:return c<128; /* ASCII */
   case 213:return uni?(re_uc_major(0,c)||re_uc_major(1,c)
       ||re_uc_in(8,c)||re_uc_in(11,c)||c==0x200c||c==0x200d)
     :(c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_';
  }
  return 0;}
 if(id>=300&&id<400){
  int n=id-300;
  for(int i=0;i<4;i++)
   if(re_scripts[n].hi[i]&&c>=re_scripts[n].lo[i]
      &&c<=re_scripts[n].hi[i])return 1;
  return 0;}
 if(id==400)return re_white_space(c);
 if(id==401)return re_uc_major(0,c)||re_uc_major(1,c); /* Alphabetic approx */
 if(id==402)return c==0x200c||c==0x200d; /* Join_Control */
 return 0;}
static int re_name_eq(int start,int len,const char*name){
 int i=0;for(;name[i];i++){
  if(i>=len||re_pat[start+i]!=(uint32_t)(uint8_t)name[i])return 0;}
 return i==len;}
static int re_prop_id(int start,int len){
 if(len==2&&re_pat[start]=='C'&&re_pat[start+1]=='n')return 130;
 for(int i=0;i<29;i++)if(re_name_eq(start,len,re_uc_names[i]))return i+1;
 if(len==1){
  const char*maj="LMNPSZC";
  for(int i=0;i<7;i++)if(re_pat[start]==(uint32_t)maj[i])return 100+i;}
 static const char*posix[]={"Alpha","Lower","Upper","Digit","Alnum",
  "XDigit","Punct","Graph","Print","Blank","Cntrl","Space","ASCII",
  "Word"};
 for(int i=0;i<14;i++)if(re_name_eq(start,len,posix[i]))return 200+i;
 /* Is<Script> / In<Block> / bare script name; Is also prefixes
    binary properties (IsWhite_Space) */
 int off=0;
 if(len>2&&re_pat[start]=='I'&&(re_pat[start+1]=='s'
    ||re_pat[start+1]=='n'))off=2;
 if(re_name_eq(start+off,len-off,"White_Space"))return 400;
 if(re_name_eq(start+off,len-off,"Alphabetic"))return 401;
 if(re_name_eq(start+off,len-off,"Join_Control"))return 402;
 for(int i=0;re_scripts[i].name;i++)
  if(re_name_eq(start+off,len-off,re_scripts[i].name))return 300+i;
 return 0;}
static int re_predef(int kind,uint32_t c){ /* 1 d 2 D 3 w 4 W 5 s 6 S */
 int d,w,s;
 if(re_flags&RE_F_U){ /* dev55 (?U): Unicode character classes */
  d=re_uc_in(8,c);
  w=re_prop_match(213,c);
  s=re_white_space(c);
 }else{
  d=c>='0'&&c<='9';
  w=d||(c>='a'&&c<='z')||(c>='A'&&c<='Z')||c=='_';
  s=c==' '||c=='\t'||c=='\n'||c==0x0b||c=='\f'||c=='\r';
 }
 return kind==1?d:kind==2?!d:kind==3?w:kind==4?!w:kind==5?s:!s;}
static int re_hex(uint32_t c){
 if(c>='0'&&c<='9')return c-'0';
 if(c>='a'&&c<='f')return c-'a'+10;
 if(c>='A'&&c<='F')return c-'A'+10;
 return -1;}
/* escape at re_pat[i]=='\\': returns kind (0 = literal in *val,
   1..6 predefined, 7/8 = \p/\P with property id in *val),
   *adv = pattern code points consumed */
static int re_escape(int i,int pend,int*adv,uint32_t*val){
 if(i+1>=pend){*adv=1;*val='\\';return 0;}
 uint32_t c=re_pat[i+1]; *adv=2;
 switch(c){
  case 'd':return 1; case 'D':return 2;
  case 'w':return 3; case 'W':return 4;
  case 's':return 5; case 'S':return 6;
  case 'n':*val='\n';return 0;
  case 'r':*val='\r';return 0;
  case 't':*val='\t';return 0;
  case 'f':*val='\f';return 0;
  case 'a':*val=7;return 0;
  case 'e':*val=27;return 0;
  case 'x':{
   if(i+2<pend&&re_pat[i+2]=='{'){
    uint32_t v=0;int j=i+3;
    while(j<pend&&re_hex(re_pat[j])>=0){v=v*16+re_hex(re_pat[j]);j++;}
    if(j<pend&&re_pat[j]=='}')j++;
    *adv=j-i;*val=v;return 0;}
   uint32_t v=0;int j=i+2,n=0;
   while(j<pend&&n<2&&re_hex(re_pat[j])>=0){v=v*16+re_hex(re_pat[j]);j++;n++;}
   *adv=j-i;*val=v;return 0;}
  case 'p': case 'P':{ /* dev55 \p{...} \P{...} \pL */
   int neg=c=='P';
   if(i+2<pend&&re_pat[i+2]=='{'){
    int j=i+3;while(j<pend&&re_pat[j]!='}')j++;
    *val=re_prop_id(i+3,j-(i+3));
    if(j<pend)j++;
    *adv=j-i;return neg?8:7;}
   if(i+2<pend){*val=re_prop_id(i+2,1);*adv=3;return neg?8:7;}
   *val=c;return 0;}
  case 'k':{ /* dev54 \k<name> backreference; resolved by caller */
   if(i+2<pend&&re_pat[i+2]=='<'){
    int j=i+3;while(j<pend&&re_pat[j]!='>')j++;
    if(j<pend)j++;
    *adv=j-i;*val=0;return 0;}
   *val=c;return 0;}
  case 'u':{
   uint32_t v=0;int j=i+2,n=0;
   while(j<pend&&n<4&&re_hex(re_pat[j])>=0){v=v*16+re_hex(re_pat[j]);j++;n++;}
   *adv=j-i;*val=v;return 0;}
  default:*val=c;return 0;
 }}
static int re_atom_len(int i,int pend){
 if(i>=pend)return 0;
 if(re_pat[i]=='\\'){int adv;uint32_t v;re_escape(i,pend,&adv,&v);return adv;}
 if(re_pat[i]=='['){
  /* dev55: nested classes [[a][b]] and [a-z&&[^e]] */
  int j=i+1,depth=1;
  if(j<pend&&re_pat[j]=='^')j++;
  if(j<pend&&re_pat[j]==']')j++;
  while(j<pend&&depth){
   if(re_pat[j]=='\\'){int adv;uint32_t v;re_escape(j,pend,&adv,&v);j+=adv;continue;}
   if(re_pat[j]=='['){depth++;j++;
    if(j<pend&&re_pat[j]=='^')j++;
    if(j<pend&&re_pat[j]==']')j++;
    continue;}
   if(re_pat[j]==']')depth--;
   j++;}
  return (depth?pend:j)-i;}
 if(re_pat[i]=='('){
  int depth=1,j=i+1;
  while(j<pend&&depth){
   if(re_pat[j]=='\\'){int adv;uint32_t v;re_escape(j,pend,&adv,&v);j+=adv;continue;}
   if(re_pat[j]=='['){j+=re_atom_len(j,pend);continue;}
   if(re_pat[j]=='(')depth++;
   else if(re_pat[j]==')')depth--;
   j++;}
  return j-i;}
 return 1;}
static int re_class_eval(int lo,int hi,uint32_t c);
/* dev55: union of class items in re_pat[lo,hi) matches c? Items:
   literals, ranges, \d\w\s, \p{...}, nested [...] classes. */
static int re_class_union(int lo,int hi,uint32_t c){
 int j=lo,hit=0;
 while(j<hi){
  if(re_pat[j]=='['){
   int adv=re_atom_len(j,hi);
   int end=j+adv;
   if(end>j+1&&re_pat[end-1]==']'
      &&re_class_eval(j+1,end-1,c))hit=1;
   j=end;continue;}
  uint32_t lch;int adv;int k=0;
  if(re_pat[j]=='\\'){k=re_escape(j,hi,&adv,&lch);j+=adv;}
  else {lch=re_pat[j];j++;}
  if(k==7){if(re_prop_match((int)lch,c))hit=1;continue;}
  if(k==8){if(!re_prop_match((int)lch,c))hit=1;continue;}
  if(k){if(re_predef(k,c))hit=1;continue;}
  if(j+1<hi&&re_pat[j]=='-'&&re_pat[j+1]!=']'){
   /* range, unless the endpoint is a class/predefined escape */
   int a2;uint32_t hch;int k2=0;
   if(re_pat[j+1]=='\\')k2=re_escape(j+1,hi,&a2,&hch);
   else {hch=re_pat[j+1];a2=1;}
   if(!k2){
    j+=1+a2;
    uint32_t fc=re_fold(c);
    if(fc>=re_fold(lch)&&fc<=re_fold(hch))hit=1;
    if(re_flags&RE_F_I){if(c>=lch&&c<=hch)hit=1;}
    continue;}
  }
  if(re_fold(c)==re_fold(lch))hit=1;
 }
 return hit;}
/* class content re_pat[lo,hi): optional ^ negation, then && 
   intersection of union parts (dev55). [^a-c&&b] negates the
   intersection, as Java. An empty part matches nothing. */
static int re_class_eval(int lo,int hi,uint32_t c){
 int neg=0;
 if(lo<hi&&re_pat[lo]=='^'){neg=1;lo++;}
 int part=lo,depth=0,result=1,parts=0;
 for(int j=lo;j<=hi;j++){
  if(j<hi&&re_pat[j]=='\\'){int adv;uint32_t v;
   re_escape(j,hi,&adv,&v);j+=adv-1;continue;}
  if(j<hi&&re_pat[j]=='[')depth++;
  else if(j<hi&&re_pat[j]==']'&&depth)depth--;
  int split=j==hi||(depth==0&&j+1<hi&&re_pat[j]=='&'
   &&re_pat[j+1]=='&');
  if(split){
   if(!re_class_union(part,j,c))result=0;
   parts++;
   if(j<hi){j++;part=j+1;}
  }
 }
 return neg?!result:result;}
/* does the single-code-point atom at i match c? */
static int re_class(int i,int pend,uint32_t c){
 if(re_pat[i]=='\\'){int adv;uint32_t v;int k=re_escape(i,pend,&adv,&v);
  if(k==7)return re_prop_match((int)v,c);
  if(k==8)return !re_prop_match((int)v,c);
  return k?re_predef(k,c):re_fold(c)==re_fold(v);}
 if(re_pat[i]=='['){
  int adv=re_atom_len(i,pend);
  int end=i+adv;
  if(end>i+1&&re_pat[end-1]==']')
   return re_class_eval(i+1,end-1,c);
  return re_class_eval(i+1,end,c);}
 if(re_pat[i]=='.')return (re_flags&RE_F_S)||!re_is_term(c);
 return re_fold(c)==re_fold(re_pat[i]);}
static int re_group_index(int pat){
 int idx=0;
 for(int q=0;q<pat;){
  if(re_pat[q]=='\\'){int adv;uint32_t v;re_escape(q,re_pat_n,&adv,&v);q+=adv;continue;}
  if(re_pat[q]=='['){q+=re_atom_len(q,re_pat_n);continue;}
  if(re_pat[q]=='('&&(!(q+1<re_pat_n&&re_pat[q+1]=='?')
     ||re_is_named(q,re_pat_n)))idx++;
  q++;}
 return idx+1;}
static int re_match_seq(int pi,int pend,int si,int send,int*ep);
static int re_match_here(int pi,int pend,int si,int send,int*ep){
 if(pi>=pend){*ep=0;return 1;}
 if(re_pat[pi]=='^'){
  int ok=si==0||((re_flags&RE_F_M)&&si>0&&re_str[si-1]=='\n');
  if(!ok)return 0;
  return re_match_seq(pi+1,pend,si,send,ep);}
 if(re_pat[pi]=='$'){
  int ok=si==send
   ||(si==send-1&&re_is_term(re_str[si]))
   ||(si==send-2&&re_str[si]=='\r'&&re_str[si+1]=='\n')
   ||((re_flags&RE_F_M)&&si<send&&re_str[si]=='\n');
  if(!ok)return 0;
  return re_match_seq(pi+1,pend,si,send,ep);}
 /* dev53 zero-width: \b \B */
 if(re_pat[pi]=='\\'&&pi+1<pend&&(re_pat[pi+1]=='b'||re_pat[pi+1]=='B')){
  int lw=si>0&&re_predef(3,re_str[si-1]);
  int rw=si<send&&re_predef(3,re_str[si]);
  int boundary=lw!=rw;
  if(boundary!=(re_pat[pi+1]=='b'))return 0;
  return re_match_seq(pi+2,pend,si,send,ep);}
 /* dev54 bare flag group (?i) (?-i): flags for the rest of the
    enclosing group (not across a following '|', stated limit) */
 {int nf;int fend=re_flag_group(pi,pend,')',&nf);
  if(fend>0){
   int sf=re_flags;re_flags=nf;
   int e2;int ok=re_match_seq(fend,pend,si,send,&e2);
   re_flags=sf;
   if(ok){*ep=e2;return 1;}
   return 0;}}
 /* dev53 lookaround groups, zero-width */
 if(re_pat[pi]=='('&&pi+2<pend&&re_pat[pi+1]=='?'&&
    (re_pat[pi+2]=='='||re_pat[pi+2]=='!'||
     (re_pat[pi+2]=='<'&&pi+3<pend&&(re_pat[pi+3]=='='||re_pat[pi+3]=='!')))){
  int adv0=re_atom_len(pi,pend);
  int behind=re_pat[pi+2]=='<';
  int negative=re_pat[pi+(behind?3:2)]=='!';
  int ilo=pi+(behind?4:3),ihi=pi+adv0-1;
  int saved[10][2];for(int i=0;i<10;i++){saved[i][0]=re_caps[i][0];saved[i][1]=re_caps[i][1];}
  int sn=re_ncap,ok=0;
  if(!behind){int e2;ok=re_match_seq(ilo,ihi,si,re_real_send,&e2);}
  else for(int st=si;st>=0&&!ok;st--){
   int e2;
   if(re_match_seq(ilo,ihi,st,si,&e2)&&e2==si-st)ok=1;
   else {for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}re_ncap=sn;}
  }
  if(negative||!ok){
   for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
   re_ncap=sn;}
  if(ok==negative)return 0;
  int e3;
  if(re_match_seq(pi+adv0,pend,si,send,&e3)){*ep=e3;return 1;}
  for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
  re_ncap=sn;
  return 0;}
 int adv=re_atom_len(pi,pend);
 int lo=1,hi=1,qadv=0,lazy=0,possessive=0;
 if(pi+adv<pend){
  uint32_t q=re_pat[pi+adv];
  if(q=='*'){lo=0;hi=1000000;qadv=1;}
  else if(q=='+'){lo=1;hi=1000000;qadv=1;}
  else if(q=='?'){lo=0;hi=1;qadv=1;}
  else if(q=='{'){
   int j=pi+adv+1,v=0,any=0;
   while(j<pend&&re_pat[j]>='0'&&re_pat[j]<='9'){v=v*10+(re_pat[j++]-'0');any=1;}
   if(any){
    lo=v;
    if(j<pend&&re_pat[j]==','){j++;
     if(j<pend&&re_pat[j]=='}')hi=1000000;
     else{hi=0;while(j<pend&&re_pat[j]>='0'&&re_pat[j]<='9')hi=hi*10+(re_pat[j++]-'0');}}
    else hi=lo;
    if(j<pend&&re_pat[j]=='}'){qadv=j-(pi+adv)+1;}
    else qadv=0; /* not a quantifier: literal '{' next round */
   }
  }
  if(qadv&&pi+adv+qadv<pend){
   if(re_pat[pi+adv+qadv]=='?'){lazy=1;qadv++;}
   else if(re_pat[pi+adv+qadv]=='+'){possessive=1;qadv++;}
  }
 }
 int is_group=re_pat[pi]=='(';
 int named=is_group&&re_is_named(pi,pend);
 int atomic=is_group&&pi+2<pend&&re_pat[pi+1]=='?'&&re_pat[pi+2]=='>';
 int scoped=-1,scoped_end=-1;
 if(is_group)scoped_end=re_flag_group(pi,pend,':',&scoped);
 int capturing=is_group&&(!(pi+1<pend&&re_pat[pi+1]=='?')||named);
 int inner_lo=pi+1,inner_hi=pi+adv-1;
 if(named)inner_lo=re_name_end(pi,pend)+1;
 else if(atomic)inner_lo=pi+3;
 else if(scoped_end>0)inner_lo=scoped_end;
 else if(is_group&&pi+1<pend&&re_pat[pi+1]=='?'){
  /* (?:...) non-capturing; other (?x forms unsupported, treated
     as non-capturing over the rest of the group (stated limit) */
  inner_lo=pi+2;
  if(inner_lo<pend&&re_pat[inner_lo]==':')inner_lo++;
 }
 int backref=(re_pat[pi]=='\\'&&pi+1<pend&&re_pat[pi+1]>='1'&&re_pat[pi+1]<='9')
  ?(int)re_pat[pi+1]-'0':0;
 if(!backref&&re_pat[pi]=='\\'&&pi+2<pend&&re_pat[pi+1]=='k'
    &&re_pat[pi+2]=='<'){
  int ne=pi+3;while(ne<pend&&re_pat[ne]!='>')ne++;
  backref=re_name_index(pi+3,ne-(pi+3));
  if(!backref)return 0; /* unknown name never matches (limit) */
 }
 if(qadv){
  if(backref){
   if(re_caps[backref][0]<0)return 0;
   int blen=re_caps[backref][1]-re_caps[backref][0];
   int positions[1024];int np=0;positions[np++]=si;
   int cur=si;
   while(np<1024&&blen>0&&cur+blen<=send){
    int eq=1;
    for(int i=0;i<blen;i++)
     if(re_fold(re_str[cur+i])!=re_fold(re_str[re_caps[backref][0]+i]))eq=0;
    if(!eq)break;
    cur+=blen;positions[np++]=cur;}
   for(int t=0;t<np;t++){
    int k=lazy?t:np-1-t;
    if(possessive){if(t)break;if(k>hi)k=hi;}
    if(k<lo||k>hi)continue;
    int e2;
    if(re_match_seq(pi+adv+qadv,pend,positions[k],send,&e2)){
     *ep=positions[k]-si+e2;return 1;}}
   return 0;}
  if(is_group){
   int positions[1024];int np=0;positions[np++]=si;
   int cur=si;
   int sf=re_flags;if(scoped>=0)re_flags=scoped;
   while(np<1024){
    int e2;
    if(!re_match_seq(inner_lo,inner_hi,cur,send,&e2)||e2==0)break;
    cur+=e2;positions[np++]=cur;
   }
   re_flags=sf;
   for(int t=0;t<np;t++){
    int k=lazy?t:np-1-t;
    if(possessive){if(t)break;if(k>hi)k=hi;}
    if(k<lo||k>hi)continue;
    int saved[10][2];for(int i=0;i<10;i++){saved[i][0]=re_caps[i][0];saved[i][1]=re_caps[i][1];}
    int sn=re_ncap;
    if(capturing&&k>0){
     int gi=re_group_index(pi);
     if(gi<10){re_caps[gi][0]=positions[k-1];re_caps[gi][1]=positions[k];
      if(gi>=re_ncap)re_ncap=gi+1;}
    }
    int e2;
    if(re_match_seq(pi+adv+qadv,pend,positions[k],send,&e2)){
     *ep=positions[k]-si+e2;return 1;}
    for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
    re_ncap=sn;
   }
   return 0;
  }
  int maxrep=0;
  while(si+maxrep<send&&maxrep<hi&&re_class(pi,pend,re_str[si+maxrep]))maxrep++;
  for(int t=0;t<=maxrep;t++){
   if(possessive&&t)break;
   int k=lazy?lo+t:maxrep-t;
   if(k<lo||k>maxrep)continue;
   int saved[10][2];for(int i=0;i<10;i++){saved[i][0]=re_caps[i][0];saved[i][1]=re_caps[i][1];}
   int sn=re_ncap,e2;
   if(re_match_seq(pi+adv+qadv,pend,si+k,send,&e2)){*ep=k+e2;return 1;}
   for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
   re_ncap=sn;
  }
  return 0;
 }
 if(is_group&&atomic){
  /* dev54 (?>...): first inner success commits, no give-back.
     Inner matched against the full send so alternation order is
     Java's, not longest-first. */
  int saved[10][2];for(int i=0;i<10;i++){saved[i][0]=re_caps[i][0];saved[i][1]=re_caps[i][1];}
  int sn=re_ncap,e2;
  if(re_match_seq(inner_lo,inner_hi,si,send,&e2)){
   int e3;
   if(re_match_seq(pi+adv,pend,si+e2,send,&e3)){*ep=e2+e3;return 1;}}
  for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
  re_ncap=sn;
  return 0;}
 if(is_group){
  for(int trylen=send-si;trylen>=0;trylen--){
   int saved[10][2];for(int i=0;i<10;i++){saved[i][0]=re_caps[i][0];saved[i][1]=re_caps[i][1];}
   int sn=re_ncap,e2;
   int sf=re_flags;if(scoped>=0)re_flags=scoped;
   int inner_ok=re_match_seq(inner_lo,inner_hi,si,si+trylen,&e2)&&e2==trylen;
   re_flags=sf;
   if(inner_ok){
    if(capturing){
     int gi=re_group_index(pi);
     if(gi<10){re_caps[gi][0]=si;re_caps[gi][1]=si+trylen;
      if(gi>=re_ncap)re_ncap=gi+1;}
    }
    int e3;
    if(re_match_seq(pi+adv,pend,si+trylen,send,&e3)){*ep=trylen+e3;return 1;}
   }
   for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
   re_ncap=sn;
  }
  return 0;
 }
 if(backref){
  if(re_caps[backref][0]<0)return 0;
  int blen=re_caps[backref][1]-re_caps[backref][0];
  if(si+blen>send)return 0;
  for(int i=0;i<blen;i++)
   if(re_fold(re_str[si+i])!=re_fold(re_str[re_caps[backref][0]+i]))return 0;
  int e2;
  if(re_match_seq(pi+adv,pend,si+blen,send,&e2)){*ep=blen+e2;return 1;}
  return 0;}
 if(si>=send||!re_class(pi,pend,re_str[si]))return 0;
 {int e2;if(re_match_seq(pi+adv,pend,si+1,send,&e2)){*ep=1+e2;return 1;}}
 return 0;}
static int re_match_seq(int pi,int pend,int si,int send,int*ep){
 int depth=0;
 for(int q=pi;q<pend;){
  if(re_pat[q]=='\\'){int adv;uint32_t v;re_escape(q,pend,&adv,&v);q+=adv;continue;}
  if(re_pat[q]=='['){q+=re_atom_len(q,pend);continue;}
  if(re_pat[q]=='(')depth++;
  else if(re_pat[q]==')'){if(depth==0)break;depth--;}
  else if(re_pat[q]=='|'&&depth==0){
   int saved[10][2];for(int i=0;i<10;i++){saved[i][0]=re_caps[i][0];saved[i][1]=re_caps[i][1];}
   int sn=re_ncap;
   if(re_match_seq(pi,q,si,send,ep))return 1;
   for(int i=0;i<10;i++){re_caps[i][0]=saved[i][0];re_caps[i][1]=saved[i][1];}
   re_ncap=sn;
   return re_match_seq(q+1,pend,si,send,ep);
  }
  q++;
 }
 return re_match_here(pi,pend,si,send,ep);}
/* dev55 lexical rewrite, run once in re_prepare:
   - bare flag group (?i) becomes (?i: <rest of enclosing group>),
     so flags carry across a following '|' as Java requires;
   - (?x) comments mode: whitespace and #-to-end-of-line are
     dropped wherever x is lexically active (classes included,
     as Java), except escaped or inside \Q..\E;
   - \Q..\E becomes escaped literals.
   Flag state is tracked per group frame. Output cap: a pattern
   whose rewrite exceeds the buffer fails loudly (finish 17). */
static void re_transform(void){
 static int frame_flags[128]; static int frame_bare[128];
 int depth=0,oi=0;
 frame_flags[0]=re_flags;frame_bare[0]=0;
 #define RE_EMIT(ch) do{if(oi>=(int)(sizeof(re_pat2)/sizeof(re_pat2[0]))-2){\
   sputs("regex rewrite bound exceeded\n");finish(17);}\
  re_pat2[oi++]=(ch);}while(0)
 for(int i=0;i<re_pat_n;){
  uint32_t c=re_pat[i];
  int flags=frame_flags[depth];
  if((flags&RE_F_X)&&(c==' '||c=='\t'||c=='\n'||c==0x0b
     ||c=='\f'||c=='\r')){i++;continue;}
  if((flags&RE_F_X)&&c=='#'){
   while(i<re_pat_n&&re_pat[i]!='\n'&&re_pat[i]!='\r')i++;
   continue;}
  if(c=='\\'&&i+1<re_pat_n&&re_pat[i+1]=='Q'){
   i+=2;
   while(i<re_pat_n&&!(re_pat[i]=='\\'&&i+1<re_pat_n
        &&re_pat[i+1]=='E')){
    uint32_t q=re_pat[i++];
    if(q=='\\'||q=='.'||q=='^'||q=='$'||q=='|'||q=='?'||q=='*'
       ||q=='+'||q=='('||q==')'||q=='['||q==']'||q=='{'||q=='}'
       ||q=='-'||q=='&')
     RE_EMIT('\\');
    RE_EMIT(q);}
   if(i<re_pat_n)i+=2;
   continue;}
  if(c=='\\'){
   int adv;uint32_t v;re_escape(i,re_pat_n,&adv,&v);
   for(int j=0;j<adv;j++)RE_EMIT(re_pat[i+j]);
   i+=adv;continue;}
  if(c=='('){
   int nf;int sf=re_flags;re_flags=flags;
   int bare_end=re_flag_group(i,re_pat_n,')',&nf);
   int scoped_end=bare_end>0?-1:re_flag_group(i,re_pat_n,':',&nf);
   re_flags=sf;
   if(bare_end>0){
    for(int j=i;j<bare_end-1;j++)RE_EMIT(re_pat[j]);
    RE_EMIT(':');
    frame_flags[depth]=nf;frame_bare[depth]++;
    i=bare_end;continue;}
   if(depth<127){
    depth++;
    frame_flags[depth]=scoped_end>0?nf:flags;
    frame_bare[depth]=0;}
   RE_EMIT(c);i++;continue;}
  if(c==')'){
   if(depth>0){
    for(int j=0;j<frame_bare[depth];j++)RE_EMIT(')');
    depth--;}
   RE_EMIT(c);i++;continue;}
  RE_EMIT(c);i++;
 }
 while(depth>=0){
  for(int j=0;j<frame_bare[depth];j++)RE_EMIT(')');
  if(depth>0)RE_EMIT(')');
  depth--;}
 #undef RE_EMIT
 for(int i=0;i<oi;i++)re_pat[i]=re_pat2[i];
 re_pat_n=oi;
}
/* decode pattern/subject to code points; flags from compile arg
   plus a leading (?ims) group in the pattern itself */
static void re_prepare(JString*pat,JString*subj,int flags){
 re_flags=flags&(RE_F_D|RE_F_I|RE_F_X|RE_F_M|RE_F_S|RE_F_UC|RE_F_U);
 int pn=js_units(pat,ubuf);
 re_pat_n=0;
 for(int i=0;i<pn;){
  uint32_t cp=ubuf[i++];
  if(cp>=0xd800&&cp<=0xdbff&&i<pn&&ubuf[i]>=0xdc00&&ubuf[i]<=0xdfff){
   cp=0x10000+((cp-0xd800)<<10)+(ubuf[i++]-0xdc00);}
  re_pat[re_pat_n++]=cp;
 }
 re_transform();
 re_units_n=js_units(subj,re_units);
 re_str_n=0;
 for(int i=0;i<re_units_n;){
  re_off[re_str_n]=i;
  uint32_t cp=re_units[i++];
  if(cp>=0xd800&&cp<=0xdbff&&i<re_units_n&&re_units[i]>=0xdc00&&re_units[i]<=0xdfff){
   cp=0x10000+((cp-0xd800)<<10)+(re_units[i++]-0xdc00);}
  re_str[re_str_n++]=cp;
 }
 re_off[re_str_n]=re_units_n;
 re_groups=0;re_nnames=0;
 for(int q=0;q<re_pat_n;){
  if(re_pat[q]=='\\'){int adv;uint32_t v;re_escape(q,re_pat_n,&adv,&v);q+=adv;continue;}
  if(re_pat[q]=='['){q+=re_atom_len(q,re_pat_n);continue;}
  if(re_pat[q]=='('&&(!(q+1<re_pat_n&&re_pat[q+1]=='?')
     ||re_is_named(q,re_pat_n))){
   re_groups++;
   if(re_is_named(q,re_pat_n)&&re_nnames<10){
    int ne=re_name_end(q,re_pat_n);
    if(!re_name_index(q+3,ne-(q+3))){
     re_names[re_nnames][0]=re_groups;
     re_names[re_nnames][1]=q+3;
     re_names[re_nnames][2]=ne-(q+3);
     re_nnames++;}}}
  q++;}
}
static int re_search_from(int from,int*start,int*end){
 re_real_send=re_str_n;
 int sf=re_flags;
 for(int i=from;i<=re_str_n;i++){
  re_flags=sf;
  for(int j=0;j<10;j++){re_caps[j][0]=-1;re_caps[j][1]=-1;}
  re_ncap=re_groups+1;
  int ep;
  if(re_match_seq(0,re_pat_n,i,re_str_n,&ep)){
   *start=i;*end=i+ep;
   re_caps[0][0]=i;re_caps[0][1]=i+ep;
   re_flags=sf;
   return 1;}
 }
 re_flags=sf;
 return 0;}
static int re_cp_of_unit(int unit){
 int i=0;while(i<re_str_n&&re_off[i+1]<=unit)i++;
 return i;}
/* append subject units [a,b) to out (u16buf), *oi updated */
static void re_out_units(uint16_t*out,int*oi,int a,int b){
 for(int i=a;i<b;i++){
  if(*oi>=JS_MAX){sputs("JString bound exceeded\n");finish(17);}
  out[(*oi)++]=re_units[i];}}
static JString* re_replace(JString*pat,JString*subj,JString*rep,
                           int flags,int first_only){
 re_prepare(pat,subj,flags);
 int rn=js_units(rep,rbuf);
 uint16_t*out=u16buf;int oi=0,pos=0;
 while(pos<=re_str_n){
  int st,en;
  if(!re_search_from(pos,&st,&en))break;
  re_out_units(out,&oi,re_off[pos],re_off[st]);
  for(int i=0;i<rn;i++){
   if(rbuf[i]=='\\'&&i+1<rn){i++;
    if(oi>=JS_MAX)finish(17);
    out[oi++]=rbuf[i];continue;}
   if(rbuf[i]=='$'&&i+2<rn&&rbuf[i+1]=='{'){
    int j=i+2;while(j<rn&&rbuf[j]!='}')j++;
    if(j<rn){
     /* name is ASCII in practice; compare against pattern names */
     int gi=0;
     for(int t=0;t<re_nnames&&!gi;t++){
      if(re_names[t][2]!=j-(i+2))continue;
      int eq=1;
      for(int u=0;u<re_names[t][2];u++)
       if(rbuf[i+2+u]!=re_pat[re_names[t][1]+u])eq=0;
      if(eq)gi=re_names[t][0];}
     if(gi&&gi<10&&re_caps[gi][0]>=0)
      re_out_units(out,&oi,re_off[re_caps[gi][0]],re_off[re_caps[gi][1]]);
     i=j;continue;}}
   if(rbuf[i]=='$'&&i+1<rn&&rbuf[i+1]>='0'&&rbuf[i+1]<='9'){
    int gi=rbuf[++i]-'0';
    if(gi<10&&re_caps[gi][0]>=0)
     re_out_units(out,&oi,re_off[re_caps[gi][0]],re_off[re_caps[gi][1]]);
    continue;}
   if(oi>=JS_MAX)finish(17);
   out[oi++]=rbuf[i];
  }
  if(first_only){pos=en;break;}
  if(en>st)pos=en;
  else {
   if(en<re_str_n){re_out_units(out,&oi,re_off[en],re_off[en+1]);pos=en+1;}
   else {pos=en+1;break;}
  }
 }
 if(pos<=re_str_n)re_out_units(out,&oi,re_off[pos],re_units_n);
 return js_from_units(out,oi);}
static int64_t re_split(JString*pat,JString*subj,int flags,int limit){
 re_prepare(pat,subj,flags);
 /* collect match ranges (code-point indices), two passes so the
    result array is exact; no silent part cap */
 int nmatch=0,pos=0,st,en;
 while(pos<=re_str_n&&re_search_from(pos,&st,&en)){
  nmatch++;
  pos=en>st?en:en+1;
  if(en==re_str_n&&en==st)break;
 }
 if(!nmatch){
  int64_t*a=alloc_ref_array(1,"Ljava/lang/String;");
  temp_roots[temp_root_count++]=(int64_t)(uintptr_t)a;
  a[0]=(int64_t)(uintptr_t)js_from_units(re_units,re_units_n);
  temp_root_count--;
  return (int64_t)(uintptr_t)a;}
 int64_t*a=alloc_ref_array(nmatch+1,"Ljava/lang/String;");
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)a;
 int cnt=0,last=0;pos=0;
 while(pos<=re_str_n&&re_search_from(pos,&st,&en)){
  if(limit>0&&cnt>=limit-1)break;
  if(!(last==0&&st==0&&en==0)){
   a[cnt++]=(int64_t)(uintptr_t)js_from_units(
     re_units+re_off[last],re_off[st]-re_off[last]);
  }
  last=en;
  pos=en>st?en:en+1;
  if(en==re_str_n&&en==st)break;
 }
 a[cnt++]=(int64_t)(uintptr_t)js_from_units(
   re_units+re_off[last],re_units_n-re_off[last]);
 if(limit==0){
  while(cnt>0){
   JString*j=(JString*)(uintptr_t)a[cnt-1];
   if(j->len)break;
   cnt--;}
 }
 temp_root_count--;a[-1]=cnt;
 return (int64_t)(uintptr_t)a;}
/* dev23: eager stream object: f[0]=count f[1]=elements (array ref) */
static int64_t stream_of(int64_t*elems,int n){
 int64_t*a=alloc((n+1)*8);a[0]=n;
 for(int i=0;i<n;i++)a[i+1]=elems[i];
 temp_roots[temp_root_count++]=(int64_t)(uintptr_t)(a+1);
 Object*o=alloc(sizeof(Object));temp_root_count--;
 o->f[0]=n;o->f[1]=(int64_t)(uintptr_t)(a+1);
 return (int64_t)(uintptr_t)o;
}
static int64_t optional_of(int64_t v,int present){
 Object*o=alloc(sizeof(Object));o->f[0]=present;o->f[1]=v;
 return (int64_t)(uintptr_t)o;
}

/* dev77: Character classification from the dev55 Unicode 15
   category table (re_uc_in), plus JDK-21-derived tables for
   getNumericValue and the Other_Uppercase/Lowercase/Alphabetic
   extras (generated by querying host JDK 21 Character over all
   code points; make_char77.py is the provenance record).
   Architecture: Tom Dyer. */
static int uc_cat(uint32_t c){ /* category index or -1 = Cn */
 if(c>0x10ffff)return -1;
 for(int i=0;i<29;i++)if(re_uc_in(i,c))return i;
 return -1;}
static int uc_type(uint32_t c){
 static const int8_t t[29]={1,2,3,4,5,6,8,7,9,10,11,23,20,21,22,
  29,30,24,25,26,27,28,12,13,14,15,16,19,18};
 int cat=uc_cat(c);return cat<0?0:t[cat];}
static const uint32_t uc_other_upper[][2]={
{8544,8559},{9398,9423},{127280,127305},{127312,127337},{127344,127369},
};
static const uint32_t uc_other_lower[][2]={
{170,170},{186,186},{688,696},{704,705},{736,740},{837,837},{890,890},{4348,
4348},{7468,7530},{7544,7544},{7579,7615},{8305,8305},{8319,8319},{8336,
8348},{8560,8575},{9424,9449},{11388,11389},{42652,42653},{42864,42864},
{42994,42996},{43000,43001},{43868,43871},{43881,43881},{67456,67456},
{67459,67461},{67463,67504},{67506,67514},{122928,122989},
};
static const uint32_t uc_other_alpha[][2]={
{837,837},{1456,1469},{1471,1471},{1473,1474},{1476,1477},{1479,1479},{1552,
1562},{1611,1623},{1625,1631},{1648,1648},{1750,1756},{1761,1764},{1767,
1768},{1773,1773},{1809,1809},{1840,1855},{1958,1968},{2070,2071},{2075,
2083},{2085,2087},{2089,2092},{2260,2271},{2275,2281},{2288,2307},{2362,
2363},{2366,2380},{2382,2383},{2389,2391},{2402,2403},{2433,2435},{2494,
2500},{2503,2504},{2507,2508},{2519,2519},{2530,2531},{2561,2563},{2622,
2626},{2631,2632},{2635,2636},{2641,2641},{2672,2673},{2677,2677},{2689,
2691},{2750,2757},{2759,2761},{2763,2764},{2786,2787},{2810,2812},{2817,
2819},{2878,2884},{2887,2888},{2891,2892},{2902,2903},{2914,2915},{2946,
2946},{3006,3010},{3014,3016},{3018,3020},{3031,3031},{3072,3076},{3134,
3140},{3142,3144},{3146,3148},{3157,3158},{3170,3171},{3201,3203},{3262,
3268},{3270,3272},{3274,3276},{3285,3286},{3298,3299},{3315,3315},{3328,
3331},{3390,3396},{3398,3400},{3402,3404},{3415,3415},{3426,3427},{3457,
3459},{3535,3540},{3542,3542},{3544,3551},{3570,3571},{3633,3633},{3636,
3642},{3661,3661},{3761,3761},{3764,3769},{3771,3772},{3789,3789},{3953,
3971},{3981,3991},{3993,4028},{4139,4150},{4152,4152},{4155,4158},{4182,
4185},{4190,4192},{4194,4196},{4199,4205},{4209,4212},{4226,4237},{4239,
4239},{4250,4253},{5906,5907},{5938,5939},{5970,5971},{6002,6003},{6070,
6088},{6277,6278},{6313,6313},{6432,6443},{6448,6456},{6679,6683},{6741,
6750},{6753,6772},{6847,6848},{6860,6862},{6912,6916},{6965,6979},{7040,
7042},{7073,7081},{7084,7085},{7143,7153},{7204,7222},{7655,7668},{9398,
9449},{11744,11775},{42612,42619},{42654,42655},{43010,43010},{43019,43019},
{43043,43047},{43136,43137},{43188,43203},{43205,43205},{43263,43263},
{43302,43306},{43335,43346},{43392,43395},{43444,43455},{43493,43493},
{43561,43574},{43587,43587},{43596,43597},{43643,43645},{43696,43696},
{43698,43700},{43703,43704},{43710,43710},{43755,43759},{43765,43765},
{44003,44010},{64286,64286},{66422,66426},{68097,68099},{68101,68102},
{68108,68111},{68900,68903},{69291,69292},{69632,69634},{69688,69701},
{69747,69748},{69760,69762},{69808,69816},{69826,69826},{69888,69890},
{69927,69938},{69957,69958},{70016,70018},{70067,70079},{70094,70095},
{70188,70196},{70199,70199},{70206,70206},{70209,70209},{70367,70376},
{70400,70403},{70462,70468},{70471,70472},{70475,70476},{70487,70487},
{70498,70499},{70709,70721},{70723,70725},{70832,70849},{71087,71093},
{71096,71102},{71132,71133},{71216,71230},{71232,71232},{71339,71349},
{71453,71466},{71724,71736},{71984,71989},{71991,71992},{71995,71996},
{72000,72000},{72002,72002},{72145,72151},{72154,72159},{72164,72164},
{72193,72202},{72245,72249},{72251,72254},{72273,72283},{72330,72343},
{72751,72758},{72760,72766},{72850,72871},{72873,72886},{73009,73014},
{73018,73018},{73020,73021},{73023,73025},{73027,73027},{73031,73031},
{73098,73102},{73104,73105},{73107,73110},{73459,73462},{73472,73473},
{73475,73475},{73524,73530},{73534,73536},{94031,94031},{94033,94087},
{94095,94098},{94192,94193},{113822,113822},{122880,122886},{122888,122904},
{122907,122913},{122915,122916},{122918,122922},{123023,123023},{125255,
125255},{127280,127305},{127312,127337},{127344,127369},
};
static const int32_t uc_numeric[][3]={
{48,57,0},{65,90,10},{97,122,10},{178,179,2},{185,185,1},{188,190,-2},
{1632,1641,0},{1776,1785,0},{1984,1993,0},{2406,2415,0},{2534,2543,0},
{2548,2552,-2},{2553,2553,16},{2662,2671,0},{2790,2799,0},{2918,2927,0},
{2930,2935,-2},{3046,3056,0},{3057,3057,100},{3058,3058,1000},{3174,3183,0},
{3192,3195,0},{3196,3198,1},{3302,3311,0},{3416,3422,-2},{3430,3440,0},
{3441,3441,100},{3442,3442,1000},{3443,3448,-2},{3558,3567,0},{3664,3673,0},
{3792,3801,0},{3872,3881,0},{3882,3891,-2},{4160,4169,0},{4240,4249,0},
{4969,4978,1},{4979,4979,20},{4980,4980,30},{4981,4981,40},{4982,4982,50},
{4983,4983,60},{4984,4984,70},{4985,4985,80},{4986,4986,90},{4987,4987,100},
{4988,4988,10000},{5870,5872,17},{6112,6121,0},{6128,6137,0},{6160,6169,0},
{6470,6479,0},{6608,6617,0},{6618,6618,1},{6784,6793,0},{6800,6809,0},
{6992,7001,0},{7088,7097,0},{7232,7241,0},{7248,7257,0},{8304,8304,0},
{8308,8313,4},{8320,8329,0},{8528,8542,-2},{8543,8543,1},{8544,8555,1},
{8556,8556,50},{8557,8557,100},{8558,8558,500},{8559,8559,1000},
{8560,8571,1},{8572,8572,50},{8573,8573,100},{8574,8574,500},
{8575,8575,1000},{8576,8576,1000},{8577,8577,5000},{8578,8578,10000},
{8581,8581,6},{8582,8582,50},{8583,8583,50000},{8584,8584,100000},
{8585,8585,0},{9312,9331,1},{9332,9351,1},{9352,9371,1},{9450,9450,0},
{9451,9460,11},{9461,9470,1},{9471,9471,0},{10102,10111,1},{10112,10121,1},
{10122,10131,1},{11517,11517,-2},{12295,12295,0},{12321,12329,1},
{12344,12344,10},{12345,12345,20},{12346,12346,30},{12690,12693,1},
{12832,12841,1},{12872,12872,10},{12873,12873,20},{12874,12874,30},
{12875,12875,40},{12876,12876,50},{12877,12877,60},{12878,12878,70},
{12879,12879,80},{12881,12895,21},{12928,12937,1},{12977,12991,36},
{42528,42537,0},{42726,42734,1},{42735,42735,0},{43056,43061,-2},
{43216,43225,0},{43264,43273,0},{43472,43481,0},{43504,43513,0},
{43600,43609,0},{44016,44025,0},{63851,63851,3},{63859,63859,10},
{63864,63864,2},{63922,63922,0},{63953,63953,6},{63955,63955,6},
{63997,63997,10},{65296,65305,0},{65313,65338,10},{65345,65370,10},
{65799,65808,1},{65809,65809,20},{65810,65810,30},{65811,65811,40},
{65812,65812,50},{65813,65813,60},{65814,65814,70},{65815,65815,80},
{65816,65816,90},{65817,65817,100},{65818,65818,200},{65819,65819,300},
{65820,65820,400},{65821,65821,500},{65822,65822,600},{65823,65823,700},
{65824,65824,800},{65825,65825,900},{65826,65826,1000},{65827,65827,2000},
{65828,65828,3000},{65829,65829,4000},{65830,65830,5000},{65831,65831,6000},
{65832,65832,7000},{65833,65833,8000},{65834,65834,9000},
{65835,65835,10000},{65836,65836,20000},{65837,65837,30000},
{65838,65838,40000},{65839,65839,50000},{65840,65840,60000},
{65841,65841,70000},{65842,65842,80000},{65843,65843,90000},
{65856,65857,-2},{65858,65858,1},{65859,65859,5},{65860,65860,50},
{65861,65861,500},{65862,65862,5000},{65863,65863,50000},{65864,65864,5},
{65865,65865,10},{65866,65866,50},{65867,65867,100},{65868,65868,500},
{65869,65869,1000},{65870,65870,5000},{65871,65871,5},{65872,65872,10},
{65873,65873,50},{65874,65874,100},{65875,65875,500},{65876,65876,1000},
{65877,65877,10000},{65878,65878,50000},{65879,65879,10},{65880,65880,1},
{65881,65881,1},{65882,65883,1},{65884,65884,2},{65885,65885,2},
{65886,65886,2},{65887,65887,5},{65888,65888,10},{65889,65889,10},
{65890,65890,10},{65891,65891,10},{65892,65892,10},{65893,65893,30},
{65894,65894,50},{65895,65895,50},{65896,65896,50},{65897,65897,50},
{65898,65898,100},{65899,65899,300},{65900,65900,500},{65901,65901,500},
{65902,65902,500},{65903,65903,500},{65904,65904,500},{65905,65905,1000},
{65906,65906,5000},{65907,65907,5},{65908,65908,50},{65909,65912,-2},
{65930,65930,0},{65931,65931,-2},{66273,66282,1},{66283,66283,20},
{66284,66284,30},{66285,66285,40},{66286,66286,50},{66287,66287,60},
{66288,66288,70},{66289,66289,80},{66290,66290,90},{66291,66291,100},
{66292,66292,200},{66293,66293,300},{66294,66294,400},{66295,66295,500},
{66296,66296,600},{66297,66297,700},{66298,66298,800},{66299,66299,900},
{66336,66336,1},{66337,66337,5},{66338,66338,10},{66339,66339,50},
{66369,66369,90},{66378,66378,900},{66513,66514,1},{66515,66515,10},
{66516,66516,20},{66517,66517,100},{66720,66729,0},{67672,67674,1},
{67675,67675,10},{67676,67676,20},{67677,67677,100},{67678,67678,1000},
{67679,67679,10000},{67705,67709,1},{67710,67710,10},{67711,67711,20},
{67751,67754,1},{67755,67756,4},{67757,67757,10},{67758,67758,20},
{67759,67759,100},{67835,67835,1},{67836,67836,5},{67837,67837,10},
{67838,67838,20},{67839,67839,100},{67862,67862,1},{67863,67863,10},
{67864,67864,20},{67865,67865,100},{67866,67867,2},{68028,68029,-2},
{68032,68041,1},{68042,68042,20},{68043,68043,30},{68044,68044,40},
{68045,68045,50},{68046,68046,60},{68047,68047,70},{68050,68050,100},
{68051,68051,200},{68052,68052,300},{68053,68053,400},{68054,68054,500},
{68055,68055,600},{68056,68056,700},{68057,68057,800},{68058,68058,900},
{68059,68059,1000},{68060,68060,2000},{68061,68061,3000},{68062,68062,4000},
{68063,68063,5000},{68064,68064,6000},{68065,68065,7000},{68066,68066,8000},
{68067,68067,9000},{68068,68068,10000},{68069,68069,20000},
{68070,68070,30000},{68071,68071,40000},{68072,68072,50000},
{68073,68073,60000},{68074,68074,70000},{68075,68075,80000},
{68076,68076,90000},{68077,68077,100000},{68078,68078,200000},
{68079,68079,300000},{68080,68080,400000},{68081,68081,500000},
{68082,68082,600000},{68083,68083,700000},{68084,68084,800000},
{68085,68085,900000},{68086,68095,-2},{68160,68163,1},{68164,68164,10},
{68165,68165,20},{68166,68166,100},{68167,68167,1000},{68168,68168,-2},
{68221,68221,1},{68222,68222,50},{68253,68253,1},{68254,68254,10},
{68255,68255,20},{68331,68331,1},{68332,68332,5},{68333,68333,10},
{68334,68334,20},{68335,68335,100},{68440,68443,1},{68444,68444,10},
{68445,68445,20},{68446,68446,100},{68447,68447,1000},{68472,68475,1},
{68476,68476,10},{68477,68477,20},{68478,68478,100},{68479,68479,1000},
{68521,68524,1},{68525,68525,10},{68526,68526,20},{68527,68527,100},
{68858,68858,1},{68859,68859,5},{68860,68860,10},{68861,68861,50},
{68862,68862,100},{68863,68863,1000},{68912,68921,0},{69216,69225,1},
{69226,69226,20},{69227,69227,30},{69228,69228,40},{69229,69229,50},
{69230,69230,60},{69231,69231,70},{69232,69232,80},{69233,69233,90},
{69234,69234,100},{69235,69235,200},{69236,69236,300},{69237,69237,400},
{69238,69238,500},{69239,69239,600},{69240,69240,700},{69241,69241,800},
{69242,69242,900},{69243,69246,-2},{69405,69409,1},{69410,69410,10},
{69411,69411,20},{69412,69412,30},{69413,69413,100},{69414,69414,-2},
{69457,69457,1},{69458,69458,10},{69459,69459,20},{69460,69460,100},
{69573,69576,1},{69577,69577,10},{69578,69578,20},{69579,69579,100},
{69714,69723,1},{69724,69724,20},{69725,69725,30},{69726,69726,40},
{69727,69727,50},{69728,69728,60},{69729,69729,70},{69730,69730,80},
{69731,69731,90},{69732,69732,100},{69733,69733,1000},{69734,69743,0},
{69872,69881,0},{69942,69951,0},{70096,70105,0},{70113,70122,1},
{70123,70123,20},{70124,70124,30},{70125,70125,40},{70126,70126,50},
{70127,70127,60},{70128,70128,70},{70129,70129,80},{70130,70130,90},
{70131,70131,100},{70132,70132,1000},{70384,70393,0},{70736,70745,0},
{70864,70873,0},{71248,71257,0},{71360,71369,0},{71472,71482,0},
{71483,71483,20},{71904,71914,0},{71915,71915,20},{71916,71916,30},
{71917,71917,40},{71918,71918,50},{71919,71919,60},{71920,71920,70},
{71921,71921,80},{71922,71922,90},{72016,72025,0},{72784,72793,0},
{72794,72803,1},{72804,72804,20},{72805,72805,30},{72806,72806,40},
{72807,72807,50},{72808,72808,60},{72809,72809,70},{72810,72810,80},
{72811,72811,90},{72812,72812,100},{73040,73049,0},{73120,73129,0},
{73552,73561,0},{73664,73684,-2},{74752,74759,2},{74760,74766,3},
{74767,74772,4},{74773,74781,1},{74782,74786,1},{74787,74788,2},
{74789,74795,3},{74796,74798,1},{74799,74801,3},{74802,74802,216000},
{74803,74803,432000},{74804,74806,1},{74807,74809,3},{74810,74810,3},
{74811,74812,3},{74813,74813,4},{74814,74814,4},{74815,74815,4},
{74816,74817,6},{74818,74818,7},{74819,74820,7},{74821,74822,8},
{74823,74823,9},{74824,74824,9},{74825,74825,9},{74826,74830,2},
{74831,74834,1},{74835,74836,4},{74837,74837,5},{74838,74839,2},
{74840,74841,1},{74842,74854,-2},{74855,74855,40},{74856,74856,50},
{74857,74862,4},{92768,92777,0},{92864,92873,0},{93008,93017,0},
{93019,93019,10},{93020,93020,100},{93021,93021,10000},
{93022,93022,1000000},{93023,93023,100000000},{93024,93025,-2},
{93824,93843,0},{93844,93846,1},{119488,119507,0},{119520,119539,0},
{119648,119657,1},{119658,119658,20},{119659,119659,30},{119660,119660,40},
{119661,119661,50},{119662,119662,60},{119663,119663,70},{119664,119664,80},
{119665,119665,90},{119666,119670,1},{119671,119671,1},{119672,119672,5},
{120782,120791,0},{120792,120801,0},{120802,120811,0},{120812,120821,0},
{120822,120831,0},{123200,123209,0},{123632,123641,0},{124144,124153,0},
{125127,125135,1},{125264,125273,0},{126065,126074,1},{126075,126075,20},
{126076,126076,30},{126077,126077,40},{126078,126078,50},{126079,126079,60},
{126080,126080,70},{126081,126081,80},{126082,126082,90},
{126083,126083,100},{126084,126084,200},{126085,126085,300},
{126086,126086,400},{126087,126087,500},{126088,126088,600},
{126089,126089,700},{126090,126090,800},{126091,126091,900},
{126092,126092,1000},{126093,126093,2000},{126094,126094,3000},
{126095,126095,4000},{126096,126096,5000},{126097,126097,6000},
{126098,126098,7000},{126099,126099,8000},{126100,126100,9000},
{126101,126101,10000},{126102,126102,20000},{126103,126103,30000},
{126104,126104,40000},{126105,126105,50000},{126106,126106,60000},
{126107,126107,70000},{126108,126108,80000},{126109,126109,90000},
{126110,126110,100000},{126111,126111,200000},{126112,126112,100000},
{126113,126113,10000000},{126114,126114,20000000},{126115,126123,1},
{126125,126127,-2},{126129,126130,1},{126131,126131,10000},
{126132,126132,100000},{126209,126218,1},{126219,126219,20},
{126220,126220,30},{126221,126221,40},{126222,126222,50},{126223,126223,60},
{126224,126224,70},{126225,126225,80},{126226,126226,90},
{126227,126227,100},{126228,126228,200},{126229,126229,300},
{126230,126230,400},{126231,126231,500},{126232,126232,600},
{126233,126233,700},{126234,126234,800},{126235,126235,900},
{126236,126236,1000},{126237,126237,2000},{126238,126238,3000},
{126239,126239,4000},{126240,126240,5000},{126241,126241,6000},
{126242,126242,7000},{126243,126243,8000},{126244,126244,9000},
{126245,126245,10000},{126246,126246,20000},{126247,126247,30000},
{126248,126248,40000},{126249,126249,50000},{126250,126250,60000},
{126251,126251,70000},{126252,126252,80000},{126253,126253,90000},
{126255,126263,2},{126264,126264,400},{126265,126265,600},
{126266,126266,2000},{126267,126267,10000},{126268,126269,-2},
{127232,127232,0},{127233,127242,0},{127243,127243,0},{127244,127244,0},
{130032,130041,0},{194704,194704,9},
};
static const uint32_t uc_ident_ignorable[][2]={
{0,8},{14,27},{127,159},{173,173},{1536,1541},{1564,1564},{1757,1757},{1807,
1807},{2192,2193},{2274,2274},{6158,6158},{8203,8207},{8234,8238},{8288,
8292},{8294,8303},{65279,65279},{65529,65531},{69821,69821},{69837,69837},
{78896,78911},{113824,113827},{119155,119162},{917505,917505},{917536,
917631},
};
static int uc_in_ranges(const uint32_t (*r)[2],int n,uint32_t c){
 int lo=0,hi=n-1;
 while(lo<=hi){int mid=(lo+hi)/2;
  if(c<r[mid][0])hi=mid-1;else if(c>r[mid][1])lo=mid+1;else return 1;}
 return 0;}
static int uc_numeric_value(uint32_t c){
 int lo=0,hi=(int)(sizeof(uc_numeric)/sizeof(uc_numeric[0]))-1;
 while(lo<=hi){int mid=(lo+hi)/2;
  if(c<(uint32_t)uc_numeric[mid][0])hi=mid-1;
  else if(c>(uint32_t)uc_numeric[mid][1])lo=mid+1;
  else return uc_numeric[mid][2]<0?-2:
   uc_numeric[mid][2]+(int)(c-uc_numeric[mid][0]);}
 return -1;}
static int beq(volatile const uint8_t*p,const char*s,int n);
static int64_t call_ref_inner(Class*caller,uint16_t ref,int64_t*stack,int*sp,int kind){ int is_static=(kind==0);
 CP*r=&caller->cp[ref]; CP*cc=&caller->cp[r->a]; CP*nt=&caller->cp[r->b];
 const uint8_t*cname=caller->cp[cc->a].utf; uint16_t cnlen=caller->cp[cc->a].ulen;
 const uint8_t*mname=caller->cp[nt->a].utf; uint16_t mnlen=caller->cp[nt->a].ulen;
 const uint8_t*desc=caller->cp[nt->b].utf; uint16_t dlen=caller->cp[nt->b].ulen;
 int na=arg_count(desc,dlen);
 if(0&&cnlen>12&&eqs(cname,12,"netrexx/lang")){
  int64_t args[8]; int total=na+(is_static?0:1);
  for(int i=total-1;i>=0;i--)args[i]=stack[--(*sp)];
  if(eqs(mname,mnlen,"Say")){
   JString*j=(JString*)(uintptr_t)args[0];
   if(j)for(int i=0;i<j->len;i++)sputc(j->data[i]);
   sputc('\n'); return 1;
  }
  if(eqs(mname,mnlen,"toRexx"))return args[0];
  if(eqs(mname,mnlen,"<init>")){
   JString*j=(JString*)(uintptr_t)args[0];
   if(desc[1]=='C'){j->len=1;j->data[0]=(char)args[1];}
   else {char buf[24];int pos=0;fmt_int(buf,&pos,args[1],0);j->len=pos;for(int i=0;i<pos;i++)j->data[i]=buf[i];}
   return 0;
  }
  if(eqs(mname,mnlen,"OpCcblank")){
   JString*a=(JString*)(uintptr_t)args[0];
   JString*b=(JString*)(uintptr_t)args[2];
   temp_roots[temp_root_count++]=(int64_t)(uintptr_t)a;
   temp_roots[temp_root_count++]=(int64_t)(uintptr_t)b;
   JString*j=js_alloc(a->len+1+b->len);temp_root_count-=2;
   for(int i=0;i<a->len;i++)j->data[i]=a->data[i];
   j->data[a->len]=' ';
   for(int i=0;i<b->len;i++)j->data[a->len+1+i]=b->data[i];
   return (int64_t)(uintptr_t)j;
  }
  if(eqs(mname,mnlen,"date")){
   return (int64_t)(uintptr_t)rexx_date(
     na>0?(JString*)(uintptr_t)args[0]:0,
     na>1?(JString*)(uintptr_t)args[1]:0,
     na>2?(JString*)(uintptr_t)args[2]:0,
     na>3?(JString*)(uintptr_t)args[3]:0);
  }
  if(eqs(mname,mnlen,"time")){
   return (int64_t)(uintptr_t)rexx_time(na>0?(char)args[0]:'N');
  }
  finish(17);
 }

 if(kind==2){
  Object*recv=(Object*)(uintptr_t)stack[*sp-na-1];
  if(recv&&!is_jstring((int64_t)(uintptr_t)recv)&&recv->exc_nlen==6&&eqs(recv->exc_name,6,"lambda")){
   int64_t largs[64];int total=na+1;
   for(int i=total-1;i>=0;i--)largs[i]=stack[--(*sp)];
   JString*cn=(JString*)(uintptr_t)recv->f[0];
   JString*mn=(JString*)(uintptr_t)recv->f[1];
   JString*ds=(JString*)(uintptr_t)recv->f[2];
   int64_t*cap=(int64_t*)(uintptr_t)recv->f[3];
   Class*tc=find_class((const uint8_t*)cn->data,cn->len);
   Method*tm=tc?find_method(tc,(const uint8_t*)mn->data,mn->len,(const uint8_t*)ds->data,ds->len):0;
   if(!tm)finish(17);
   int64_t cargs[64];int ci=0;
   /* impl descriptor arg count: captured + SAM args; receiver for instance impl is first captured */
   for(int i=0;i<recv->f[4];i++)cargs[ci++]=cap[i];
   for(int i=1;i<total;i++)cargs[ci++]=largs[i];
   return invoke(tm,cargs,ci);
  }
 }
 if(eqs(cname,cnlen,"netrexx/lang/RexxStream")&&eqs(mname,mnlen,"pull")){
  /* dev43: pull reads the DOWN request line; no stdin on a networkless
     guest. Returns a real Rexx slot object when NetRexxR is aboard. */
  JString*req=make_string((const uint8_t*)reqbuf,reqlen);
  Class*rc=find_class((const uint8_t*)"netrexx/lang/Rexx",17);
  if(rc){Object*o=alloc(sizeof(Object));o->cls=rc;
   Method*init=find_method(rc,(const uint8_t*)"<init>",6,(const uint8_t*)"(Ljava/lang/String;)V",21);
   if(init){int64_t ca[2]={(int64_t)(uintptr_t)o,(int64_t)(uintptr_t)req};invoke(init,ca,2);}
   return (int64_t)(uintptr_t)o;}
  return (int64_t)(uintptr_t)req;
 }
 if(eqs(cname,cnlen,"netrexx/lang/RexxIO")&&eqs(mname,mnlen,"Say")){
  int64_t a=stack[--(*sp)];
  JString*j=(JString*)(uintptr_t)value_to_string(a);
  if(j)for(int i=0;i<j->len;i++)sputc(j->data[i]);
  sputc('\n');return 1;
 }
 /* dev61: org.netrexx.umi.UmiService, native in the guest (the slot
    source in proof61/umi is the API record; no Rexx adapter is
    injected). call(String,byte[]) and the String convenience. */
 if(eqs(cname,cnlen,"org/netrexx/umi/UmiService")&&eqs(mname,mnlen,"call")){
  int64_t a1=stack[--(*sp)]; int64_t a0=stack[--(*sp)];
  return svc_call((JString*)(uintptr_t)a0,a1,desc[19]=='L');
 }
 if(eqs(cname,cnlen,"org/netrexx/umi/UmiServiceException")&&
    (eqs(mname,mnlen,"getCode")||eqs(mname,mnlen,"code"))){
  int64_t recv2=stack[--(*sp)];
  return recv2?((Object*)(uintptr_t)recv2)->f[4]:0;
 }
 if(kind!=0&&*sp>na){ /* dev45: annotation proxy receiver */
  Object*recv=(Object*)(uintptr_t)stack[*sp-na-1];
  if(recv&&!is_jstring((int64_t)(uintptr_t)recv)&&recv->exc_nlen==10&&eqs(recv->exc_name,10,"annotation")){
   int total=na+1;int64_t args[8];
   for(int i=total-1;i>=0;i--)args[i]=stack[--(*sp)];
   if(eqs(mname,mnlen,"annotationType"))return recv->f[0];
   if(eqs(mname,mnlen,"getClass"))return recv->f[0];
   if(eqs(mname,mnlen,"equals"))return args[0]==args[1];
   if(eqs(mname,mnlen,"hashCode"))return (int64_t)(args[0]>>4);
   if(eqs(mname,mnlen,"toString")){
    JString*tn=class_name_of(recv->f[0]);
    JString*j=js_alloc(1+(tn?tn->len:0));j->data[0]='@';
    if(tn)for(int i=0;i<tn->len;i++)j->data[1+i]=tn->data[i];
    return (int64_t)(uintptr_t)j;}
   return ann_element(recv,mname,mnlen);}}
 if(cnlen>5&&(eqs(cname,5,"java/")||eqs(cname,6,"javax/"))){
  int64_t args[64];int total=na+(is_static?0:1);
  for(int i=total-1;i>=0;i--)args[i]=stack[--(*sp)];
  JString*recv=(JString*)(uintptr_t)(total?args[0]:0);
  if(eqs(cname,cnlen,"java/lang/Object")){
   if(eqs(mname,mnlen,"<init>"))return 0;
   /* dev43: dispatch on the receiver's real kind. Dev42 returned the
      literal "Object" for every toString and "java.lang.Object" for
      every getClass, which breaks any worker that asks. */
   if(eqs(mname,mnlen,"toString"))return value_to_string(args[0]);
   if(eqs(mname,mnlen,"equals")){
    if(args[0]==args[1])return 1;
    if(is_jstring(args[0])&&is_jstring(args[1]))
     return js_eq((JString*)(uintptr_t)args[0],(JString*)(uintptr_t)args[1]);
    return 0;}
   if(eqs(mname,mnlen,"hashCode")){
    if(is_jstring(args[0]))return js_hash((JString*)(uintptr_t)args[0]);
    return (int64_t)(args[0]>>4);}
   if(eqs(mname,mnlen,"getClass"))return class_obj(value_class_name(args[0]));
   if(eqs(mname,mnlen,"clone"))return args[0];
   if(eqs(mname,mnlen,"wait")){monitor_wait(args[0],na?args[1]:0);return 0;}
   if(eqs(mname,mnlen,"notify")){monitor_notify(args[0],0);return 0;}
   if(eqs(mname,mnlen,"notifyAll")){monitor_notify(args[0],1);return 0;}
  }
  if(eqs(cname,cnlen,"java/lang/String")){
   if(eqs(mname,mnlen,"<init>")){
    if(na==0){recv->len=0;return 0;}
    if(desc[1]=='['&&desc[2]=='C'){int64_t*a=(int64_t*)(uintptr_t)args[1];int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]-off:0);
     uint16_t*u=ubuf;if(n<0||n>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
     for(int i=0;i<n;i++)u[i]=a[off+i]&0xffff;js_set_from_units(recv,u,n);return 0;}
    if(desc[1]=='['&&desc[2]=='B'){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=0,n=a?a[-1]:0,kind=0;
     /* ([B) ([BII) ([BLjava/lang/String;) ([BIILjava/lang/String;) ([BLjava/nio/charset/Charset;)... */
     if(na>=3&&desc[3]=='I'){off=args[2];n=args[3];}
     if(na>=2){int64_t csarg=(na>=4)?args[4]:(desc[3]=='L'?args[2]:0);
      if(csarg){JString*cs=is_jstring(csarg)?(JString*)(uintptr_t)csarg:(JString*)(uintptr_t)value_to_string(csarg);
       kind=charset_kind(cs);if(kind<0){raise_named("java/io/UnsupportedEncodingException");return 0;}}}
     uint8_t*buf=(uint8_t*)cbuf2;if(n<0||n>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
     for(int i=0;i<n;i++)buf[i]=a[off+i]&0xff;
     JString*t=js_from_bytes(buf,n,kind);recv->len=t->len;for(int i=0;i<t->len;i++)recv->data[i]=t->data[i];return 0;}
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];int n=a?a[-1]:0;if(n<0||n>JS_MAX){sputs("JString bound exceeded\n");finish(17);}recv->len=n;for(int i=0;i<n;i++)recv->data[i]=(char)a[i];return 0;}
    JString*o=is_jstring(args[1])?(JString*)(uintptr_t)args[1]:(JString*)(uintptr_t)value_to_string(args[1]);
    if(o){recv->len=o->len;for(int i=0;i<o->len;i++)recv->data[i]=o->data[i];}return 0;
   }
   if(eqs(mname,mnlen,"length"))return js_u16len(recv);
   if(eqs(mname,mnlen,"isEmpty"))return recv->len==0;
   if(eqs(mname,mnlen,"charAt")){int n=js_units(recv,u16buf);
    if(args[1]<0||args[1]>=n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    return u16buf[args[1]];}
   if(eqs(mname,mnlen,"toCharArray")){int n=js_units(recv,u16buf);
    int64_t*a=alloc_typed_array(n,5,0);for(int i=0;i<n;i++)a[i]=u16buf[i];
    return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"getBytes")){
    int kind=0;
    if(na>=1){JString*cs=is_jstring(args[1])?(JString*)(uintptr_t)args[1]:(JString*)(uintptr_t)value_to_string(args[1]);
     kind=charset_kind(cs);if(kind<0){raise_named("java/io/UnsupportedEncodingException");return 0;}}
    int n=js_units(recv,u16buf);int64_t*a=alloc_typed_array(JS_MAX+8,8,0);int oi=0;
    if(kind==3){a[0]=0xfe;a[1]=0xff;oi=2;kind=1;}
    if(kind==1||kind==2){for(int i=0;i<n;i++){uint16_t u=u16buf[i];
      /* unpaired surrogate -> '?' per Java encoder */
      if(u>=0xd800&&u<=0xdfff&&!(u<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff)&&!(u>=0xdc00&&i>0&&u16buf[i-1]>=0xd800&&u16buf[i-1]<=0xdbff))u='?';
      a[oi++]=kind==1?(u>>8):(u&255);a[oi++]=kind==1?(u&255):(u>>8);}}
    else if(kind==4||kind==5){for(int i=0;i<n;i++)a[oi++]=u16buf[i]<(kind==4?256:128)?u16buf[i]:'?';}
    else {for(int i=0;i<recv->len;i++)a[oi++]=(uint8_t)recv->data[i];
     /* lone surrogates stored WTF-8 encode as '?' in strict UTF-8 */
     /* (rare path: re-encode from units) */
     int lone=0;for(int i=0;i<n;i++)if(u16buf[i]>=0xd800&&u16buf[i]<=0xdfff&&!(u16buf[i]<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00)&&!(u16buf[i]>=0xdc00&&i>0&&u16buf[i-1]>=0xd800&&u16buf[i-1]<=0xdbff))lone=1;
     if(lone){char*buf=cbuf1;oi=0;for(int i=0;i<n;i++){
       if(u16buf[i]>=0xd800&&u16buf[i]<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff){uint32_t cp=0x10000+(((uint32_t)u16buf[i]-0xd800)<<10)+(u16buf[i+1]-0xdc00);i++;oi+=u8_enc(buf+oi,cp);}
       else if(u16buf[i]>=0xd800&&u16buf[i]<=0xdfff)buf[oi++]='?';
       else oi+=u8_enc(buf+oi,u16buf[i]);}
      for(int i=0;i<oi;i++)a[i]=(uint8_t)buf[i];}}
    a[-1]=oi;return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"substring")){int n=js_units(recv,u16buf);
    int from=args[1],to=na>1?args[2]:n;
    if(from<0||to>n||from>to){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    return (int64_t)(uintptr_t)js_from_units(u16buf+from,to-from);}
   if(eqs(mname,mnlen,"subSequence")){int n=js_units(recv,u16buf);
    int from=args[1],to=args[2];if(from<0||to>n||from>to){raise_named("java/lang/IndexOutOfBoundsException");return 0;}
    return (int64_t)(uintptr_t)js_from_units(u16buf+from,to-from);}
   if(eqs(mname,mnlen,"equals"))return is_jstring(args[1])&&js_eq(recv,(JString*)(uintptr_t)args[1]);
   if(eqs(mname,mnlen,"equalsIgnoreCase"))return args[1]&&is_jstring(args[1])&&js_eq_icase(recv,(JString*)(uintptr_t)args[1]);
   if(eqs(mname,mnlen,"compareTo"))return js_compare(recv,(JString*)(uintptr_t)args[1],0);
   if(eqs(mname,mnlen,"compareToIgnoreCase"))return js_compare(recv,(JString*)(uintptr_t)args[1],1);
   if(eqs(mname,mnlen,"indexOf")||eqs(mname,mnlen,"lastIndexOf")){
    int last=eqs(mname,mnlen,"lastIndexOf");int n=js_units(recv,u16buf);
    if(desc[1]=='I'||desc[1]=='C'){int cp=args[1];
     if(cp>=0x10000){uint16_t hi=0xd800+((cp-0x10000)>>10),lo=0xdc00+((cp-0x10000)&1023);
      if(last){int from=na>1?args[2]:n-1;if(from>n-2)from=n-2;
       for(int i=from;i>=0;i--)if(u16buf[i]==hi&&u16buf[i+1]==lo)return i;return -1;}
      int from=na>1?args[2]:0;if(from<0)from=0;
      for(int i=from;i+1<n;i++)if(u16buf[i]==hi&&u16buf[i+1]==lo)return i;return -1;}
     if(last){int from=na>1?args[2]:n-1;if(from>=n)from=n-1;
      for(int i=from;i>=0;i--)if(u16buf[i]==cp)return i;return -1;}
     int from=na>1?args[2]:0;if(from<0)from=0;
     for(int i=from;i<n;i++)if(u16buf[i]==cp)return i;return -1;}
    JString*b=(JString*)(uintptr_t)args[1];uint16_t*ub=ubuf;int nb=js_units(b,ub);
    if(last){int start=na>1?args[2]:n-nb;if(start>n-nb)start=n-nb;
     for(int i=start;i>=0;i--){int ok=1;for(int k=0;k<nb;k++)if(u16buf[i+k]!=ub[k])ok=0;if(ok)return i;}
     return -1;}
    int from=na>1?args[2]:0;if(from<0)from=0;
    for(int i=from;i+nb<=n;i++){int ok=1;for(int k=0;k<nb;k++)if(u16buf[i+k]!=ub[k])ok=0;if(ok)return i;}
    return -1;
   }
   if(eqs(mname,mnlen,"codePointAt")){int n=js_units(recv,u16buf);int i=args[1];
    if(i<0||i>=n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    if(u16buf[i]>=0xd800&&u16buf[i]<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff)
     return 0x10000+(((int)u16buf[i]-0xd800)<<10)+(u16buf[i+1]-0xdc00);
    return u16buf[i];}
   if(eqs(mname,mnlen,"codePointBefore")){int n=js_units(recv,u16buf);int i=args[1];
    if(i<=0||i>n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    if(u16buf[i-1]>=0xdc00&&u16buf[i-1]<=0xdfff&&i>=2&&u16buf[i-2]>=0xd800&&u16buf[i-2]<=0xdbff)
     return 0x10000+(((int)u16buf[i-2]-0xd800)<<10)+(u16buf[i-1]-0xdc00);
    return u16buf[i-1];}
   if(eqs(mname,mnlen,"codePointCount")){int n=js_units(recv,u16buf);
    int from=args[1],to=args[2];if(from<0||to>n||from>to){raise_named("java/lang/IndexOutOfBoundsException");return 0;}
    int c=0;for(int i=from;i<to;i++){c++;
     if(u16buf[i]>=0xd800&&u16buf[i]<=0xdbff&&i+1<to&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff)i++;}
    return c;}
   if(eqs(mname,mnlen,"offsetByCodePoints")){int n=js_units(recv,u16buf);
    int idx=args[1],off=args[2];int i=idx;
    while(off>0&&i<n){i++;if(i<n&&u16buf[i-1]>=0xd800&&u16buf[i-1]<=0xdbff&&u16buf[i]>=0xdc00&&u16buf[i]<=0xdfff)i++;off--;}
    while(off<0&&i>0){i--;if(i>0&&u16buf[i]>=0xdc00&&u16buf[i]<=0xdfff&&u16buf[i-1]>=0xd800&&u16buf[i-1]<=0xdbff)i--;off++;}
    return i;}
   if(eqs(mname,mnlen,"hashCode"))return js_hash(recv);
   if(eqs(mname,mnlen,"startsWith")){JString*b=(JString*)(uintptr_t)args[1];int off=na>1?args[2]:0;
    int n=js_units(recv,u16buf);uint16_t*ub=ubuf;int nb=js_units(b,ub);
    if(off<0||off+nb>n)return 0;for(int i=0;i<nb;i++)if(u16buf[off+i]!=ub[i])return 0;return 1;}
   if(eqs(mname,mnlen,"endsWith")){JString*b=(JString*)(uintptr_t)args[1];
    int n=js_units(recv,u16buf);uint16_t*ub=ubuf;int nb=js_units(b,ub);
    if(nb>n)return 0;for(int i=0;i<nb;i++)if(u16buf[n-nb+i]!=ub[i])return 0;return 1;}
   if(eqs(mname,mnlen,"contains")){JString*b=is_jstring(args[1])?(JString*)(uintptr_t)args[1]:(JString*)(uintptr_t)value_to_string(args[1]);
    int n=js_units(recv,u16buf);uint16_t*ub=ubuf;int nb=js_units(b,ub);
    for(int i=0;i+nb<=n;i++){int ok=1;for(int k=0;k<nb;k++)if(u16buf[i+k]!=ub[k])ok=0;if(ok)return 1;}return 0;}
   if(eqs(mname,mnlen,"trim")||eqs(mname,mnlen,"strip")||eqs(mname,mnlen,"stripLeading")||eqs(mname,mnlen,"stripTrailing")){
    int n=js_units(recv,u16buf);int a=0,b=n;
    if(!eqs(mname,mnlen,"stripTrailing"))while(a<b&&u16buf[a]<=' ')a++;
    if(!eqs(mname,mnlen,"stripLeading"))while(b>a&&u16buf[b-1]<=' ')b--;
    return (int64_t)(uintptr_t)js_from_units(u16buf+a,b-a);}
   if(eqs(mname,mnlen,"isBlank")){int n=js_units(recv,u16buf);
    for(int i=0;i<n;i++)if(u16buf[i]>' ')return 0;return 1;}
   if(eqs(mname,mnlen,"toUpperCase")||eqs(mname,mnlen,"toLowerCase")){
    /* dev79: code-point-wise full case conversion (multi-char
       special casing from the JDK 21 table, final sigma context).
       Locale argument, if any, is not aboard: conversion is the
       locale-insensitive (ROOT) mapping. */
    int up=eqs(mname,mnlen,"toUpperCase");int n=js_units(recv,u16buf);
    uint16_t*out=obuf;int oi=0;
    for(int i=0;i<n;){
     uint32_t cp=u16buf[i];int adv=1;
     if(cp>=0xd800&&cp<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff){
      cp=0x10000+((cp-0xd800)<<10)+(u16buf[i+1]-0xdc00);adv=2;}
     uint32_t mapped[3];int mn=1;mapped[0]=up?cp_upper(cp):cp_lower(cp);
     const int32_t*full=up?cp_full_case(uc_full_upper,
       (int)(sizeof(uc_full_upper)/sizeof(uc_full_upper[0])),cp)
      :cp_full_case(uc_full_lower,
       (int)(sizeof(uc_full_lower)/sizeof(uc_full_lower[0])),cp);
     if(full){mn=full[1];for(int k=0;k<mn;k++)mapped[k]=(uint32_t)full[2+k];}
     if(!up&&cp==0x3a3){ /* final sigma: cased before, none after,
        skipping case-ignorable (approx: Mn/Me/Cf/Lm/Sk + quotes) */
      int before=0,after=0;
      for(int j=i-1;j>=0;){uint32_t b=u16buf[j];
       if(b>=0xdc00&&b<=0xdfff&&j>=1&&u16buf[j-1]>=0xd800&&u16buf[j-1]<=0xdbff){
        b=0x10000+((uint32_t)(u16buf[j-1]-0xd800)<<10)+(b-0xdc00);j-=2;}
       else j--;
       int t=uc_type(b);
       if(t==6||t==7||t==16||t==4||t==27||b==0x27||b==0x2019)continue;
       before=cp_upper(b)!=b||cp_lower(b)!=b;break;}
      for(int j=i+adv;j<n;){uint32_t b=u16buf[j];int ba=1;
       if(b>=0xd800&&b<=0xdbff&&j+1<n&&u16buf[j+1]>=0xdc00&&u16buf[j+1]<=0xdfff){
        b=0x10000+((b-0xd800)<<10)+(u16buf[j+1]-0xdc00);ba=2;}
       j+=ba;int t=uc_type(b);
       if(t==6||t==7||t==16||t==4||t==27||b==0x27||b==0x2019)continue;
       after=cp_upper(b)!=b||cp_lower(b)!=b;break;}
      mapped[0]=(before&&!after)?0x3c2:0x3c3;}
     for(int k=0;k<mn;k++){uint32_t m=mapped[k];
      if(m>=0x10000){if(oi+2>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
       out[oi++]=0xd800+((m-0x10000)>>10);out[oi++]=0xdc00+((m-0x10000)&1023);}
      else{if(oi+1>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
       out[oi++]=(uint16_t)m;}}
     i+=adv;}
    return (int64_t)(uintptr_t)js_from_units(out,oi);}
   if(eqs(mname,mnlen,"concat")){JString*b=(JString*)(uintptr_t)args[1];
    temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=args[1];
    JString*j=js_alloc(recv->len+(b?b->len:0));temp_root_count-=2;
    for(int i=0;i<recv->len;i++)j->data[i]=recv->data[i];
    if(b)for(int i=0;i<b->len;i++)j->data[recv->len+i]=b->data[i];
    return (int64_t)(uintptr_t)j;}
   if(eqs(mname,mnlen,"repeat")){int cnt=args[1];if(cnt<0){raise_named("java/lang/IllegalArgumentException");return 0;}
    char*buf=cbuf1;int oi=0;for(int k=0;k<cnt;k++)for(int i=0;i<recv->len;i++){
     if(oi>=JS_MAX){sputs("JString bound exceeded\n");finish(17);}buf[oi++]=recv->data[i];}
    return (int64_t)(uintptr_t)rexx_from_buf(buf,oi);}
   if(eqs(mname,mnlen,"replace")){
    if(desc[1]=='C'){int n=js_units(recv,u16buf);
     for(int i=0;i<n;i++)if(u16buf[i]==(args[1]&0xffff))u16buf[i]=args[2]&0xffff;
     return (int64_t)(uintptr_t)js_from_units(u16buf,n);}
    {JString*from=is_jstring(args[1])?(JString*)(uintptr_t)args[1]:(JString*)(uintptr_t)value_to_string(args[1]);
     JString*to=is_jstring(args[2])?(JString*)(uintptr_t)args[2]:(JString*)(uintptr_t)value_to_string(args[2]);
     if(!from||from->len==0)return args[0];
     char*out=cbuf1;int oi=0;
     for(int i=0;i<recv->len;){
      int hit=i+from->len<=recv->len;
      if(hit)for(int k=0;k<from->len;k++)if(recv->data[i+k]!=from->data[k])hit=0;
      if(hit){if(to)for(int k=0;k<to->len;k++){if(oi>=JS_MAX){sputs("JString bound exceeded\n");finish(17);}out[oi++]=to->data[k];}i+=from->len;}
      else {if(oi>=JS_MAX){sputs("JString bound exceeded\n");finish(17);}out[oi++]=recv->data[i++];}}
     return (int64_t)(uintptr_t)rexx_from_buf(out,oi);}}
   if(eqs(mname,mnlen,"valueOf")||eqs(mname,mnlen,"copyValueOf")){
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[0];
     int off=na>1?args[1]:0;int n=na>2?args[2]:(a?a[-1]-off:0);
     uint16_t*u=ubuf;if(n<0||n>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
     for(int i=0;i<n;i++)u[i]=a[off+i]&0xffff;
     return (int64_t)(uintptr_t)js_from_units(u,n);}
    if(desc[1]=='L')return args[0]?value_to_string(args[0]):(int64_t)(uintptr_t)js_from("null");
    if(desc[1]=='C'){uint16_t u[1]={(uint16_t)args[0]};return (int64_t)(uintptr_t)js_from_units(u,1);}
    if(desc[1]=='Z')return (int64_t)(uintptr_t)js_from(args[0]?"true":"false");
    return (int64_t)(uintptr_t)js_from_int(args[0]);}
   if(eqs(mname,mnlen,"join")){JString*delim=(JString*)(uintptr_t)args[0];
    int64_t*a=(int64_t*)(uintptr_t)args[1];char*out=cbuf2;int oi=0;
    /* varargs array or Iterable materialised as array by guest */
    int cnt=a?a[-1]:0;
    for(int e=0;e<cnt;e++){if(e&&delim)for(int i=0;i<delim->len&&oi<JS_MAX;i++)out[oi++]=delim->data[i];
     JString*j=is_jstring(a[e])?(JString*)(uintptr_t)a[e]:(JString*)(uintptr_t)value_to_string(a[e]);
     if(j)for(int i=0;i<j->len&&oi<JS_MAX;i++)out[oi++]=j->data[i];}
    return (int64_t)(uintptr_t)rexx_from_buf(out,oi);}
   if(eqs(mname,mnlen,"matches")){
    JString*pat=(JString*)(uintptr_t)args[1];
    re_prepare(pat,recv,0);
    int st,en;return re_search_from(0,&st,&en)&&st==0&&en==re_str_n;}
   if(eqs(mname,mnlen,"replaceAll")||eqs(mname,mnlen,"replaceFirst")){
    JString*pat=(JString*)(uintptr_t)args[1];
    JString*rep=(JString*)(uintptr_t)args[2];
    return (int64_t)(uintptr_t)re_replace(pat,recv,rep,0,
      eqs(mname,mnlen,"replaceFirst"));}
   if(eqs(mname,mnlen,"split")){
    JString*pat=(JString*)(uintptr_t)args[1];
    int limit=na>1?(int)args[2]:0;
    return re_split(pat,recv,0,limit);}
   if(eqs(mname,mnlen,"format")){
    JString*fmt=(JString*)(uintptr_t)args[0];
    int64_t*arr=na>1?(int64_t*)(uintptr_t)args[1]:0;
    int ai=0;char*out=cbuf2;int oi=0;
    for(int i=0;i<fmt->len&&oi<JS_MAX;i++){
     if(fmt->data[i]!='%'){out[oi++]=fmt->data[i];continue;}
     i++;if(i>=fmt->len)break;
     if(fmt->data[i]=='%'){out[oi++]='%';continue;}
     int zeropad=0,left=0;
     while(fmt->data[i]=='0'||fmt->data[i]=='-'){if(fmt->data[i]=='0')zeropad=1;else left=1;i++;}
     int width=0;while(fmt->data[i]>='0'&&fmt->data[i]<='9'){width=width*10+(fmt->data[i]-'0');i++;}
     int prec=-1;if(fmt->data[i]=='.'){i++;prec=0;while(fmt->data[i]>='0'&&fmt->data[i]<='9'){prec=prec*10+(fmt->data[i]-'0');i++;}}
     char conv=fmt->data[i];int64_t v=arr?arr[ai++]:0;
     char*tmp=cbuf3;int ti=0;int tunits=0;
     if(conv=='s'||conv=='S'){JString*j=is_jstring(v)?(JString*)(uintptr_t)v:(JString*)(uintptr_t)value_to_string(v);
      if(j){int un=js_units(j,u16buf);int lim=prec>=0&&prec<un?prec:un;
       JString*t=js_from_units(u16buf,lim);tunits=lim;
       for(int k=0;k<t->len&&ti<JS_MAX;k++)tmp[ti++]=t->data[k];}}
     else if(conv=='c'||conv=='C'){uint16_t u[2];int un=1;int64_t cp=unwrap_val(v);
      if(cp>=0x10000){u[0]=0xd800+((cp-0x10000)>>10);u[1]=0xdc00+((cp-0x10000)&1023);un=2;}
      else u[0]=cp;
      JString*t=js_from_units(u,un);tunits=un;for(int k=0;k<t->len;k++)tmp[ti++]=t->data[k];}
     else if(conv=='x'||conv=='X'){uint64_t uv=(uint64_t)unwrap_val(v);
      char hx[20];int hi=0;const char*dig=conv=='x'?"0123456789abcdef":"0123456789ABCDEF";
      if(!uv)hx[hi++]='0';while(uv){hx[hi++]=dig[uv&15];uv>>=4;}
      while(hi)tmp[ti++]=hx[--hi];tunits=ti;}
     else if(conv=='f'){double d;__builtin_memcpy(&d,&v,8);
      int64_t ip=(int64_t)d;char nb[24];int np=0;fmt_int(nb,&np,ip,0);
      for(int k=0;k<np;k++)tmp[ti++]=nb[k];tmp[ti++]='.';
      double frac=d-ip;if(frac<0)frac=-frac;
      int digits=prec>=0?prec:6;
      for(int k=0;k<digits;k++){frac*=10;int digit=(int)frac;tmp[ti++]='0'+digit;frac-=digit;}
      tunits=ti;}
     else {char nb[24];int np=0;fmt_int(nb,&np,unwrap_val(v),0);for(int k=0;k<np;k++)tmp[ti++]=nb[k];tunits=ti;}
     if(!left)for(int k=tunits;k<width&&oi<JS_MAX;k++)out[oi++]=zeropad?'0':' ';
     for(int k=0;k<ti&&oi<JS_MAX;k++)out[oi++]=tmp[k];
     if(left)for(int k=tunits;k<width&&oi<JS_MAX;k++)out[oi++]=' ';
    }
    return (int64_t)(uintptr_t)rexx_from_buf(out,oi);}
   if(eqs(mname,mnlen,"intern"))return args[0];
   if(eqs(mname,mnlen,"getChars")){int64_t*a=(int64_t*)(uintptr_t)args[3];
    int n=js_units(recv,u16buf);(void)n;
    for(int i=args[1];i<args[2];i++)a[args[4]+i-args[1]]=u16buf[i];return 0;}
   if(eqs(mname,mnlen,"toString"))return args[0];
  }
  if(eqs(cname,cnlen,"java/lang/StringBuilder")||eqs(cname,cnlen,"java/lang/StringBuffer")){
   /* dev49: indices/length in UTF-16 code units; storage UTF-8.
      Mutations rebuild via unit array (bounded JS_MAX bytes). */
   if(eqs(mname,mnlen,"<init>")){recv->len=0;
    if(na&&desc[1]=='L'){JString*o=is_jstring(args[1])?(JString*)(uintptr_t)args[1]:(JString*)(uintptr_t)value_to_string(args[1]);
     if(o){recv->len=o->len;for(int i=0;i<o->len;i++)recv->data[i]=o->data[i];}}
    return 0;}
   if(eqs(mname,mnlen,"append")||eqs(mname,mnlen,"appendCodePoint")){
    char*tmp=cbuf2;int tl=0;
    if(eqs(mname,mnlen,"appendCodePoint")){uint16_t u[2];int un=1;int64_t cp=args[1];
     if(cp>=0x10000){u[0]=0xd800+((cp-0x10000)>>10);u[1]=0xdc00+((cp-0x10000)&1023);un=2;}else u[0]=cp;
     JString*t=js_from_units(u,un);tl=t->len;for(int i=0;i<tl;i++)tmp[i]=t->data[i];}
    else if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]-off:0);
     uint16_t*u=ubuf;if(n<0||n>JS_MAX){sputs("JString bound exceeded\n");finish(17);}
     for(int i=0;i<n;i++)u[i]=a[off+i]&0xffff;
     JString*t=js_from_units(u,n);tl=t->len;for(int i=0;i<tl;i++)tmp[i]=t->data[i];}
    else if(desc[1]=='L'){JString*b=!args[1]?js_from("null"):is_jstring(args[1])?(JString*)(uintptr_t)args[1]
      :(JString*)(uintptr_t)value_to_string(args[1]);
     if(b){tl=b->len;for(int i=0;i<tl;i++)tmp[i]=b->data[i];}}
    else if(desc[1]=='Z'){const char*b=args[1]?"true":"false";
     for(int i=0;b[i];i++)tmp[tl++]=b[i];}
    else if(desc[1]=='C'){uint16_t u[1]={(uint16_t)args[1]};
     JString*t=js_from_units(u,1);tl=t->len;for(int i=0;i<tl;i++)tmp[i]=t->data[i];}
    else if(desc[1]=='D'||desc[1]=='F'){JString*b=(JString*)(uintptr_t)value_to_string(wrap_typed(args[1],"java.lang.Double"));
     tl=b->len;for(int i=0;i<tl;i++)tmp[i]=b->data[i];}
    else {JString*b=js_from_int(args[1]);tl=b->len;for(int i=0;i<tl;i++)tmp[i]=b->data[i];}
    if(recv->len+tl>JS_MAX||recv->len+tl>recv->cap){sputs("JString bound exceeded\n");finish(17);}
    for(int i=0;i<tl;i++)recv->data[recv->len++]=tmp[i];
    return args[0];}
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_slice(recv,0,recv->len);
   if(eqs(mname,mnlen,"length"))return js_u16len(recv);
   if(eqs(mname,mnlen,"capacity"))return js_u16len(recv)+16;
   if(eqs(mname,mnlen,"charAt")){int n=js_units(recv,u16buf);
    if(args[1]<0||args[1]>=n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    return u16buf[args[1]];}
   if(eqs(mname,mnlen,"codePointAt")){int n=js_units(recv,u16buf);int i=args[1];
    if(i<0||i>=n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    if(u16buf[i]>=0xd800&&u16buf[i]<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff)
     return 0x10000+(((int)u16buf[i]-0xd800)<<10)+(u16buf[i+1]-0xdc00);
    return u16buf[i];}
   if(eqs(mname,mnlen,"setCharAt")){int n=js_units(recv,u16buf);
    if(args[1]<0||args[1]>=n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    u16buf[args[1]]=args[2]&0xffff;js_set_from_units(recv,u16buf,n);return 0;}
   if(eqs(mname,mnlen,"setLength")){int n=js_units(recv,u16buf);int want=args[1];
    if(want<0){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    if(want<=n)js_set_from_units(recv,u16buf,want);
    else {for(int i=n;i<want;i++)u16buf[i]=0;js_set_from_units(recv,u16buf,want);}
    return 0;}
   if(eqs(mname,mnlen,"substring")||eqs(mname,mnlen,"subSequence")){
    int n=js_units(recv,u16buf);int from=args[1],to=na>1?args[2]:n;
    if(from<0||to>n||from>to){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    return (int64_t)(uintptr_t)js_from_units(u16buf+from,to-from);}
   if(eqs(mname,mnlen,"indexOf")||eqs(mname,mnlen,"lastIndexOf")){
    JString*b=(JString*)(uintptr_t)args[1];int n=js_units(recv,u16buf);
    uint16_t*ub=ubuf;int nb=js_units(b,ub);
    if(eqs(mname,mnlen,"lastIndexOf")){int start=na>1?args[2]:n-nb;if(start>n-nb)start=n-nb;
     for(int i=start;i>=0;i--){int ok=1;for(int k=0;k<nb;k++)if(u16buf[i+k]!=ub[k])ok=0;if(ok)return i;}
     return -1;}
    int from=na>1?args[2]:0;if(from<0)from=0;
    for(int i=from;i+nb<=n;i++){int ok=1;for(int k=0;k<nb;k++)if(u16buf[i+k]!=ub[k])ok=0;if(ok)return i;}
    return -1;}
   if(eqs(mname,mnlen,"insert")){
    int off=args[1];int n=js_units(recv,u16buf);
    uint16_t*ub=ubuf;int nb=0;
    if(desc[2]=='L'){JString*b=!args[2]?js_from("null"):is_jstring(args[2])?(JString*)(uintptr_t)args[2]:(JString*)(uintptr_t)value_to_string(args[2]);
     nb=js_units(b,ub);}
    else if(desc[2]=='['){int64_t*a=(int64_t*)(uintptr_t)args[2];
     int ao=na>2?args[3]:0;nb=na>3?args[4]:(a?a[-1]-ao:0);
     for(int i=0;i<nb;i++)ub[i]=a[ao+i]&0xffff;}
    else if(desc[2]=='Z'){JString*b=js_from(args[2]?"true":"false");nb=js_units(b,ub);}
    else if(desc[2]=='C'){ub[0]=args[2]&0xffff;nb=1;}
    else {JString*b=js_from_int(args[2]);nb=js_units(b,ub);}
    if(off<0||off>n){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    uint16_t*out=obuf;int oi=0;
    for(int i=0;i<off;i++)out[oi++]=u16buf[i];
    for(int i=0;i<nb;i++)out[oi++]=ub[i];
    for(int i=off;i<n;i++)out[oi++]=u16buf[i];
    js_set_from_units(recv,out,oi);return args[0];}
   if(eqs(mname,mnlen,"delete")||eqs(mname,mnlen,"deleteCharAt")){
    int n=js_units(recv,u16buf);int from=args[1];
    int to=eqs(mname,mnlen,"deleteCharAt")?from+1:args[2];
    if(from<0||from>n||from>to){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    if(to>n)to=n;
    uint16_t*out=obuf;int oi=0;
    for(int i=0;i<from;i++)out[oi++]=u16buf[i];
    for(int i=to;i<n;i++)out[oi++]=u16buf[i];
    js_set_from_units(recv,out,oi);return args[0];}
   if(eqs(mname,mnlen,"replace")){
    int n=js_units(recv,u16buf);int from=args[1],to=args[2];
    JString*b=(JString*)(uintptr_t)args[3];
    uint16_t*ub=ubuf;int nb=js_units(b,ub);
    if(from<0||from>n||from>to){raise_named("java/lang/StringIndexOutOfBoundsException");return 0;}
    if(to>n)to=n;
    uint16_t*out=obuf;int oi=0;
    for(int i=0;i<from;i++)out[oi++]=u16buf[i];
    for(int i=0;i<nb;i++)out[oi++]=ub[i];
    for(int i=to;i<n;i++)out[oi++]=u16buf[i];
    js_set_from_units(recv,out,oi);return args[0];}
   if(eqs(mname,mnlen,"reverse")){
    /* Java: surrogate pairs stay intact */
    int n=js_units(recv,u16buf);uint16_t*out=obuf;int oi=0;
    for(int i=n-1;i>=0;i--){
     if(u16buf[i]>=0xdc00&&u16buf[i]<=0xdfff&&i>0&&u16buf[i-1]>=0xd800&&u16buf[i-1]<=0xdbff){
      out[oi++]=u16buf[i-1];out[oi++]=u16buf[i];i--;}
     else out[oi++]=u16buf[i];}
    js_set_from_units(recv,out,oi);return args[0];}
   if(eqs(mname,mnlen,"getChars")){int64_t*a=(int64_t*)(uintptr_t)args[3];
    js_units(recv,u16buf);
    for(int i=args[1];i<args[2];i++)a[args[4]+i-args[1]]=u16buf[i];return 0;}
   if(eqs(mname,mnlen,"ensureCapacity")||eqs(mname,mnlen,"trimToSize"))return 0;
  }
  if(eqs(cname,cnlen,"java/lang/System")){
   if(eqs(mname,mnlen,"nanoTime")){
    uint32_t lo,hi;__asm__ volatile("rdtsc":"=a"(lo),"=d"(hi));
    return (int64_t)(((uint64_t)hi<<32|lo)/3);}
   if(eqs(mname,mnlen,"currentTimeMillis")){
    int y,mo,d,h,mi,se;rtc_now(&y,&mo,&d,&h,&mi,&se);
    int64_t days=days_from_civil(y,mo,d)-days_from_civil(1970,1,1);
    return ((days*24+h)*3600+mi*60+se)*1000;}
   if(eqs(mname,mnlen,"getProperty")){
    JString*k=(JString*)(uintptr_t)args[0];
    if(k&&js_eq(k,js_from("microedition.configuration")))return (int64_t)(uintptr_t)js_from("CLDC-1.1");
    if(k&&js_eq(k,js_from("microedition.profiles")))return (int64_t)(uintptr_t)js_from("MEEP-8.0");
    if(k&&js_eq(k,js_from("microedition.platform")))return (int64_t)(uintptr_t)js_from("qemu-umi");
    if(k&&js_eq(k,js_from("java.version")))return (int64_t)(uintptr_t)js_from("1.8");
    if(k&&js_eq(k,js_from("file.separator")))return (int64_t)(uintptr_t)js_from("/");
    if(k&&js_eq(k,js_from("line.separator")))return (int64_t)(uintptr_t)js_from("\n");
    return na>1?args[1]:0;}
   if(eqs(mname,mnlen,"arraycopy")){
    int64_t*src=(int64_t*)(uintptr_t)args[0];int64_t*dst=(int64_t*)(uintptr_t)args[2];
    for(int i=0;i<args[4];i++)dst[args[3]+i]=src[args[1]+i];return 0;}
   if(eqs(mname,mnlen,"exit"))finish(16);
   if(eqs(mname,mnlen,"console"))return 0;
   if(eqs(mname,mnlen,"lineSeparator"))return (int64_t)(uintptr_t)js_from("\n");
   if(eqs(mname,mnlen,"getenv"))return 0;
   if(eqs(mname,mnlen,"setOut")||eqs(mname,mnlen,"setErr")||eqs(mname,mnlen,"setIn"))return 0;
  }
  if(eqs(cname,cnlen,"java/io/PrintStream")||eqs(cname,cnlen,"java/io/PrintWriter")){
   if(eqs(mname,mnlen,"println")||eqs(mname,mnlen,"print")){
    if(na){if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];if(a)for(int i=0;i<a[-1];i++)sputc((char)a[i]);}
     else if(desc[1]=='L')print_value(args[1],desc);
     else if(desc[1]=='C')sputc((char)args[1]);
     else if(desc[1]=='Z')sputs(args[1]?"true":"false");
     else sputi(args[1]);}
    if(eqs(mname,mnlen,"println"))sputc('\n');
    return 0;}
   if(eqs(mname,mnlen,"write")){if(na==1)sputc((char)args[1]);return 0;}
   if(eqs(mname,mnlen,"flush")||eqs(mname,mnlen,"close"))return 0;
   if(eqs(mname,mnlen,"<init>"))return 0;
   if(eqs(mname,mnlen,"printf")||eqs(mname,mnlen,"format"))return args[0];
  }
  if(eqs(cname,cnlen,"java/lang/Math")||eqs(cname,cnlen,"java/lang/StrictMath")){
   if(eqs(mname,mnlen,"abs"))return args[0]<0?-args[0]:args[0];
   if(eqs(mname,mnlen,"max"))return args[0]>args[1]?args[0]:args[1];
   if(eqs(mname,mnlen,"min"))return args[0]<args[1]?args[0]:args[1];
   if(eqs(mname,mnlen,"pow")){double a,b;__builtin_memcpy(&a,&args[0],8);__builtin_memcpy(&b,&args[1],8);
    double r=1;int n=(int)b;if(n>=0)for(int i=0;i<n;i++)r*=a;else for(int i=0;i<-n;i++)r/=a;
    int64_t out;__builtin_memcpy(&out,&r,8);return out;}
   if(eqs(mname,mnlen,"sqrt")){double a;__builtin_memcpy(&a,&args[0],8);
    double r=a;for(int i=0;i<60;i++)r=(r+a/r)/2;int64_t out;__builtin_memcpy(&out,&r,8);return out;}
   if(eqs(mname,mnlen,"floor")||eqs(mname,mnlen,"ceil")||eqs(mname,mnlen,"round")){
    double a;__builtin_memcpy(&a,&args[0],8);int64_t v=(int64_t)a;
    if(eqs(mname,mnlen,"round"))return a-v>=0.5?v+1:v;
    double r=eqs(mname,mnlen,"floor")?(a<v?v-1:v):(a>v?v+1:v);
    int64_t out;__builtin_memcpy(&out,&r,8);return out;}
   if(eqs(mname,mnlen,"random")){double r=0.5;int64_t out;__builtin_memcpy(&out,&r,8);return out;}
  }
  if(eqs(cname,cnlen,"java/lang/Number")){
   int64_t out;if(number_method(args[0],mname,mnlen,&out))return out;
  }
  if(eqs(cname,cnlen,"java/lang/Integer")||eqs(cname,cnlen,"java/lang/Long")||
     eqs(cname,cnlen,"java/lang/Short")||eqs(cname,cnlen,"java/lang/Byte")){
   if(eqs(mname,mnlen,"parseInt")||eqs(mname,mnlen,"parseLong")||eqs(mname,mnlen,"parseShort")||eqs(mname,mnlen,"parseByte")){
    JString*j=(JString*)(uintptr_t)args[0];
    if(na>1&&args[1]!=10){int64_t v=0;int i=0,neg=0;
     if(i<j->len&&j->data[i]=='-'){neg=1;i++;}
     for(;i<j->len;i++){char c=j->data[i];int d=c>='0'&&c<='9'?c-'0':c>='a'&&c<='z'?c-'a'+10:c>='A'&&c<='Z'?c-'A'+10:-1;
      if(d<0||d>=args[1]){raise_named("java/lang/NumberFormatException");return 0;}
      v=v*args[1]+d;}
     return neg?-v:v;}
    return js_parse_int(j);}
   if(eqs(mname,mnlen,"valueOf")){JString*tn=dotted_of(cname,cnlen);
    return wrap_typed(desc[1]=='L'?js_parse_int((JString*)(uintptr_t)args[0]):args[0],
      name_is(tn,"java.lang.Long")?"java.lang.Long":name_is(tn,"java.lang.Short")?"java.lang.Short":
      name_is(tn,"java.lang.Byte")?"java.lang.Byte":"java.lang.Integer");}
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_from_int(unwrap_val(args[0]));
   {int64_t out;if(number_method(args[0],mname,mnlen,&out))return out;} /* dev64 */
   if(eqs(mname,mnlen,"<init>")){Object*o=(Object*)(uintptr_t)args[0];
    o->exc_name=(const uint8_t*)"wrapper";o->exc_nlen=7;
    o->f[1]=(int64_t)(uintptr_t)dotted_of(cname,cnlen);
    o->f[0]=desc[1]=='L'?js_parse_int((JString*)(uintptr_t)args[1]):args[1];return 0;}
   if(eqs(mname,mnlen,"compare")){int64_t a=unwrap_val(args[0]),b=unwrap_val(args[1]);return a<b?-1:a>b?1:0;}
   if(eqs(mname,mnlen,"compareTo")){int64_t a=unwrap_val(args[0]),b=unwrap_val(args[1]);return a<b?-1:a>b?1:0;}
   if(eqs(mname,mnlen,"equals"))return unwrap_val(args[0])==unwrap_val(args[1]);
   if(eqs(mname,mnlen,"hashCode"))return (int32_t)unwrap_val(args[0]);
   if(eqs(mname,mnlen,"toHexString")||eqs(mname,mnlen,"toOctalString")||eqs(mname,mnlen,"toBinaryString")){
    uint64_t uv=(uint64_t)unwrap_val(args[0]);
    int base=eqs(mname,mnlen,"toHexString")?16:eqs(mname,mnlen,"toOctalString")?8:2;
    if(eqs(cname,cnlen,"java/lang/Integer"))uv&=0xffffffffULL;
    char hx[70];int hi=0;const char*dig="0123456789abcdef";
    if(!uv)hx[hi++]='0';while(uv){hx[hi++]=dig[uv%base];uv/=base;}
    char out[70];int oi=0;while(hi)out[oi++]=hx[--hi];
    return (int64_t)(uintptr_t)rexx_from_buf(out,oi);}
  }
  if(eqs(cname,cnlen,"java/lang/Double")||eqs(cname,cnlen,"java/lang/Float")){
   if(eqs(mname,mnlen,"valueOf")){
    int64_t raw=args[0];
    if(desc[1]=='L'){JString*j=(JString*)(uintptr_t)args[0];double d=0;int i=0,neg=0;
     if(j&&i<j->len&&j->data[i]=='-'){neg=1;i++;}
     for(;j&&i<j->len&&j->data[i]>='0'&&j->data[i]<='9';i++)d=d*10+(j->data[i]-'0');
     if(j&&i<j->len&&j->data[i]=='.'){double scale=0.1;i++;
      for(;i<j->len&&j->data[i]>='0'&&j->data[i]<='9';i++){d+=(j->data[i]-'0')*scale;scale/=10;}}
     if(neg)d=-d;
     if(eqs(cname,cnlen,"java/lang/Float")){float f=(float)d;int32_t b;__builtin_memcpy(&b,&f,4);raw=b;}
     else __builtin_memcpy(&raw,&d,8);}
    return wrap_typed(raw,eqs(cname,cnlen,"java/lang/Float")?"java.lang.Float":"java.lang.Double");}
   {int64_t out;if(number_method(args[0],mname,mnlen,&out))return out;} /* dev64 */
   if(eqs(mname,mnlen,"toString")){
    double d;int64_t v=unwrap_val(args[0]);__builtin_memcpy(&d,&v,8);
    char buf[40];int bp=0;fmt_int(buf,&bp,(int64_t)d,0);buf[bp++]='.';
    double frac=d-(int64_t)d;if(frac<0)frac=-frac;
    int any=0;for(int k=0;k<6;k++){frac*=10;int digit=(int)frac;buf[bp++]='0'+digit;if(digit)any=1;frac-=digit;}
    while(bp>2&&buf[bp-1]=='0')bp--;
    if(buf[bp-1]=='.')buf[bp++]='0';
    return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
   if(eqs(mname,mnlen,"parseDouble")||eqs(mname,mnlen,"parseFloat")){
    JString*j=(JString*)(uintptr_t)args[0];double d=0;int i=0,neg=0;
    if(j&&i<j->len&&j->data[i]=='-'){neg=1;i++;}
    for(;j&&i<j->len&&j->data[i]>='0'&&j->data[i]<='9';i++)d=d*10+(j->data[i]-'0');
    if(j&&i<j->len&&j->data[i]=='.'){double scale=0.1;i++;
     for(;i<j->len&&j->data[i]>='0'&&j->data[i]<='9';i++){d+=(j->data[i]-'0')*scale;scale/=10;}}
    if(neg)d=-d;int64_t out;__builtin_memcpy(&out,&d,8);return out;}
   if(eqs(mname,mnlen,"parseDouble")||eqs(mname,mnlen,"parseFloat")){double r=js_parse_int((JString*)(uintptr_t)args[0]);int64_t o;__builtin_memcpy(&o,&r,8);return o;}
   if(eqs(mname,mnlen,"<init>")){Object*o=(Object*)(uintptr_t)args[0];
    o->exc_name=(const uint8_t*)"wrapper";o->exc_nlen=7;
    o->f[1]=(int64_t)(uintptr_t)js_from(eqs(cname,cnlen,"java/lang/Float")?"java.lang.Float":"java.lang.Double");
    o->f[0]=desc[1]=='L'?0:args[1];return 0;} /* dev64: was storing nothing */
   if(eqs(mname,mnlen,"isNaN")||eqs(mname,mnlen,"isInfinite")){
    /* dev64: Float bits are float bits, static and instance */
    double a;
    if(eqs(cname,cnlen,"java/lang/Float")){
     int32_t b=(int32_t)(desc[1]==')'?unwrap_val(args[0]):args[0]);float f;
     __builtin_memcpy(&f,&b,4);a=f;}
    else{int64_t uv=desc[1]==')'?unwrap_val(args[0]):args[0];
     __builtin_memcpy(&a,&uv,8);}
    if(eqs(mname,mnlen,"isNaN"))return a!=a;
    return a>1.7976931348623157e308||a<-1.7976931348623157e308;}
  }
  if(eqs(cname,cnlen,"java/lang/Boolean")){
   if(eqs(mname,mnlen,"valueOf"))return wrap_typed(desc[1]=='L'?js_eq((JString*)(uintptr_t)args[0],js_from("true")):args[0],"java.lang.Boolean");
   if(eqs(mname,mnlen,"booleanValue"))return unwrap_val(args[0]);
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_from(unwrap_val(args[0])?"true":"false");
   if(eqs(mname,mnlen,"parseBoolean"))return js_eq((JString*)(uintptr_t)args[0],js_from("true"));
   if(eqs(mname,mnlen,"<init>"))return 0;
  }
  if(eqs(cname,cnlen,"java/lang/Character")){
   int64_t cp=is_static?args[0]:unwrap_val(args[0]);
   /* dev77: real Unicode 15 classification (was crude ranges;
      getType answered 9 for everything, isLetterOrDigit was
      cp>=0xc0, isWhitespace included NBSP and missed 0x1c-0x1f) */
   if(eqs(mname,mnlen,"getType"))return uc_type((uint32_t)cp);
   if(eqs(mname,mnlen,"isDigit"))return uc_cat((uint32_t)cp)==8;
   if(eqs(mname,mnlen,"isLetter")){int c=uc_cat((uint32_t)cp);return c>=0&&c<=4;}
   if(eqs(mname,mnlen,"isLetterOrDigit")){int c=uc_cat((uint32_t)cp);
    return (c>=0&&c<=4)||c==8;}
   if(eqs(mname,mnlen,"isAlphabetic")){int c=uc_cat((uint32_t)cp);
    return (c>=0&&c<=4)||c==9||uc_in_ranges(uc_other_alpha,
     sizeof(uc_other_alpha)/sizeof(uc_other_alpha[0]),(uint32_t)cp);}
   if(eqs(mname,mnlen,"isSpaceChar")){int c=uc_cat((uint32_t)cp);
    return c>=22&&c<=24;}
   if(eqs(mname,mnlen,"isWhitespace"))
    return (cp>=9&&cp<=13)||(cp>=0x1c&&cp<=0x1f)||cp==' '
     ||cp==0x1680||(cp>=0x2000&&cp<=0x2006)||(cp>=0x2008&&cp<=0x200a)
     ||cp==0x2028||cp==0x2029||cp==0x205f||cp==0x3000;
   if(eqs(mname,mnlen,"isUpperCase"))return uc_cat((uint32_t)cp)==0
    ||uc_in_ranges(uc_other_upper,
     sizeof(uc_other_upper)/sizeof(uc_other_upper[0]),(uint32_t)cp);
   if(eqs(mname,mnlen,"isLowerCase"))return uc_cat((uint32_t)cp)==1
    ||uc_in_ranges(uc_other_lower,
     sizeof(uc_other_lower)/sizeof(uc_other_lower[0]),(uint32_t)cp);
   if(eqs(mname,mnlen,"isTitleCase"))return uc_cat((uint32_t)cp)==2;
   if(eqs(mname,mnlen,"isISOControl"))
    return (cp>=0&&cp<=0x1f)||(cp>=0x7f&&cp<=0x9f);
   if(eqs(mname,mnlen,"isDefined"))return uc_cat((uint32_t)cp)>=0;
   if(eqs(mname,mnlen,"isJavaIdentifierStart")){int c=uc_cat((uint32_t)cp);
    return (c>=0&&c<=4)||c==9||c==19||cp=='$'||cp=='_'
     ||cp==8255||cp==8256||cp==8276||cp==65075||cp==65076
     ||cp==65101||cp==65102||cp==65103||cp==65343;}
   if(eqs(mname,mnlen,"isJavaIdentifierPart")){int c=uc_cat((uint32_t)cp);
    return (c>=0&&c<=4)||c==9||c==19||cp=='$'||cp=='_'||c==8
     ||c==5||c==6||c==11||uc_in_ranges(uc_ident_ignorable,
     sizeof(uc_ident_ignorable)/sizeof(uc_ident_ignorable[0]),(uint32_t)cp)
     ||cp==8255||cp==8256||cp==8276||cp==65075||cp==65076
     ||cp==65101||cp==65102||cp==65103||cp==65343;}
   if(eqs(mname,mnlen,"getNumericValue"))
    return uc_numeric_value((uint32_t)cp);
   if(eqs(mname,mnlen,"toTitleCase"))
    return (cp<0||cp>0x10ffff)?cp:(int64_t)cp_title((uint32_t)cp);
   if(eqs(mname,mnlen,"toUpperCase"))
    return (cp<0||cp>0x10ffff)?cp:(int64_t)cp_upper((uint32_t)cp);
   if(eqs(mname,mnlen,"toLowerCase"))
    return (cp<0||cp>0x10ffff)?cp:(int64_t)cp_lower((uint32_t)cp);
   if(eqs(mname,mnlen,"valueOf"))return wrap_typed(args[0]&0xffff,"java.lang.Character");
   if(eqs(mname,mnlen,"charValue"))return unwrap_val(args[0])&0xffff;
   if(eqs(mname,mnlen,"toString")){uint16_t u[2];int un=1;
    if(cp>=0x10000){u[0]=0xd800+((cp-0x10000)>>10);u[1]=0xdc00+((cp-0x10000)&1023);un=2;}else u[0]=cp;
    return (int64_t)(uintptr_t)js_from_units(u,un);}
   if(eqs(mname,mnlen,"toChars")){uint16_t u[2];int un=1;
    if(cp>=0x10000){u[0]=0xd800+((cp-0x10000)>>10);u[1]=0xdc00+((cp-0x10000)&1023);un=2;}else u[0]=cp;
    if(na>1){int64_t*a=(int64_t*)(uintptr_t)args[1];for(int i=0;i<un;i++)a[args[2]+i]=u[i];return un;}
    int64_t*a=alloc_typed_array(un,5,0); /* dev67: char[] */
    for(int i=0;i<un;i++)a[i]=u[i];return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"charCount"))return cp>=0x10000?2:1;
   if(eqs(mname,mnlen,"isSupplementaryCodePoint"))return cp>=0x10000&&cp<=0x10ffff;
   if(eqs(mname,mnlen,"isSurrogate"))return cp>=0xd800&&cp<=0xdfff;
   if(eqs(mname,mnlen,"isHighSurrogate"))return cp>=0xd800&&cp<=0xdbff;
   if(eqs(mname,mnlen,"isLowSurrogate"))return cp>=0xdc00&&cp<=0xdfff;
   if(eqs(mname,mnlen,"codePointAt")){JString*j=(JString*)(uintptr_t)args[0];int n=js_units(j,u16buf);int i=args[1];
    if(i<0||i>=n){raise_named("java/lang/IndexOutOfBoundsException");return 0;}
    if(u16buf[i]>=0xd800&&u16buf[i]<=0xdbff&&i+1<n&&u16buf[i+1]>=0xdc00&&u16buf[i+1]<=0xdfff)
     return 0x10000+(((int)u16buf[i]-0xd800)<<10)+(u16buf[i+1]-0xdc00);
    return u16buf[i];}
   if(eqs(mname,mnlen,"<init>"))return 0;
   if(eqs(mname,mnlen,"digit")){ /* dev77: Nd values + fullwidth */
    int64_t c=args[0],radix=args[1];int r=-1;
    if(radix>=2&&radix<=36){
     if(uc_cat((uint32_t)c)==8)r=uc_numeric_value((uint32_t)c);
     else if(c>='a'&&c<='z')r=(int)c-'a'+10;
     else if(c>='A'&&c<='Z')r=(int)c-'A'+10;
     else if(c>=0xff41&&c<=0xff5a)r=(int)c-0xff41+10;
     else if(c>=0xff21&&c<=0xff3a)r=(int)c-0xff21+10;}
    return r>=0&&r<radix?r:-1;}
   if(eqs(mname,mnlen,"forDigit")){ /* dev77: JDK validation */
    if(args[0]<0||args[1]<2||args[1]>36||args[0]>=args[1])return 0;
    return args[0]<10?'0'+args[0]:'a'+args[0]-10;}
   if(eqs(mname,mnlen,"hashCode"))return cp&0xffff;
   if(eqs(mname,mnlen,"compare"))return (int)(args[0]&0xffff)-(int)(args[1]&0xffff);
   if(eqs(mname,mnlen,"compareTo"))return (int)(unwrap_val(args[0])&0xffff)-(int)(unwrap_val(args[1])&0xffff);
   if(eqs(mname,mnlen,"equals"))return (unwrap_val(args[0])&0xffff)==(unwrap_val(args[1])&0xffff);
  }
  if(eqs(cname,cnlen,"java/lang/reflect/Modifier")){
   int mod=(int)args[0];
   if(eqs(mname,mnlen,"isStatic"))return (mod&8)!=0;
   if(eqs(mname,mnlen,"isPublic"))return (mod&1)!=0;
   if(eqs(mname,mnlen,"isPrivate"))return (mod&2)!=0;
   if(eqs(mname,mnlen,"isProtected"))return (mod&4)!=0;
   if(eqs(mname,mnlen,"isFinal"))return (mod&16)!=0;
   if(eqs(mname,mnlen,"isAbstract"))return (mod&1024)!=0;
   if(eqs(mname,mnlen,"isSynchronized"))return (mod&32)!=0;
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_from(mod&8?"public static":"public");
  }
  if(eqs(cname,cnlen,"java/lang/reflect/Method")||eqs(cname,cnlen,"java/lang/reflect/Constructor")){
   Object*mo=(Object*)(uintptr_t)args[0];
   JString*cn=class_name_of(mo->f[0]);
   if(eqs(mname,mnlen,"getName"))return mo->f[1];
   if(eqs(mname,mnlen,"getModifiers"))return mo->f[3];
   if(eqs(mname,mnlen,"isAnnotationPresent")||eqs(mname,mnlen,"getAnnotation")||
      eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations")){
    JString*sl=cn?slashed_of(cn):0;
    Class*dc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    JString*mn=(JString*)(uintptr_t)mo->f[1];
    JString*ds=(JString*)(uintptr_t)mo->f[2];
    Method*tm=dc?find_method(dc,(const uint8_t*)mn->data,mn->len,
      ds?(const uint8_t*)ds->data:0,ds?ds->len:0):0;
    if(eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations"))
     return ann_array(dc,tm?tm->ann:0,tm?tm->ann_count:0);
    JString*want=class_name_of(args[1]);
    const uint8_t*found=tm?ann_find(dc,tm->ann,tm->ann_count,want):0;
    if(eqs(mname,mnlen,"isAnnotationPresent"))return found!=0;
    return found?ann_obj(dc,found):0;}
   if(eqs(mname,mnlen,"getParameterAnnotations")){
    /* dev46: Annotation[][] from RuntimeVisibleParameterAnnotations;
       no attribute = one empty array per parameter, as on a JVM. */
    JString*sl=cn?slashed_of(cn):0;
    Class*dc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    JString*mn=(JString*)(uintptr_t)mo->f[1];
    JString*ds=(JString*)(uintptr_t)mo->f[2];
    Method*tm=dc?find_method(dc,(const uint8_t*)mn->data,mn->len,
      ds?(const uint8_t*)ds->data:0,ds?ds->len:0):0;
    int np=ds?arg_count((const uint8_t*)ds->data,ds->len):0;
    /* dev67: Annotation[][] outer array typed too */
    int64_t*outer=alloc_ref_array(np,
     "[Ljava/lang/annotation/Annotation;");
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)outer;
    const uint8_t*q=tm?tm->param_ann:0;
    int stored=q?q[0]:0; if(q)q++;
    for(int i=0;i<np;i++){
     if(q&&i<stored){int cnt=rd16(q);
      /* ann_array expects count word then annotations: q is that */
      outer[i]=ann_array(dc,q,cnt);
      q+=2; for(int k=0;k<cnt;k++)q=ann_next(q);}
     else outer[i]=ann_array(dc,0,0);}
    temp_root_count--;
    return (int64_t)(uintptr_t)outer;}
   if(eqs(mname,mnlen,"setAccessible"))return 0;
   if(eqs(mname,mnlen,"getDeclaringClass"))return class_obj(cn);
   if(eqs(mname,mnlen,"getParameterTypes")||eqs(mname,mnlen,"getReturnType")){
    JString*ds=(JString*)(uintptr_t)mo->f[2];
    /* parse descriptor types into dotted names */
    const char*prim="ZBCDFIJSV";
    const char*primn[]={"boolean","byte","char","double","float","int","long","short","void"};
    int want_ret=eqs(mname,mnlen,"getReturnType");
    /* dev67: Class[] typed */
    int64_t*arr=alloc_ref_array(32,"Ljava/lang/Class;");int cnt=0;
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
    int i=1;
    if(want_ret){while(ds->data[i]!=')')i++;i++;}
    while(i<ds->len&&ds->data[i]!=')'){
     char tn[160];int ti=0;
     while(ds->data[i]=='['){tn[ti++]='[';i++;}
     if(ds->data[i]=='L'){i++;while(ds->data[i]!=';')tn[ti++]=ds->data[i]=='.'?'.':ds->data[i]==47?'.':ds->data[i],i++;i++;}
     else{int pi=0;while(prim[pi]&&prim[pi]!=ds->data[i])pi++;
      const char*pn=primn[pi<9?pi:8];while(*pn)tn[ti++]=*pn++;i++;}
     tn[ti]=0;
     JString*nm=js_from(tn);
     if(want_ret){temp_root_count--;return class_obj(nm);}
     arr[cnt++]=class_obj(nm);
     if(cnt>=32)break;
    }
    temp_root_count--;arr[-1]=cnt;
    return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"invoke")||eqs(mname,mnlen,"newInstance")){
    /* args are popped off the frame stack: root them across allocs */
    temp_roots[temp_root_count++]=args[0];
    temp_roots[temp_root_count++]=na>=1?args[1]:0;
    temp_roots[temp_root_count++]=na>=2?args[2]:0;
    int is_ctor=eqs(cname,cnlen,"java/lang/reflect/Constructor");
    JString*mn=is_ctor?js_from("<init>"):(JString*)(uintptr_t)mo->f[1];
    JString*ds=(JString*)(uintptr_t)mo->f[2];
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    if(!tc){raise_named("java/lang/ClassNotFoundException");temp_root_count-=3;return 0;}
    Method*tm=0;
    for(Class*c=tc;c&&!tm;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
     tm=find_method(c,(const uint8_t*)mn->data,mn->len,
       ds?(const uint8_t*)ds->data:0,ds?ds->len:0);
    if(!tm){raise_named("java/lang/NoSuchMethodException");temp_root_count-=3;return 0;}
    int64_t*arr=0;
    if(is_ctor)arr=na?(int64_t*)(uintptr_t)args[1]:0;
    else arr=na>1?(int64_t*)(uintptr_t)args[2]:0;
    int tn=arg_count(tm->desc,tm->dlen);
    int64_t cargs[32];int ci=0;
    int is_static=(tm->access&8)!=0;
    Object*newobj=0;
    if(is_ctor){newobj=alloc(sizeof(Object));newobj->cls=tc;cargs[ci++]=(int64_t)(uintptr_t)newobj;}
    else if(!is_static)cargs[ci++]=args[1];
    /* unwrap wrappers where the parameter is primitive */
    {int ai=0;for(int i=1;i<tm->dlen&&tm->desc[i]!=')'&&ai<tn;i++){
      char pt=tm->desc[i];
      if(pt=='L'){while(tm->desc[i]!=';')i++;}
      else if(pt=='['){while(tm->desc[i]=='[')i++;if(tm->desc[i]=='L')while(tm->desc[i]!=';')i++;}
      int64_t v=arr?arr[ai]:0;
      if(pt!='L'&&pt!='[')v=unwrap_val(v);
      cargs[ci++]=v;ai++;}}
    gc_inhibit--;int64_t r=invoke(tm,cargs,ci);gc_inhibit++;
    if(pending_exc&&!is_ctor){
     Object*cause=(Object*)pending_exc;pending_exc=0;
     Object*ite=alloc(sizeof(Object));
     ite->exc_name=(const uint8_t*)"java/lang/reflect/InvocationTargetException";
     ite->exc_nlen=43;ite->f[1]=(int64_t)(uintptr_t)cause;
     pending_exc=ite;temp_root_count-=3;return 0;}
    if(is_ctor){temp_root_count-=3;return (int64_t)(uintptr_t)newobj;}
    /* wrap a primitive result */
    {int i=0;while(tm->desc[i]!=')')i++;char rt=tm->desc[i+1];
     int64_t wr=r;int wrapped=1;
     if(rt=='V')wr=0;
     else if(rt=='I')wr=wrap_typed((int32_t)r,"java.lang.Integer");
     else if(rt=='J')wr=wrap_typed(r,"java.lang.Long");
     else if(rt=='Z')wr=wrap_typed(r!=0,"java.lang.Boolean");
     else if(rt=='C')wr=wrap_typed(r&0xffff,"java.lang.Character");
     else if(rt=='B')wr=wrap_typed((int8_t)r,"java.lang.Byte");
     else if(rt=='S')wr=wrap_typed((int16_t)r,"java.lang.Short");
     else if(rt=='D')wr=wrap_typed(r,"java.lang.Double");
     else if(rt=='F')wr=wrap_typed(r,"java.lang.Float");
     else wrapped=0;
     temp_root_count-=3;
     return wrapped?wr:r;}}
   if(eqs(mname,mnlen,"toString"))return value_to_string(args[0]);
  }
  if(eqs(cname,cnlen,"java/lang/reflect/Field")){
   Object*fo=(Object*)(uintptr_t)args[0];
   JString*cn=class_name_of(fo->f[0]);JString*fn=(JString*)(uintptr_t)fo->f[1];
   JString*sl=cn?slashed_of(cn):0;
   Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
   if(eqs(mname,mnlen,"getName"))return fo->f[1];
   if(eqs(mname,mnlen,"getModifiers"))return fo->f[3];
   if(eqs(mname,mnlen,"setAccessible"))return 0;
   if(eqs(mname,mnlen,"getDeclaringClass"))return class_obj(cn);
   if(!tc)return 0;
   if(eqs(mname,mnlen,"isAnnotationPresent")||eqs(mname,mnlen,"getAnnotation")||
      eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations")||
      eqs(mname,mnlen,"getType")){
    for(Class*c=tc;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
     for(int i=0;i<c->field_count;i++)
      if(eq(c->fields[i].name,c->fields[i].nlen,(uint8_t*)fn->data,fn->len)){
       Field*f=&c->fields[i];
       if(eqs(mname,mnlen,"getType")){
        const uint8_t*d=f->desc;int n=f->dlen;
        JString*tn=(n>2&&d[0]=='L'&&d[n-1]==';')?dotted_of(d+1,n-2):dotted_of(d,n);
        return class_obj(tn);}
       if(eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations"))
        return ann_array(c,f->ann,f->ann_count);
       JString*want=class_name_of(args[1]);
       const uint8_t*found=ann_find(c,f->ann,f->ann_count,want);
       if(eqs(mname,mnlen,"isAnnotationPresent"))return found!=0;
       return found?ann_obj(c,found):0;}
    if(eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations"))
     return ann_array(tc,0,0);
    return 0;}
   for(Class*c=tc;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
    for(int i=0;i<c->field_count;i++)
     if(eq(c->fields[i].name,c->fields[i].nlen,(uint8_t*)fn->data,fn->len)){
      int off=c->fields[i].offset;
      if(eqs(mname,mnlen,"get")||eqs(mname,mnlen,"getInt")||eqs(mname,mnlen,"getLong")||
         eqs(mname,mnlen,"getBoolean")||eqs(mname,mnlen,"getDouble"))
       return args[1]?((Object*)(uintptr_t)args[1])->f[off]:c->static_values[off];
      if(eqs(mname,mnlen,"set")||eqs(mname,mnlen,"setInt")||eqs(mname,mnlen,"setLong")||
         eqs(mname,mnlen,"setBoolean")||eqs(mname,mnlen,"setDouble")){
       if(args[1])((Object*)(uintptr_t)args[1])->f[off]=args[2];
       else c->static_values[off]=args[2];
       return 0;}
     }
   return 0;
  }
  if(eqs(cname,cnlen,"java/lang/Class")){
   JString*cn=class_name_of(args[0]);
   if(eqs(mname,mnlen,"forName")){
    JString*nm=(JString*)(uintptr_t)args[0];
    JString*sl=slashed_of(nm);
    Class*tc=find_class((const uint8_t*)sl->data,sl->len);
    static const char*known[]={"java.lang.String","java.lang.Object","java.lang.Integer",
     "java.lang.Long","java.lang.Double","java.lang.Float","java.lang.Boolean",
     "java.lang.Character","java.lang.Byte","java.lang.Short","java.lang.Number",
     "java.math.BigInteger","java.math.BigDecimal","java.util.ArrayList",
     "java.util.HashMap","java.lang.StringBuilder","java.lang.Class",0};
    int ok=tc!=0;
    for(int i=0;known[i]&&!ok;i++)if(name_is(nm,known[i]))ok=1;
    if(!ok){Object*e=alloc(sizeof(Object));
     e->exc_name=(const uint8_t*)"java/lang/ClassNotFoundException";e->exc_nlen=32;
     e->f[0]=args[0];pending_exc=e;return 0;}
    return class_obj(nm);}
   if(eqs(mname,mnlen,"getName"))return cn?(int64_t)(uintptr_t)cn:args[0];
   if(eqs(mname,mnlen,"getSimpleName")){
    if(!cn)return args[0];int i=cn->len-1;while(i>0&&cn->data[i]!='.')i--;
    return (int64_t)(uintptr_t)js_slice(cn,cn->data[i]=='.'?i+1:0,cn->len);}
   if(eqs(mname,mnlen,"toString")){
    if(!cn)return (int64_t)(uintptr_t)js_from("class java.lang.Object");
    JString*j=js_alloc(6+cn->len);const char*pre="class ";
    for(int i=0;i<6;i++)j->data[i]=pre[i];
    for(int i=0;i<cn->len;i++)j->data[6+i]=cn->data[i];
    return (int64_t)(uintptr_t)j;}
   if(eqs(mname,mnlen,"isInstance"))return is_instance_of(cn,args[1]);
   if(eqs(mname,mnlen,"isAssignableFrom")){
    JString*other=class_name_of(args[1]);
    if(!cn||!other)return 0;
    if(js_eq(cn,other)||name_is(cn,"java.lang.Object"))return 1;
    JString*sl=slashed_of(other);Class*tc=find_class((const uint8_t*)sl->data,sl->len);
    if(tc){JString*csl=slashed_of(cn);
     for(Class*c=tc;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0){
      if(eq(c->name,c->nlen,(const uint8_t*)csl->data,csl->len))return 1;
      for(int i=0;i<c->iface_count;i++)
       if(eq(c->iface_names[i],c->iface_nlens[i],(const uint8_t*)csl->data,csl->len))return 1;}
     if(tc->super_name&&eq(tc->super_name,tc->super_nlen,(const uint8_t*)csl->data,csl->len))return 1;}
    return 0;}
   if(eqs(mname,mnlen,"isArray"))return cn&&cn->len&&cn->data[0]=='[';
   if(eqs(mname,mnlen,"getComponentType")){ /* dev64 */
    if(!cn||!cn->len||cn->data[0]!='[')return 0;
    const uint8_t*d=(const uint8_t*)cn->data+1;int n=cn->len-1;
    if(n==1){const char*pn=d[0]=='Z'?"boolean":d[0]=='B'?"byte":d[0]=='C'?"char":
      d[0]=='S'?"short":d[0]=='I'?"int":d[0]=='J'?"long":d[0]=='F'?"float":"double";
     return class_obj(js_from(pn));}
    if(n>2&&d[0]=='L'&&d[n-1]==';')return class_obj(dotted_of(d+1,n-2));
    return class_obj(make_string(d,n));}
   if(eqs(mname,mnlen,"isPrimitive")){
    static const char*pr[]={"boolean","byte","char","double","float","int","long","short","void",0};
    for(int i=0;pr[i];i++)if(name_is(cn,pr[i]))return 1;return 0;}
   if(eqs(mname,mnlen,"getMethods")||eqs(mname,mnlen,"getDeclaredMethods")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    /* dev67: Method[] typed */
    int64_t*arr=alloc_ref_array(512,"Ljava/lang/reflect/Method;");
    int cnt=0;
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
    /* dev44: getDeclaredMethods means declared in this class only
       (dev43 walked superclasses, so "declared" lied -- Marc's
       imported-worker admission rule depends on the distinction);
       getMethods still walks, public only. */
    if(tc)for(Class*c=tc;c;c=eqs(mname,mnlen,"getDeclaredMethods")?0:(c->super_name?find_class(c->super_name,c->super_nlen):0))
     for(int i=0;i<c->method_count&&cnt<512;i++){
      Method*mm=&c->methods[i];
      if(eqs(mm->name,mm->nlen,"<init>")||eqs(mm->name,mm->nlen,"<clinit>"))continue;
      if(eqs(mname,mnlen,"getMethods")&&!(mm->access&1))continue;
      Object*mo=alloc(sizeof(Object));
      temp_roots[temp_root_count++]=(int64_t)(uintptr_t)mo;
      mo->f[0]=class_obj(dotted_of(c->name,c->nlen));
      mo->f[1]=(int64_t)(uintptr_t)make_string(mm->name,mm->nlen);
      mo->f[2]=(int64_t)(uintptr_t)make_string(mm->desc,mm->dlen);
      mo->f[3]=mm->access;
      temp_root_count--;
      arr[cnt++]=(int64_t)(uintptr_t)mo;}
    temp_root_count--;arr[-1]=cnt;
    return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"getMethod")||eqs(mname,mnlen,"getDeclaredMethod")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    JString*mn=(JString*)(uintptr_t)args[1];
    int64_t*ptypes=na>1?(int64_t*)(uintptr_t)args[2]:0;
    int want=ptypes?ptypes[-1]:0;
    if(tc)for(Class*c=tc;c;c=eqs(mname,mnlen,"getDeclaredMethod")?0:(c->super_name?find_class(c->super_name,c->super_nlen):0))
     for(int i=0;i<c->method_count;i++){
      Method*mm=&c->methods[i];
      if(!eq(mm->name,mm->nlen,(const uint8_t*)mn->data,mn->len))continue;
      if(arg_count(mm->desc,mm->dlen)!=want)continue;
      Object*mo=alloc(sizeof(Object));
      temp_roots[temp_root_count++]=(int64_t)(uintptr_t)mo;
      mo->f[0]=class_obj(dotted_of(c->name,c->nlen));
      mo->f[1]=args[1];
      mo->f[2]=(int64_t)(uintptr_t)make_string(mm->desc,mm->dlen);
      mo->f[3]=mm->access;
      temp_root_count--;
      return (int64_t)(uintptr_t)mo;}
    raise_named("java/lang/NoSuchMethodException");return 0;}
   if(eqs(mname,mnlen,"getDeclaredConstructor")||eqs(mname,mnlen,"getConstructor")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    int64_t*ptypes=na?(int64_t*)(uintptr_t)args[1]:0;
    int want=ptypes?ptypes[-1]:0;
    if(tc)for(int i=0;i<tc->method_count;i++){
     Method*mm=&tc->methods[i];
     if(!eqs(mm->name,mm->nlen,"<init>"))continue;
     if(arg_count(mm->desc,mm->dlen)!=want)continue;
     Object*mo=alloc(sizeof(Object));
     temp_roots[temp_root_count++]=(int64_t)(uintptr_t)mo;
     mo->f[0]=class_obj(cn);mo->f[1]=(int64_t)(uintptr_t)js_from("<init>");
     mo->f[2]=(int64_t)(uintptr_t)make_string(mm->desc,mm->dlen);
     mo->f[3]=mm->access;
     temp_root_count--;
     return (int64_t)(uintptr_t)mo;}
    raise_named("java/lang/NoSuchMethodException");return 0;}
   if(eqs(mname,mnlen,"getField")||eqs(mname,mnlen,"getDeclaredField")||
      eqs(mname,mnlen,"getDeclaredFields")||eqs(mname,mnlen,"getFields")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    int list=eqs(mname,mnlen,"getDeclaredFields")||eqs(mname,mnlen,"getFields");
    int64_t*arr=0;int cnt=0;
    /* dev67: Field[] typed */
    if(list){arr=alloc_ref_array(512,"Ljava/lang/reflect/Field;");
     temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;}
    if(tc)for(Class*c=tc;c;c=(eqs(mname,mnlen,"getDeclaredField")||
        eqs(mname,mnlen,"getDeclaredFields"))?0:
        (c->super_name?find_class(c->super_name,c->super_nlen):0))
     for(int i=0;i<c->field_count;i++){
      Field*f=&c->fields[i];
      if(list){
       if(eqs(mname,mnlen,"getFields")&&!(f->access&1))continue;
       if(cnt>=512)break;}
      else{
       JString*fn=(JString*)(uintptr_t)args[1];
       if(!eq(f->name,f->nlen,(uint8_t*)fn->data,fn->len))continue;
       if(eqs(mname,mnlen,"getField")&&!(f->access&1))continue;}
      Object*mo=alloc(sizeof(Object));
      temp_roots[temp_root_count++]=(int64_t)(uintptr_t)mo;
      mo->f[0]=class_obj(dotted_of(c->name,c->nlen));
      mo->f[1]=(int64_t)(uintptr_t)make_string(f->name,f->nlen);
      mo->f[3]=f->access;
      temp_root_count--;
      if(list)arr[cnt++]=(int64_t)(uintptr_t)mo;
      else return (int64_t)(uintptr_t)mo;}
    if(list){temp_root_count--;arr[-1]=cnt;
     return (int64_t)(uintptr_t)arr;}
    /* dev46: a field that does not exist is NoSuchFieldException,
       not a fabricated Field object (dev45 and earlier). Slot
       classes only; a native class field still fabricates, since
       the guest has no field table for it. */
    if(tc){raise_named("java/lang/NoSuchFieldException");return 0;}
    Object*mo=alloc(sizeof(Object));
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)mo;
    mo->f[0]=class_obj(cn);mo->f[1]=args[1];temp_root_count--;
    return (int64_t)(uintptr_t)mo;}
   if(eqs(mname,mnlen,"isEnum")||eqs(mname,mnlen,"getEnumConstants")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    if(eqs(mname,mnlen,"isEnum"))return tc&&(tc->access&0x4000)!=0;
    if(!tc||!(tc->access&0x4000))return 0;
    run_clinit(tc);
    /* dev67: E[] typed with the enum class itself as component */
    JString*comp=js_alloc(tc->nlen+2);comp->data[0]='L';
    for(int i=0;i<tc->nlen;i++)comp->data[1+i]=tc->name[i];
    comp->data[tc->nlen+1]=';';
    int64_t*arr=alloc_ref_array_js(128,comp);int cnt=0;
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
    for(int i=0;i<tc->field_count&&cnt<128;i++)
     if(tc->fields[i].access&0x4000)
      arr[cnt++]=tc->static_values[tc->fields[i].offset];
    temp_root_count--;arr[-1]=cnt;
    return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"newInstance")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    if(!tc){raise_named("java/lang/ClassNotFoundException");return 0;}
    Object*obj=alloc(sizeof(Object));obj->cls=tc;
    Method*init=find_method(tc,(const uint8_t*)"<init>",6,(const uint8_t*)"()V",3);
    if(init){int64_t ca[1]={(int64_t)(uintptr_t)obj};invoke(init,ca,1);}
    return (int64_t)(uintptr_t)obj;}
   if(eqs(mname,mnlen,"isAnnotationPresent")||eqs(mname,mnlen,"getAnnotation")||
      eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations")||
      eqs(mname,mnlen,"isAnnotation")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    if(eqs(mname,mnlen,"isAnnotation"))return tc&&(tc->access&0x2000)!=0;
    if(eqs(mname,mnlen,"getAnnotations")||eqs(mname,mnlen,"getDeclaredAnnotations"))
     return ann_array(tc,tc?tc->ann:0,tc?tc->ann_count:0);
    JString*want=class_name_of(args[1]);
    const uint8_t*found=tc?ann_find(tc,tc->ann,tc->ann_count,want):0;
    if(eqs(mname,mnlen,"isAnnotationPresent"))return found!=0;
    return found?ann_obj(tc,found):0;}
   if(eqs(mname,mnlen,"getClassLoader"))return 0;
   if(eqs(mname,mnlen,"getSuperclass")){
    JString*sl=cn?slashed_of(cn):0;
    Class*tc=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    if(tc&&tc->super_name)return class_obj(dotted_of(tc->super_name,tc->super_nlen));
    return 0;}
  }
  if(eqs(cname,cnlen,"java/lang/Enum")){
   /* dev46: Enum.<init> stores nothing (name/ordinal are recovered
      from the enum class's static fields, which is also what makes
      an annotation enum element the identical constant). */
   if(eqs(mname,mnlen,"<init>"))return 0;
   if(eqs(mname,mnlen,"valueOf")&&na>=2){
    JString*tn=class_name_of(args[0]);
    JString*sl=tn?slashed_of(tn):0;
    Class*ec=sl?find_class((const uint8_t*)sl->data,sl->len):0;
    JString*wn=(JString*)(uintptr_t)args[1];
    if(ec&&wn){run_clinit(ec);
     for(int i=0;i<ec->field_count;i++)
      if((ec->fields[i].access&0x4000)&&
         eq(ec->fields[i].name,ec->fields[i].nlen,(uint8_t*)wn->data,wn->len))
       return ec->static_values[ec->fields[i].offset];}
    raise_named("java/lang/IllegalArgumentException");return 0;}
   Object*o=(Object*)(uintptr_t)args[0];
   if(o&&o->cls&&(eqs(mname,mnlen,"name")||eqs(mname,mnlen,"toString")||
      eqs(mname,mnlen,"ordinal"))){
    int ord=0;
    for(int i=0;i<o->cls->field_count;i++){
     if(!(o->cls->fields[i].access&0x4000))continue;
     if(o->cls->static_values[o->cls->fields[i].offset]==args[0]){
      if(eqs(mname,mnlen,"ordinal"))return ord;
      return (int64_t)(uintptr_t)make_string(o->cls->fields[i].name,
        o->cls->fields[i].nlen);}
     ord++;}
    return eqs(mname,mnlen,"ordinal")?-1:(int64_t)(uintptr_t)js_from("");}
   if(eqs(mname,mnlen,"getDeclaringClass")&&o&&o->cls)
    return class_obj(dotted_of(o->cls->name,o->cls->nlen));
  }
  if(eqs(cname,cnlen,"java/lang/StackTraceElement")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){
    o->exc_name=(const uint8_t*)"stacktraceelement";o->exc_nlen=17;
    o->f[0]=args[1];o->f[1]=args[2];o->f[2]=args[3];o->f[3]=args[4];
    return 0;}
   if(eqs(mname,mnlen,"getClassName"))return o->f[0];
   if(eqs(mname,mnlen,"getMethodName"))return o->f[1];
   if(eqs(mname,mnlen,"getFileName"))return o->f[2];
   if(eqs(mname,mnlen,"getLineNumber"))return o->f[3];
   if(eqs(mname,mnlen,"isNativeMethod"))return o->f[3]==-2;
   if(eqs(mname,mnlen,"toString"))
    return (int64_t)(uintptr_t)ste_to_string(o);
   if(eqs(mname,mnlen,"equals")){
    Object*b=(Object*)(uintptr_t)args[1];
    if(!b)return 0;
    return o->f[3]==b->f[3]&&
      js_eq((JString*)(uintptr_t)o->f[0],(JString*)(uintptr_t)b->f[0])&&
      js_eq((JString*)(uintptr_t)o->f[1],(JString*)(uintptr_t)b->f[1])&&
      ((o->f[2]==0&&b->f[2]==0)||
       (o->f[2]&&b->f[2]&&js_eq((JString*)(uintptr_t)o->f[2],
                                 (JString*)(uintptr_t)b->f[2])));}
   if(eqs(mname,mnlen,"hashCode"))return (int64_t)(args[0]>>4);
  }
  if(!eqs(cname,cnlen,"java/lang/Thread")&&
     (eqs(cname,cnlen,"java/lang/Throwable")||eqs(cname,cnlen,"java/lang/Exception")||
     eqs(cname,cnlen,"java/lang/RuntimeException")||eqs(cname,cnlen,"java/lang/Error")||
     eqs(mname,mnlen,"getMessage")||eqs(mname,mnlen,"getCause")||
     eqs(mname,mnlen,"getStackTrace")||eqs(mname,mnlen,"setStackTrace")||
     eqs(mname,mnlen,"fillInStackTrace")||eqs(mname,mnlen,"printStackTrace")||
     eqs(mname,mnlen,"addSuppressed")||eqs(mname,mnlen,"getSuppressed")||
     eqs(mname,mnlen,"getLocalizedMessage")||eqs(mname,mnlen,"initCause"))){
   /* dev43: also catches getMessage/getCause invoked through a concrete
      exception class (NoSuchMethodException, InvocationTargetException),
      which dev42 left unresolved. Message in f0, cause in f1. */
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){
    if(na>=1&&desc[1]=='L')o->f[0]=args[1];
    if(na>=2)o->f[1]=args[2];
    capture_trace(o,1); /* dev59 */
    return 0;}
   if(eqs(mname,mnlen,"toString"))return value_to_string(args[0]);
   {int handled;int64_t r=throwable_method(o,mname,mnlen,args,na,&handled);
    if(handled)return r;}
  }
  if(eqs(cname,cnlen,"java/io/File")||eqs(cname,cnlen,"java/nio/file/Path")||
     eqs(cname,cnlen,"java/nio/file/Paths")||eqs(cname,cnlen,"java/nio/file/Files")){
   /* dev43: no filesystem on a networkless guest. The one readable
      "file" is the DOWN request line, whatever path names it -- that is
      Marc's customerfile-step3-request.jsonl branch. Writes fail loud
      by returning nothing the caller can mistake for success: write
      raises IOException. */
   if(eqs(mname,mnlen,"<init>")){Object*o=(Object*)(uintptr_t)args[0];
    o->f[0]=na?args[1]:0;return 0;}
   if(eqs(mname,mnlen,"toPath")||eqs(mname,mnlen,"get"))return is_static?args[0]:args[0];
   if(eqs(mname,mnlen,"readAllBytes")){
    int64_t*a=alloc_typed_array(reqlen,8,0); /* dev67: byte[] */
    for(int i=0;i<reqlen;i++)a[i]=(int8_t)reqbuf[i];
    return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"readAllLines")){
    Object*o=alloc(sizeof(Object));o->f[0]=1;
    int64_t*vals=alloc(2*8);vals[0]=1;
    vals[1]=(int64_t)(uintptr_t)make_string((const uint8_t*)reqbuf,reqlen);
    o->f[2]=(int64_t)(uintptr_t)(vals+1);
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"write")||eqs(mname,mnlen,"createFile")||eqs(mname,mnlen,"delete")){
    raise_named("java/io/IOException");return 0;}
   if(eqs(mname,mnlen,"exists"))return reqlen>0;
   if(eqs(mname,mnlen,"getName")||eqs(mname,mnlen,"getPath")||eqs(mname,mnlen,"toString")){
    Object*o=(Object*)(uintptr_t)args[0];
    return o->f[0]?o->f[0]:(int64_t)(uintptr_t)js_from("request");}
  }
  if(eqs(cname,cnlen,"java/util/Calendar")||eqs(cname,cnlen,"java/util/GregorianCalendar")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"getInstance")||eqs(mname,mnlen,"<init>")){
    if(is_static){o=alloc(sizeof(Object));}
    int y,mo,d,h,mi,se;rtc_now(&y,&mo,&d,&h,&mi,&se);
    o->f[0]=y;o->f[1]=mo-1;o->f[2]=d;o->f[3]=h;o->f[4]=mi;o->f[5]=se;o->f[6]=0;
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"get")){int field=args[1];
    /* Calendar: YEAR1 MONTH2 DAY5 HOUR11 HOUR_OF_DAY11? MINUTE12 SECOND13 DAY_OF_YEAR6 DAY_OF_WEEK7 */
    if(field==1)return o->f[0];if(field==2)return o->f[1];if(field==5)return o->f[2];
    if(field==11||field==10)return o->f[3];if(field==12)return o->f[4];if(field==13)return o->f[5];
    if(field==6)return day_of_year(o->f[0],o->f[1]+1,o->f[2]);
    if(field==7){int64_t base=days_from_civil(o->f[0],o->f[1]+1,o->f[2]);return (base-1)%7+2>7?1:(base-1)%7+2;}
    if(field==14)return 0;if(field==9)return o->f[3]<12?0:1;
    return 0;}
   if(eqs(mname,mnlen,"set")){
    if(na==2){int field=args[1];
     if(field==1)o->f[0]=args[2];if(field==2)o->f[1]=args[2];if(field==5)o->f[2]=args[2];
     if(field==11)o->f[3]=args[2];if(field==12)o->f[4]=args[2];if(field==13)o->f[5]=args[2];}
    else if(na>=3){o->f[0]=args[1];o->f[1]=args[2];o->f[2]=args[3];
     if(na>=6){o->f[3]=args[4];o->f[4]=args[5];o->f[5]=args[6];}}
    return 0;}
   if(eqs(mname,mnlen,"getTimeInMillis")){
    int64_t days=days_from_civil(o->f[0],o->f[1]+1,o->f[2])-days_from_civil(1970,1,1);
    return ((days*24+o->f[3])*3600+o->f[4]*60+o->f[5])*1000;}
   if(eqs(mname,mnlen,"setTimeInMillis"))return 0;
   if(eqs(mname,mnlen,"getTime"))return args[0];
   if(eqs(mname,mnlen,"add"))return 0;
  }


  if(eqs(cname,cnlen,"java/security/SecureRandom")){
   /* Fail closed (dev35): every route to a usable instance -- constructor,
      getInstance, generateSeed -- requires RDRAND, and every draw takes
      fresh RDRAND. TSC is ordinary randomness only (UUID/Random) and is
      never presented as secure entropy. dev34 refused in <init> but
      getInstance shared the Mac branch and succeeded without RDRAND
      (measured: proof 54 instead of 58 under qemu64,-rdrand). */
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"getInstance")||eqs(mname,mnlen,"<init>")){
    uint64_t x;
    if(!rdrand64(&x)){raise_named("java/security/NoSuchAlgorithmException");return 0;}
    if(is_static)o=alloc(sizeof(Object));
    if(!is_static&&na&&desc[1]=='['){ /* <init>(byte[] seed): supplement, never replace */
     int64_t*a=(int64_t*)(uintptr_t)args[1];int n=a?a[-1]:0;
     for(int i=0;i<n;i++){x^=(uint64_t)(a[i]&0xff)<<(8*(i%8));x*=0x100000001b3ULL;}}
    o->f[0]=(int64_t)x;o->f[1]=0;o->f[2]=0x5ec0de35LL;
    return is_static?(int64_t)(uintptr_t)o:0;}
   if(eqs(mname,mnlen,"generateSeed")){
    int n=na?(int)args[1]:0;if(n<0)n=0; /* dev67: args[0] is the receiver; this read it as the length */
    int64_t*r=alloc_typed_array(n,8,0); /* dev67: byte[] */
    for(int i=0;i<n;i+=8){uint64_t x;
     if(!rdrand64(&x)){raise_named("java/security/NoSuchAlgorithmException");return 0;}
     for(int j=0;j<8&&i+j<n;j++)r[i+j]=(int8_t)(x>>(8*j));}
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"getAlgorithm"))
    return (int64_t)(uintptr_t)rexx_from_buf("RDRAND",6);
   if(!o||o->f[2]!=0x5ec0de35LL){ /* uninitialised instance: refuse, do not degrade */
    raise_named("java/security/NoSuchAlgorithmException");return 0;}
   if(eqs(mname,mnlen,"setSeed")){ /* supplement an already-secure instance */
    uint64_t x=(uint64_t)o->f[0];
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];int n=a?a[-1]:0;
     for(int i=0;i<n;i++){x^=(uint64_t)(a[i]&0xff)<<(8*(i%8));x*=0x100000001b3ULL;}}
    else x^=(uint64_t)args[1]*0x9e3779b97f4a7c15ULL;
    o->f[0]=(int64_t)x;return 0;}
   if(eqs(mname,mnlen,"nextInt")||eqs(mname,mnlen,"nextLong")||
      eqs(mname,mnlen,"nextBoolean")||eqs(mname,mnlen,"nextBytes")||
      eqs(mname,mnlen,"nextDouble")||eqs(mname,mnlen,"nextFloat")){
    uint64_t x;
    if(!rdrand64(&x)){raise_named("java/security/NoSuchAlgorithmException");return 0;}
    x^=(uint64_t)o->f[0]+0x9e3779b97f4a7c15ULL*(uint64_t)(++o->f[1]);
    o->f[0]=(int64_t)(x^(x>>29));
    if(eqs(mname,mnlen,"nextBytes")){
     int64_t*a=(int64_t*)(uintptr_t)args[1];int n=a?a[-1]:0;
     for(int i=0;i<n;i++){if(i&&i%8==0){
       if(!rdrand64(&x)){raise_named("java/security/NoSuchAlgorithmException");return 0;}
       x^=(uint64_t)o->f[0];o->f[0]=(int64_t)(x^(x>>29));}
      a[i]=(int8_t)(x>>(8*(i%8)));}
     return 0;}
    if(eqs(mname,mnlen,"nextBoolean"))return x&1;
    if(eqs(mname,mnlen,"nextLong"))return (int64_t)x;
    if(eqs(mname,mnlen,"nextDouble")||eqs(mname,mnlen,"nextFloat")){
     double d=(x>>11)*(1.0/9007199254740992.0);int64_t out;
     __builtin_memcpy(&out,&d,8);return out;}
    if(na&&args[1]>0)return (int64_t)((x>>11)%(uint64_t)args[1]);
    return (int32_t)x;}
  }
  if(eqs(cname,cnlen,"javax/crypto/Mac")||eqs(cname,cnlen,"javax/crypto/spec/SecretKeySpec")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"getInstance")){
    o=alloc(sizeof(Object));o->f[0]=args[0];
    int64_t*buf=alloc(20001*8);buf[0]=20000;
    o->f[1]=(int64_t)(uintptr_t)(buf+1);o->f[2]=0;
    return (int64_t)(uintptr_t)o;}
   if(eqs(cname,cnlen,"javax/crypto/spec/SecretKeySpec")&&eqs(mname,mnlen,"<init>")){
    o->f[0]=args[1];o->f[1]=args[2];return 0;}
   if(eqs(mname,mnlen,"init")){
    Object*key=(Object*)(uintptr_t)args[1];
    o->f[3]=key->f[0];return 0;}
   if(eqs(mname,mnlen,"update")){
    int64_t*buf=(int64_t*)(uintptr_t)o->f[1];
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]:0);
     for(int i=0;i<n;i++)buf[o->f[2]++]=a[off+i]&0xff;}
    else buf[o->f[2]++]=args[1]&0xff;
    return 0;}
   if(eqs(mname,mnlen,"doFinal")){
    int64_t*buf=(int64_t*)(uintptr_t)o->f[1];
    if(na&&desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int n=a?a[-1]:0;
     for(int i=0;i<n;i++)buf[o->f[2]++]=a[i]&0xff;}
    int64_t*key=(int64_t*)(uintptr_t)o->f[3];
    int klen=key?key[-1]:0;
    uint8_t kblock[64];for(int i=0;i<64;i++)kblock[i]=0;
    if(klen>64){uint8_t kh[32];uint8_t kd[4096];
     for(int i=0;i<klen;i++)kd[i]=key[i];
     sha256(kd,klen,kh);for(int i=0;i<32;i++)kblock[i]=kh[i];}
    else for(int i=0;i<klen;i++)kblock[i]=key[i];
    uint8_t inner[64+4096];int ilen=0;
    for(int i=0;i<64;i++)inner[ilen++]=kblock[i]^0x36;
    for(int i=0;i<o->f[2];i++)inner[ilen++]=buf[i];
    uint8_t ih[32];sha256(inner,ilen,ih);
    uint8_t outer[64+32];int olen=0;
    for(int i=0;i<64;i++)outer[olen++]=kblock[i]^0x5c;
    for(int i=0;i<32;i++)outer[olen++]=ih[i];
    uint8_t out[32];sha256(outer,olen,out);
    int64_t*r=alloc_typed_array(32,8,0); /* dev67: byte[] */
    for(int i=0;i<32;i++)r[i]=(int8_t)out[i];
    o->f[2]=0;
    return (int64_t)(uintptr_t)r;}
  }
  if(eqs(cname,cnlen,"java/security/MessageDigest")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"getInstance")){
    o=alloc(sizeof(Object));o->f[0]=args[0];
    int64_t*buf=alloc(4097*8);buf[0]=4096;
    o->f[1]=(int64_t)(uintptr_t)(buf+1);o->f[2]=0;
    return (int64_t)(uintptr_t)o;}
   int64_t*buf=(int64_t*)(uintptr_t)o->f[1];
   if(eqs(mname,mnlen,"update")){
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]:0);
     for(int i=0;i<n;i++)buf[o->f[2]++]=a[off+i]&0xff;}
    else buf[o->f[2]++]=args[1]&0xff;
    return 0;}
   if(eqs(mname,mnlen,"reset")){o->f[2]=0;return 0;}
   if(eqs(mname,mnlen,"digest")){
    if(na&&desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]:0);
     for(int i=0;i<n;i++)buf[o->f[2]++]=a[off+i]&0xff;}
    static uint8_t data[20000];int len=(int)o->f[2];if(len>20000)len=20000;
    for(int i=0;i<len;i++)data[i]=buf[i];
    uint8_t out[32];int algo=digest_algo((JString*)(uintptr_t)o->f[0]);
    int outlen=algo==5?16:algo==1?20:32;
    if(algo==5)md5(data,len,out);
    else if(algo==1)sha1(data,len,out);
    else sha256(data,len,out);
    int64_t*r=alloc_typed_array(outlen,8,0);
    for(int i=0;i<outlen;i++)r[i]=(int8_t)out[i];
    o->f[2]=0;
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"getAlgorithm"))return o->f[0];
   if(eqs(mname,mnlen,"getDigestLength")){int a=digest_algo((JString*)(uintptr_t)o->f[0]);return a==5?16:a==1?20:32;}
  }
  if(eqs(cname,cnlen,"java/util/Base64")||eqs(cname,cnlen,"java/util/Base64$Encoder")||
     eqs(cname,cnlen,"java/util/Base64$Decoder")){
   static const char*b64="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"getEncoder")||eqs(mname,mnlen,"getDecoder")||
      eqs(mname,mnlen,"getUrlEncoder")||eqs(mname,mnlen,"getUrlDecoder")||
      eqs(mname,mnlen,"getMimeEncoder")||eqs(mname,mnlen,"getMimeDecoder")){
    o=alloc(sizeof(Object));return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"encode")||eqs(mname,mnlen,"encodeToString")){
    int64_t*a=(int64_t*)(uintptr_t)args[1];int len=a?a[-1]:0;
    char buf[8192];int bp=0;
    for(int i=0;i<len;i+=3){
     if(bp+4>(int)sizeof(buf)){sputs("base64 bound exceeded\n");finish(17);}
     int n=len-i>3?3:len-i;
     uint32_t v=0;for(int j=0;j<3;j++)v=(v<<8)|(j<n?a[i+j]&0xff:0);
     buf[bp++]=b64[(v>>18)&63];buf[bp++]=b64[(v>>12)&63];
     buf[bp++]=n>1?b64[(v>>6)&63]:'=';
     buf[bp++]=n>2?b64[v&63]:'=';}
    if(eqs(mname,mnlen,"encodeToString"))
     return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);
    int64_t*r=alloc_typed_array(bp,8,0);
    for(int i=0;i<bp;i++)r[i]=buf[i];
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"decode")){
    JString*j=0;int64_t*a=0;int len=0;
    if(desc[1]=='L'){j=(JString*)(uintptr_t)args[1];len=j?j->len:0;}
    else{a=(int64_t*)(uintptr_t)args[1];len=a?a[-1]:0;}
    int64_t*r=alloc_typed_array(len,8,0);int rp=0;
    int acc=0,accbits=0;
    for(int i=0;i<len;i++){
     char ch=j?j->data[i]:(char)a[i];
     int v=-1;
     for(int k=0;k<64;k++)if(b64[k]==ch){v=k;break;}
     if(v<0)continue;
     acc=(acc<<6)|v;accbits+=6;
     if(accbits>=8){accbits-=8;r[rp++]=(acc>>accbits)&0xff;}}
    r[-1]=rp;
    return (int64_t)(uintptr_t)r;}
  }
  if(eqs(cname,cnlen,"java/util/UUID")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"randomUUID")){
    o=alloc(sizeof(Object));
    uint64_t x=entropy64();
    x^=x<<13;x^=x>>7;x^=x<<17;
    o->f[0]=(int64_t)((x&0xffffffffffff0fffULL)|0x4000);
    uint64_t y=x*6364136223846793005ULL+1;
    o->f[1]=(int64_t)((y&0x3fffffffffffffffULL)|0x8000000000000000ULL);
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"fromString")){
    JString*j=(JString*)(uintptr_t)args[0];
    o=alloc(sizeof(Object));uint64_t msb=0,lsb=0;int part=0;
    for(int i=0;j&&i<j->len;i++){
     char ch=j->data[i];if(ch=='-'){part++;continue;}
     int v=ch>='0'&&ch<='9'?ch-'0':ch>='a'&&ch<='f'?ch-'a'+10:ch-'A'+10;
     if(part<3)msb=(msb<<4)|v;else lsb=(lsb<<4)|v;}
    o->f[0]=(int64_t)msb;o->f[1]=(int64_t)lsb;
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"toString")){
    char buf[40];int bp=0;const char*hex="0123456789abcdef";
    uint64_t msb=o->f[0],lsb=o->f[1];
    int groups[5]={8,4,4,4,12};uint64_t vals[2]={msb,lsb};
    int nibble=0;
    for(int g=0;g<5;g++){
     if(g)buf[bp++]='-';
     for(int i=0;i<groups[g];i++){
      int idx=nibble<16?0:1;int shift=60-((nibble%16)*4);
      buf[bp++]=hex[(vals[idx]>>shift)&15];nibble++;}}
    return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
   if(eqs(mname,mnlen,"getMostSignificantBits"))return o->f[0];
   if(eqs(mname,mnlen,"getLeastSignificantBits"))return o->f[1];
   if(eqs(mname,mnlen,"version"))return (o->f[0]>>12)&15;
   if(eqs(mname,mnlen,"equals")){
    Object*b=(Object*)(uintptr_t)args[1];
    return o->f[0]==b->f[0]&&o->f[1]==b->f[1];}
  }
  if(eqs(cname,cnlen,"java/util/zip/CRC32")||eqs(cname,cnlen,"java/util/zip/Adler32")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){o->f[0]=eqs(cname,cnlen,"java/util/zip/Adler32")?1:0;return 0;}
   if(eqs(mname,mnlen,"update")){
    int adler=eqs(cname,cnlen,"java/util/zip/Adler32");
    int64_t*a=desc[1]=='['?(int64_t*)(uintptr_t)args[1]:0;
    int off=a&&na>1?args[2]:0;int n=a?(na>2?args[3]:(a?a[-1]:0)):1;
    for(int i=0;i<n;i++){
     uint8_t byte=a?a[off+i]&0xff:args[1]&0xff;
     if(adler){
      uint32_t lo=o->f[0]&0xffff,hi=(o->f[0]>>16)&0xffff;
      lo=(lo+byte)%65521;hi=(hi+lo)%65521;o->f[0]=(hi<<16)|lo;
     } else {
      uint32_t crc=o->f[0]^0xffffffff;
      crc^=byte;
      for(int j=0;j<8;j++)crc=(crc>>1)^(0xedb88320&-(int32_t)(crc&1));
      o->f[0]=crc^0xffffffff;}}
    return 0;}
   if(eqs(mname,mnlen,"getValue"))return o->f[0]&0xffffffffLL;
   if(eqs(mname,mnlen,"reset")){o->f[0]=eqs(cname,cnlen,"java/util/zip/Adler32")?1:0;return 0;}
  }
  if(eqs(cname,cnlen,"java/time/LocalDateTime")||eqs(cname,cnlen,"java/time/LocalDate")||
     eqs(cname,cnlen,"java/time/LocalTime")||eqs(cname,cnlen,"java/time/Instant")||
     eqs(cname,cnlen,"java/time/Duration")||eqs(cname,cnlen,"java/time/Period")||
     eqs(cname,cnlen,"java/time/DayOfWeek")||eqs(cname,cnlen,"java/time/Month")||
     eqs(cname,cnlen,"java/time/format/DateTimeFormatter")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"now")){
    o=alloc(sizeof(Object));
    int y,mo,d,h,mi,se;rtc_now(&y,&mo,&d,&h,&mi,&se);
    o->f[0]=y;o->f[1]=mo;o->f[2]=d;o->f[3]=h;o->f[4]=mi;o->f[5]=se;
    if(eqs(cname,cnlen,"java/time/Instant"))
     o->f[0]=((days_from_civil(y,mo,d)-days_from_civil(1970,1,1))*86400+h*3600+mi*60+se)*1000;
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"of")){
    o=alloc(sizeof(Object));
    if(eqs(cname,cnlen,"java/time/LocalTime")){
     o->f[3]=args[0];o->f[4]=na>1?args[1]:0;o->f[5]=na>2?args[2]:0;}
    else{o->f[0]=args[0];o->f[1]=args[1];o->f[2]=args[2];
     o->f[3]=na>3?args[3]:0;o->f[4]=na>4?args[4]:0;o->f[5]=na>5?args[5]:0;}
    if(eqs(cname,cnlen,"java/time/DayOfWeek")||eqs(cname,cnlen,"java/time/Month"))o->f[0]=args[0];
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"parse")){
    JString*j=(JString*)(uintptr_t)args[0];
    o=alloc(sizeof(Object));
    int v[6]={0,1,1,0,0,0};int vi=0,pos=0;
    while(j&&pos<j->len&&vi<6){
     int neg=0;if(j->data[pos]=='-'){neg=1;pos++;}
     int n=0,any=0;
     while(pos<j->len&&j->data[pos]>='0'&&j->data[pos]<='9'){n=n*10+j->data[pos++]-'0';any=1;}
     if(any)v[vi++]=neg?-n:n;
     while(pos<j->len&&(j->data[pos]=='-'||j->data[pos]=='T'||j->data[pos]==':'||j->data[pos]==' '))pos++;
    }
    o->f[0]=v[0];o->f[1]=v[1];o->f[2]=v[2];o->f[3]=v[3];o->f[4]=v[4];o->f[5]=v[5];
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"ofEpochMilli")||eqs(mname,mnlen,"ofEpochSecond")){
    o=alloc(sizeof(Object));
    o->f[0]=eqs(mname,mnlen,"ofEpochMilli")?args[0]:args[0]*1000;
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"toEpochMilli"))return o->f[0];
   if(eqs(mname,mnlen,"getEpochSecond"))return o->f[0]/1000;
   if(eqs(mname,mnlen,"ofSeconds")||eqs(mname,mnlen,"ofMillis")||eqs(mname,mnlen,"ofMinutes")||
      eqs(mname,mnlen,"ofHours")||eqs(mname,mnlen,"ofDays")){
    o=alloc(sizeof(Object));
    int64_t mult=eqs(mname,mnlen,"ofMillis")?1:eqs(mname,mnlen,"ofSeconds")?1000:
      eqs(mname,mnlen,"ofMinutes")?60000:eqs(mname,mnlen,"ofHours")?3600000:86400000;
    o->f[0]=args[0]*mult;return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"between")){
    Object*a=(Object*)(uintptr_t)args[0];Object*b=(Object*)(uintptr_t)args[1];
    o=alloc(sizeof(Object));
    int64_t da=days_from_civil(a->f[0],a->f[1],a->f[2]);
    int64_t db=days_from_civil(b->f[0],b->f[1],b->f[2]);
    o->f[0]=((db-da)*86400+(b->f[3]-a->f[3])*3600+(b->f[4]-a->f[4])*60+(b->f[5]-a->f[5]))*1000;
    o->f[1]=db-da;
    return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"toMillis"))return o->f[0];
   if(eqs(mname,mnlen,"getSeconds"))return o->f[0]/1000;
   if(eqs(mname,mnlen,"toMinutes"))return o->f[0]/60000;
   if(eqs(mname,mnlen,"toHours"))return o->f[0]/3600000;
   if(eqs(mname,mnlen,"toDays"))return eqs(cname,cnlen,"java/time/Period")?o->f[1]:o->f[0]/86400000;
   if(eqs(mname,mnlen,"getDays"))return o->f[1];
   if(eqs(mname,mnlen,"ofPattern")){
    o=alloc(sizeof(Object));o->f[0]=args[0];return (int64_t)(uintptr_t)o;}
   if(eqs(mname,mnlen,"getYear"))return o->f[0];
   if(eqs(mname,mnlen,"getMonthValue"))return o->f[1];
   if(eqs(mname,mnlen,"getDayOfMonth"))return o->f[2];
   if(eqs(mname,mnlen,"getHour"))return o->f[3];
   if(eqs(mname,mnlen,"getMinute"))return o->f[4];
   if(eqs(mname,mnlen,"getSecond"))return o->f[5];
   if(eqs(mname,mnlen,"getDayOfYear"))return day_of_year(o->f[0],o->f[1],o->f[2]);
   if(eqs(mname,mnlen,"getNano"))return 0;
   if(eqs(mname,mnlen,"getValue"))return o->f[0];
   if(eqs(mname,mnlen,"getDayOfWeek")||eqs(mname,mnlen,"getMonth")){
    Object*e=alloc(sizeof(Object));
    if(eqs(mname,mnlen,"getMonth"))e->f[0]=o->f[1];
    else{int64_t days=days_from_civil(o->f[0],o->f[1],o->f[2]);
     int dow=(int)((days-1)%7);if(dow<0)dow+=7;e->f[0]=dow+1; /* 0001-01-01 Monday, days=1 */}
    return (int64_t)(uintptr_t)e;}
   if(eqs(mname,mnlen,"isLeapYear"))return is_leap(o->f[0]);
   if(eqs(mname,mnlen,"lengthOfMonth"))return mdays[o->f[1]-1]+(o->f[1]==2&&is_leap(o->f[0])?1:0);
   if(eqs(mname,mnlen,"lengthOfYear"))return is_leap(o->f[0])?366:365;
   if(eqs(mname,mnlen,"plusDays")||eqs(mname,mnlen,"minusDays")||
      eqs(mname,mnlen,"plusWeeks")||eqs(mname,mnlen,"minusWeeks")||
      eqs(mname,mnlen,"plusMonths")||eqs(mname,mnlen,"minusMonths")||
      eqs(mname,mnlen,"plusYears")||eqs(mname,mnlen,"minusYears")||
      eqs(mname,mnlen,"plusHours")||eqs(mname,mnlen,"minusHours")||
      eqs(mname,mnlen,"plusMinutes")||eqs(mname,mnlen,"minusMinutes")||
      eqs(mname,mnlen,"plusSeconds")||eqs(mname,mnlen,"minusSeconds")){
    int neg=mname[0]=='m';int64_t n=neg?-args[1]:args[1];
    Object*r=alloc(sizeof(Object));
    for(int i=0;i<6;i++)r->f[i]=o->f[i];
    if(eqs(mname,mnlen,"plusYears")||eqs(mname,mnlen,"minusYears"))r->f[0]+=n;
    else if(eqs(mname,mnlen,"plusMonths")||eqs(mname,mnlen,"minusMonths")){
     int64_t total=r->f[0]*12+(r->f[1]-1)+n;
     r->f[0]=total/12;r->f[1]=total%12+1;}
    else{
     int64_t secs=n*(eqs(mname,mnlen,"plusDays")||eqs(mname,mnlen,"minusDays")?86400:
       eqs(mname,mnlen,"plusWeeks")||eqs(mname,mnlen,"minusWeeks")?604800:
       eqs(mname,mnlen,"plusHours")||eqs(mname,mnlen,"minusHours")?3600:
       eqs(mname,mnlen,"plusMinutes")||eqs(mname,mnlen,"minusMinutes")?60:1);
     int64_t days=days_from_civil(r->f[0],r->f[1],r->f[2]);
     int64_t tod=r->f[3]*3600+r->f[4]*60+r->f[5]+secs;
     days+=tod/86400;tod%=86400;if(tod<0){tod+=86400;days--;}
     int y,mo,d;civil_from_days(days,&y,&mo,&d);
     r->f[0]=y;r->f[1]=mo;r->f[2]=d;
     r->f[3]=tod/3600;r->f[4]=(tod%3600)/60;r->f[5]=tod%60;}
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"isBefore")||eqs(mname,mnlen,"isAfter")||eqs(mname,mnlen,"isEqual")||
      eqs(mname,mnlen,"compareTo")){
    Object*b=(Object*)(uintptr_t)args[1];int cmp=0;
    for(int i=0;i<6;i++)if(o->f[i]!=b->f[i]){cmp=o->f[i]<b->f[i]?-1:1;break;}
    if(eqs(mname,mnlen,"compareTo"))return cmp;
    if(eqs(mname,mnlen,"isBefore"))return cmp<0;
    if(eqs(mname,mnlen,"isAfter"))return cmp>0;
    return cmp==0;}
   if(eqs(mname,mnlen,"toLocalDate")||eqs(mname,mnlen,"toLocalTime")){
    Object*r=alloc(sizeof(Object));
    for(int i=0;i<6;i++)r->f[i]=o->f[i];
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"atTime")||eqs(mname,mnlen,"atDate")){
    Object*b=(Object*)(uintptr_t)args[1];
    Object*r=alloc(sizeof(Object));
    for(int i=0;i<6;i++)r->f[i]=o->f[i];
    if(eqs(mname,mnlen,"atTime")){r->f[3]=b->f[3];r->f[4]=b->f[4];r->f[5]=b->f[5];}
    else{r->f[0]=b->f[0];r->f[1]=b->f[1];r->f[2]=b->f[2];}
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"format")){
    Object*fmt=is_static?0:o;
    Object*dt=o;
    if(eqs(cname,cnlen,"java/time/format/DateTimeFormatter")){
     dt=(Object*)(uintptr_t)args[1];}
    else fmt=(Object*)(uintptr_t)args[1];
    JString*pat=(JString*)(uintptr_t)fmt->f[0];
    char buf[256];int bp=0;
    for(int i=0;pat&&i<pat->len;i++){
     char ch=pat->data[i];int run=1;
     while(i+run<pat->len&&pat->data[i+run]==ch)run++;
     int64_t val=-1;
     if(ch=='y')val=dt->f[0];else if(ch=='M')val=dt->f[1];
     else if(ch=='d')val=dt->f[2];else if(ch=='H')val=dt->f[3];
     else if(ch=='m')val=dt->f[4];else if(ch=='s')val=dt->f[5];
     if(val>=0){
      char tmp[24];int tp=0;int64_t v=val;
      if(!v)tmp[tp++]='0';char rev[24];int rp=0;
      while(v){rev[rp++]='0'+v%10;v/=10;}
      while(rp)tmp[tp++]=rev[--rp];
      int width=run>tp?run:tp;
      for(int k=tp;k<width;k++)buf[bp++]='0';
      for(int k=0;k<tp;k++)buf[bp++]=tmp[k];
      i+=run-1;
     } else if(ch=='\''){
      i++;while(i<pat->len&&pat->data[i]!='\'')buf[bp++]=pat->data[i++];
     } else buf[bp++]=ch;
    }
    return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
   if(eqs(mname,mnlen,"toString")){
    char buf[64];int bp=0;
    int vals[6];for(int i=0;i<6;i++)vals[i]=(int)o->f[i];
    const char*seps="- -T::";
    for(int i=0;i<6;i++){
     if(i)buf[bp++]=seps[i-1]==' '?'-':seps[i-1];
     char tmp[16];int tp=0;int v=vals[i];
     if(i==0){char rev[16];int rp=0;if(!v)rev[rp++]='0';
      while(v){rev[rp++]='0'+v%10;v/=10;}while(rp)tmp[tp++]=rev[--rp];}
     else{tmp[tp++]='0'+v/10;tmp[tp++]='0'+v%10;}
     for(int k=0;k<tp;k++)buf[bp++]=tmp[k];}
    return (int64_t)(uintptr_t)rexx_from_buf(buf,bp);}
  }
  if(eqs(cname,cnlen,"java/util/Date")){
   if(eqs(mname,mnlen,"<init>"))return 0;
   if(eqs(mname,mnlen,"getTime")){int y,mo,d,h,mi,se;rtc_now(&y,&mo,&d,&h,&mi,&se);
    return ((days_from_civil(y,mo,d)-days_from_civil(1970,1,1))*86400+h*3600+mi*60+se)*1000;}
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_from("Tue Dec 15 19:45:00 GMT 2026");
  }
  if(eqs(cname,cnlen,"java/lang/ThreadGroup")){
   /* dev63: real groups. Layout f0 name, f1 parent, f2 maxPriority,
      f3 daemon. destroy()/isDestroyed() follow the host JDK 21:
      destroy is a no-op there (deprecated for removal) and
      isDestroyed answers false; the guest matches the golden. */
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){
    ensure_groups();
    o->exc_name=(const uint8_t*)"threadgroup";o->exc_nlen=11;
    o->f[1]=current_group();o->f[2]=10;
    for(int i=1;i<=na;i++){
     if(is_jstring(args[i]))o->f[0]=args[i];
     else if(is_group_obj(args[i]))o->f[1]=args[i];}
    if(group_count<32)group_objs[group_count++]=args[0];
    return 0;}
   if(eqs(mname,mnlen,"getName"))return o->f[0];
   if(eqs(mname,mnlen,"getParent"))return o->f[1];
   if(eqs(mname,mnlen,"getMaxPriority"))return o->f[2]?o->f[2]:10;
   if(eqs(mname,mnlen,"setMaxPriority")){
    if(args[1]<1||args[1]>10){
     raise_named("java/lang/IllegalArgumentException");return 0;}
    int64_t v=args[1];
    if(o->f[1]){int64_t pm=((Object*)(uintptr_t)o->f[1])->f[2];
     if(v>pm)v=pm;}
    o->f[2]=v;return 0;}
   if(eqs(mname,mnlen,"isDaemon"))return o->f[3];
   if(eqs(mname,mnlen,"setDaemon")){o->f[3]=args[1];return 0;}
   if(eqs(mname,mnlen,"destroy"))return 0;
   if(eqs(mname,mnlen,"isDestroyed"))return 0;
   if(eqs(mname,mnlen,"checkAccess"))return 0;
   if(eqs(mname,mnlen,"parentOf"))return group_contains(args[0],args[1]);
   if(eqs(mname,mnlen,"activeCount")){
    int n=0;
    for(int id=0;id<gthread_count;id++){
     if(gthreads[id].state==2||gthreads[id].state==0)continue;
     if(group_contains(args[0],thread_group_of(id)))n++;}
    return n;}
   if(eqs(mname,mnlen,"activeGroupCount")){
    int n=0;
    for(int i=0;i<group_count;i++)
     if(group_objs[i]!=args[0]&&group_contains(args[0],group_objs[i]))n++;
    return n;}
   if(eqs(mname,mnlen,"enumerate")){
    /* overloads by descriptor: Thread[] or ThreadGroup[], optional
       recurse boolean (default true, as Java). Fills the caller's
       array, answers how many were put in it. */
    int groups=0;for(int i=0;i<dlen-11;i++)
     if(desc[i]=='T'&&desc[i+1]=='h'&&desc[i+2]=='r'&&desc[i+3]=='e'&&
        desc[i+4]=='a'&&desc[i+5]=='d'&&desc[i+6]=='G')groups=1;
    int recurse=na<2||args[2];
    int64_t*arr=(int64_t*)(uintptr_t)args[1];
    int cap=arr?(int)arr[-1]:0;int n=0;
    if(groups){
     for(int i=0;i<group_count&&n<cap;i++){
      int64_t g=group_objs[i];if(g==args[0])continue;
      int64_t par=((Object*)(uintptr_t)g)->f[1];
      if(recurse?group_contains(args[0],g):par==args[0])arr[n++]=g;}
    }else{
     for(int id=0;id<gthread_count&&n<cap;id++){
      if(gthreads[id].state==2||gthreads[id].state==0)continue;
      int64_t g=thread_group_of(id);
      if(recurse?group_contains(args[0],g):g==args[0]){
       if(!thread_objs[id]){Object*t=alloc(sizeof(Object));
        t->f[2]=id;t->f[5]=5;ensure_groups();t->f[6]=main_group;
        t->f[1]=(int64_t)(uintptr_t)js_from(id?"Thread":"main");
        thread_objs[id]=(int64_t)(uintptr_t)t;}
       arr[n++]=thread_objs[id];}}}
    return n;}
   if(eqs(mname,mnlen,"interrupt")){
    for(int id=0;id<gthread_count;id++)
     if(gthreads[id].state!=2&&
        group_contains(args[0],thread_group_of(id)))
      interrupt_thread(id);
    return 0;}
   if(eqs(mname,mnlen,"uncaughtException")){
    /* default group behaviour: delegate to parent, root to the
       default handler. A slot subclass override is found first. */
    if(o->cls){Method*m=0;
     for(Class*c=o->cls;c&&!m;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
      m=find_method(c,(const uint8_t*)"uncaughtException",17,0,0);
     if(m){int64_t a[3]={args[0],args[1],args[2]};invoke(m,a,3);
      if(pending_exc)pending_exc=0;return 0;}}
    if(o->f[1]){
     Object*par=(Object*)(uintptr_t)o->f[1];
     if(par->cls){Method*m=0;
      for(Class*c=par->cls;c&&!m;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
       m=find_method(c,(const uint8_t*)"uncaughtException",17,0,0);
      if(m){int64_t a[3]={o->f[1],args[1],args[2]};invoke(m,a,3);
       if(pending_exc)pending_exc=0;return 0;}}
     /* plain parents: walk to root in call_ueh_thread shape */
     for(int64_t g=o->f[1];g;g=((Object*)(uintptr_t)g)->f[1]){
      Object*go=(Object*)(uintptr_t)g;
      if(go->cls){Method*m=0;
       for(Class*c=go->cls;c&&!m;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
        m=find_method(c,(const uint8_t*)"uncaughtException",17,0,0);
       if(m){int64_t a[3]={g,args[1],args[2]};invoke(m,a,3);
        if(pending_exc)pending_exc=0;return 0;}}
      if(!go->f[1])break;}
    }
    if(default_ueh)invoke_ueh(default_ueh,args[1],args[2]);
    return 0;}
   if(eqs(mname,mnlen,"toString")){
    JString*nm=(JString*)(uintptr_t)o->f[0];
    char buf[160];int bp=0;
    const char*pre="java.lang.ThreadGroup[name=";
    while(*pre)buf[bp++]=*pre++;
    if(nm)for(int i=0;i<nm->len&&bp<140;i++)buf[bp++]=nm->data[i];
    const char*mid=",maxpri=";while(*mid)buf[bp++]=*mid++;
    int v=(int)(o->f[2]?o->f[2]:10);
    if(v>=10)buf[bp++]='1';buf[bp++]='0'+v%10;buf[bp++]=']';
    return (int64_t)(uintptr_t)make_string((const uint8_t*)buf,bp);}
  }
  if(eqs(cname,cnlen,"java/lang/Thread")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"currentThread")){
    /* dev60: one Thread object per green thread, registered so
       getAllStackTraces keys are the same objects callers hold. */
    if(!thread_objs[gcurrent]){Object*t=alloc(sizeof(Object));
     t->f[2]=gcurrent;t->f[5]=5;ensure_groups();t->f[6]=main_group;
     t->f[1]=(int64_t)(uintptr_t)js_from(gcurrent?"Thread":"main");
     thread_objs[gcurrent]=(int64_t)(uintptr_t)t;}
    return thread_objs[gcurrent];}
   if(eqs(mname,mnlen,"sleep")){
    /* dev58: real (TSC-approximate) duration, interruptible;
       a preset flag throws immediately and clears, as Java. */
    if(check_interrupt())return 0;
    int64_t deadline=tsc_ns()+args[0]*1000000+(na>1?args[1]:0);
    while(tsc_ns()<deadline){if(check_interrupt())return 0;schedule();}
    return 0;}
   if(eqs(mname,mnlen,"interrupted")){
    int v=gthreads[gcurrent].interrupted;gthreads[gcurrent].interrupted=0;return v;}
   if(eqs(mname,mnlen,"isInterrupted")){
    int id=(int)o->f[2];return id>=0&&id<gthread_count?gthreads[id].interrupted:0;}
   if(eqs(mname,mnlen,"yield")){schedule();return 0;}
   if(eqs(mname,mnlen,"getName"))
    return o->f[1]?o->f[1]:(int64_t)(uintptr_t)js_from("Thread");
   if(eqs(mname,mnlen,"<init>")){
    /* dev60/dev63: Thread(), (Runnable), (String), (Runnable,String),
       (ThreadGroup,Runnable), (ThreadGroup,String),
       (ThreadGroup,Runnable,String). Group defaults to the creating
       thread's group; daemon and priority are inherited from the
       creating thread, priority clamped to the group maximum. */
    o->f[2]=-1;ensure_groups();
    o->f[6]=current_group();
    Object*cur=thread_objs[gcurrent]?(Object*)(uintptr_t)thread_objs[gcurrent]:0;
    o->f[4]=cur?cur->f[4]:0;
    o->f[5]=cur&&cur->f[5]?cur->f[5]:5;
    for(int i=1;i<=na;i++){
     if(is_jstring(args[i]))o->f[1]=args[i];
     else if(is_group_obj(args[i]))o->f[6]=args[i];
     else if(args[i]&&!o->f[0])o->f[0]=args[i];}
    int64_t mx=((Object*)(uintptr_t)o->f[6])->f[2];
    if(o->f[5]>mx)o->f[5]=mx;
    return 0;}
   if(eqs(mname,mnlen,"start")){
    if(o->f[2]>=0){raise_named("java/lang/IllegalThreadStateException");return 0;}
    int64_t target=o->f[0]?o->f[0]:args[0];
    Object*to=(Object*)(uintptr_t)target;
    Method*run=0;
    if(to&&to->cls)for(Class*c=to->cls;c&&!run;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
     run=find_method(c,(const uint8_t*)"run",3,(const uint8_t*)"()V",3);
    if(!run){sputs("Thread.start: no run()\n");finish(17);}
    o->f[2]=thread_start_target(run,target);
    thread_objs[o->f[2]]=args[0];
    return 0;}
   if(eqs(mname,mnlen,"join")){
    if(o->f[2]>=0){
     if(na&&args[1]>0){int64_t deadline=tsc_ns()+args[1]*1000000;
      while(gthreads[o->f[2]].state!=2&&tsc_ns()<deadline){
       if(check_interrupt())return 0;schedule();}}
     else thread_join(o->f[2]);}
    return 0;}
   if(eqs(mname,mnlen,"interrupt")){interrupt_thread((int)o->f[2]);return 0;}
   if(eqs(mname,mnlen,"setDefaultUncaughtExceptionHandler")){default_ueh=args[0];return 0;}
   if(eqs(mname,mnlen,"getDefaultUncaughtExceptionHandler"))return default_ueh;
   if(eqs(mname,mnlen,"setUncaughtExceptionHandler")){o->f[3]=args[1];return 0;}
   if(eqs(mname,mnlen,"getUncaughtExceptionHandler")){
    /* Java: the thread's handler, else its group (which is itself
       a handler). The default handler is not returned here. */
    if(o->f[3])return o->f[3];
    ensure_groups();return o->f[6]?o->f[6]:main_group;}
   if(eqs(mname,mnlen,"getThreadGroup")){
    ensure_groups();return o->f[6]?o->f[6]:main_group;}
   if(eqs(mname,mnlen,"isAlive"))return o->f[2]>=0&&gthreads[o->f[2]].state!=2;
   if(eqs(mname,mnlen,"setName")){o->f[1]=args[1];return 0;}
   if(eqs(mname,mnlen,"setDaemon")){
    if(o->f[2]>=0&&gthreads[o->f[2]].state!=2){
     raise_named("java/lang/IllegalThreadStateException");return 0;}
    o->f[4]=args[1];return 0;}
   if(eqs(mname,mnlen,"isDaemon"))return o->f[4];
   if(eqs(mname,mnlen,"setPriority")){
    /* dev63: stored and clamped to the group maximum, as Java;
       scheduling itself is round-robin green threads, priority
       does not order it (stated limit). Outside 1..10 throws. */
    if(args[1]<1||args[1]>10){
     raise_named("java/lang/IllegalArgumentException");return 0;}
    ensure_groups();
    int64_t mx=((Object*)(uintptr_t)(o->f[6]?o->f[6]:main_group))->f[2];
    o->f[5]=args[1]>mx?mx:args[1];return 0;}
   if(eqs(mname,mnlen,"getPriority"))return o->f[5]?o->f[5]:5;
   if(eqs(mname,mnlen,"getId"))return o->f[2]+1;
   if(eqs(mname,mnlen,"getStackTrace")){
    /* dev60: any live thread's trace, closing the dev59 limit.
       frame_chain is global and each Frame carries its tid, so a
       parked green thread's frames are read in place; the guest is
       single-vCPU, so no frame moves during capture. Not started
       or terminated: empty array, as Java. Current thread keeps
       the java.lang.Thread.getStackTrace frame first, as Java. */
    int id=(int)o->f[2];
    if(id<0||id>=gthread_count||gthreads[id].state==2){
     return (int64_t)(uintptr_t)alloc_ref_array(0,"Ljava/lang/StackTraceElement;");}
    if(id!=gcurrent)return capture_trace_tid(0,0,id);
    int64_t arr=capture_trace(0,0);
    int64_t*src=(int64_t*)(uintptr_t)arr; int n=(int)src[-1];
    temp_roots[temp_root_count++]=arr;
    int64_t*a=alloc_ref_array(n+1,"Ljava/lang/StackTraceElement;");
    a[0]=ste_obj(js_from("java.lang.Thread"),js_from("getStackTrace"),
                 js_from("Thread.java"),-1);
    temp_root_count--;
    for(int i=0;i<n;i++)a[1+i]=src[i];
    return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"getAllStackTraces")){
    /* dev60: Map<Thread,StackTraceElement[]> over every live green
       thread, HashMap-shaped (f0 count, f1 keys, f2 vals, f3 cap)
       so the ordinary Map dispatch serves get/containsKey/size.
       The current thread's trace heads with the getAllStackTraces
       frame, as Java; other traces are their slot frames (native
       guest frames do not appear, stated limit). A worker with no
       Thread object yet gets one registered here. */
    Object*map=alloc(sizeof(Object));
    map->f[3]=16;map->f[1]=(int64_t)(uintptr_t)alloc(16*8);
    map->f[2]=(int64_t)(uintptr_t)alloc(16*8);map->f[0]=0;
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)map;
    for(int id=0;id<gthread_count;id++){
     if(gthreads[id].state==2||gthreads[id].state==0)continue;
     if(!thread_objs[id]){Object*t=alloc(sizeof(Object));
      t->f[2]=id;t->f[5]=5;ensure_groups();t->f[6]=main_group;
      t->f[1]=(int64_t)(uintptr_t)js_from(id?"Thread":"main");
      thread_objs[id]=(int64_t)(uintptr_t)t;}
     int64_t arr=capture_trace_tid(0,0,id);
     if(id==gcurrent){
      int64_t*src=(int64_t*)(uintptr_t)arr;int n=(int)src[-1];
      temp_roots[temp_root_count++]=arr;
      int64_t*a=alloc_ref_array(n+1,"Ljava/lang/StackTraceElement;");
      a[0]=ste_obj(js_from("java.lang.Thread"),
                   js_from("getAllStackTraces"),js_from("Thread.java"),-1);
      temp_root_count--;
      for(int i=0;i<n;i++)a[1+i]=src[i];
      arr=(int64_t)(uintptr_t)a;}
     int64_t*keys=(int64_t*)(uintptr_t)map->f[1];
     int64_t*vals=(int64_t*)(uintptr_t)map->f[2];
     keys[map->f[0]]=thread_objs[id];vals[map->f[0]]=arr;map->f[0]++;}
    temp_root_count--;
    return (int64_t)(uintptr_t)map;}
  }


  if(eqs(cname,cnlen,"java/util/concurrent/atomic/AtomicInteger")||
     eqs(cname,cnlen,"java/util/concurrent/atomic/AtomicLong")||
     eqs(cname,cnlen,"java/util/concurrent/atomic/AtomicBoolean")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){o->f[0]=na?args[1]:0;return 0;}
   if(eqs(mname,mnlen,"get"))return o->f[0];
   {int64_t out;if(number_method(args[0],mname,mnlen,&out))return out;} /* dev64 */
   if(eqs(mname,mnlen,"set")||eqs(mname,mnlen,"lazySet")){o->f[0]=args[1];return 0;}
   if(eqs(mname,mnlen,"getAndSet")){int64_t v=o->f[0];o->f[0]=args[1];return v;}
   if(eqs(mname,mnlen,"compareAndSet")||eqs(mname,mnlen,"weakCompareAndSet")){
    if(o->f[0]==args[1]){o->f[0]=args[2];return 1;} return 0;}
   if(eqs(mname,mnlen,"incrementAndGet"))return ++o->f[0];
   if(eqs(mname,mnlen,"decrementAndGet"))return --o->f[0];
   if(eqs(mname,mnlen,"getAndIncrement"))return o->f[0]++;
   if(eqs(mname,mnlen,"getAndDecrement"))return o->f[0]--;
   if(eqs(mname,mnlen,"addAndGet"))return o->f[0]+=args[1];
   if(eqs(mname,mnlen,"getAndAdd")){int64_t v=o->f[0];o->f[0]+=args[1];return v;}
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_from_int(o->f[0]);
  }
  if(eqs(cname,cnlen,"java/util/concurrent/CountDownLatch")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){o->f[0]=args[1];o->f[1]=0;return 0;}
   if(eqs(mname,mnlen,"getCount"))return o->f[0];
   if(eqs(mname,mnlen,"countDown")){
    if(o->f[0]>0)o->f[0]--;
    if(!o->f[0]){for(int i=0;i<o->f[1];i++)gthreads[o->f[10+i]].state=1;o->f[1]=0;}
    return 0;}
   if(eqs(mname,mnlen,"await")){
    int64_t deadline=na>=2?tsc_ns()+args[1]*unit_ns(args[2]):0;
    while(o->f[0]>0){
     if(check_interrupt()){
      for(int i=0;i<o->f[1];i++)if(o->f[10+i]==gcurrent){
       for(int j=i;j<o->f[1]-1;j++)o->f[10+j]=o->f[10+j+1];o->f[1]--;break;}
      gthreads[gcurrent].state=1;return 0;}
     if(deadline&&tsc_ns()>=deadline)return 0;
     int seen=0;for(int i=0;i<o->f[1];i++)if(o->f[10+i]==gcurrent)seen=1;
     if(!seen&&o->f[1]<8)o->f[10+o->f[1]++]=gcurrent;
     if(deadline)schedule();else{gthreads[gcurrent].state=3;schedule();}
    }
    return na>=2?1:0;}
  }
  if(eqs(cname,cnlen,"java/util/concurrent/Semaphore")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){o->f[0]=args[1];o->f[1]=0;return 0;}
   if(eqs(mname,mnlen,"availablePermits"))return o->f[0];
   if(eqs(mname,mnlen,"tryAcquire")){
    int n=na?args[1]:1;
    if(o->f[0]>=n&&!o->f[1]){o->f[0]-=n;return 1;} return 0;}
   if(eqs(mname,mnlen,"acquire")||eqs(mname,mnlen,"acquireUninterruptibly")){
    int unint=eqs(mname,mnlen,"acquireUninterruptibly");
    int n=na?args[1]:1;
    while(o->f[0]<n){
     if(!unint&&check_interrupt()){
      for(int i=0;i<o->f[1];i++)if(o->f[10+i]==gcurrent){
       for(int j=i;j<o->f[1]-1;j++)o->f[10+j]=o->f[10+j+1];o->f[1]--;break;}
      gthreads[gcurrent].state=1;return 0;}
     int seen=0;for(int i=0;i<o->f[1];i++)if(o->f[10+i]==gcurrent)seen=1;
     if(!seen&&o->f[1]<8)o->f[10+o->f[1]++]=gcurrent;
     gthreads[gcurrent].state=3; schedule();
    }
    o->f[0]-=n; return 0;}
   if(eqs(mname,mnlen,"release")){
    o->f[0]+=na?args[1]:1;
    if(o->f[1]){gthreads[o->f[10]].state=1;
     for(int i=1;i<o->f[1];i++)o->f[9+i]=o->f[10+i]; o->f[1]--;}
    return 0;}
   if(eqs(mname,mnlen,"drainPermits")){int64_t v=o->f[0];o->f[0]=0;return v;}
  }
  if(eqs(cname,cnlen,"java/util/Timer")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>"))return 0;
   if(eqs(mname,mnlen,"schedule")||eqs(mname,mnlen,"scheduleAtFixedRate")){
    Object*task=(Object*)(uintptr_t)args[1];
    if(task&&task->cls){
     Method*run=find_method(task->cls,(const uint8_t*)"run",3,(const uint8_t*)"()V",3);
     if(run)thread_start_target(run,args[1]);}
    return 0;}
   if(eqs(mname,mnlen,"cancel")||eqs(mname,mnlen,"purge"))return 0;
  }
  if(eqs(cname,cnlen,"java/util/concurrent/Executors")){
   if(eqs(mname,mnlen,"newFixedThreadPool")||eqs(mname,mnlen,"newSingleThreadExecutor")||
      eqs(mname,mnlen,"newCachedThreadPool")){
    int n=eqs(mname,mnlen,"newSingleThreadExecutor")?1:
          eqs(mname,mnlen,"newCachedThreadPool")?4:(int)args[0];
    if(n<1)n=1; if(n>4)n=4;
    Object*ex=alloc(sizeof(Object)); ex->f[0]=n;
    for(int i=0;i<n;i++)ex->f[110+i]=thread_start_executor((int64_t)(uintptr_t)ex);
    return (int64_t)(uintptr_t)ex;}
  }
  if(eqs(cname,cnlen,"java/util/concurrent/ExecutorService")||
     eqs(cname,cnlen,"java/util/concurrent/ThreadPoolExecutor")||
     eqs(cname,cnlen,"java/util/concurrent/Executor")||
     eqs(cname,cnlen,"java/util/concurrent/AbstractExecutorService")){
   Object*ex=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"submit")||eqs(mname,mnlen,"execute")){
    int is_call=0;
    /* Callable vs Runnable: descriptor names the interface */
    for(int i=0;i<dlen-7;i++)if(desc[i]=='C'&&desc[i+1]=='a'&&desc[i+2]=='l'&&desc[i+3]=='l')is_call=1;
    Object*fo=alloc(sizeof(Object));
    if(ex->f[1]>=32){sputs("executor queue full\n");finish(17);}
    int slot=(int)((ex->f[2]+ex->f[1])%32);
    ex->f[10+slot]=args[1]; ex->f[42+slot]=(int64_t)(uintptr_t)fo;
    ex->f[74+slot]=is_call; ex->f[1]++;
    if(eqs(mname,mnlen,"execute"))fo->f[6]=1; /* dev57: handler, not Future */
    if(na>1){fo->f[1]=args[2];fo->f[3]=1;} /* submit(Runnable,result) preset */
    return (int64_t)(uintptr_t)fo;}
   if(eqs(mname,mnlen,"shutdown")){ex->f[3]=1;return 0;}
   if(eqs(mname,mnlen,"shutdownNow")){
    /* dev57: drain the queue, answer the unstarted tasks as a List
       (ArrayList layout f0 count, f1 keys, f2 vals, f3 cap) and
       cancel their Futures, as ThreadPoolExecutor.shutdownNow does.
       Limit: list holds the original task objects, where Java holds
       FutureTask wrappers for submit()ed tasks. Running tasks are interrupted (dev58). */
    ex->f[3]=1;
    for(int i=0;i<ex->f[0];i++)interrupt_thread((int)ex->f[110+i]); /* dev58 */
    Object*list=alloc(sizeof(Object));
    list->f[3]=256;list->f[1]=(int64_t)(uintptr_t)alloc(256*8);
    list->f[2]=(int64_t)(uintptr_t)alloc(256*8);
    int64_t*keys=(int64_t*)(uintptr_t)list->f[1];
    int64_t*vals=(int64_t*)(uintptr_t)list->f[2];
    while(ex->f[1]>0){
     int slot=(int)ex->f[2];
     keys[list->f[0]]=ex->f[10+slot];vals[list->f[0]]=ex->f[10+slot];
     list->f[0]++;
     Object*fo=ex->f[42+slot]?(Object*)(uintptr_t)ex->f[42+slot]:0;
     if(fo&&!fo->f[0]){fo->f[4]=1;fo->f[0]=1;}
     ex->f[10+slot]=0;ex->f[42+slot]=0;
     ex->f[2]=(slot+1)%32;ex->f[1]--;
    }
    return (int64_t)(uintptr_t)list;}
   if(eqs(mname,mnlen,"isShutdown"))return ex->f[3];
   if(eqs(mname,mnlen,"isTerminated")){
    if(!ex->f[3])return 0;
    for(int i=0;i<ex->f[0];i++)if(gthreads[ex->f[110+i]].state!=2)return 0;
    return 1;}
   if(eqs(mname,mnlen,"awaitTermination")){
    /* dev56: timeout modelled on the TSC clock. Before shutdown it
       waits the timeout out and answers false, as Java does. */
    int64_t deadline=tsc_ns()+args[1]*unit_ns(args[2]);
    for(;;){int done=ex->f[3]!=0;
     if(done)for(int i=0;i<ex->f[0];i++)if(gthreads[ex->f[110+i]].state!=2)done=0;
     if(done)return 1;
     if(check_interrupt())return 0;
     if(tsc_ns()>=deadline)return 0;
     schedule();}}
  }
  if(eqs(cname,cnlen,"java/util/concurrent/Future")){
   /* dev56 layout: f0 done, f1 result, f2 task exception, f3 preset
      result, f4 cancelled, f5 running. */
   Object*fo=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"get")){
    if(na>=2){int64_t deadline=tsc_ns()+args[1]*unit_ns(args[2]);
     while(!fo->f[0]){if(check_interrupt())return 0;
      if(tsc_ns()>=deadline){
       raise_named("java/util/concurrent/TimeoutException");return 0;}
      schedule();}}
    else while(!fo->f[0]){if(check_interrupt())return 0;schedule();}
    if(fo->f[4]){raise_named("java/util/concurrent/CancellationException");return 0;}
    if(fo->f[2]){raise_cause("java/util/concurrent/ExecutionException",fo->f[2]);return 0;}
    return fo->f[1];}
   if(eqs(mname,mnlen,"isDone"))return fo->f[0];
   if(eqs(mname,mnlen,"isCancelled"))return fo->f[4];
   if(eqs(mname,mnlen,"cancel")){
    /* dev58: queued tasks cancel and never run; a running task
       cancels only with mayInterruptIfRunning, which interrupts
       the runner (f7). The Future is done/cancelled at once, as
       FutureTask does; the task's eventual outcome is discarded
       by the worker. cancel(false) on a running task still
       cancels the Future (true) without interrupting, exactly
       as FutureTask does; a later cancel(true) then answers
       false and does not interrupt either. */
    if(fo->f[0])return 0;
    fo->f[4]=1;fo->f[0]=1;
    if(fo->f[5]&&args[1])interrupt_thread((int)fo->f[7]);
    return 1;}
  }
  if(eqs(cname,cnlen,"java/util/concurrent/TimeUnit")){
   Object*uo=(Object*)(uintptr_t)args[0];
   int64_t per=unit_ns(args[0]);
   if(eqs(mname,mnlen,"toNanos"))return args[1]*per;
   if(eqs(mname,mnlen,"toMicros"))return args[1]*per/1000;
   if(eqs(mname,mnlen,"toMillis"))return args[1]*per/1000000;
   if(eqs(mname,mnlen,"toSeconds"))return args[1]*per/1000000000LL;
   if(eqs(mname,mnlen,"toMinutes"))return args[1]*per/60000000000LL;
   if(eqs(mname,mnlen,"toHours"))return args[1]*per/3600000000000LL;
   if(eqs(mname,mnlen,"toDays"))return args[1]*per/86400000000000LL;
   if(eqs(mname,mnlen,"convert"))return args[1]*unit_ns(args[2])/per;
   if(eqs(mname,mnlen,"sleep")){
    if(check_interrupt())return 0;
    int64_t deadline=tsc_ns()+args[1]*per;
    while(tsc_ns()<deadline){if(check_interrupt())return 0;schedule();}
    return 0;}
   if(eqs(mname,mnlen,"name"))return (int64_t)(uintptr_t)js_from(
     per==1?"NANOSECONDS":per==1000?"MICROSECONDS":per==1000000?"MILLISECONDS":
     per==1000000000LL?"SECONDS":per==60000000000LL?"MINUTES":
     per==3600000000000LL?"HOURS":"DAYS");
   (void)uo;
  }




  if(eqs(cname,cnlen,"java/math/RoundingMode")){
   if(eqs(mname,mnlen,"values")){
    int64_t*arr=alloc_ref_array(8,"Ljava/math/RoundingMode;");
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)arr;
    for(int i=0;i<8;i++)arr[i]=rounding_mode_obj(i);
    temp_root_count--;return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"valueOf")){
    JString*j=(JString*)(uintptr_t)args[0];
    for(int i=0;i<8;i++)if(j&&name_is(j,rounding_names_fwd[i]))
     return rounding_mode_obj(i);
    raise_named("java/lang/IllegalArgumentException");return 0;}
   Object*ro=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"name")||eqs(mname,mnlen,"toString"))
    return (int64_t)(uintptr_t)js_from(rounding_names_fwd[ro->f[0]&7]);
   if(eqs(mname,mnlen,"ordinal"))return ro->f[0];
   if(eqs(mname,mnlen,"equals"))return args[0]==args[1];
   if(eqs(mname,mnlen,"hashCode"))return (int64_t)(uintptr_t)ro>>4;
   if(eqs(mname,mnlen,"compareTo")){
    Object*rb=(Object*)(uintptr_t)args[1];
    return ro->f[0]<rb->f[0]?-1:ro->f[0]>rb->f[0]?1:0;}
  }
  if(eqs(cname,cnlen,"java/math/MathContext")){
   Object*a=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){
    a->exc_name=(const uint8_t*)"mathcontext";a->exc_nlen=11;
    if(desc[1]=='L'&&desc_has(desc,dlen,"Ljava/lang/String;")){
     /* "precision=N roundingMode=MODE" */
     JString*j=(JString*)(uintptr_t)args[1];
     int64_t prec=-1,mode=-1;
     if(j){
      const char*pp="precision=";int pi=0;
      while(pp[pi]&&pi<j->len&&j->data[pi]==pp[pi])pi++;
      if(pp[pi]==0){prec=0;int any=0;
       while(pi<j->len&&j->data[pi]>='0'&&j->data[pi]<='9'){
        prec=prec*10+(j->data[pi]-'0');pi++;any=1;}
       if(!any)prec=-1;
       const char*mp=" roundingMode=";int mi=0;
       while(mp[mi]&&pi+mi<j->len&&j->data[pi+mi]==mp[mi])mi++;
       if(mp[mi]==0){pi+=mi;
        for(int i=0;i<8;i++){const char*rn=rounding_names_fwd[i];int k=0;
         while(rn[k]&&pi+k<j->len&&j->data[pi+k]==rn[k])k++;
         if(rn[k]==0&&pi+k==j->len)mode=i;}}}}
     if(prec<0||mode<0){
      raise_named("java/lang/IllegalArgumentException");return 0;}
     a->f[0]=prec;a->f[1]=mode;return 0;}
    if(args[1]<0){
     raise_named("java/lang/IllegalArgumentException");return 0;}
    a->f[0]=args[1];
    a->f[1]=na>1?((Object*)(uintptr_t)args[2])->f[0]:4; /* HALF_UP */
    return 0;}
   if(eqs(mname,mnlen,"getPrecision"))return a->f[0];
   if(eqs(mname,mnlen,"getRoundingMode"))return rounding_mode_obj(a->f[1]);
   if(eqs(mname,mnlen,"toString"))return mc_to_string(a);
   if(eqs(mname,mnlen,"equals")){
    Object*b=(Object*)(uintptr_t)args[1];
    return b&&b->exc_nlen==11&&eqs(b->exc_name,11,"mathcontext")&&
           a->f[0]==b->f[0]&&a->f[1]==b->f[1];}
   if(eqs(mname,mnlen,"hashCode"))
    return (int32_t)(a->f[0]*31+a->f[1]); /* consistent with equals */
  }
  if(eqs(cname,cnlen,"java/math/BigDecimal")){
   Object*a=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"valueOf")){
    if(desc[1]=='D'){ /* dev70: canonical, not six digits */
     int err;int64_t r=dec_valueof_double((uint64_t)args[0],&err);
     if(err){raise_named("java/lang/NumberFormatException");return 0;}
     return r;}
    if(na>1)return dec_make(big_from_int(args[0]),args[1]);
    return dec_make(big_from_int(args[0]),0);}
   if(eqs(mname,mnlen,"<init>")){
    /* dev69: exponent and leading + in the String form (the
       scientific toString output now round-trips), BigInteger
       forms, and a trailing MathContext on every form. */
    int has_mc=desc_has(desc,dlen,"MathContext");
    Object*mc=has_mc?(Object*)(uintptr_t)args[na]:0;
    int64_t unscaled=0,scale=0;
    if(desc[1]=='['){ /* dev70: char[] forms */
     if(!args[1]){raise_named("java/lang/NullPointerException");return 0;}
     int64_t*arr=(int64_t*)(uintptr_t)args[1];
     int64_t alen=arr[-1],off=0,len=alen;
     if(desc[3]=='I'){off=args[2];len=args[3];}
     if(off<0||len<0||off+len>alen){
      raise_named("java/lang/NumberFormatException");return 0;}
     char buf[1024];
     if(len>1000){raise_named("java/lang/NumberFormatException");return 0;}
     for(int64_t i=0;i<len;i++)
      buf[i]=arr[off+i]>=0&&arr[off+i]<128?(char)arr[off+i]:'?';
     int err;int64_t r=dec_parse_buf(buf,(int)len,&err);
     if(err){raise_named("java/lang/NumberFormatException");return 0;}
     Object*ro=(Object*)(uintptr_t)r;unscaled=ro->f[0];scale=ro->f[1];
    } else if(desc_has(desc,dlen,"Ljava/lang/String;")){
     JString*j=(JString*)(uintptr_t)args[1];
     int i=0,neg=0,seen_dot=0,any=0;int64_t exp=0;
     if(j&&i<j->len&&(j->data[i]=='-'||j->data[i]=='+')){
      neg=j->data[i]=='-';i++;}
     Object*cur=(Object*)(uintptr_t)big_from_int(0);
     for(;j&&i<j->len;i++){
      if(j->data[i]=='.'){if(seen_dot)break;seen_dot=1;continue;}
      if(j->data[i]=='e'||j->data[i]=='E'){
       i++;int eneg=0;
       if(i<j->len&&(j->data[i]=='-'||j->data[i]=='+')){
        eneg=j->data[i]=='-';i++;}
       int eany=0;
       for(;i<j->len&&j->data[i]>='0'&&j->data[i]<='9';i++){
        exp=exp*10+(j->data[i]-'0');eany=1;}
       if(!eany)any=0;
       if(eneg)exp=-exp;
       break;}
      if(j->data[i]<'0'||j->data[i]>'9')break;
      any=1;
      cur=(Object*)(uintptr_t)big_add(
        (Object*)(uintptr_t)big_mul(cur,(Object*)(uintptr_t)big_from_int(10)),
        (Object*)(uintptr_t)big_from_int(j->data[i]-'0'));
      if(seen_dot)scale++;}
     if(!any||(j&&i<j->len)){
      raise_named("java/lang/NumberFormatException");return 0;}
     scale-=exp;
     unscaled=big_make(neg?-cur->f[0]:cur->f[0],
      (int64_t*)(uintptr_t)cur->f[1],(int)cur->f[2]);
    } else if(desc_has(desc,dlen,"BigInteger")){
     unscaled=args[1];
     scale=(na>1&&!has_mc)||na>2?args[2]:0;
    } else if(desc[1]=='D'){ /* dev70: exact binary expansion */
     int err;int64_t r=dec_from_double_bits((uint64_t)args[1],&err);
     if(err){raise_named("java/lang/NumberFormatException");return 0;}
     Object*ro=(Object*)(uintptr_t)r;unscaled=ro->f[0];scale=ro->f[1];
    } else { /* int / long */
     unscaled=big_from_int(args[1]);scale=0;}
    a->exc_name=(const uint8_t*)"bigdec";a->exc_nlen=6;
    a->f[0]=unscaled;a->f[1]=scale;
    if(has_mc){
     int err;int64_t r=dec_apply_mc(a,mc,&err);
     if(err){raise_named("java/lang/ArithmeticException");return 0;}
     Object*ro=(Object*)(uintptr_t)r;a->f[0]=ro->f[0];a->f[1]=ro->f[1];}
    return 0;}
   Object*b=na?(Object*)(uintptr_t)args[1]:0;
   if(eqs(mname,mnlen,"add")||eqs(mname,mnlen,"subtract")||
      eqs(mname,mnlen,"multiply")){
    int64_t r;
    if(eqs(mname,mnlen,"multiply"))
     r=dec_make(big_mul(dec_unscaled(a),dec_unscaled(b)),a->f[1]+b->f[1]);
    else{
     int64_t scale=a->f[1]>b->f[1]?a->f[1]:b->f[1];
     Object*ua=(Object*)(uintptr_t)dec_align(a,scale);
     Object*ub=(Object*)(uintptr_t)dec_align(b,scale);
     if(eqs(mname,mnlen,"subtract"))
      ub=(Object*)(uintptr_t)big_make((int)-ub->f[0],(int64_t*)(uintptr_t)ub->f[1],(int)ub->f[2]);
     r=dec_make(big_add(ua,ub),scale);}
    if(desc_has(desc,dlen,"MathContext")){ /* dev69 */
     int err;r=dec_apply_mc((Object*)(uintptr_t)r,
      (Object*)(uintptr_t)args[2],&err);
     if(err){raise_named("java/lang/ArithmeticException");return 0;}}
    return r;}
   if(eqs(mname,mnlen,"divide")){
    /* dev68: rounding mode honoured; divide(divisor) is exact or
       ArithmeticException, division by zero refuses. dev69: divide(divisor,
       MathContext) rounds to the context precision in one
       rounding; precision 0 is the exact divide. */
    if(!dec_unscaled(b)->f[0]){
     raise_named("java/lang/ArithmeticException");return 0;}
    if(desc_has(desc,dlen,"MathContext")&&
       ((Object*)(uintptr_t)args[2])->f[0]){
     int err;int64_t r=dec_divide_mc(a,b,
      (Object*)(uintptr_t)args[2],&err);
     if(err){raise_named("java/lang/ArithmeticException");return 0;}
     return r;}
    if(na==1||desc_has(desc,dlen,"MathContext")){
     /* dev68: exact or ArithmeticException. Termination first:
        strip factors 2 and 5 from |b.unscaled|; the rest must
        divide a.unscaled, else the decimal does not terminate
        and Java throws at once. */
     /* dev71: no 64-extra-digit cap. Factor |b.unscaled| as
        d*2^x*5^y (d coprime to 10); termination needs d | a.
        The exact quotient is (a/d)*2^(k-x)*5^(k-y) at scale
        s0+k, k=max(x,y), trailing zeros stripped back down to
        the preferred scale s0 (1.00/2 is 0.50, 10/4 is 2.5,
        1/2^200 is exact at scale 261). */
     Object*d=(Object*)(uintptr_t)big_make(1,
      (int64_t*)(uintptr_t)dec_unscaled(b)->f[1],(int)dec_unscaled(b)->f[2]);
     int64_t ex[2]={0,0};
     for(int fi=0;fi<2;fi++){int64_t f=fi?5:2;
      int64_t chunk=fi?12:29;int64_t cf=1;
      for(int64_t i=0;i<chunk;i++)cf*=f;
      for(;;){
       Object*r=(Object*)(uintptr_t)big_divmod(d,(Object*)(uintptr_t)big_from_int(cf),1);
       if(r->f[0])break;
       d=(Object*)(uintptr_t)big_divmod(d,(Object*)(uintptr_t)big_from_int(cf),0);
       ex[fi]+=chunk;}
      for(;;){
       Object*r=(Object*)(uintptr_t)big_divmod(d,(Object*)(uintptr_t)big_from_int(f),1);
       if(r->f[0])break;
       d=(Object*)(uintptr_t)big_divmod(d,(Object*)(uintptr_t)big_from_int(f),0);
       ex[fi]++;}}
     Object*q=dec_unscaled(a);
     if(d->f[2]>1||((int64_t*)(uintptr_t)d->f[1])[0]!=1){
      Object*r=(Object*)(uintptr_t)big_divmod(q,d,1);
      if(r->f[0]){raise_named("java/lang/ArithmeticException");return 0;}
      q=(Object*)(uintptr_t)big_divmod(q,d,0);}
     if(dec_unscaled(b)->f[0]<0&&q->f[0])
      q=(Object*)(uintptr_t)big_make((int)-q->f[0],
       (int64_t*)(uintptr_t)q->f[1],(int)q->f[2]);
     int64_t k=ex[0]>ex[1]?ex[0]:ex[1];
     if(k>20000){raise_named("java/lang/ArithmeticException");return 0;}
     q=(Object*)(uintptr_t)big_mul_pow_small(q,2,k-ex[0]);
     q=(Object*)(uintptr_t)big_mul_pow_small(q,5,k-ex[1]);
     int64_t s0=a->f[1]-b->f[1];
     if(!q->f[0])return dec_make(big_from_int(0),s0);
     int64_t sc=s0+k;
     while(sc>s0&&q->f[0]){
      Object*r=(Object*)(uintptr_t)big_divmod(q,(Object*)(uintptr_t)big_from_int(10),1);
      if(r->f[0])break;
      q=(Object*)(uintptr_t)big_divmod(q,(Object*)(uintptr_t)big_from_int(10),0);
      sc--;}
     return dec_make((int64_t)(uintptr_t)q,sc);}
    int64_t scale=na>2?args[2]:a->f[1];
    int64_t mode=desc_has(desc,dlen,"RoundingMode")
     ?((Object*)(uintptr_t)args[na>2?3:2])->f[0]:args[na>2?3:2];
    int err;int64_t r=dec_divide_scaled(a,b,scale,mode,&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
   if(eqs(mname,mnlen,"setScale")){
    /* dev68: mode honoured; setScale(scale) alone is UNNECESSARY,
       as Java specifies, not silent truncation. */
    int64_t ns=args[1];
    if(ns>=a->f[1])return dec_make(dec_align(a,ns),ns);
    int64_t mode=na>1?(desc_has(desc,dlen,"RoundingMode")
     ?((Object*)(uintptr_t)args[2])->f[0]:args[2]):7;
    Object*den=(Object*)(uintptr_t)big_from_int(1);
    for(int64_t i=ns;i<a->f[1];i++)
     den=(Object*)(uintptr_t)big_mul(den,(Object*)(uintptr_t)big_from_int(10));
    int err;int64_t q=dec_round_div(dec_unscaled(a),den,mode,&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return dec_make(q,ns);}
   if(eqs(mname,mnlen,"scale"))return a->f[1];
   if(eqs(mname,mnlen,"unscaledValue"))return a->f[0];
   if(eqs(mname,mnlen,"compareTo")){ /* dev76: no scale blowup */
    if(!args[1]){
     raise_named("java/lang/NullPointerException");return 0;}
    return dec_compare(a,b);}
   if(eqs(mname,mnlen,"min")||eqs(mname,mnlen,"max")){ /* dev76 */
    if(!args[1]){
     raise_named("java/lang/NullPointerException");return 0;}
    int c=dec_compare(a,b);
    int take_a=eqs(mname,mnlen,"min")?c<=0:c>=0;
    return take_a?args[0]:args[1];}
   if(eqs(mname,mnlen,"equals"))
    return a->f[1]==b->f[1]&&dec_unscaled(a)->f[0]==dec_unscaled(b)->f[0]&&
           big_cmp_abs(dec_unscaled(a),dec_unscaled(b))==0;
   if(eqs(mname,mnlen,"negate")||eqs(mname,mnlen,"abs")||
      eqs(mname,mnlen,"plus")||eqs(mname,mnlen,"round")){
    int64_t r;
    if(eqs(mname,mnlen,"round")||eqs(mname,mnlen,"plus"))
     r=(int64_t)(uintptr_t)a;
    else{
     Object*u=dec_unscaled(a);
     int sign=eqs(mname,mnlen,"negate")?(int)-u->f[0]:(u->f[0]?1:0);
     r=dec_make(big_make(sign,(int64_t*)(uintptr_t)u->f[1],(int)u->f[2]),a->f[1]);}
    if(desc_has(desc,dlen,"MathContext")){ /* dev69 */
     int err;r=dec_apply_mc((Object*)(uintptr_t)r,
      (Object*)(uintptr_t)args[1],&err);
     if(err){raise_named("java/lang/ArithmeticException");return 0;}}
    return r;}
   if(eqs(mname,mnlen,"sqrt")){ /* dev70 */
    int err;int64_t r=dec_sqrt_mc(a,(Object*)(uintptr_t)args[1],&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
   if(eqs(mname,mnlen,"precision")) /* dev69 */
    return big_digits(dec_unscaled(a));
   if(eqs(mname,mnlen,"pow")){ /* dev69, limits fixed dev75 */
    /* dev75 faults in the dev69 form, checked on host JDK 21:
       pow(n, mc) with mc precision 0 and n<0 answered a value
       (JDK: ArithmeticException even when the reciprocal is
       exact, 10^-3 included); 0^-1 with a MathContext divided
       by zero inside dec_divide_mc instead of refusing; a
       null MathContext was dereferenced; and an exponent past
       the JDK limits (plain n>999999999, MathContext precision
       >0 with |n|>9999999) looped instead of refusing. The
       exact power is now built by squaring, and an exact
       intermediate over 4500 digits refuses ArithmeticException
       (stated cap) rather than overrunning the limb buffers
       or looping -- so a large-exponent MathContext pow the
       JDK rounds as it goes can refuse here. Bases 0 and
       unscaled +-1 are exact at any allowed exponent. */
    int64_t n=args[1];
    int has_mc=desc_has(desc,dlen,"MathContext");
    Object*mc=has_mc?(Object*)(uintptr_t)args[2]:0;
    if(has_mc&&!mc){
     raise_named("java/lang/NullPointerException");return 0;}
    if(n<0&&(!has_mc||!mc->f[0])){
     raise_named("java/lang/ArithmeticException");return 0;}
    if(!has_mc&&n>999999999){
     raise_named("java/lang/ArithmeticException");return 0;}
    if(has_mc&&mc->f[0]>0&&(n>9999999||n<-9999999)){
     raise_named("java/lang/ArithmeticException");return 0;}
    Object*ua=dec_unscaled(a);
    int64_t m=n<0?-n:n;
    if(n<0&&!ua->f[0]){
     raise_named("java/lang/ArithmeticException");return 0;}
    int64_t r;
    int ua_is_one=ua->f[2]==1&&
     ((int64_t*)(uintptr_t)ua->f[1])[0]==1;
    if(!ua->f[0]||ua_is_one){
     /* 0^m is 0 at scale scale*m (0.00^2 is 0.0000); (+-1 at
        any scale)^m keeps unscaled +-1 at scale scale*m for
        m>=0. A result scale outside the int range refuses. */
     if(n<0){ /* unscaled +-1, reciprocal through divide_mc */
      int64_t rs=a->f[1]*m;
      if(rs>2147483647LL||rs<-2147483648LL){
       raise_named("java/lang/ArithmeticException");return 0;}
      int64_t base=dec_make(big_from_int(
       ua->f[0]<0&&(m&1)?-1:1),rs);
      Object*one=(Object*)(uintptr_t)dec_make(big_from_int(1),0);
      int err;r=dec_divide_mc(one,(Object*)(uintptr_t)base,mc,&err);
      if(err){raise_named("java/lang/ArithmeticException");return 0;}
      return r;}
     int64_t rs=a->f[1]*n;
     if(rs>2147483647LL||rs<-2147483648LL){
      raise_named("java/lang/ArithmeticException");return 0;}
     int64_t un=!ua->f[0]?(n==0?1:0):
      (ua->f[0]<0&&(n&1)?-1:1);
     r=dec_make(big_from_int(un),n==0?0:rs);}
    else{
     if(m>4500/big_digits(ua)){
      raise_named("java/lang/ArithmeticException");return 0;}
     int64_t rs=a->f[1]*m;
     if(n>=0&&(rs>2147483647LL||rs<-2147483648LL)&&
        (!has_mc||!mc->f[0])){
      raise_named("java/lang/ArithmeticException");return 0;}
     Object*u=(Object*)(uintptr_t)big_from_int(1);
     Object*base=ua;int64_t e=m;
     while(e){
      if(e&1)u=(Object*)(uintptr_t)big_mul(u,base);
      e>>=1;
      if(e)base=(Object*)(uintptr_t)big_mul(base,base);}
     r=dec_make((int64_t)(uintptr_t)u,rs);
     if(n<0){
      Object*one=(Object*)(uintptr_t)dec_make(big_from_int(1),0);
      int err;r=dec_divide_mc(one,(Object*)(uintptr_t)r,mc,&err);
      if(err){raise_named("java/lang/ArithmeticException");return 0;}
      return r;}}
    if(has_mc){
     int err;r=dec_apply_mc((Object*)(uintptr_t)r,mc,&err);
     if(err){raise_named("java/lang/ArithmeticException");return 0;}}
    return r;}
   if(eqs(mname,mnlen,"ulp")) /* dev75 */
    return dec_make(big_from_int(1),a->f[1]);
   if(eqs(mname,mnlen,"scaleByPowerOfTen")){ /* dev75 */
    int64_t ns=a->f[1]-args[1];
    if(ns>2147483647LL||ns<-2147483648LL){
     raise_named("java/lang/ArithmeticException");return 0;}
    return dec_make(a->f[0],ns);}
   if(eqs(mname,mnlen,"divideToIntegralValue")||
      eqs(mname,mnlen,"remainder")){ /* dev75 */
    int has_mc=desc_has(desc,dlen,"MathContext");
    Object*mc=has_mc?(Object*)(uintptr_t)args[2]:0;
    if(!args[1]||(has_mc&&!mc)){
     raise_named("java/lang/NullPointerException");return 0;}
    if(!dec_unscaled(b)->f[0]){
     raise_named("java/lang/ArithmeticException");return 0;}
    int err;int64_t r=eqs(mname,mnlen,"remainder")
     ?dec_remainder(a,b,mc,&err)
     :dec_divide_integral(a,b,mc,&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
   if(eqs(mname,mnlen,"divideAndRemainder")){ /* dev76 */
    /* The pair is exactly (divideToIntegralValue, remainder)
       in both forms -- checked against host JDK 21 over
       139916 random cases plus the scale extremes in proof76,
       MathContext precision refusal included (the quotient is
       never rounded, the remainder never rounded either).
       Null divisor or MathContext refuses NullPointerException
       before the zero-divisor ArithmeticException, as the JDK.
       The dev75 4500-digit cap is inherited: an intermediate
       or result over 4500 digits refuses ArithmeticException
       where the JDK would allocate it. */
    int has_mc=desc_has(desc,dlen,"MathContext");
    Object*mc=has_mc?(Object*)(uintptr_t)args[2]:0;
    if(!args[1]||(has_mc&&!mc)){
     raise_named("java/lang/NullPointerException");return 0;}
    if(!dec_unscaled(b)->f[0]){
     raise_named("java/lang/ArithmeticException");return 0;}
    int err;int64_t q=dec_divide_integral(a,b,mc,&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    temp_roots[temp_root_count++]=q;
    int64_t r=dec_remainder(a,b,mc,&err);
    if(err){temp_root_count--;
     raise_named("java/lang/ArithmeticException");return 0;}
    temp_roots[temp_root_count++]=r;
    int64_t*arr=alloc_ref_array(2,"Ljava/math/BigDecimal;");
    arr[0]=q;arr[1]=r;temp_root_count-=2;
    return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"toBigInteger")||
      eqs(mname,mnlen,"toBigIntegerExact")){ /* dev75 */
    int err;int64_t r=dec_to_bigint(a,
     eqs(mname,mnlen,"toBigIntegerExact"),&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
   if(eqs(mname,mnlen,"byteValueExact")||
      eqs(mname,mnlen,"shortValueExact")||
      eqs(mname,mnlen,"intValueExact")||
      eqs(mname,mnlen,"longValueExact")){ /* dev75 */
    int bits=eqs(mname,mnlen,"byteValueExact")?8:
     eqs(mname,mnlen,"shortValueExact")?16:
     eqs(mname,mnlen,"intValueExact")?32:64;
    int err;int64_t bi=dec_to_bigint(a,1,&err);
    int64_t out;
    if(err||!big_exact((Object*)(uintptr_t)bi,bits,&out)){
     raise_named("java/lang/ArithmeticException");return 0;}
    return out;}
   if(eqs(mname,mnlen,"signum"))return dec_unscaled(a)->f[0];
   if(eqs(mname,mnlen,"movePointRight")||eqs(mname,mnlen,"movePointLeft")){
    int64_t ns=a->f[1]+(eqs(mname,mnlen,"movePointRight")?-args[1]:args[1]);
    if(ns<0)return dec_make(dec_align(a,a->f[1]-ns),0);
    return dec_make(a->f[0],ns);}
   if(eqs(mname,mnlen,"stripTrailingZeros")){
    /* dev69: full Java form -- scale goes negative (600.0 ->
       6E+2) and zero answers scale 0 (0.00 -> 0); dev68 stopped
       at scale 0 and left zero untouched. */
    Object*u=dec_unscaled(a);int64_t scale=a->f[1];
    if(!u->f[0])return dec_make(big_from_int(0),0);
    for(;;){
     Object*r=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(10),1);
     if(r->f[0])break;
     u=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(10),0);scale--;}
    return dec_make((int64_t)(uintptr_t)u,scale);}
   {int64_t out;if(number_method(args[0],mname,mnlen,&out))return out;} /* dev64 */
   if(eqs(mname,mnlen,"intValue")||eqs(mname,mnlen,"longValue")){
    Object*u=dec_unscaled(a);
    for(int64_t i=0;i<a->f[1];i++)
     u=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(10),0);
    int64_t*la=(int64_t*)(uintptr_t)u->f[1];int64_t v=0;
    for(int i=(int)u->f[2]-1;i>=0;i--)v=v*1000000000+la[i];
    return u->f[0]*v;}
   if(eqs(mname,mnlen,"doubleValue")||eqs(mname,mnlen,"floatValue")){
    Object*u=dec_unscaled(a);
    int64_t*la=(int64_t*)(uintptr_t)u->f[1];double v=0;
    for(int i=(int)u->f[2]-1;i>=0;i--)v=v*1000000000+la[i];
    v*=u->f[0];
    for(int64_t i=0;i<a->f[1];i++)v/=10;
    int64_t out;__builtin_memcpy(&out,&v,8);return out;}
   if(eqs(mname,mnlen,"hashCode")) /* dev71: JDK value */
    return (int32_t)(31*big_hash_code(dec_unscaled(a))+a->f[1]);
   if(eqs(mname,mnlen,"toString"))return dec_to_string(a); /* dev69 */
   if(eqs(mname,mnlen,"toPlainString"))return dec_plain_string(a);
   if(eqs(mname,mnlen,"toEngineeringString"))
    return dec_sci_string(a,1);
  }
  if(eqs(cname,cnlen,"java/math/BigInteger")){
   Object*a=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"valueOf"))return big_from_int(args[0]);
   if(eqs(mname,mnlen,"probablePrime")){ /* dev74 static */
    if(args[0]<2){raise_named("java/lang/ArithmeticException");return 0;}
    if(!args[1]){raise_named("java/lang/NullPointerException");return 0;}
    int err;int64_t r=big_probable_prime_gen(args[0],100,
     (Object*)(uintptr_t)args[1],&err);
    if(err==1){raise_named("java/security/NoSuchAlgorithmException");return 0;}
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
   if(eqs(mname,mnlen,"<init>")){
    /* dev73: String (strict, leading + accepted), String/radix,
       byte[] two's complement, signum/magnitude, and (dev74)
       the Random constructors. */
    int err;int64_t r;
    if(desc[1]=='['){ /* ([B)V */
     if(!args[1]){raise_named("java/lang/NullPointerException");return 0;}
     int64_t*arr=(int64_t*)(uintptr_t)args[1];
     r=big_from_twos_bytes(arr,arr[-1],&err);}
    else if(desc[1]=='I'&&desc_has(desc,dlen,"[B")){ /* (I[B)V */
     if(!args[2]){raise_named("java/lang/NullPointerException");return 0;}
     int64_t*arr=(int64_t*)(uintptr_t)args[2];
     r=big_from_sign_mag(args[1],arr,arr[-1],&err);}
    else if(desc[1]=='L'){ /* (Ljava/lang/String;[I])V */
     if(!args[1]){raise_named("java/lang/NullPointerException");return 0;}
     r=big_parse_radix((JString*)(uintptr_t)args[1],
       na>1?args[2]:10,&err);}
    else if(desc_has(desc,dlen,"Random")){ /* dev74 Random ctors */
     if(na==2){ /* (int numBits, Random): uniform [0, 2^numBits) */
      if(args[1]<0){raise_named("java/lang/IllegalArgumentException");return 0;}
      if(!args[2]){raise_named("java/lang/NullPointerException");return 0;}
      r=big_random_bits(args[1],(Object*)(uintptr_t)args[2],&err);}
     else{ /* (int bitLength, int certainty, Random) */
      if(args[1]<2){raise_named("java/lang/ArithmeticException");return 0;}
      if(!args[3]){raise_named("java/lang/NullPointerException");return 0;}
      r=big_probable_prime_gen(args[1],args[2],
       (Object*)(uintptr_t)args[3],&err);}
     if(err==1){raise_named("java/security/NoSuchAlgorithmException");return 0;}
     if(err){raise_named("java/lang/ArithmeticException");return 0;}}
    else{raise_named("java/lang/UnsupportedOperationException");return 0;}
    if(err){raise_named("java/lang/NumberFormatException");return 0;}
    Object*cur=(Object*)(uintptr_t)r;
    a->exc_name=(const uint8_t*)"bigint";a->exc_nlen=6;
    a->f[0]=cur->f[0];a->f[1]=cur->f[1];a->f[2]=cur->f[2];
    return 0;}
   Object*b=na?(Object*)(uintptr_t)args[1]:0;
   if(eqs(mname,mnlen,"add"))return big_add(a,b);
   if(eqs(mname,mnlen,"subtract")){
    Object*nb=(Object*)(uintptr_t)big_make((int)-b->f[0],(int64_t*)(uintptr_t)b->f[1],(int)b->f[2]);
    return big_add(a,nb);}
   if(eqs(mname,mnlen,"multiply"))return big_mul(a,b);
   if(eqs(mname,mnlen,"divide")||eqs(mname,mnlen,"remainder")){
    if(!b->f[0]){raise_named("java/lang/ArithmeticException");return 0;}
    return big_divmod(a,b,!eqs(mname,mnlen,"divide"));}
   if(eqs(mname,mnlen,"mod")){ /* dev72: JDK mod, was remainder */
    if(b->f[0]<=0){raise_named("java/lang/ArithmeticException");return 0;}
    return big_mod_pos(a,b);}
   if(eqs(mname,mnlen,"modInverse")){ /* dev72 */
    if(b->f[0]<=0){raise_named("java/lang/ArithmeticException");return 0;}
    int err;int64_t r=big_mod_inverse(a,b,&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
   if(eqs(mname,mnlen,"modPow")){ /* dev72: b=exponent, args[2]=modulus */
    Object*mod=(Object*)(uintptr_t)args[2];
    if(mod->f[0]<=0){raise_named("java/lang/ArithmeticException");return 0;}
    uint32_t mw[BW_MAX];int mn=big_words(mod,mw);
    if(mn==1&&mw[0]==1)return big_from_int(0); /* JDK, any exponent */
    if(b->f[0]<0){ /* negative exponent via the inverse, as JDK */
     int err;int64_t inv=big_mod_inverse(a,mod,&err);
     if(err){raise_named("java/lang/ArithmeticException");return 0;}
     Object*em=(Object*)(uintptr_t)big_make(1,
      (int64_t*)(uintptr_t)b->f[1],(int)b->f[2]);
     return big_mod_pow((Object*)(uintptr_t)inv,em,mod);}
    return big_mod_pow(a,b,mod);}
   if(eqs(mname,mnlen,"and"))return big_bitwise(a,b,0); /* dev72 */
   if(eqs(mname,mnlen,"andNot"))return big_bitwise(a,b,3); /* dev73 */
   if(eqs(mname,mnlen,"toByteArray"))return big_to_byte_array(a); /* dev73 */
   if(eqs(mname,mnlen,"divideAndRemainder")){ /* dev73 */
    if(!b->f[0]){raise_named("java/lang/ArithmeticException");return 0;}
    int64_t q=big_divmod(a,b,0);
    temp_roots[temp_root_count++]=q;
    int64_t r=big_divmod(a,b,1);
    temp_roots[temp_root_count++]=r;
    int64_t*arr=alloc_ref_array(2,"Ljava/math/BigInteger;");
    arr[0]=q;arr[1]=r;temp_root_count-=2;
    return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"or"))return big_bitwise(a,b,1);
   if(eqs(mname,mnlen,"xor"))return big_bitwise(a,b,2);
   if(eqs(mname,mnlen,"not")){
    Object*na=(Object*)(uintptr_t)big_make((int)-a->f[0],
     (int64_t*)(uintptr_t)a->f[1],(int)a->f[2]);
    return big_add(na,(Object*)(uintptr_t)big_from_int(-1));}
   if(eqs(mname,mnlen,"bitLength"))return big_bit_length(a);
   if(eqs(mname,mnlen,"bitCount"))return big_bit_count(a);
   if(eqs(mname,mnlen,"getLowestSetBit"))return big_lowest_set_bit(a);
   if(eqs(mname,mnlen,"testBit")||eqs(mname,mnlen,"setBit")||
      eqs(mname,mnlen,"clearBit")||eqs(mname,mnlen,"flipBit")){
    if(args[1]<0){raise_named("java/lang/ArithmeticException");return 0;}
    int bit=big_test_bit(a,args[1]);
    if(eqs(mname,mnlen,"testBit"))return bit;
    int set=eqs(mname,mnlen,"setBit");
    int clear=eqs(mname,mnlen,"clearBit");
    if((set&&bit)||(clear&&!bit))return (int64_t)(uintptr_t)a;
    Object*p2=(Object*)(uintptr_t)big_mul_pow_small(
     (Object*)(uintptr_t)big_from_int(1),2,args[1]);
    if(bit){ /* clearing a set bit subtracts 2^n */
     Object*np2=(Object*)(uintptr_t)big_make(-1,
      (int64_t*)(uintptr_t)p2->f[1],(int)p2->f[2]);
     return big_add(a,np2);}
    return big_add(a,p2);}
   if(eqs(mname,mnlen,"negate"))return big_make((int)-a->f[0],(int64_t*)(uintptr_t)a->f[1],(int)a->f[2]);
   if(eqs(mname,mnlen,"abs"))return big_make(a->f[0]?1:0,(int64_t*)(uintptr_t)a->f[1],(int)a->f[2]);
   if(eqs(mname,mnlen,"pow")){
    if(args[1]<0){raise_named("java/lang/ArithmeticException");return 0;} /* dev72 */
    Object*r=(Object*)(uintptr_t)big_from_int(1);
    for(int i=0;i<args[1];i++)r=(Object*)(uintptr_t)big_mul(r,a);
    return (int64_t)(uintptr_t)r;}
   if(eqs(mname,mnlen,"compareTo")){
    if(a->f[0]!=b->f[0])return a->f[0]<b->f[0]?-1:1;
    int c=big_cmp_abs(a,b);return a->f[0]<0?-c:c;}
   if(eqs(mname,mnlen,"equals"))return a->f[0]==b->f[0]&&big_cmp_abs(a,b)==0;
   if(eqs(mname,mnlen,"signum"))return a->f[0];
   if(eqs(mname,mnlen,"shiftLeft")||eqs(mname,mnlen,"shiftRight")){
    /* dev71: shiftLeft multiplies by 2^n, shiftRight is floor
       division by 2^n (arithmetic shift: -3>>1 is -2, -1>>99
       is -1); negative counts reverse direction, as Java. */
    int64_t n=args[1];
    int left=eqs(mname,mnlen,"shiftLeft");
    if(n<0){left=!left;n=-n;}
    if(!a->f[0]||!n)return (int64_t)(uintptr_t)a;
    if(left)return big_mul_pow_small(a,2,n);
    Object*u=(Object*)(uintptr_t)big_make(1,
     (int64_t*)(uintptr_t)a->f[1],(int)a->f[2]);
    for(int64_t i=0;i<n&&u->f[0];i++)
     u=(Object*)(uintptr_t)big_divmod(u,(Object*)(uintptr_t)big_from_int(2),0);
    if(a->f[0]<0){
     /* floor: if any discarded bit was set, magnitude grows by 1;
        equivalently -((|a|-1)>>n)-1 */
     Object*am1=(Object*)(uintptr_t)big_add(
      (Object*)(uintptr_t)big_make(1,(int64_t*)(uintptr_t)a->f[1],(int)a->f[2]),
      (Object*)(uintptr_t)big_from_int(-1));
     for(int64_t i=0;i<n&&am1->f[0];i++)
      am1=(Object*)(uintptr_t)big_divmod(am1,(Object*)(uintptr_t)big_from_int(2),0);
     Object*mag=(Object*)(uintptr_t)big_add(am1,(Object*)(uintptr_t)big_from_int(1));
     return big_make(-1,(int64_t*)(uintptr_t)mag->f[1],(int)mag->f[2]);}
    return (int64_t)(uintptr_t)u;}
   if(eqs(mname,mnlen,"hashCode"))return big_hash_code(a); /* dev71 */
   if(eqs(mname,mnlen,"toString")) /* dev73: radix form, invalid radix is 10 (JDK) */
    return na?big_to_radix_string(a,args[1]):big_to_string(a);
   {int64_t out;if(number_method(args[0],mname,mnlen,&out))return out;} /* dev64 */
   if(eqs(mname,mnlen,"intValue")||eqs(mname,mnlen,"longValue")){
    int64_t*la=(int64_t*)(uintptr_t)a->f[1];int64_t v=0;
    for(int i=(int)a->f[2]-1;i>=0;i--)v=v*1000000000+la[i];
    return a->f[0]*v;}
   if(eqs(mname,mnlen,"gcd")){
    Object*x=(Object*)(uintptr_t)big_make(a->f[0]?1:0,(int64_t*)(uintptr_t)a->f[1],(int)a->f[2]);
    Object*y=(Object*)(uintptr_t)big_make(b->f[0]?1:0,(int64_t*)(uintptr_t)b->f[1],(int)b->f[2]);
    while(y->f[0]){Object*t=y;y=(Object*)(uintptr_t)big_divmod(x,y,1);x=t;}
    return (int64_t)(uintptr_t)x;}
   if(eqs(mname,mnlen,"min")||eqs(mname,mnlen,"max")){ /* dev74 */
    int c;
    if(a->f[0]!=b->f[0])c=a->f[0]<b->f[0]?-1:1;
    else{int cc=big_cmp_abs(a,b);c=a->f[0]<0?-cc:cc;}
    int take_a=eqs(mname,mnlen,"min")?c<=0:c>=0;
    return take_a?args[0]:args[1];}
   if(eqs(mname,mnlen,"byteValueExact")||eqs(mname,mnlen,"shortValueExact")||
      eqs(mname,mnlen,"intValueExact")||eqs(mname,mnlen,"longValueExact")){
    int bits=eqs(mname,mnlen,"byteValueExact")?8:
     eqs(mname,mnlen,"shortValueExact")?16:
     eqs(mname,mnlen,"intValueExact")?32:64;
    int64_t out;
    if(!big_exact(a,bits,&out)){
     raise_named("java/lang/ArithmeticException");return 0;}
    return out;}
   if(eqs(mname,mnlen,"sqrt")||eqs(mname,mnlen,"sqrtAndRemainder")){
    if(a->f[0]<0){raise_named("java/lang/ArithmeticException");return 0;}
    uint32_t w[BW_MAX];int wn=big_words(a,w);
    uint32_t root[BW_MAX+2],rem[BW_MAX+2];int remn;
    int rn=w_sqrt(root,w,wn,rem,&remn);
    int64_t r=big_from_words(1,root,rn);
    if(eqs(mname,mnlen,"sqrt"))return r;
    temp_roots[temp_root_count++]=r;
    int64_t rm=big_from_words(1,rem,remn);
    temp_roots[temp_root_count++]=rm;
    int64_t*arr=alloc_ref_array(2,"Ljava/math/BigInteger;");
    arr[0]=r;arr[1]=rm;temp_root_count-=2;
    return (int64_t)(uintptr_t)arr;}
   if(eqs(mname,mnlen,"isProbablePrime")){
    uint32_t w[BW_MAX];int wn=big_words(a,w);
    return w_is_probable_prime(w,wn,args[1]);}
   if(eqs(mname,mnlen,"nextProbablePrime")){
    if(a->f[0]<0){raise_named("java/lang/ArithmeticException");return 0;}
    int err;int64_t r=big_next_probable_prime(a,&err);
    if(err){raise_named("java/lang/ArithmeticException");return 0;}
    return r;}
  }
  if(eqs(cname,cnlen,"java/nio/ByteBuffer")||eqs(cname,cnlen,"java/nio/Buffer")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"allocate")||eqs(mname,mnlen,"allocateDirect")){
    Object*b=alloc(sizeof(Object));
    int64_t*buf=alloc((args[0]+1)*8);buf[0]=args[0];
    b->f[0]=(int64_t)(uintptr_t)(buf+1);b->f[1]=0;b->f[2]=args[0];b->f[3]=args[0];
    return (int64_t)(uintptr_t)b;}
   int64_t*buf=(int64_t*)(uintptr_t)o->f[0];
   if(eqs(mname,mnlen,"put")){
    if(na==1){buf[o->f[1]++]=args[1]&0xff;return args[0];}
    buf[args[1]]=args[2]&0xff;return args[0];}
   if(eqs(mname,mnlen,"get")){
    if(na==0)return buf[o->f[1]++];
    return buf[args[1]];}
   if(eqs(mname,mnlen,"putInt")||eqs(mname,mnlen,"putLong")||eqs(mname,mnlen,"putShort")||eqs(mname,mnlen,"putChar")){
    int n=eqs(mname,mnlen,"putLong")?8:eqs(mname,mnlen,"putInt")?4:2;
    int idx=na>1?(int)args[1]:(int)o->f[1];uint64_t v=na>1?args[2]:args[1];
    for(int i=0;i<n;i++)buf[idx+i]=(v>>(8*(n-1-i)))&0xff;
    if(na==1)o->f[1]+=n;
    return args[0];}
   if(eqs(mname,mnlen,"getInt")||eqs(mname,mnlen,"getLong")||eqs(mname,mnlen,"getShort")||eqs(mname,mnlen,"getChar")){
    int n=eqs(mname,mnlen,"getLong")?8:eqs(mname,mnlen,"getInt")?4:2;
    int idx=na?(int)args[1]:(int)o->f[1];uint64_t v=0;
    for(int i=0;i<n;i++)v=(v<<8)|(buf[idx+i]&0xff);
    if(!na)o->f[1]+=n;
    if(n==4)return (int32_t)v;if(n==2)return eqs(mname,mnlen,"getChar")?(int64_t)v:(int16_t)v;
    return (int64_t)v;}
   if(eqs(mname,mnlen,"position")){if(na){o->f[1]=args[1];return args[0];}return o->f[1];}
   if(eqs(mname,mnlen,"limit")){if(na){o->f[2]=args[1];return args[0];}return o->f[2];}
   if(eqs(mname,mnlen,"capacity"))return o->f[3];
   if(eqs(mname,mnlen,"remaining"))return o->f[2]-o->f[1];
   if(eqs(mname,mnlen,"hasRemaining"))return o->f[1]<o->f[2];
   if(eqs(mname,mnlen,"flip")){o->f[2]=o->f[1];o->f[1]=0;return args[0];}
   if(eqs(mname,mnlen,"clear")){o->f[1]=0;o->f[2]=o->f[3];return args[0];}
   if(eqs(mname,mnlen,"rewind")){o->f[1]=0;return args[0];}
   if(eqs(mname,mnlen,"array"))return o->f[0];
  }
  if(eqs(cname,cnlen,"java/util/stream/Collectors")){
   Object*o=alloc(sizeof(Object));
   if(eqs(mname,mnlen,"toList"))o->f[0]=1;
   else if(eqs(mname,mnlen,"toSet"))o->f[0]=2;
   else if(eqs(mname,mnlen,"joining")){o->f[0]=3;o->f[1]=na?args[0]:0;}
   else if(eqs(mname,mnlen,"counting"))o->f[0]=4;
   else if(eqs(mname,mnlen,"summingInt")||eqs(mname,mnlen,"summingLong")){o->f[0]=5;o->f[1]=args[0];}
   else if(eqs(mname,mnlen,"groupingBy")){o->f[0]=6;o->f[1]=args[0];}
   else if(eqs(mname,mnlen,"toMap")){o->f[0]=7;o->f[1]=args[0];o->f[2]=args[1];}
   else if(eqs(mname,mnlen,"averagingInt")){o->f[0]=8;o->f[1]=args[0];}
   return (int64_t)(uintptr_t)o;
  }
  if(eqs(cname,cnlen,"java/util/regex/Pattern")||
     eqs(cname,cnlen,"java/util/regex/Matcher")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   /* Pattern object: f0 pattern, f7 flags. Matcher: f0 pattern,
      f1 subject, f2 next search unit offset, f3/f4 match unit
      start/end, f5 caps (unit offsets), f6 group count+1,
      f7 flags. dev51: indices are UTF-16 units, matching is
      code-point based. */
   if(eqs(mname,mnlen,"compile")){
    Object*p=alloc(sizeof(Object));p->f[0]=args[0];
    p->f[7]=na>1?args[1]:0;
    return (int64_t)(uintptr_t)p;}
   if(eqs(mname,mnlen,"matcher")){
    Object*m=alloc(sizeof(Object));m->f[0]=o->f[0];m->f[1]=args[1];
    m->f[2]=0;m->f[3]=-1;m->f[4]=-1;m->f[7]=o->f[7];
    return (int64_t)(uintptr_t)m;}
   if(eqs(mname,mnlen,"matches")&&is_static){
    JString*pat=(JString*)(uintptr_t)args[0];
    JString*str=(JString*)(uintptr_t)args[1];
    re_prepare(pat,str,0);
    int st,en;return re_search_from(0,&st,&en)&&st==0&&en==re_str_n;}
   if(eqs(mname,mnlen,"split")&&!is_static){
    /* Pattern.split(CharSequence[,limit]) */
    JString*str=(JString*)(uintptr_t)args[1];
    int limit=na>1?(int)args[2]:0;
    return re_split((JString*)(uintptr_t)o->f[0],str,(int)o->f[7],limit);}
   if(eqs(mname,mnlen,"replaceAll")||eqs(mname,mnlen,"replaceFirst")){
    JString*rep=(JString*)(uintptr_t)args[1];
    return (int64_t)(uintptr_t)re_replace(
      (JString*)(uintptr_t)o->f[0],(JString*)(uintptr_t)o->f[1],rep,
      (int)o->f[7],eqs(mname,mnlen,"replaceFirst"));}
   if(eqs(mname,mnlen,"find")||eqs(mname,mnlen,"matches")||
      eqs(mname,mnlen,"lookingAt")){
    JString*pat=(JString*)(uintptr_t)o->f[0];
    JString*str=(JString*)(uintptr_t)o->f[1];
    re_prepare(pat,str,(int)o->f[7]);
    int from_unit=eqs(mname,mnlen,"find")?(int)o->f[2]:0;
    if(from_unit>re_units_n)return 0;
    int from=re_cp_of_unit(from_unit);
    /* a from inside a surrogate pair starts at the next cp */
    if(from<re_str_n&&re_off[from]<from_unit)from++;
    int st,en;
    if(!re_search_from(from,&st,&en))return 0;
    if(eqs(mname,mnlen,"matches")&&!(st==0&&en==re_str_n))return 0;
    if(eqs(mname,mnlen,"lookingAt")&&st!=0)return 0;
    o->f[3]=re_off[st];o->f[4]=re_off[en];
    o->f[2]=en>st?re_off[en]
      :(en<re_str_n?re_off[en+1]:re_units_n+1);
    {int64_t*caps=alloc(20*8);
     for(int i=0;i<10;i++){
      caps[i*2]=re_caps[i][0]<0?-1:re_off[re_caps[i][0]];
      caps[i*2+1]=re_caps[i][1]<0?-1:re_off[re_caps[i][1]];}
     o->f[5]=(int64_t)(uintptr_t)caps;o->f[6]=re_ncap;}
    return 1;}
   if(eqs(mname,mnlen,"group")){
    JString*str=(JString*)(uintptr_t)o->f[1];
    int gi=na?(int)args[1]:0;
    if(na&&desc[1]=='L'){ /* dev54 group(String) */
     JString*nm=(JString*)(uintptr_t)args[1];
     re_prepare((JString*)(uintptr_t)o->f[0],str,(int)o->f[7]);
     gi=0;
     for(int t=0;t<re_nnames&&!gi;t++){
      if(re_names[t][2]*1!=nm->len)continue;
      int eq=1;
      for(int u=0;u<nm->len;u++)
       if((uint8_t)nm->data[u]!=re_pat[re_names[t][1]+u])eq=0;
      if(eq)gi=re_names[t][0];}
     if(!gi)return 0; /* unknown name: null (Java throws) */
    }
    int un=js_units(str,re_units);
    (void)un;
    if(gi==0){if(o->f[3]<0)return 0;
     return (int64_t)(uintptr_t)js_from_units(
       re_units+o->f[3],(int)(o->f[4]-o->f[3]));}
    int64_t*caps=(int64_t*)(uintptr_t)o->f[5];
    if(!caps||gi>=10||caps[gi*2]<0)return 0;
    return (int64_t)(uintptr_t)js_from_units(
      re_units+caps[gi*2],(int)(caps[gi*2+1]-caps[gi*2]));}
   if(eqs(mname,mnlen,"groupCount"))return o->f[6]?o->f[6]-1:0;
   if(eqs(mname,mnlen,"start")||eqs(mname,mnlen,"end")){
    int is_start=eqs(mname,mnlen,"start");
    if(!na)return is_start?o->f[3]:o->f[4];
    int gi=(int)args[1];
    if(desc[1]=='L'){ /* dev54 start/end(String) */
     JString*nm=(JString*)(uintptr_t)args[1];
     re_prepare((JString*)(uintptr_t)o->f[0],
       (JString*)(uintptr_t)o->f[1],(int)o->f[7]);
     gi=0;
     for(int t=0;t<re_nnames&&!gi;t++){
      if(re_names[t][2]!=nm->len)continue;
      int eq=1;
      for(int u=0;u<nm->len;u++)
       if((uint8_t)nm->data[u]!=re_pat[re_names[t][1]+u])eq=0;
      if(eq)gi=re_names[t][0];}
     if(!gi)return -1;}
    int64_t*caps=(int64_t*)(uintptr_t)o->f[5];
    return caps&&gi<10?caps[gi*2+(is_start?0:1)]:-1;}
   if(eqs(mname,mnlen,"pattern"))return o->f[0];
   if(eqs(mname,mnlen,"flags"))return o->f[7];
   if(eqs(mname,mnlen,"reset")){
    if(na)o->f[1]=args[1];
    o->f[2]=0;o->f[3]=-1;o->f[4]=-1;return args[0];}
  }
  if(eqs(cname,cnlen,"java/util/stream/IntStream")||
     eqs(cname,cnlen,"java/util/stream/LongStream")||
     eqs(cname,cnlen,"java/util/stream/Stream")||
     eqs(cname,cnlen,"java/util/stream/BaseStream")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(is_static){
    if(eqs(mname,mnlen,"range")||eqs(mname,mnlen,"rangeClosed")){
     int64_t lo=args[0],hi=args[1]+(eqs(mname,mnlen,"rangeClosed")?1:0);
     int n=hi>lo?(int)(hi-lo):0;
     int64_t*a=alloc((n+1)*8);a[0]=n;
     for(int i=0;i<n;i++)a[i+1]=lo+i;
     temp_roots[temp_root_count++]=(int64_t)(uintptr_t)(a+1);
     Object*so=alloc(sizeof(Object));temp_root_count--;
     so->f[0]=n;so->f[1]=(int64_t)(uintptr_t)(a+1);
     return (int64_t)(uintptr_t)so;}
    if(eqs(mname,mnlen,"of")){
     if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[0];
      return stream_of(a,a?a[-1]:0);}
     return stream_of(args,1);}
    if(eqs(mname,mnlen,"empty"))return stream_of(0,0);
    if(eqs(mname,mnlen,"concat")){
     Object*x=(Object*)(uintptr_t)args[0];Object*y=(Object*)(uintptr_t)args[1];
     int n=(int)(x->f[0]+y->f[0]);int64_t*a=alloc((n+1)*8);a[0]=n;
     int64_t*xe=(int64_t*)(uintptr_t)x->f[1];int64_t*ye=(int64_t*)(uintptr_t)y->f[1];
     for(int i=0;i<x->f[0];i++)a[i+1]=xe[i];
     for(int i=0;i<y->f[0];i++)a[x->f[0]+i+1]=ye[i];
     temp_roots[temp_root_count++]=(int64_t)(uintptr_t)(a+1);
     Object*so=alloc(sizeof(Object));temp_root_count--;
     so->f[0]=n;so->f[1]=(int64_t)(uintptr_t)(a+1);
     return (int64_t)(uintptr_t)so;}
    if(eqs(mname,mnlen,"iterate")){
     int n=na>1?32:32;int64_t vals[1024];int64_t cur=args[0];
     if(n>1024)n=1024;
     temp_roots[temp_root_count++]=args[1];
     for(int i=0;i<n;i++){vals[i]=cur;cur=apply_fn(args[1],cur,0,1);}
     temp_root_count--;
     return stream_of(vals,n);}
   }
   int64_t*elems=(int64_t*)(uintptr_t)o->f[1];int n=(int)o->f[0];
   if(eqs(mname,mnlen,"filter")||eqs(mname,mnlen,"map")||eqs(mname,mnlen,"mapToObj")||
      eqs(mname,mnlen,"mapToInt")||eqs(mname,mnlen,"peek")){
    int is_filter=eqs(mname,mnlen,"filter");int is_peek=eqs(mname,mnlen,"peek");
    temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=args[1];
    int64_t*out=alloc((n+1)*8);out[0]=n;
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)(out+1);
    int m=0;
    for(int i=0;i<n;i++){
     int64_t e=((int64_t*)(uintptr_t)o->f[1])[i];
     int64_t r=apply_fn(args[1],e,0,1);
     if(is_filter){if(r)out[1+m++]=e;}
     else if(is_peek)out[1+m++]=e;
     else out[1+m++]=r;
    }
    temp_root_count-=3;
    Object*so=alloc(sizeof(Object));so->f[0]=m;so->f[1]=(int64_t)(uintptr_t)(out+1);
    return (int64_t)(uintptr_t)so;}
   if(eqs(mname,mnlen,"limit")||eqs(mname,mnlen,"skip")){
    int64_t k=args[1];int from=eqs(mname,mnlen,"skip")?(k<n?(int)k:n):0;
    int m=eqs(mname,mnlen,"limit")?(k<n?(int)k:n):n-from;
    if(m<0)m=0;
    return stream_of(elems+from,m);}
   if(eqs(mname,mnlen,"distinct")){
    int64_t*out=alloc((n+1)*8);out[0]=n;int m=0;
    for(int i=0;i<n;i++){int seen=0;
     for(int j=0;j<m;j++)if(out[1+j]==elems[i])seen=1;
     if(!seen)out[1+m++]=elems[i];}
    Object*so=alloc(sizeof(Object));so->f[0]=m;so->f[1]=(int64_t)(uintptr_t)(out+1);
    return (int64_t)(uintptr_t)so;}
   if(eqs(mname,mnlen,"sorted")){
    int64_t r=stream_of(elems,n);Object*so=(Object*)(uintptr_t)r;
    int64_t*e=(int64_t*)(uintptr_t)so->f[1];
    for(int i=0;i<n;i++)for(int j=i+1;j<n;j++)if(e[j]<e[i]){int64_t t=e[i];e[i]=e[j];e[j]=t;}
    return r;}
   if(eqs(mname,mnlen,"sum")){int64_t t=0;for(int i=0;i<n;i++)t+=elems[i];return t;}
   if(eqs(mname,mnlen,"count"))return n;
   if(eqs(mname,mnlen,"toArray")){
    /* dev66: IntStream/LongStream answer int[]/long[], Stream
       Object[]. dev67: the generator overload is honoured -- the
       IntFunction is applied to the size and its array (typed as
       the generator made it, e.g. String[]::new) is filled. A
       generator array of any other size raises
       IllegalStateException, as the host JDK 21 stream does. */
    if(na>=1&&eqs(cname,cnlen,"java/util/stream/Stream")){
     temp_roots[temp_root_count++]=args[0];
     temp_roots[temp_root_count++]=args[1];
     int64_t gen=apply_fn(args[1],n,0,1);
     temp_roots[temp_root_count++]=gen;
     int64_t*ga=(int64_t*)(uintptr_t)gen;
     if(!ga||array_atype(gen)!=12||ga[-1]!=n){
      temp_root_count-=3;
      raise_named("java/lang/IllegalStateException");return 0;}
     int64_t*src=(int64_t*)(uintptr_t)o->f[1];
     for(int i=0;i<n;i++)ga[i]=src[i];
     temp_root_count-=3;
     return gen;}
    int64_t*a=eqs(cname,cnlen,"java/util/stream/IntStream")?
      alloc_typed_array(n,10,0):
      eqs(cname,cnlen,"java/util/stream/LongStream")?
      alloc_typed_array(n,11,0):
      alloc_ref_array(n,"Ljava/lang/Object;");
    for(int i=0;i<n;i++)a[i]=elems[i];
    return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"reduce")){
    if(na==1){if(!n)return optional_of(0,0);
     temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=args[1];
     int64_t acc=((int64_t*)(uintptr_t)o->f[1])[0];
     for(int i=1;i<n;i++)acc=apply_fn(args[1],acc,((int64_t*)(uintptr_t)o->f[1])[i],2);
     temp_root_count-=2;return optional_of(acc,1);}
    temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=args[2];
    int64_t acc=args[1];
    for(int i=0;i<n;i++)acc=apply_fn(args[2],acc,((int64_t*)(uintptr_t)o->f[1])[i],2);
    temp_root_count-=2;return acc;}
   if(eqs(mname,mnlen,"forEach")||eqs(mname,mnlen,"forEachOrdered")){
    temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=args[1];
    for(int i=0;i<n;i++)apply_fn(args[1],((int64_t*)(uintptr_t)o->f[1])[i],0,1);
    temp_root_count-=2;return 0;}
   if(eqs(mname,mnlen,"anyMatch")||eqs(mname,mnlen,"allMatch")||eqs(mname,mnlen,"noneMatch")){
    temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=args[1];
    int any=0,all=1;
    for(int i=0;i<n;i++){int r=apply_fn(args[1],((int64_t*)(uintptr_t)o->f[1])[i],0,1)!=0;
     if(r)any=1;else all=0;}
    temp_root_count-=2;
    if(eqs(mname,mnlen,"anyMatch"))return any;
    if(eqs(mname,mnlen,"allMatch"))return all;
    return !any;}
   if(eqs(mname,mnlen,"findFirst")||eqs(mname,mnlen,"findAny"))
    return optional_of(n?elems[0]:0,n>0);
   if(eqs(mname,mnlen,"min")||eqs(mname,mnlen,"max")){
    if(!n)return optional_of(0,0);
    int64_t best=elems[0];
    for(int i=1;i<n;i++)if(eqs(mname,mnlen,"min")?elems[i]<best:elems[i]>best)best=elems[i];
    return optional_of(best,1);}
   if(eqs(mname,mnlen,"average")){
    if(!n)return optional_of(0,0);
    int64_t t=0;for(int i=0;i<n;i++)t+=elems[i];
    double d=(double)t/(double)n;int64_t bits;__builtin_memcpy(&bits,&d,8);
    return optional_of(bits,1);}
   if(eqs(mname,mnlen,"collect")){
    Object*col=(Object*)(uintptr_t)args[1];int kind=(int)col->f[0];
    if(kind==1||kind==2){
     Object*list=alloc(sizeof(Object));list->f[0]=0;list->f[3]=256;
     int64_t*keys=alloc(256*8);int64_t*vals=alloc(256*8);
     list->f[1]=(int64_t)(uintptr_t)keys;list->f[2]=(int64_t)(uintptr_t)vals;
     for(int i=0;i<n;i++){
      if(kind==2){int seen=0;for(int j=0;j<list->f[0];j++)if(vals[j]==elems[i])seen=1;if(seen)continue;}
      keys[list->f[0]]=elems[i];vals[list->f[0]]=elems[i];list->f[0]++;}
     return (int64_t)(uintptr_t)list;}
    if(kind==3){
     JString*delim=(JString*)(uintptr_t)col->f[1];
     char*out=cbuf1;int oi=0;
     for(int i=0;i<n;i++){
      if(i&&delim)for(int k=0;k<delim->len&&oi<JS_MAX;k++)out[oi++]=delim->data[k];
      JString*e=(JString*)(uintptr_t)elems[i];
      if(is_jstring(elems[i]))
       for(int k=0;k<e->len&&oi<JS_MAX;k++)out[oi++]=e->data[k];
      else {char nb[24];int np=0;fmt_int(nb,&np,elems[i],0);
       for(int k=0;k<np&&oi<JS_MAX;k++)out[oi++]=nb[k];}}
     return (int64_t)(uintptr_t)rexx_from_buf(out,oi);}
    if(kind==4)return optional_of(n,1);
    if(kind==5||kind==8){
     temp_roots[temp_root_count++]=args[0];temp_roots[temp_root_count++]=col->f[1];
     int64_t t=0;
     for(int i=0;i<n;i++)t+=apply_fn(col->f[1],((int64_t*)(uintptr_t)o->f[1])[i],0,1);
     temp_root_count-=2;
     if(kind==5)return optional_of(t,1);
     double d=n?(double)t/(double)n:0;int64_t bits;__builtin_memcpy(&bits,&d,8);
     return optional_of(bits,1);}
    if(kind==6||kind==7){
     Object*map=alloc(sizeof(Object));map->f[0]=0;map->f[3]=256;
     int64_t*keys=alloc(256*8);int64_t*vals=alloc(256*8);
     map->f[1]=(int64_t)(uintptr_t)keys;map->f[2]=(int64_t)(uintptr_t)vals;
     temp_roots[temp_root_count++]=args[0];
     temp_roots[temp_root_count++]=(int64_t)(uintptr_t)map;
     temp_roots[temp_root_count++]=col->f[1];
     if(kind==7)temp_roots[temp_root_count++]=col->f[2];
     for(int i=0;i<n;i++){
      int64_t e=((int64_t*)(uintptr_t)o->f[1])[i];
      int64_t key=apply_fn(col->f[1],e,0,1);
      int64_t*mk=(int64_t*)(uintptr_t)map->f[1];int64_t*mv=(int64_t*)(uintptr_t)map->f[2];
      int idx=-1;
      for(int j=0;j<map->f[0];j++)
       if(key_eq(mk[j],key))idx=j;
      if(kind==7){
       int64_t val=apply_fn(col->f[2],e,0,1);
       mk=(int64_t*)(uintptr_t)map->f[1];mv=(int64_t*)(uintptr_t)map->f[2];
       if(idx<0){idx=(int)map->f[0]++;mk[idx]=key;}
       mv[idx]=val;
      } else {
       Object*list;
       if(idx<0){
        list=alloc(sizeof(Object));list->f[0]=0;list->f[3]=256;
        int64_t*lk=alloc(256*8);int64_t*lv=alloc(256*8);
        list->f[1]=(int64_t)(uintptr_t)lk;list->f[2]=(int64_t)(uintptr_t)lv;
        mk=(int64_t*)(uintptr_t)map->f[1];mv=(int64_t*)(uintptr_t)map->f[2];
        idx=(int)map->f[0]++;mk[idx]=key;mv[idx]=(int64_t)(uintptr_t)list;
       } else list=(Object*)(uintptr_t)mv[idx];
       int64_t*lk=(int64_t*)(uintptr_t)list->f[1];int64_t*lv=(int64_t*)(uintptr_t)list->f[2];
       lk[list->f[0]]=e;lv[list->f[0]]=e;list->f[0]++;
      }
     }
     temp_root_count-=kind==7?4:3;
     return (int64_t)(uintptr_t)map;}
    return 0;}
   if(eqs(mname,mnlen,"boxed")||eqs(mname,mnlen,"parallel")||eqs(mname,mnlen,"sequential")||
      eqs(mname,mnlen,"unordered")||eqs(mname,mnlen,"onClose"))return args[0];
   if(eqs(mname,mnlen,"isParallel"))return 0;
   if(eqs(mname,mnlen,"close"))return 0;
   if(eqs(mname,mnlen,"iterator")){
    Object*it=alloc(sizeof(Object));it->f[0]=0;it->f[1]=args[0];
    /* iterator over stream: parent f[0]=count f[1]=elems; reuse hasNext/next shape below */
    it->f[2]=1;return (int64_t)(uintptr_t)it;}
  }
  if(eqs(cname,cnlen,"java/util/Optional")||eqs(cname,cnlen,"java/util/OptionalInt")||
     eqs(cname,cnlen,"java/util/OptionalLong")||eqs(cname,cnlen,"java/util/OptionalDouble")){
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(is_static){
    if(eqs(mname,mnlen,"of")||eqs(mname,mnlen,"ofNullable"))return optional_of(args[0],args[0]!=0||eqs(mname,mnlen,"of"));
    if(eqs(mname,mnlen,"empty"))return optional_of(0,0);
   }
   if(eqs(mname,mnlen,"isPresent")||eqs(mname,mnlen,"isEmpty"))
    return eqs(mname,mnlen,"isPresent")?o->f[0]:!o->f[0];
   if(eqs(mname,mnlen,"get")||eqs(mname,mnlen,"getAsInt")||eqs(mname,mnlen,"getAsLong")||
      eqs(mname,mnlen,"getAsDouble"))return o->f[1];
   if(eqs(mname,mnlen,"orElse"))return o->f[0]?o->f[1]:args[1];
   if(eqs(mname,mnlen,"orElseGet")){
    if(o->f[0])return o->f[1];
    return apply_fn(args[1],0,0,0);}
   if(eqs(mname,mnlen,"ifPresent")){
    if(o->f[0])apply_fn(args[1],o->f[1],0,1);
    return 0;}
   if(eqs(mname,mnlen,"map")){
    if(!o->f[0])return optional_of(0,0);
    return optional_of(apply_fn(args[1],o->f[1],0,1),1);}
   if(eqs(mname,mnlen,"filter")){
    if(o->f[0]&&apply_fn(args[1],o->f[1],0,1))return args[0];
    return optional_of(0,0);}
  }
  if(eqs(cname,cnlen,"java/util/Random")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){o->f[0]=na?args[1]:88172645463325252LL;return 0;}
   if(eqs(mname,mnlen,"setSeed")){o->f[0]=args[1];return 0;}
   /* xorshift64* */
   uint64_t x=(uint64_t)o->f[0];if(!x)x=88172645463325252ULL;
   x^=x>>12;x^=x<<25;x^=x>>27;o->f[0]=(int64_t)x;
   uint64_t r=x*2685821657736338717ULL;
   if(eqs(mname,mnlen,"nextInt"))return na?(int64_t)(r%(uint64_t)args[1]):(int32_t)r;
   if(eqs(mname,mnlen,"nextLong"))return (int64_t)r;
   if(eqs(mname,mnlen,"nextBoolean"))return r&1;
   if(eqs(mname,mnlen,"nextDouble")||eqs(mname,mnlen,"nextFloat")){
    double d=(r>>11)*(1.0/9007199254740992.0);int64_t out;__builtin_memcpy(&out,&d,8);return out;}
   if(eqs(mname,mnlen,"nextBytes")){int64_t*a=(int64_t*)(uintptr_t)args[1];
    for(int i=0;i<a[-1];i++)a[i]=(r>>(i%8*8))&0xff;return 0;}
  }
  if(eqs(cname,cnlen,"java/io/ByteArrayOutputStream")||eqs(cname,cnlen,"java/io/ByteArrayInputStream")||
     eqs(cname,cnlen,"java/io/DataOutputStream")||eqs(cname,cnlen,"java/io/DataInputStream")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){
    if(na&&desc[1]=='['){o->f[0]=args[1];int64_t*a=(int64_t*)(uintptr_t)args[1];o->f[2]=a?a[-1]:0;}
    else if(na&&desc[1]=='L'){Object*inner=(Object*)(uintptr_t)args[1];
     o->f[0]=inner->f[0];o->f[1]=inner->f[1];o->f[2]=inner->f[2];o->f[3]=args[1];}
    else {int64_t*a=alloc(4097*8);a[0]=4096;o->f[0]=(int64_t)(uintptr_t)(a+1);o->f[2]=0;}
    o->f[1]=0;return 0;}
   int64_t*buf=(int64_t*)(uintptr_t)o->f[0];
   if(eqs(mname,mnlen,"write")){
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]:0);
     for(int i=0;i<n;i++)buf[o->f[1]++]=a[off+i];}
    else buf[o->f[1]++]=args[1]&0xff;
    if(o->f[1]>o->f[2])o->f[2]=o->f[1];
    if(o->f[3]){Object*inner=(Object*)(uintptr_t)o->f[3];inner->f[1]=o->f[1];inner->f[2]=o->f[2];}
    return 0;}
   if(eqs(mname,mnlen,"read")){
    if(o->f[1]>=o->f[2])return -1;
    if(desc[1]=='['){int64_t*a=(int64_t*)(uintptr_t)args[1];
     int off=na>1?args[2]:0;int n=na>2?args[3]:(a?a[-1]:0);int got=0;
     while(got<n&&o->f[1]<o->f[2])a[off+got++]=buf[o->f[1]++];
     return got;}
    return buf[o->f[1]++]&0xff;}
   if(eqs(mname,mnlen,"writeInt")||eqs(mname,mnlen,"writeShort")||eqs(mname,mnlen,"writeLong")||
      eqs(mname,mnlen,"writeByte")||eqs(mname,mnlen,"writeChar")||eqs(mname,mnlen,"writeBoolean")){
    int n=eqs(mname,mnlen,"writeInt")?4:eqs(mname,mnlen,"writeLong")?8:
          (eqs(mname,mnlen,"writeShort")||eqs(mname,mnlen,"writeChar"))?2:1;
    for(int i=n-1;i>=0;i--)buf[o->f[1]++]=(args[1]>>(i*8))&0xff;
    if(o->f[1]>o->f[2])o->f[2]=o->f[1];
    if(o->f[3]){Object*inner=(Object*)(uintptr_t)o->f[3];inner->f[1]=o->f[1];inner->f[2]=o->f[2];}
    return 0;}
   if(eqs(mname,mnlen,"readInt")||eqs(mname,mnlen,"readShort")||eqs(mname,mnlen,"readLong")||
      eqs(mname,mnlen,"readByte")||eqs(mname,mnlen,"readChar")||eqs(mname,mnlen,"readBoolean")||
      eqs(mname,mnlen,"readUnsignedByte")||eqs(mname,mnlen,"readUnsignedShort")){
    int n=eqs(mname,mnlen,"readInt")?4:eqs(mname,mnlen,"readLong")?8:
          (eqs(mname,mnlen,"readShort")||eqs(mname,mnlen,"readChar")||eqs(mname,mnlen,"readUnsignedShort"))?2:1;
    int64_t v=0;for(int i=0;i<n;i++)v=(v<<8)|(buf[o->f[1]++]&0xff);
    if(n==1&&eqs(mname,mnlen,"readByte"))v=(int8_t)v;
    if(n==2&&eqs(mname,mnlen,"readShort"))v=(int16_t)v;
    if(n==4)v=(int32_t)v;
    return v;}
   if(eqs(mname,mnlen,"writeUTF")){
    JString*j=(JString*)(uintptr_t)args[1];
    if(o->f[1]+2+j->len>4096){sputs("stream bound exceeded\n");finish(17);}
    buf[o->f[1]++]=(j->len>>8)&0xff;buf[o->f[1]++]=j->len&0xff;
    for(int i=0;i<j->len;i++)buf[o->f[1]++]=(uint8_t)j->data[i];
    if(o->f[1]>o->f[2])o->f[2]=o->f[1];
    if(o->f[3]){Object*inner=(Object*)(uintptr_t)o->f[3];inner->f[1]=o->f[1];inner->f[2]=o->f[2];}
    return 0;}
   if(eqs(mname,mnlen,"readUTF")){
    int n=((buf[o->f[1]]&0xff)<<8)|(buf[o->f[1]+1]&0xff);o->f[1]+=2;
    JString*j=js_alloc(n);
    for(int i=0;i<n;i++)j->data[i]=(char)buf[o->f[1]++];
    return (int64_t)(uintptr_t)j;}
   if(eqs(mname,mnlen,"toByteArray")){
    int64_t*a=alloc_typed_array(o->f[2],8,0);
    for(int i=0;i<o->f[2];i++)a[i]=buf[i];
    return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"size"))return o->f[2];
   if(eqs(mname,mnlen,"available"))return o->f[2]-o->f[1];
   if(eqs(mname,mnlen,"reset")){o->f[1]=0;return 0;}
   if(eqs(mname,mnlen,"close")||eqs(mname,mnlen,"flush"))return 0;
   if(eqs(mname,mnlen,"toString")){
    if(o->f[2]>4096){sputs("stream bound exceeded\n");finish(17);}
    JString*j=js_alloc(o->f[2]);
    for(int i=0;i<o->f[2];i++)j->data[i]=(char)buf[i];
    return (int64_t)(uintptr_t)j;}
  }
  if(eqs(cname,cnlen,"java/lang/Runtime")){
   if(eqs(mname,mnlen,"getRuntime")){static int64_t rt;
    if(!rt){Object*o=alloc(sizeof(Object));rt=(int64_t)(uintptr_t)o;}return rt;}
   if(eqs(mname,mnlen,"freeMemory"))return (int64_t)(sizeof(arena)-arena_used);
   if(eqs(mname,mnlen,"totalMemory")||eqs(mname,mnlen,"maxMemory"))return (int64_t)sizeof(arena);
   if(eqs(mname,mnlen,"gc")){gc();return 0;}
   if(eqs(mname,mnlen,"exit")||eqs(mname,mnlen,"halt"))finish(16);
   if(eqs(mname,mnlen,"availableProcessors"))return 1;
  }

  if(eqs(cname,cnlen,"javax/microedition/rms/RecordStore")||
     eqs(cname,cnlen,"javax/microedition/rms/RecordEnumeration")){
   static Object*stores[16];static JString*store_names[16];static int store_count;
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"openRecordStore")){
    JString*name=(JString*)(uintptr_t)args[0];
    for(int i=0;i<store_count;i++)
     if(store_names[i]->len==name->len&&beq((const volatile uint8_t*)store_names[i]->data,
        (const char*)name->data,name->len))return (int64_t)(uintptr_t)stores[i];
    if(!args[1])return 0;
    Object*st=alloc(sizeof(Object));
    int64_t*recs=alloc(257*8);recs[0]=256;
    st->f[0]=(int64_t)(uintptr_t)(recs+1);st->f[1]=0;st->f[2]=1;
    stores[store_count]=st;store_names[store_count++]=name;
    return (int64_t)(uintptr_t)st;}
   if(eqs(mname,mnlen,"listRecordStores")){
    int64_t*a=alloc_ref_array(store_count,"Ljava/lang/String;");
    for(int i=0;i<store_count;i++)a[i]=(int64_t)(uintptr_t)store_names[i];
    return (int64_t)(uintptr_t)a;}
   if(eqs(mname,mnlen,"deleteRecordStore"))return 0;
   int64_t*recs=o?(int64_t*)(uintptr_t)o->f[0]:0;
   if(eqs(mname,mnlen,"addRecord")){
    int64_t*src=(int64_t*)(uintptr_t)args[1];
    int off=(int)args[2],len=(int)args[3];
    int64_t*rec=alloc_typed_array(len,8,0);
    for(int i=0;i<len;i++)rec[i]=src[off+i];
    int id=(int)o->f[2]++;
    recs[id]=(int64_t)(uintptr_t)rec;o->f[1]++;
    return id;}
   if(eqs(mname,mnlen,"getRecord")){
    int64_t*rec=(int64_t*)(uintptr_t)recs[args[1]];
    if(!rec)return 0;
    if(na==1)return (int64_t)(uintptr_t)rec;
    int64_t*dst=(int64_t*)(uintptr_t)args[2];int off=(int)args[3];
    int len=(int)rec[-1];
    for(int i=0;i<len;i++)dst[off+i]=rec[i];
    return len;}
   if(eqs(mname,mnlen,"setRecord")){
    int64_t*src=(int64_t*)(uintptr_t)args[2];
    int off=(int)args[3],len=(int)args[4];
    int64_t*rec=alloc_typed_array(len,8,0);
    for(int i=0;i<len;i++)rec[i]=src[off+i];
    if(!recs[args[1]])o->f[1]++;
    recs[args[1]]=(int64_t)(uintptr_t)rec;return 0;}
   if(eqs(mname,mnlen,"deleteRecord")){
    if(recs[args[1]]){recs[args[1]]=0;o->f[1]--;}return 0;}
   if(eqs(mname,mnlen,"getNumRecords"))return o->f[1];
   if(eqs(mname,mnlen,"getNextRecordID"))return o->f[2];
   if(eqs(mname,mnlen,"getRecordSize")){
    int64_t*rec=(int64_t*)(uintptr_t)recs[args[1]];return rec?rec[-1]:0;}
   if(eqs(mname,mnlen,"enumerateRecords")){
    Object*e=alloc(sizeof(Object));
    e->f[0]=args[0];e->f[1]=1;return (int64_t)(uintptr_t)e;}
   if(eqs(mname,mnlen,"hasNextElement")||eqs(mname,mnlen,"hasNext")){
    Object*st=(Object*)(uintptr_t)o->f[0];
    int64_t*sr=(int64_t*)(uintptr_t)st->f[0];
    for(int i=(int)o->f[1];i<st->f[2];i++)if(sr[i])return 1;
    return 0;}
   if(eqs(mname,mnlen,"nextRecordId")){
    Object*st=(Object*)(uintptr_t)o->f[0];
    int64_t*sr=(int64_t*)(uintptr_t)st->f[0];
    while(o->f[1]<st->f[2]&&!sr[o->f[1]])o->f[1]++;
    return o->f[1]++;}
   if(eqs(mname,mnlen,"nextElement")){
    Object*st=(Object*)(uintptr_t)o->f[0];
    int64_t*sr=(int64_t*)(uintptr_t)st->f[0];
    while(o->f[1]<st->f[2]&&!sr[o->f[1]])o->f[1]++;
    return sr[o->f[1]++];}
   if(eqs(mname,mnlen,"closeRecordStore")||eqs(mname,mnlen,"destroy")||
      eqs(mname,mnlen,"reset")||eqs(mname,mnlen,"rebuild"))return 0;
   if(eqs(mname,mnlen,"numRecords"))return ((Object*)(uintptr_t)o->f[0])->f[1];
  }
  if(eqs(cname,cnlen,"javax/microedition/io/Connector")||
     eqs(cname,cnlen,"javax/microedition/io/Connection")||
     eqs(cname,cnlen,"javax/microedition/io/InputConnection")||
     eqs(cname,cnlen,"javax/microedition/io/OutputConnection")||
     eqs(cname,cnlen,"javax/microedition/io/StreamConnection")){
   static Object*conns[16];static JString*conn_names[16];static int conn_count;
   Object*o=is_static?0:(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"open")){
    JString*url=(JString*)(uintptr_t)args[0];
    for(int i=0;i<conn_count;i++)
     if(conn_names[i]->len==url->len&&beq((const volatile uint8_t*)conn_names[i]->data,
        (const char*)url->data,url->len))return (int64_t)(uintptr_t)conns[i];
    Object*cn=alloc(sizeof(Object));
    int64_t*buf=alloc(4097*8);buf[0]=4096;
    cn->f[0]=(int64_t)(uintptr_t)(buf+1);cn->f[1]=0;
    conns[conn_count]=cn;conn_names[conn_count++]=url;
    return (int64_t)(uintptr_t)cn;}
   if(eqs(mname,mnlen,"openOutputStream")||eqs(mname,mnlen,"openDataOutputStream")){
    Object*st=alloc(sizeof(Object));
    st->f[0]=o->f[0];st->f[1]=o->f[1];st->f[2]=o->f[1];st->f[3]=(int64_t)(uintptr_t)o;
    return (int64_t)(uintptr_t)st;}
   if(eqs(mname,mnlen,"openInputStream")||eqs(mname,mnlen,"openDataInputStream")){
    Object*st=alloc(sizeof(Object));
    st->f[0]=o->f[0];st->f[1]=0;st->f[2]=o->f[1];st->f[3]=(int64_t)(uintptr_t)o;
    return (int64_t)(uintptr_t)st;}
   if(eqs(mname,mnlen,"close"))return 0;
  }
  if(eqs(cname,cnlen,"javax/microedition/midlet/MIDlet")){
   if(eqs(mname,mnlen,"<init>"))return 0;
   if(eqs(mname,mnlen,"notifyDestroyed")||eqs(mname,mnlen,"notifyPaused"))return 0;
   if(eqs(mname,mnlen,"getAppProperty"))return 0;
   if(eqs(mname,mnlen,"checkPermission"))return 1;
  }
  if(eqs(cname,cnlen,"java/util/HashMap")||eqs(cname,cnlen,"java/util/Hashtable")||eqs(cname,cnlen,"java/util/List")||eqs(cname,cnlen,"java/util/Set")||eqs(cname,cnlen,"java/util/Collection")||eqs(cname,cnlen,"java/util/Map")||
     eqs(cname,cnlen,"java/util/ArrayList")||eqs(cname,cnlen,"java/util/Vector")||
     eqs(cname,cnlen,"java/util/concurrent/ConcurrentLinkedDeque")||
     eqs(cname,cnlen,"java/util/concurrent/LinkedBlockingQueue")){
   Object*o=(Object*)(uintptr_t)args[0];
   if(eqs(mname,mnlen,"<init>")){o->f[0]=0;o->f[3]=256;o->f[1]=(int64_t)(uintptr_t)alloc(256*8);o->f[2]=(int64_t)(uintptr_t)alloc(256*8);return 0;}
   if(eqs(mname,mnlen,"put")&&na>=2){
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    for(int i=0;i<o->f[0];i++)if(key_eq(keys[i],args[1])){
     int64_t old=vals[i];vals[i]=args[2];return old;}
   if(o->f[0]>=o->f[3]){int nc=o->f[3]?o->f[3]*2:256;
    int64_t*nk=alloc(nc*8);int64_t*nv=alloc(nc*8);
    int64_t*ok=(int64_t*)(uintptr_t)o->f[1];int64_t*ov=(int64_t*)(uintptr_t)o->f[2];
    for(int i=0;i<o->f[0];i++){nk[i]=ok[i];nv[i]=ov[i];}
    o->f[1]=(int64_t)(uintptr_t)nk;o->f[2]=(int64_t)(uintptr_t)nv;o->f[3]=nc;}
    keys=(int64_t*)(uintptr_t)o->f[1];vals=(int64_t*)(uintptr_t)o->f[2];
    keys[o->f[0]]=args[1];vals[o->f[0]]=args[2];o->f[0]++;return 0;}
   if(eqs(mname,mnlen,"add")||eqs(mname,mnlen,"offer")||eqs(mname,mnlen,"push")){
   if(o->f[0]>=o->f[3]){int nc=o->f[3]?o->f[3]*2:256;
    int64_t*nk=alloc(nc*8);int64_t*nv=alloc(nc*8);
    int64_t*ok=(int64_t*)(uintptr_t)o->f[1];int64_t*ov=(int64_t*)(uintptr_t)o->f[2];
    for(int i=0;i<o->f[0];i++){nk[i]=ok[i];nv[i]=ov[i];}
    o->f[1]=(int64_t)(uintptr_t)nk;o->f[2]=(int64_t)(uintptr_t)nv;o->f[3]=nc;}
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    if(na>=2&&desc[1]=='I'){int idx=args[1];
     for(int i=o->f[0];i>idx;i--){keys[i]=keys[i-1];vals[i]=vals[i-1];}
     keys[idx]=args[2];vals[idx]=args[2];o->f[0]++;return 0;}
    keys[o->f[0]]=args[1];vals[o->f[0]]=args[1];o->f[0]++;return 1;}
   if(eqs(mname,mnlen,"set")){
    int64_t*vals=(int64_t*)(uintptr_t)o->f[2];int64_t old=vals[args[1]];
    vals[args[1]]=args[2];return old;}
   if(eqs(mname,mnlen,"remove")){
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    int idx=-1;
    if(desc[1]=='I')idx=args[1];
    else for(int i=0;i<o->f[0];i++)if(key_eq(keys[i],args[1])){idx=i;break;}
    if(idx<0||idx>=o->f[0])return 0;
    int64_t old=vals[idx];
    for(int i=idx;i<o->f[0]-1;i++){keys[i]=keys[i+1];vals[i]=vals[i+1];}
    o->f[0]--;return old;}
   if(eqs(mname,mnlen,"containsKey")||eqs(mname,mnlen,"containsValue")||eqs(mname,mnlen,"contains")){
    int64_t*arr=(int64_t*)(uintptr_t)(eqs(mname,mnlen,"containsKey")?o->f[1]:o->f[2]);
    for(int i=0;i<o->f[0];i++)if(key_eq(arr[i],args[1]))return 1;
    return 0;}
   if(eqs(mname,mnlen,"clear")){o->f[0]=0;return 0;}
   if(eqs(mname,mnlen,"put")){
    while(o->f[0]>=o->f[3]){if(check_interrupt())return 0;schedule();}
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    keys[o->f[0]]=args[1];vals[o->f[0]]=args[1];o->f[0]++;return 0;}
   if(eqs(mname,mnlen,"take")||eqs(mname,mnlen,"poll")){
    while(o->f[0]==0){if(eqs(mname,mnlen,"poll"))return 0;if(check_interrupt())return 0;schedule();}
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    int64_t v=vals[0];
    for(int i=0;i<o->f[0]-1;i++){keys[i]=keys[i+1];vals[i]=vals[i+1];}
    o->f[0]--;return v;}
   if(eqs(mname,mnlen,"peek")){
    if(!o->f[0])return 0;int64_t*vals=(int64_t*)(uintptr_t)o->f[2];return vals[0];}
   if(eqs(mname,mnlen,"remainingCapacity"))return o->f[3]-o->f[0];
   if(eqs(mname,mnlen,"get")){int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    if(desc[1]=='I')return vals[args[1]];
    for(int i=0;i<o->f[0];i++)if(key_eq(keys[i],args[1]))return vals[i];
    return 0;}
   if(eqs(mname,mnlen,"addElement")||eqs(mname,mnlen,"insertElementAt")){
   if(o->f[0]>=o->f[3]){int nc=o->f[3]?o->f[3]*2:256;
    int64_t*nk=alloc(nc*8);int64_t*nv=alloc(nc*8);
    int64_t*ok=(int64_t*)(uintptr_t)o->f[1];int64_t*ov=(int64_t*)(uintptr_t)o->f[2];
    for(int i=0;i<o->f[0];i++){nk[i]=ok[i];nv[i]=ov[i];}
    o->f[1]=(int64_t)(uintptr_t)nk;o->f[2]=(int64_t)(uintptr_t)nv;o->f[3]=nc;}
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    keys[o->f[0]]=args[1];vals[o->f[0]]=args[1];o->f[0]++;return 0;}
   if(eqs(mname,mnlen,"elementAt")||eqs(mname,mnlen,"getElementAt")){
    int64_t*vals=(int64_t*)(uintptr_t)o->f[2];return vals[args[1]];}
   if(eqs(mname,mnlen,"firstElement")){int64_t*vals=(int64_t*)(uintptr_t)o->f[2];return vals[0];}
   if(eqs(mname,mnlen,"lastElement")){int64_t*vals=(int64_t*)(uintptr_t)o->f[2];return vals[o->f[0]-1];}
   if(eqs(mname,mnlen,"setElementAt")){
    int64_t*vals=(int64_t*)(uintptr_t)o->f[2];vals[args[2]]=args[1];return 0;}
   if(eqs(mname,mnlen,"removeElementAt")||eqs(mname,mnlen,"removeAllElements")){
    if(eqs(mname,mnlen,"removeAllElements"))o->f[0]=0;
    else {int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
     for(int i=args[1];i<o->f[0]-1;i++)vals[i]=vals[i+1];o->f[0]--;}
    return 0;}
   if(eqs(mname,mnlen,"indexOf")){
    int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    for(int i=0;i<o->f[0];i++)if(key_eq(vals[i],args[1]))return i;
    return -1;}
   if(eqs(mname,mnlen,"copyInto")){
    int64_t*vals=(int64_t*)(uintptr_t)o->f[2];int64_t*a=(int64_t*)(uintptr_t)args[1];
    for(int i=0;i<o->f[0];i++)a[i]=vals[i];return 0;}
   if(eqs(mname,mnlen,"elements")||eqs(mname,mnlen,"keys")){
    Object*it=alloc(sizeof(Object));it->f[0]=0;it->f[1]=args[0];return (int64_t)(uintptr_t)it;}
   if(eqs(mname,mnlen,"capacity")||eqs(mname,mnlen,"ensureCapacity")||eqs(mname,mnlen,"trimToSize"))
    return eqs(mname,mnlen,"capacity")?256:0;
   if(eqs(mname,mnlen,"size"))return o->f[0];
   if(eqs(mname,mnlen,"isEmpty"))return o->f[0]==0;
   if(eqs(mname,mnlen,"containsKey")||eqs(mname,mnlen,"contains")){
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];
    for(int i=0;i<o->f[0];i++)if(keys[i]==args[1])return 1;return 0;}
   if(eqs(mname,mnlen,"remove")||eqs(mname,mnlen,"poll")||eqs(mname,mnlen,"pop"))return 0;
   if(eqs(mname,mnlen,"clear")){o->f[0]=0;return 0;}
   if(eqs(mname,mnlen,"put")){
    while(o->f[0]>=o->f[3]){if(check_interrupt())return 0;schedule();}
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    keys[o->f[0]]=args[1];vals[o->f[0]]=args[1];o->f[0]++;return 0;}
   if(eqs(mname,mnlen,"take")||eqs(mname,mnlen,"poll")){
    while(o->f[0]==0){if(eqs(mname,mnlen,"poll"))return 0;if(check_interrupt())return 0;schedule();}
    int64_t*keys=(int64_t*)(uintptr_t)o->f[1];int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    int64_t v=vals[0];
    for(int i=0;i<o->f[0]-1;i++){keys[i]=keys[i+1];vals[i]=vals[i+1];}
    o->f[0]--;return v;}
   if(eqs(mname,mnlen,"peek")){
    if(!o->f[0])return 0;int64_t*vals=(int64_t*)(uintptr_t)o->f[2];return vals[0];}
   if(eqs(mname,mnlen,"remainingCapacity"))return o->f[3]-o->f[0];
   if(eqs(mname,mnlen,"toArray")){
    /* dev66: Collection.toArray() is Object[]; toArray(T[]) keeps
       T's component (filling T itself when it fits, null after the
       last element when larger, as Java). Views (keySet/entrySet/
       values: f1 map, f2 mode, f3 0) read the map; plain lists
       read their values. A mismatched element raises
       ArrayStoreException where its descriptor is known. */
    int isview=o->f[2]>=1&&o->f[2]<=3&&!o->f[3]&&o->f[1];
    Object*src=isview?(Object*)(uintptr_t)o->f[1]:o;
    int mode=isview?(int)o->f[2]:0;
    int n=(int)src->f[0];
    int64_t*keys=(int64_t*)(uintptr_t)src->f[1];
    int64_t*vals=(int64_t*)(uintptr_t)src->f[2];
    int64_t*dst=0; JString*comp=0;
    if(na>=1&&args[1]){
     int64_t*t=(int64_t*)(uintptr_t)args[1];
     comp=array_component(args[1]);
     if(t[-1]>=n)dst=t;
     else if(comp){temp_roots[temp_root_count++]=args[0];
      temp_roots[temp_root_count++]=args[1];
      int64_t*b=alloc((n+3)*8);temp_root_count-=2;
      b[0]=0x4152525459504500LL+12;b[1]=(int64_t)(uintptr_t)comp;b[2]=n;
      dst=b+3;}
     else dst=alloc_ref_array(n,"Ljava/lang/Object;");}
    else dst=alloc_ref_array(n,"Ljava/lang/Object;");
    temp_roots[temp_root_count++]=(int64_t)(uintptr_t)dst;
    temp_roots[temp_root_count++]=args[0];
    for(int i=0;i<n;i++){
     int64_t e;
     if(mode==1)e=keys[i];
     else if(mode==2){Object*en=alloc(sizeof(Object));
      en->exc_name=(const uint8_t*)"mapentry";en->exc_nlen=8;
      en->f[0]=keys[i];en->f[1]=vals[i];e=(int64_t)(uintptr_t)en;}
     else e=vals[i];
     if(comp&&e){JString*vd=0;
      if(value_desc(e,&vd)&&!desc_assignable((const uint8_t*)vd->data,vd->len,
           (const uint8_t*)comp->data,comp->len)){
       temp_root_count-=2;
       raise_named("java/lang/ArrayStoreException");return 0;}}
     dst[i]=e;}
    if(na>=1&&args[1]&&dst==(int64_t*)(uintptr_t)args[1]&&dst[-1]>n)
     dst[n]=0;
    temp_root_count-=2;
    return (int64_t)(uintptr_t)dst;}
   if(eqs(mname,mnlen,"iterator")||eqs(mname,mnlen,"keySet")||eqs(mname,mnlen,"entrySet")||eqs(mname,mnlen,"values")){
    /* dev62: keySet/entrySet/values are views (f2 mode 1/2/3,
       f1 map); iterator() on a view iterates the map in that
       mode; plain iterator() iterates values (f2=0). Entry
       objects carry key f0 / value f1 for getKey/getValue. */
    Object*it=alloc(sizeof(Object));it->f[0]=0;
    if(eqs(mname,mnlen,"iterator")&&o->f[2]>=1&&o->f[2]<=3&&o->f[1]){
     it->f[1]=o->f[1];it->f[2]=o->f[2];}
    else{it->f[1]=args[0];
     it->f[2]=eqs(mname,mnlen,"keySet")?1:eqs(mname,mnlen,"entrySet")?2:eqs(mname,mnlen,"values")?3:0;}
    return (int64_t)(uintptr_t)it;}
   if(eqs(mname,mnlen,"stream")||eqs(mname,mnlen,"parallelStream")){
    int64_t*vals=(int64_t*)(uintptr_t)o->f[2];
    return stream_of(vals,(int)o->f[0]);}
   if(eqs(mname,mnlen,"<init>"))return 0;
  if(eqs(mname,mnlen,"close")||eqs(mname,mnlen,"flush"))return 0;
  if(eqs(mname,mnlen,"read")||eqs(mname,mnlen,"readLine"))return desc[dlen-1]=='I'?-1:0;
  if(eqs(mname,mnlen,"write"))return 0;
   if(eqs(mname,mnlen,"hasNext")){Object*parent=(Object*)(uintptr_t)o->f[1];return parent&&o->f[0]<parent->f[0];}
   if(eqs(mname,mnlen,"next")){Object*parent=(Object*)(uintptr_t)o->f[1];
    if(o->f[2]==1){int64_t*ks=(int64_t*)(uintptr_t)parent->f[1];return ks[o->f[0]++];}
    if(o->f[2]==2){int64_t*ks=(int64_t*)(uintptr_t)parent->f[1];
     int64_t*vs=(int64_t*)(uintptr_t)parent->f[2];int idx=o->f[0]++;
     Object*e=alloc(sizeof(Object));e->exc_name=(const uint8_t*)"mapentry";e->exc_nlen=8;e->f[0]=ks[idx];e->f[1]=vs[idx];
     return (int64_t)(uintptr_t)e;}
    int64_t*vals=(int64_t*)(uintptr_t)parent->f[2];return vals[o->f[0]++];}
  }
  if(eqs(cname,cnlen,"java/util/Arrays")){
   if(eqs(mname,mnlen,"copyOf")||eqs(mname,mnlen,"copyOfRange")){
    /* dev66: copy keeps the source array type (component or
       primitive atype); copyOfRange(from,to) added. */
    int64_t*a=(int64_t*)(uintptr_t)args[0];
    int from=eqs(mname,mnlen,"copyOfRange")?(int)args[1]:0;
    int to=eqs(mname,mnlen,"copyOfRange")?(int)args[2]:(int)args[1];
    int n=to-from; if(n<0)n=0;
    int at=a?array_atype(args[0]):0;
    JString*comp=a?array_component(args[0]):0;
    int64_t*b;
    if(at&&at!=12)b=alloc_typed_array(n,at,0);
    else if(comp){temp_roots[temp_root_count++]=args[0];
     b=alloc((n+3)*8);temp_root_count--;
     b[0]=0x4152525459504500LL+12;b[1]=(int64_t)(uintptr_t)comp;b[2]=n;b+=3;}
    else b=alloc_ref_array(n,"Ljava/lang/Object;");
    for(int i=0;i<n&&from+i<(a?a[-1]:0);i++)b[i]=a[from+i];
    return (int64_t)(uintptr_t)b;}
   if(eqs(mname,mnlen,"fill")){int64_t*a=(int64_t*)(uintptr_t)args[0];for(int i=0;i<a[-1];i++)a[i]=args[1];return 0;}
   if(eqs(mname,mnlen,"equals"))return args[0]==args[1];
   if(eqs(mname,mnlen,"toString"))return (int64_t)(uintptr_t)js_from("[]");
   if(eqs(mname,mnlen,"sort")){int64_t*a=(int64_t*)(uintptr_t)args[0];
    int from=na>1?args[1]:0;int to=na>2?args[2]:(a?a[-1]:0);
    for(int i=from;i<to;i++)for(int j=i+1;j<to;j++)if(a[j]<a[i]){int64_t t=a[i];a[i]=a[j];a[j]=t;}
    return 0;}
   if(eqs(mname,mnlen,"stream")){int64_t*a=(int64_t*)(uintptr_t)args[0];
    int from=na>1?args[1]:0;int to=na>2?args[2]:(a?a[-1]:0);
    return stream_of(a+from,to-from);}
   if(eqs(mname,mnlen,"binarySearch")){int64_t*a=(int64_t*)(uintptr_t)args[0];
    int lo=0,hi=(a?a[-1]:0)-1;
    while(lo<=hi){int mid=(lo+hi)/2;if(a[mid]==args[1])return mid;
     if(a[mid]<args[1])lo=mid+1;else hi=mid-1;}
    return -lo-1;}
  }
  if(eqs(mname,mnlen,"<init>")){Object*o=(Object*)(uintptr_t)args[0];
   if(o&&na>=1&&desc[1]=='L')o->f[0]=args[1];
   if(o&&na>=2)o->f[1]=args[2];
   return 0;}
  if(eqs(mname,mnlen,"close")||eqs(mname,mnlen,"flush"))return 0;
  if(eqs(mname,mnlen,"read")||eqs(mname,mnlen,"readLine"))return desc[dlen-1]=='I'?-1:0;
  if(eqs(mname,mnlen,"write"))return 0;
  if(eqs(mname,mnlen,"hasNext")||eqs(mname,mnlen,"hasMoreElements")){
   Object*o=(Object*)(uintptr_t)args[0];Object*parent=(Object*)(uintptr_t)o->f[1];
   return parent&&o->f[0]<parent->f[0];}
  if(eqs(mname,mnlen,"next")||eqs(mname,mnlen,"nextElement")){
   Object*o=(Object*)(uintptr_t)args[0];Object*parent=(Object*)(uintptr_t)o->f[1];
   if(o->f[2]==1){int64_t*vals=(int64_t*)(uintptr_t)parent->f[1];return vals[o->f[0]++];}
   if(o->f[2]==2){int64_t*ks=(int64_t*)(uintptr_t)parent->f[1];
    int64_t*vs=(int64_t*)(uintptr_t)parent->f[2];int idx=o->f[0]++;
    Object*e=alloc(sizeof(Object));e->exc_name=(const uint8_t*)"mapentry";e->exc_nlen=8;e->f[0]=ks[idx];e->f[1]=vs[idx];
    return (int64_t)(uintptr_t)e;}
   int64_t*vals=(int64_t*)(uintptr_t)parent->f[2];return vals[o->f[0]++];}
  if(eqs(mname,mnlen,"getKey")){Object*o=(Object*)(uintptr_t)args[0];return o?o->f[0]:0;}
  if(eqs(mname,mnlen,"getValue")){Object*o=(Object*)(uintptr_t)args[0];return o?o->f[1]:0;}
  if(eqs(mname,mnlen,"iterator")){
   Object*o=(Object*)(uintptr_t)args[0];
   Object*it=alloc(sizeof(Object));it->f[0]=0;
   if(o&&o->f[2]>=1&&o->f[2]<=3&&o->f[1]){it->f[1]=o->f[1];it->f[2]=o->f[2];}
   else it->f[1]=args[0];
   return (int64_t)(uintptr_t)it;}
  print_unresolved("unresolved java",cname,cnlen,mname,mnlen,desc,dlen);finish(17);
 }
 if(eqs(cname,cnlen,"umi/Thread")){
  if(eqs(mname,mnlen,"start")){
   int64_t arg=stack[--(*sp)];
   JString*name=(JString*)(uintptr_t)stack[--(*sp)];
   Method*m=0;
   for(int i=0;i<caller->method_count;i++)
    if(eq(caller->methods[i].name,caller->methods[i].nlen,(const uint8_t*)name->data,name->len))m=&caller->methods[i];
   if(!m)finish(17);
   return thread_start(m,arg);
  }
  if(eqs(mname,mnlen,"join"))return thread_join(stack[--(*sp)]);
  if(eqs(mname,mnlen,"yield")){schedule();return 0;}
  if(eqs(mname,mnlen,"current"))return gcurrent;
  if(eqs(mname,mnlen,"lock")){while(lock_owner!=-1&&lock_owner!=gcurrent)schedule();lock_owner=gcurrent;lock_count++;return 0;}
  if(eqs(mname,mnlen,"unlock")){if(--lock_count==0)lock_owner=-1;return 0;}
  finish(17);
 }
 /* native String methods */
 if(eqs(cname,cnlen,"java/lang/String")){
  if(eqs(mname,mnlen,"length")){JString*j=(JString*)(uintptr_t)stack[--(*sp)];return j->len;}
  if(eqs(mname,mnlen,"concat")){
   JString*b=(JString*)(uintptr_t)stack[--(*sp)];
   JString*a=(JString*)(uintptr_t)stack[--(*sp)];
   temp_roots[temp_root_count++]=(int64_t)(uintptr_t)a;
   temp_roots[temp_root_count++]=(int64_t)(uintptr_t)b;
   JString*j=js_alloc(a->len+b->len); temp_root_count-=2;
   for(int i=0;i<a->len;i++)j->data[i]=a->data[i];
   for(int i=0;i<b->len;i++)j->data[a->len+i]=b->data[i];
   return (int64_t)(uintptr_t)j;
  }
  print_unresolved("unresolved string",cname,cnlen,mname,mnlen,desc,dlen);finish(17);
 }
 Class*target=find_class(cname,cnlen);
 if(!target){sputs("unresolved class ");for(int i=0;i<cnlen;i++)sputc(cname[i]);
  sputc('.');for(int i=0;i<mnlen;i++)sputc(mname[i]);
  for(int i=0;i<dlen;i++)sputc(desc[i]);sputc(10);finish(17);}
 run_clinit(target);
 Method*callee=0;
 if(kind==2){ /* virtual: receiver below args */
  Object*recv=(Object*)(uintptr_t)stack[*sp-na-1];
  for(Class*c=(recv&&!is_jstring((int64_t)(uintptr_t)recv))?recv->cls:target;c&&!callee;){
   callee=find_method(c,mname,mnlen,desc,dlen);
   c=c->super_name?find_class(c->super_name,c->super_nlen):0;
  }
 } else {
  for(Class*c=target;c&&!callee;){
   callee=find_method(c,mname,mnlen,desc,dlen);
   c=c->super_name?find_class(c->super_name,c->super_nlen):0;
  }
 }
 if(!callee&&(eqs(mname,mnlen,"getMessage")||eqs(mname,mnlen,"getCause")||
    eqs(mname,mnlen,"getStackTrace")||eqs(mname,mnlen,"setStackTrace")||
    eqs(mname,mnlen,"fillInStackTrace")||eqs(mname,mnlen,"printStackTrace")||
    eqs(mname,mnlen,"addSuppressed")||eqs(mname,mnlen,"getSuppressed")||
    eqs(mname,mnlen,"getLocalizedMessage")||eqs(mname,mnlen,"initCause")||
    eqs(mname,mnlen,"toString")||eqs(mname,mnlen,"equals")||eqs(mname,mnlen,"hashCode")||
    eqs(mname,mnlen,"name")||eqs(mname,mnlen,"ordinal")||
    eqs(mname,mnlen,"getDeclaringClass")||eqs(mname,mnlen,"getClass"))){
  int total=na+1;int64_t args[8];
  for(int i=total-1;i>=0;i--)args[i]=stack[--(*sp)];
  Object*o=(Object*)(uintptr_t)args[0];
  {int handled;int64_t r=throwable_method(o,mname,mnlen,args,na,&handled);
   if(handled)return r;}
  if(eqs(mname,mnlen,"toString"))return value_to_string(args[0]);
  if(eqs(mname,mnlen,"equals"))return args[0]==args[1];
  if(eqs(mname,mnlen,"hashCode"))return (int64_t)(args[0]>>4);
  if(eqs(mname,mnlen,"getDeclaringClass")&&o->cls)
   return class_obj(dotted_of(o->cls->name,o->cls->nlen));
  if((eqs(mname,mnlen,"name")||eqs(mname,mnlen,"ordinal"))&&o->cls){
   int ord=0;
   for(int i=0;i<o->cls->field_count;i++){
    if(!(o->cls->fields[i].access&0x4000))continue;
    if(o->cls->static_values[o->cls->fields[i].offset]==args[0]){
     if(eqs(mname,mnlen,"ordinal"))return ord;
     return (int64_t)(uintptr_t)make_string(o->cls->fields[i].name,
       o->cls->fields[i].nlen);}
    ord++;}}
  return class_obj(value_class_name(args[0]));
 }
 if(!callee){sputs("unresolved method ");for(int i=0;i<cnlen;i++)sputc(cname[i]);
  sputc('.');for(int i=0;i<mnlen;i++)sputc(mname[i]);
  for(int i=0;i<dlen;i++)sputc(desc[i]);sputc(10);finish(17);}
 int total=na+(is_static?0:1);
 int64_t args[64];
 for(int i=total-1;i>=0;i--)args[i]=stack[--(*sp)];
 gc_inhibit--;int64_t rr=invoke(callee,args,total);gc_inhibit++;return rr;
}
static int64_t call_ref(Class*caller,uint16_t ref,int64_t*stack,int*sp,int kind){
 gc_inhibit++;int64_t r=call_ref_inner(caller,ref,stack,sp,kind);gc_inhibit--;return r;}
static int64_t invoke(Method*m,int64_t*args,int nargs){
 Class*cl=m->cls;
 int64_t locals[512]={0}; int64_t stack[512]; int sp=0; uint32_t pc=0;
 Frame frame; frame.locals=locals; frame.stack=stack; frame.sp=&sp; frame.next=frame_chain; frame.m=m; frame.pc=&pc; frame.tid=gcurrent; frame_chain=&frame;
 {
  int na=arg_count(m->desc,m->dlen);
  int ai=0,li=0;
  if(nargs==na+1){locals[li++]=args[ai++];}
  for(int i=1;i<m->dlen&&m->desc[i]!=')';i++){
   char t=m->desc[i];
   if(t=='L'){while(m->desc[i]!=';')i++;}
   else if(t=='['){while(m->desc[i]=='[')i++;if(m->desc[i]=='L')while(m->desc[i]!=';')i++;}
   locals[li++]=args[ai++];
   if(t=='J'||t=='D')li++;
  }
  if(ai==0)for(int i=0;i<nargs;i++)locals[i]=args[i];
 }
 const uint8_t*code=m->code;
 for(;;){uint32_t instr_pc=pc;uint8_t op=code[pc++];
   switch(op){
   case 0x01: stack[sp++]=0; break;
   case 0x02: stack[sp++]=-1; break;
   case 0x03: case 0x04: case 0x05: case 0x06: case 0x07: case 0x08: stack[sp++]=op-0x03; break;
   case 0x10: stack[sp++]=(int8_t)code[pc++]; break;
   case 0x11: stack[sp++]=(int16_t)rd16(code+pc); pc+=2; break;
   case 0x13: {CP*e=&cl->cp[rd16(code+pc)];pc+=2;
     if(e->tag==8){CP*u=&cl->cp[e->a];stack[sp++]=(int64_t)(uintptr_t)make_string_mutf8(u->utf,u->ulen);}
     else if(e->tag==7){CP*u=&cl->cp[e->a];stack[sp++]=class_obj(dotted_of(u->utf,u->ulen));}
     else stack[sp++]=e->ival; break;}
   case 0x12: {CP*e=&cl->cp[code[pc++]];
     if(e->tag==8){CP*u=&cl->cp[e->a];stack[sp++]=(int64_t)(uintptr_t)make_string_mutf8(u->utf,u->ulen);}
     else if(e->tag==7){CP*u=&cl->cp[e->a];stack[sp++]=class_obj(dotted_of(u->utf,u->ulen));}
     else stack[sp++]=e->ival; break;}
   case 0x15: case 0x19: stack[sp++]=locals[code[pc++]]; break;
   case 0x1a: case 0x1b: case 0x1c: case 0x1d: stack[sp++]=locals[op-0x1a]; break;
   case 0x2a: case 0x2b: case 0x2c: case 0x2d: stack[sp++]=locals[op-0x2a]; break;
   case 0x36: case 0x3a: locals[code[pc++]]=stack[--sp]; break;
   case 0x3b: case 0x3c: case 0x3d: case 0x3e: locals[op-0x3b]=stack[--sp]; break;
   case 0x4b: case 0x4c: case 0x4d: case 0x4e: locals[op-0x4b]=stack[--sp]; break;
   case 0x2e: {int64_t i=stack[--sp];int64_t*a=(int64_t*)(uintptr_t)stack[--sp];if(i<0||i>=a[-1]){raise_named("java/lang/ArrayIndexOutOfBoundsException");break;}stack[sp++]=a[i];break;}
   case 0x4f: {int64_t v=stack[--sp];int64_t i=stack[--sp];int64_t*a=(int64_t*)(uintptr_t)stack[--sp];if(i<0||i>=a[-1]){raise_named("java/lang/ArrayIndexOutOfBoundsException");break;}a[i]=v;break;}
   case 0x57: sp--; break;
   case 0x59: stack[sp]=stack[sp-1];sp++;break;
   case 0x5f: {int64_t t=stack[sp-1];stack[sp-1]=stack[sp-2];stack[sp-2]=t;break;}
   case 0x60: sp--;stack[sp-1]+=stack[sp];break;
   case 0x64: sp--;stack[sp-1]-=stack[sp];break;
   case 0x68: sp--;stack[sp-1]*=stack[sp];break;
   case 0x6c: sp--;if(!stack[sp]){raise_named("java/lang/ArithmeticException");break;}stack[sp-1]/=stack[sp];break;
   case 0x70: sp--;if(!stack[sp]){raise_named("java/lang/ArithmeticException");break;}stack[sp-1]%=stack[sp];break;
   case 0x74: stack[sp-1]=-stack[sp-1];break;
   case 0x84: {uint8_t i=code[pc++];locals[i]+=(int8_t)code[pc++];break;}
   case 0x99: case 0x9a: case 0x9b: case 0x9c: case 0x9d: case 0x9e: {
     int16_t off=(int16_t)rd16(code+pc);pc+=2;int64_t v=stack[--sp];int t=0;
     if(op==0x99)t=v==0; if(op==0x9a)t=v!=0; if(op==0x9b)t=v<0; if(op==0x9c)t=v>=0; if(op==0x9d)t=v>0; if(op==0x9e)t=v<=0;
     if(t)pc=pc-3+off; break;}
   case 0x9f: case 0xa0: case 0xa1: case 0xa2: case 0xa3: case 0xa4: {
     int16_t off=(int16_t)rd16(code+pc);pc+=2;int64_t b=stack[--sp];int64_t a=stack[--sp];int t=0;
     if(op==0x9f)t=a==b; if(op==0xa0)t=a!=b; if(op==0xa1)t=a<b; if(op==0xa2)t=a>=b; if(op==0xa3)t=a>b; if(op==0xa4)t=a<=b;
     if(t)pc=pc-3+off; break;}
   case 0xa5: case 0xa6: {int16_t off=(int16_t)rd16(code+pc);pc+=2;
     int64_t b=stack[--sp];int64_t a=stack[--sp];
     if(op==0xa5?a==b:a!=b)pc=pc-3+off;break;}
   case 0xa7: {int16_t off=(int16_t)rd16(code+pc);pc=pc-1+off;break;}
   case 0xac: case 0xb0: {int64_t r=stack[--sp];frame_chain=frame.next;return r;}
   case 0xb1: frame_chain=frame.next;return 0;
   case 0xb4: case 0xb5: {uint16_t ref=rd16(code+pc);pc+=2;
     CP*r=&cl->cp[ref]; CP*nt=&cl->cp[r->b];
     const uint8_t*fname=cl->cp[nt->a].utf; uint16_t fnlen=cl->cp[nt->a].ulen;
     if(op==0xb4){Object*o=(Object*)(uintptr_t)stack[--sp];
       if(o)for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)for(int i=0;i<c->field_count;i++)if(eq(c->fields[i].name,c->fields[i].nlen,fname,fnlen)){stack[sp++]=o->f[c->fields[i].offset];goto done;}
       sputs("unresolved getfield in ");for(int i=0;i<cl->nlen;i++)sputc(cl->name[i]);sputc(46);for(int i=0;i<m->nlen;i++)sputc(m->name[i]);sputs(" recv=");sputi((int64_t)(uintptr_t)o);sputs(" cls=");if(o&&o->cls)for(int i=0;i<o->cls->nlen;i++)sputc(o->cls->name[i]);else sputs("null");sputc(32);{CP*cc=&cl->cp[r->a];for(int i=0;i<cl->cp[cc->a].ulen;i++)sputc(cl->cp[cc->a].utf[i]);sputc(46);}for(int i=0;i<fnlen;i++)sputc(fname[i]);sputc(10);finish(17);
     } else {int64_t v=stack[--sp];Object*o=(Object*)(uintptr_t)stack[--sp];
       if(o)for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0)for(int i=0;i<c->field_count;i++)if(eq(c->fields[i].name,c->fields[i].nlen,fname,fnlen)){o->f[c->fields[i].offset]=v;goto done;}
       sputs("unresolved putfield recv=");sputi((int64_t)(uintptr_t)o);sputs(" w0=");if(o)sputi(((int64_t*)o)[0]);sputs(" w1=");if(o)sputi(((int64_t*)o)[1]);sputs(" recvcls=");if(o&&o->cls)for(int i=0;i<o->cls->nlen;i++)sputc(o->cls->name[i]);else sputs("null");sputc(32);{CP*cc=&cl->cp[r->a];for(int i=0;i<cl->cp[cc->a].ulen;i++)sputc(cl->cp[cc->a].utf[i]);sputc(46);}for(int i=0;i<fnlen;i++)sputc(fname[i]);sputc(10);finish(17);
     }
     done: break;}
   case 0xb6: case 0xb7: case 0xb9: {uint16_t ref=rd16(code+pc);pc+=2;
     if(op==0xb9)pc+=2; int64_t r=call_ref(cl,ref,stack,&sp,op==0xb7?1:2);
     /* void methods: descriptor ends )V ; push unless void */
     CP*nt=&cl->cp[cl->cp[ref].b]; const uint8_t*desc=cl->cp[nt->b].utf; uint16_t dlen=cl->cp[nt->b].ulen;
     if(!(dlen>=2&&desc[dlen-1]=='V'))stack[sp++]=r;
     break;}
   case 0xb8: {uint16_t ref=rd16(code+pc);pc+=2;int64_t r=call_ref(cl,ref,stack,&sp,0);
     CP*nt=&cl->cp[cl->cp[ref].b]; const uint8_t*desc=cl->cp[nt->b].utf; uint16_t dlen=cl->cp[nt->b].ulen;
     if(!(dlen>=2&&desc[dlen-1]=='V'))stack[sp++]=r;
     break;}
   case 0xbb: {uint16_t ci=rd16(code+pc);pc+=2;CP*cc=&cl->cp[ci];
     Class*target=find_class(cl->cp[cc->a].utf,cl->cp[cc->a].ulen);
     if(!target){
      if(eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"netrexx/lang/Rexx")){
       JString*j=js_alloc_builder();stack[sp++]=(int64_t)(uintptr_t)j;break;
      }
      if(cl->cp[cc->a].ulen>5&&(eqs(cl->cp[cc->a].utf,5,"java/")||eqs(cl->cp[cc->a].utf,6,"javax/"))){
       if(eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/String")||
          eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/StringBuilder")||
          eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/StringBuffer")){
        JString*j=eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/String")?js_alloc_cap(0,JS_MAX):js_alloc_builder();
        stack[sp++]=(int64_t)(uintptr_t)j;break;
       }
       Object*o=alloc(sizeof(Object));
       {const uint8_t*nn=cl->cp[cc->a].utf;int nl=cl->cp[cc->a].ulen;
        int isexc=0;const char*suf="Exception";int sl=9;
        if(nl>sl){isexc=1;for(int i=0;i<sl;i++)if(nn[nl-sl+i]!=suf[i])isexc=0;}
        /* dev62: tag every native java object with its class
           name so instanceof/checkcast/getClass see it (was
           exception-only; ArrayList instanceof Collection was
           false, which broke org.json wrap). */
        (void)isexc;o->exc_name=nn;o->exc_nlen=nl;}
       stack[sp++]=(int64_t)(uintptr_t)o;break;
      }
      sputs("unresolved new ");for(int i=0;i<cl->cp[cc->a].ulen;i++)sputc(cl->cp[cc->a].utf[i]);sputc(10);finish(17);
     }
     run_clinit(target); Object*o=alloc(sizeof(Object)); o->cls=target;
     stack[sp++]=(int64_t)(uintptr_t)o; break;}
   case 0xbc: {int atype=code[pc++];int64_t n=stack[--sp];if(n<0){raise_named("java/lang/NegativeArraySizeException");break;}
     /* dev62: array type header word before length (magic+atype;
        atype 4..11 primitive, 12 reference) so instanceof can
        tell int[] from Object[] (org.json wrap needs it). */
     int64_t*a=alloc((n+3)*8);a[0]=0x4152525459504500LL+atype;a[1]=0;a[2]=n;stack[sp++]=(int64_t)(uintptr_t)(a+3);break;} /* dev64 */
   case 0xbe: {int64_t*a=(int64_t*)(uintptr_t)stack[--sp];stack[sp++]=a?a[-1]:0;break;}
   case 0xbf: {Object*o=(Object*)(uintptr_t)stack[--sp];if(!o){raise_named("java/lang/NullPointerException");break;}pending_exc=o;break;}
   case 0xb2: case 0xb3: {uint16_t ref=rd16(code+pc);pc+=2;
     CP*r=&cl->cp[ref]; CP*cc=&cl->cp[r->a]; CP*nt=&cl->cp[r->b];
     Class*target=find_class(cl->cp[cc->a].utf,cl->cp[cc->a].ulen);
     const uint8_t*fname=cl->cp[nt->a].utf; uint16_t fnlen=cl->cp[nt->a].ulen;
     int done=0; run_clinit(target);
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/System")&&
        (eqs(fname,fnlen,"out")||eqs(fname,fnlen,"err")||eqs(fname,fnlen,"in"))){
      static int64_t sysout; if(!sysout){Object*o=alloc(sizeof(Object));sysout=(int64_t)(uintptr_t)o;}
      if(op==0xb2)stack[sp++]=sysout; else sp--;
      break;
     }
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/nio/charset/StandardCharsets")){
      if(op==0xb2)stack[sp++]=(int64_t)(uintptr_t)js_from(
        eqs(fname,fnlen,"US_ASCII")?"US-ASCII":eqs(fname,fnlen,"ISO_8859_1")?"ISO-8859-1":eqs(fname,fnlen,"UTF_16")?"UTF-16":eqs(fname,fnlen,"UTF_16BE")?"UTF-16BE":eqs(fname,fnlen,"UTF_16LE")?"UTF-16LE":"UTF-8");
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/util/regex/Pattern")){
      if(op==0xb2)stack[sp++]=
        eqs(fname,fnlen,"CASE_INSENSITIVE")?2:
        eqs(fname,fnlen,"MULTILINE")?8:
        eqs(fname,fnlen,"DOTALL")?32:
        eqs(fname,fnlen,"UNICODE_CASE")?64:
        eqs(fname,fnlen,"CANON_EQ")?128:
        eqs(fname,fnlen,"UNIX_LINES")?1:
        eqs(fname,fnlen,"LITERAL")?16:
        eqs(fname,fnlen,"COMMENTS")?4:
        eqs(fname,fnlen,"UNICODE_CHARACTER_CLASS")?256:0;
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/math/RoundingMode")){
      if(op==0xb2){int ord=1;
       for(int i=0;i<8;i++)if(eqs(fname,fnlen,rounding_names_fwd[i]))ord=i;
       stack[sp++]=rounding_mode_obj(ord);}
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/math/MathContext")){
      if(op==0xb2)stack[sp++]=mc_const(
       eqs(fname,fnlen,"DECIMAL32")?0:eqs(fname,fnlen,"DECIMAL64")?1:
       eqs(fname,fnlen,"DECIMAL128")?2:3);
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/math/BigDecimal")){
      if(op==0xb2){
       if(eqs(fname,fnlen,"ZERO"))stack[sp++]=dec_const(0);
       else if(eqs(fname,fnlen,"ONE"))stack[sp++]=dec_const(1);
       else if(eqs(fname,fnlen,"TEN"))stack[sp++]=dec_const(2);
       else{int ord=1; /* ROUND_UP..ROUND_UNNECESSARY */
        for(int i=0;i<8;i++){char rn[24];int rp=0;
         const char*pre="ROUND_";while(pre[rp]){rn[rp]=pre[rp];rp++;}
         int j=0;while(rounding_names_fwd[i][j])rn[rp++]=rounding_names_fwd[i][j++];
         rn[rp]=0;if(eqs(fname,fnlen,rn))ord=i;}
        stack[sp++]=ord;}}
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/math/BigInteger")&&
        (eqs(fname,fnlen,"ZERO")||eqs(fname,fnlen,"ONE")||
        eqs(fname,fnlen,"TEN")||eqs(fname,fnlen,"TWO"))){ /* dev74 TWO */
      if(op==0xb2)stack[sp++]=big_const(eqs(fname,fnlen,"ZERO")?0:
       eqs(fname,fnlen,"ONE")?1:eqs(fname,fnlen,"TWO")?3:2);
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/util/concurrent/TimeUnit")){
      if(op==0xb2){Object*o=alloc(sizeof(Object));
       o->exc_name=(const uint8_t*)"timeunit";o->exc_nlen=8;
       o->f[0]=eqs(fname,fnlen,"NANOSECONDS")?1:
        eqs(fname,fnlen,"MICROSECONDS")?1000:
        eqs(fname,fnlen,"MILLISECONDS")?1000000:
        eqs(fname,fnlen,"SECONDS")?1000000000LL:
        eqs(fname,fnlen,"MINUTES")?60000000000LL:
        eqs(fname,fnlen,"HOURS")?3600000000000LL:86400000000000LL;
       stack[sp++]=(int64_t)(uintptr_t)o;}
      else sp--;break;}
     if(!target&&eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/Boolean")&&
        (eqs(fname,fnlen,"TRUE")||eqs(fname,fnlen,"FALSE"))){
      if(op==0xb2)stack[sp++]=wrap_typed(eqs(fname,fnlen,"TRUE"),"java.lang.Boolean");
      else sp--;break;}
     if(!target&&eqs(fname,fnlen,"TYPE")){
      /* dev67: int.class and friends compile to Wrapper.TYPE */
      const uint8_t*cn2=cl->cp[cc->a].utf;uint16_t cl2=cl->cp[cc->a].ulen;
      const char*pn=eqs(cn2,cl2,"java/lang/Boolean")?"boolean":
       eqs(cn2,cl2,"java/lang/Byte")?"byte":
       eqs(cn2,cl2,"java/lang/Character")?"char":
       eqs(cn2,cl2,"java/lang/Short")?"short":
       eqs(cn2,cl2,"java/lang/Integer")?"int":
       eqs(cn2,cl2,"java/lang/Long")?"long":
       eqs(cn2,cl2,"java/lang/Float")?"float":
       eqs(cn2,cl2,"java/lang/Double")?"double":
       eqs(cn2,cl2,"java/lang/Void")?"void":0;
      if(pn){if(op==0xb2)stack[sp++]=class_obj(js_from(pn));else sp--;break;}}
     if(!target&&(eqs(fname,fnlen,"MAX_VALUE")||eqs(fname,fnlen,"MIN_VALUE"))){
      if(op==0xb2)stack[sp++]=eqs(fname,fnlen,"MAX_VALUE")?2147483647:-2147483647-1;else sp--;
      break;
     }
     for(Class*c=target;c&&!done;c=c->super_name?find_class(c->super_name,c->super_nlen):0)
      for(int i=0;i<c->field_count;i++)if(eq(c->fields[i].name,c->fields[i].nlen,fname,fnlen)){
       if(op==0xb2)stack[sp++]=c->static_values[c->fields[i].offset];
       else c->static_values[c->fields[i].offset]=stack[--sp];
       done=1;break;}
     if(!done){sputs("unresolved static field ");for(int i=0;i<cl->cp[cc->a].ulen;i++)sputc(cl->cp[cc->a].utf[i]);sputc('.');for(int i=0;i<fnlen;i++)sputc(fname[i]);sputc(10);finish(17);}
     break;}
   case 0xc0: case 0xc1: {uint16_t ci=rd16(code+pc);pc+=2;CP*cc=&cl->cp[ci];
     Object*o=(Object*)(uintptr_t)stack[sp-1]; int ok=0;
     if(o&&cl->cp[cc->a].ulen&&cl->cp[cc->a].utf[0]=='['){
      /* dev64: bytecode arrays carry component descriptor in
         header word -2 (magic -3, length -1); instanceof and
         checkcast verify covariance. Native-built arrays have
         no header and stay unverified (stated limit). */
      uintptr_t a=(uintptr_t)o;
      if(a>=(uintptr_t)arena+sizeof(Block)+8&&a<(uintptr_t)arena+arena_used){
       Block*b=(Block*)(a-8-sizeof(Block));
       int typed=a>=(uintptr_t)arena+sizeof(Block)+24&&
        (((int64_t*)a)[-3]&~0xffLL)==0x4152525459504500LL;
       if(typed)b=(Block*)(a-24-sizeof(Block));
       if(b->magic==0x4a564d474331ULL&&((int64_t*)a)[-1]>=0&&
          (uint64_t)((int64_t*)a)[-1]<=b->size/8)ok=1;
       if(ok&&typed){int at=(int)(((int64_t*)a)[-3]&0xff);
        const uint8_t*tn=cl->cp[cc->a].utf;uint16_t tnl=cl->cp[cc->a].ulen;
        if(tnl==2&&tn[0]=='['){int want=tn[1]=='Z'?4:tn[1]=='C'?5:tn[1]=='F'?6:
          tn[1]=='D'?7:tn[1]=='B'?8:tn[1]=='S'?9:tn[1]=='I'?10:tn[1]=='J'?11:0;
         if(want&&at!=want)ok=0;}
        else if(at!=12)ok=0;
        else{ /* reference array vs reference-array target */
         JString*comp=array_component((int64_t)a);
         if(comp&&tnl>1&&tn[0]=='[')
          ok=desc_assignable((const uint8_t*)comp->data,comp->len,tn+1,tnl-1);}}}
      if(op==0xc1)stack[sp-1]=ok;
      else if(!ok)raise_named("java/lang/ClassCastException");
      break;}
     if(o&&array_atype((int64_t)(uintptr_t)o)){
       const uint8_t*tn=cl->cp[cc->a].utf;uint16_t tnl=cl->cp[cc->a].ulen;
       if(eqs(tn,tnl,"java/lang/Object")||eqs(tn,tnl,"java/lang/Cloneable")||
          eqs(tn,tnl,"java/io/Serializable"))ok=1;
     } else if(o&&is_jstring((int64_t)(uintptr_t)o)){
       const uint8_t*tn=cl->cp[cc->a].utf;uint16_t tnl=cl->cp[cc->a].ulen;
       if(eqs(tn,tnl,"java/lang/String")||eqs(tn,tnl,"java/lang/Object")||
          eqs(tn,tnl,"java/lang/CharSequence")||eqs(tn,tnl,"java/lang/Comparable")||
          eqs(tn,tnl,"java/io/Serializable"))ok=1;
     } else if(o)for(Class*c=o->cls;c;c=c->super_name?find_class(c->super_name,c->super_nlen):0){
       if(eq(c->name,c->nlen,cl->cp[cc->a].utf,cl->cp[cc->a].ulen))ok=1;
       for(int i=0;i<c->iface_count;i++)if(eq(c->iface_names[i],c->iface_nlens[i],cl->cp[cc->a].utf,cl->cp[cc->a].ulen))ok=1;
     }
     if(o&&!is_jstring((int64_t)(uintptr_t)o)&&o->exc_nlen==10&&eqs(o->exc_name,10,"annotation")){
      /* dev45: annotation proxy casts to its type / Annotation / Object */
      JString*tn=class_name_of(o->f[0]);
      JString*sl=tn?slashed_of(tn):0;
      if(sl&&eq((const uint8_t*)sl->data,sl->len,cl->cp[cc->a].utf,cl->cp[cc->a].ulen))ok=1;
      if(eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/annotation/Annotation"))ok=1;
      if(eqs(cl->cp[cc->a].utf,cl->cp[cc->a].ulen,"java/lang/Object"))ok=1;}
     else if(!ok&&!find_class(cl->cp[cc->a].utf,cl->cp[cc->a].ulen)) /* dev64: do not overwrite array verdict */
      ok=is_instance_of(dotted_of(cl->cp[cc->a].utf,cl->cp[cc->a].ulen),(int64_t)(uintptr_t)o);
     if(op==0xc1)stack[sp-1]=ok;
     else if(o&&!ok)raise_named("java/lang/ClassCastException");
     break;}
   case 0xaa: {uint32_t base=pc-1; while(pc%4)pc++;
     int32_t def=(int32_t)rd32(code+pc); int32_t lo=(int32_t)rd32(code+pc+4); int32_t hi=(int32_t)rd32(code+pc+8);
     int64_t v=stack[--sp];
     if(v<lo||v>hi)pc=base+def; else pc=base+(int32_t)rd32(code+pc+12+4*(v-lo));
     break;}
   case 0xab: {uint32_t base=pc-1; while(pc%4)pc++;
     int32_t def=(int32_t)rd32(code+pc); int32_t npairs=(int32_t)rd32(code+pc+4);
     int64_t v=stack[--sp]; int found=0;
     for(int i=0;i<npairs;i++)if((int32_t)rd32(code+pc+8+8*i)==v){pc=base+(int32_t)rd32(code+pc+12+8*i);found=1;break;}
     if(!found)pc=base+def;
     break;}
   case 0x0b: case 0x0c: case 0x0d: {float f=op-0x0b;int32_t b;__builtin_memcpy(&b,&f,4);stack[sp++]=b;break;}
   case 0x0e: case 0x0f: {double d=op-0x0e;int64_t b;__builtin_memcpy(&b,&d,8);stack[sp++]=b;break;}
   case 0x17: case 0x18: stack[sp++]=locals[code[pc++]];break;
   case 0x22: case 0x23: case 0x24: case 0x25: stack[sp++]=locals[op-0x22];break;
   case 0x26: case 0x27: case 0x28: case 0x29: stack[sp++]=locals[op-0x26];break;
   case 0x38: case 0x39: locals[code[pc++]]=stack[--sp];break;
   case 0x43: case 0x44: case 0x45: case 0x46: locals[op-0x43]=stack[--sp];break;
   case 0x47: case 0x48: case 0x49: case 0x4a: locals[op-0x47]=stack[--sp];break;
   case 0x62: case 0x66: case 0x6a: case 0x6e: {int32_t bb=stack[--sp];int32_t aa=stack[--sp];float a,b,r;__builtin_memcpy(&a,&aa,4);__builtin_memcpy(&b,&bb,4);
     r=op==0x62?a+b:op==0x66?a-b:op==0x6a?a*b:a/b;int32_t out;__builtin_memcpy(&out,&r,4);stack[sp++]=out;break;}
   case 0x63: case 0x67: case 0x6b: case 0x6f: {int64_t bb=stack[--sp];int64_t aa=stack[--sp];double a,b,r;__builtin_memcpy(&a,&aa,8);__builtin_memcpy(&b,&bb,8);
     r=op==0x63?a+b:op==0x67?a-b:op==0x6b?a*b:a/b;int64_t out;__builtin_memcpy(&out,&r,8);stack[sp++]=out;break;}
   case 0x86: {float f=(float)stack[--sp];int32_t b;__builtin_memcpy(&b,&f,4);stack[sp++]=b;break;}
   case 0x87: {double d=(double)stack[--sp];int64_t b;__builtin_memcpy(&b,&d,8);stack[sp++]=b;break;}
   case 0x8b: {int32_t bb=stack[--sp];float f;__builtin_memcpy(&f,&bb,4);stack[sp++]=f!=f?0:f>=2147483647.0f?2147483647:f<=-2147483648.0f?-2147483647-1:(int32_t)f;break;} /* dev64 */
   case 0x8e: {int64_t bb=stack[--sp];double d;__builtin_memcpy(&d,&bb,8);stack[sp++]=d!=d?0:d>=2147483647.0?2147483647:d<=-2147483648.0?-2147483647-1:(int32_t)d;break;} /* dev64 */
   case 0x8d: {int32_t bb=stack[--sp];float f;__builtin_memcpy(&f,&bb,4);double d=f;int64_t b;__builtin_memcpy(&b,&d,8);stack[sp++]=b;break;}
   case 0x89: {float f=(float)stack[--sp];int32_t b;__builtin_memcpy(&b,&f,4);stack[sp++]=b;break;}
   case 0x8a: {double d=(double)stack[--sp];int64_t b;__builtin_memcpy(&b,&d,8);stack[sp++]=b;break;}
   case 0x8c: {int32_t bb=stack[--sp];float f;__builtin_memcpy(&f,&bb,4);stack[sp++]=f!=f?0:f>=9.223372036854776e18f?9223372036854775807LL:f<=-9.223372036854776e18f?-9223372036854775807LL-1:(int64_t)f;break;} /* dev64 */
   case 0x8f: {int64_t bb=stack[--sp];double d;__builtin_memcpy(&d,&bb,8);stack[sp++]=d!=d?0:d>=9.223372036854776e18?9223372036854775807LL:d<=-9.223372036854776e18?-9223372036854775807LL-1:(int64_t)d;break;} /* dev64 */
   case 0x90: {int64_t bb=stack[--sp];double d;__builtin_memcpy(&d,&bb,8);float f=(float)d;int32_t b;__builtin_memcpy(&b,&f,4);stack[sp++]=b;break;}
   case 0xae: case 0xaf: {int64_t r=stack[--sp];frame_chain=frame.next;return r;}
   case 0x95: case 0x96: {int32_t bb=stack[--sp];int32_t aa=stack[--sp];float a,b;__builtin_memcpy(&a,&aa,4);__builtin_memcpy(&b,&bb,4);
     stack[sp++]=a<b?-1:a>b?1:0;break;}
   case 0x97: case 0x98: {int64_t bb=stack[--sp];int64_t aa=stack[--sp];double a,b;__builtin_memcpy(&a,&aa,8);__builtin_memcpy(&b,&bb,8);
     stack[sp++]=a<b?-1:a>b?1:0;break;}
   case 0x00: break;
   case 0x7e: sp--;stack[sp-1]&=stack[sp];break;
   case 0x80: sp--;stack[sp-1]|=stack[sp];break;
   case 0x82: sp--;stack[sp-1]^=stack[sp];break;
   case 0x78: sp--;stack[sp-1]=(int32_t)stack[sp-1]<<(stack[sp]&31);break;
   case 0x7a: sp--;stack[sp-1]=(int32_t)stack[sp-1]>>(stack[sp]&31);break;
   case 0x7c: sp--;stack[sp-1]=(uint32_t)stack[sp-1]>>(stack[sp]&31);break;
   case 0x09: stack[sp++]=0;break;
   case 0x0a: stack[sp++]=1;break;
   case 0x58: sp-=2;break;
   case 0x5a: {int64_t a=stack[sp-1],b=stack[sp-2];stack[sp-1]=b;stack[sp]=a;stack[sp-2]=a;sp++;break;}
   case 0x5b: {int64_t a=stack[sp-1],b=stack[sp-2],c=stack[sp-3];stack[sp-1]=b;stack[sp]=a;stack[sp-2]=c;stack[sp-3]=a;sp++;break;}
   case 0xc4: {uint8_t sub=code[pc++];uint16_t idx=rd16(code+pc);pc+=2;
     if(sub==0x84){locals[idx]+=(int16_t)rd16(code+pc);pc+=2;}
     else if(sub==0x15||sub==0x16||sub==0x17||sub==0x18||sub==0x19)stack[sp++]=locals[idx];
     else if(sub>=0x36&&sub<=0x3a)locals[idx]=stack[--sp];
     else finish(17);
     break;}
   case 0xc5: {uint16_t ci=rd16(code+pc);pc+=2;int dims=code[pc++];
     /* dev65: real nested allocation (dev64 was flat). Stack
        holds dims outermost-first; pop into order, refuse any
        negative before allocating anything. */
     int64_t dv[16]; int neg=0;
     for(int i=dims-1;i>=0;i--){dv[i]=stack[--sp];if(dv[i]<0)neg=1;}
     if(neg){raise_named("java/lang/NegativeArraySizeException");break;}
     CP*cc=&cl->cp[ci];const uint8_t*dn=cl->cp[cc->a].utf;uint16_t dl=cl->cp[cc->a].ulen;
     stack[sp++]=alloc_multi(dn,dl,dv,dims,0);break;}
   case 0xc8: {int32_t off=(int32_t)rd32(code+pc);pc=pc-1+off;break;}
   case 0xba: {uint16_t ref=rd16(code+pc);pc+=4;
     CP*r=&cl->cp[ref]; CP*nt=&cl->cp[r->b];
     const uint8_t*desc=cl->cp[nt->b].utf;uint16_t dlen=cl->cp[nt->b].ulen;
     int na=arg_count(desc,dlen);
     int64_t iargs[16];for(int i=na-1;i>=0;i--)iargs[i]=stack[--sp];
     uint16_t impl_cp=cl->boot_impl[r->a];
     if(impl_cp&&cl->cp[impl_cp].tag==15){
      CP*mh=&cl->cp[impl_cp]; CP*mr=&cl->cp[mh->b];
      CP*mcc=&cl->cp[mr->a]; CP*mnt=&cl->cp[mr->b];
      Object*o=alloc(sizeof(Object));
      o->exc_name=(const uint8_t*)"lambda"; o->exc_nlen=6;
      o->f[0]=(int64_t)(uintptr_t)make_string(cl->cp[mcc->a].utf,cl->cp[mcc->a].ulen);
      o->f[1]=(int64_t)(uintptr_t)make_string(cl->cp[mnt->a].utf,cl->cp[mnt->a].ulen);
      o->f[2]=(int64_t)(uintptr_t)make_string(cl->cp[mnt->b].utf,cl->cp[mnt->b].ulen);
      int64_t*cap=alloc((na+1)*8);cap[0]=na;
      for(int i=0;i<na;i++)cap[i+1]=iargs[i];
      o->f[3]=(int64_t)(uintptr_t)(cap+1);o->f[4]=na;
      stack[sp++]=(int64_t)(uintptr_t)o;break;
     }
     /* StringConcatFactory.makeConcatWithConstants: recipe with \x01 placeholders */
     uint16_t recipe_cp=cl->boot_recipe[r->a];
     CP*rc=&cl->cp[recipe_cp];
     const uint8_t*recipe=0;uint16_t rlen=0;
     if(rc->tag==8){recipe=cl->cp[rc->a].utf;rlen=cl->cp[rc->a].ulen;}
     char*out=cbuf1;int oi=0;int ai=0;
     /* dev58: format by descriptor type; before, every non-string
        went through fmt_int, so "x"+true gave "x1" (proof58). */
     char atypes[16];int an=0;
     for(int i=1;i<dlen&&desc[i]!=')'&&an<16;i++){
      if(desc[i]=='L'){atypes[an++]='L';while(i<dlen&&desc[i]!=';')i++;}
      else if(desc[i]=='['){atypes[an++]='L';while(i<dlen&&(desc[i]=='['))i++;
       if(desc[i]=='L')while(i<dlen&&desc[i]!=';')i++;}
      else atypes[an++]=desc[i];}
     if(recipe)for(int i=0;i<rlen&&oi<JS_MAX;i++){
      if(recipe[i]==1&&ai<na){
       int64_t v=iargs[ai];char at=ai<an?atypes[ai]:'L';ai++;
       const char*lit=0;
       if(at=='Z')lit=v?"true":"false";
       if(lit){while(*lit&&oi<JS_MAX)out[oi++]=*lit++;}
       else if(at=='C'){uint16_t u[1]={(uint16_t)v};
        JString*j=js_from_units(u,1);
        for(int k=0;k<j->len&&oi<JS_MAX;k++)out[oi++]=j->data[k];}
       else if(at=='L'){
        JString*j=(JString*)(uintptr_t)value_to_string(v);
        if(j)for(int k=0;k<j->len&&oi<JS_MAX;k++)out[oi++]=j->data[k];}
       else if(at=='F'||at=='D'){
        double d;if(at=='F'){float f;int32_t b=(int32_t)v;
         __builtin_memcpy(&f,&b,4);d=f;}
        else __builtin_memcpy(&d,&v,8);
        char nb[40];int np=0;fmt_int(nb,&np,(int64_t)d,0);nb[np++]='.';
        double frac=d-(int64_t)d;if(frac<0)frac=-frac;
        for(int k=0;k<6;k++){frac*=10;int digit=(int)frac;
         nb[np++]='0'+digit;frac-=digit;}
        while(np>2&&nb[np-1]=='0')np--;if(nb[np-1]=='.')nb[np++]='0';
        for(int k=0;k<np&&oi<JS_MAX;k++)out[oi++]=nb[k];}
       else {char nb[24];int np=0;fmt_int(nb,&np,v,0);
        for(int k=0;k<np&&oi<JS_MAX;k++)out[oi++]=nb[k];}
      } else if(recipe[i]!=2)out[oi++]=recipe[i];
     }
     stack[sp++]=(int64_t)(uintptr_t)rexx_from_buf(out,oi);
     break;}
   case 0xc6: {int64_t v=stack[--sp];int16_t off=(int16_t)rd16(code+pc);pc+=2;if(!v)pc=instr_pc+off;break;}
   case 0xc7: {int64_t v=stack[--sp];int16_t off=(int16_t)rd16(code+pc);pc+=2;if(v)pc=instr_pc+off;break;}
   case 0x14: {CP*e=&cl->cp[rd16(code+pc)];pc+=2;stack[sp++]=e->ival;break;}
   case 0x5c: stack[sp]=stack[sp-2];stack[sp+1]=stack[sp-1];sp+=2;break;
   case 0x5d: {int64_t a=stack[sp-1],b=stack[sp-2],c=stack[sp-3];stack[sp-3]=b;stack[sp-2]=a;stack[sp-1]=c;stack[sp]=b;stack[sp+1]=a;sp+=2;break;}
   case 0x5e: {int64_t a=stack[sp-1],b=stack[sp-2],c=stack[sp-3],d=stack[sp-4];stack[sp-4]=b;stack[sp-3]=a;stack[sp-2]=d;stack[sp-1]=c;stack[sp]=b;stack[sp+1]=a;sp+=2;break;}
   case 0x2f: case 0x30: case 0x31: case 0x32: case 0x33: case 0x34: case 0x35: {int64_t idx=stack[--sp];int64_t*a=(int64_t*)(uintptr_t)stack[--sp];stack[sp++]=(a&&idx>=0&&idx<a[-1])?a[idx]:0;break;}
   case 0x50: case 0x51: case 0x52: case 0x54: case 0x55: case 0x56: {int64_t v=stack[--sp];int64_t idx=stack[--sp];int64_t*a=(int64_t*)(uintptr_t)stack[--sp];if(a&&idx>=0&&idx<a[-1])a[idx]=v;break;}
   case 0x53: {int64_t v=stack[--sp];int64_t idx=stack[--sp];int64_t*a=(int64_t*)(uintptr_t)stack[--sp];
     /* dev64: aastore verifies component (ArrayStoreException) */
     JString*comp=a?array_component((int64_t)(uintptr_t)a):0;
     if(comp&&v){JString*vd=0;
      if(value_desc(v,&vd)&&!desc_assignable((const uint8_t*)vd->data,vd->len,
           (const uint8_t*)comp->data,comp->len)){
       raise_named("java/lang/ArrayStoreException");break;}}
     if(a&&idx>=0&&idx<a[-1])a[idx]=v;break;}
   case 0xbd: {uint16_t ci=rd16(code+pc);pc+=2;int64_t n=stack[--sp];
     if(n<0){raise_named("java/lang/NegativeArraySizeException");break;}
     CP*cc=&cl->cp[ci];const uint8_t*dn=cl->cp[cc->a].utf;uint16_t dl=cl->cp[cc->a].ulen;
     JString*comp;
     if(dl&&dn[0]=='[')comp=make_string(dn,dl);
     else{comp=js_alloc(dl+2);comp->data[0]='L';
      for(int i=0;i<dl;i++)comp->data[1+i]=dn[i];comp->data[dl+1]=';';}
     temp_roots[temp_root_count++]=(int64_t)(uintptr_t)comp;
     int64_t*a=alloc((n+3)*8);temp_root_count--;
     a[0]=0x4152525459504500LL+12;a[1]=(int64_t)(uintptr_t)comp;a[2]=n;
     stack[sp++]=(int64_t)(uintptr_t)(a+3);break;} /* dev64 */
   case 0xc2: {monitor_enter(stack[--sp]);break;}
   case 0xc3: {monitor_exit(stack[--sp]);
     break;}
   case 0x85: stack[sp-1]=(int64_t)(int32_t)stack[sp-1];break;
   case 0x88: stack[sp-1]=(int64_t)(int32_t)stack[sp-1];break;
   case 0x91: stack[sp-1]=(int8_t)stack[sp-1];break;
   case 0x92: stack[sp-1]=(uint16_t)stack[sp-1];break;
   case 0x93: stack[sp-1]=(int16_t)stack[sp-1];break;
   case 0x94: {int64_t b=stack[--sp];int64_t a=stack[--sp];stack[sp++]=a<b?-1:a>b?1:0;break;}
   case 0x61: case 0x65: case 0x69: case 0x6d: case 0x71: case 0x7f: case 0x83: case 0x81: {
     int64_t b=stack[--sp];int64_t a=stack[--sp];int64_t r=0;
     if(op==0x61)r=a+b;else if(op==0x65)r=a-b;else if(op==0x69)r=a*b;
     else if(op==0x6d){if(!b){raise_named("java/lang/ArithmeticException");break;}r=a/b;}
     else if(op==0x71){if(!b){raise_named("java/lang/ArithmeticException");break;}r=a%b;}
     else if(op==0x7f)r=a&b;else if(op==0x83)r=a^b;else r=a|b;
     stack[sp++]=r;break;}
   case 0x75: stack[sp-1]=-stack[sp-1];break;
   case 0x79: case 0x7b: case 0x7d: {int64_t b=stack[--sp]&63;int64_t a=stack[--sp];
     stack[sp++]=op==0x79?a<<b:op==0x7b?a>>b:(int64_t)((uint64_t)a>>b);break;}
   case 0x16: stack[sp++]=locals[code[pc++]];break;
   case 0x1e: case 0x1f: case 0x20: case 0x21: stack[sp++]=locals[op-0x1e];break;
   case 0x37: locals[code[pc++]]=stack[--sp];break;
   case 0x3f: case 0x40: case 0x41: case 0x42: locals[op-0x3f]=stack[--sp];break;
   case 0xad: {int64_t r=stack[--sp];frame_chain=frame.next;return r;}
   default: sputs("bad opcode ");sputi(op);sputc('\n');finish(17);
  }
  if(pending_exc){int h=dispatch_exc(m,instr_pc,stack,&sp);
   if(h<0){
    sputs("  at ");for(int i=0;i<cl->nlen;i++)sputc(cl->name[i]);sputc('.');
    for(int i=0;i<m->nlen;i++)sputc(m->name[i]);sputs(" pc=");sputi(instr_pc);sputc(10);
    frame_chain=frame.next;return 0;}
   pc=h;}
 }
}
static Method* job(Class*cl,const char*name){
 for(int i=0;i<cl->method_count;i++)if(eqs(cl->methods[i].name,cl->methods[i].nlen,name))return &cl->methods[i];
 return 0;
}

/* DOWN/UP bank mode: same framing as ooRexx parent (UMIBNK01/UMIBRD01/
   UMIWIRE1/UMIIN001/UMIOUT01). Source text: "method arg" e.g. "square 7".
   Result: decimal string. */
static volatile const uint8_t*const DOWN=(void*)0x100000000ULL;
static volatile uint8_t*const UP=(void*)0x101000000ULL;
static uint64_t bget(volatile const uint8_t*p,int n){uint64_t v=0;for(int i=n-1;i>=0;i--)v=(v<<8)|p[i];return v;}
static void bput(volatile uint8_t*p,uint64_t v,int n){for(int i=0;i<n;i++){p[i]=v&0xff;v>>=8;}}
static int beq(volatile const uint8_t*p,const char*s,int n){for(int i=0;i<n;i++)if(p[i]!=(uint8_t)s[i])return 0;return 1;}
static void bcopy(volatile uint8_t*p,const char*s,int n){for(int i=0;i<n;i++)p[i]=s[i];}
extern void irq0_handler(void);
static uint64_t idt[256*2];
static void timer_init(void){
 uint64_t h=(uint64_t)irq0_handler;
 for(int i=0;i<256;i++){
  idt[i*2]=(h&0xffff)|((uint64_t)0x08<<16)|((uint64_t)0x8e<<40)|((h>>16&0xffff)<<48);
  idt[i*2+1]=h>>32;
 }
 struct{uint16_t limit;uint64_t base;}__attribute__((packed)) idtr={sizeof(idt)-1,(uint64_t)idt};
 __asm__ volatile("lidt %0"::"m"(idtr));
 /* local APIC timer, periodic ~1ms (bus freq approx; exact rate unimportant) */
 uint64_t apic_base;
 __asm__ volatile("rdmsr":"=A"(apic_base):"c"(0x1b));
 apic_base&=~0xfffull;
 volatile uint32_t*apic=(volatile uint32_t*)(uintptr_t)apic_base;
 apic[0xf0/4]=0x1ff;          /* SVR: enable, spurious vector 0xff */
 apic[0x3e0/4]=0x3;          /* divide by 16 */
 apic[0x320/4]=0x20020;      /* LVT timer periodic, vector 0x20 */
 apic[0x380/4]=200000;       /* initial count */
 __asm__ volatile("sti");
}

/* dev47: CRXARG02 typed calls in, CRXRES02 out. Contract is ChatGPT's
   code, packages/rexxos_crexx_umi_v0.1-dev9 crexx_wire.py
   encode_arguments_v2/decode_response_v2 + qualify-strings.py samples:
   header CRXARG02 + u32le descriptor_len + u32le argc, descriptor
   rxsig1|<dotted.name>|<.int|.string>|<arg=.int|.string,...>, then per
   arg u32le type (1=int64le, 2=UTF-8 string) + u32le len + data, exact
   consumption. Result CRXRES02 + u32le type + u32le len + data.
   Malformed wire retires with no response (finish 17), as cREXX does;
   invalid UTF-8 publishes status 1 with no value. Java mapping: the
   descriptor name is Class.method, resolved only in the first slot
   class (or builtin Jobs), .int = long/int, .string = String.
   Guest string bound JS_MAX 8191 < CRX STRING_MAX 65536: a wire-valid
   string over the guest bound publishes status 1, never truncates. */
/* dev48: CRXSLOT1 slot bindings around CRXARG02. Contract is ChatGPT's
   code, rexxos_crexx_umi v0.1-dev9 slots.c/crexx_wire.py
   encode_request_slots/decode_response_slots + qualify-slots.py:
   args = CRXSLOT1 + u32le inner_len + u32le bindings + u32le dest_len
   + inner CRXARG02 + per binding (u32le arg index + u32le name_len +
   name) + destination name, exact consumption. Descriptors after args
   are the slot list (kind 1=input 2=work 3=output, name_len, cap,
   data_len, name, data); a bound .string arg carries empty inline data
   and takes the named input slot's bytes; the destination (kind 2/3 or
   none) receives the CRXRES02 value bytes, and every kind-3 slot is
   exported after the payload as (index, present, len, 0, data) with the
   header count = export count. Destination cap exceeded publishes
   status 1 with no exports, as qualify-slots.py expects; malformed
   wrapper/descriptor/binding/destination retires unpublished.
   Java mapping, stated plainly: class slots travel in the same
   descriptor list as kind 1 CAFEBABE entries (cap is capacity, data_len
   may be smaller -- the one deviation from cREXX kind 1, where
   data_len == cap; non-class kind 1 keeps data_len == cap). Export
   indices are descriptor-list indices, class entries included.
   Logical slots: at most 64, cap total at most 1 MiB, names per
   slots.c name_ok (reserved json.cls/logicalwrapper.cls/rxregexp.cls
   refused), duplicate names refused. Guest string bound still 8191:
   a bound slot over it publishes status 1, never truncates. */
static int crx_slot_name_ok(const volatile uint8_t*p,uint32_t n){
 if(!n||n>249)return 0; uint32_t start=0;
 for(uint32_t i=0;i<=n;i++){
  if(i==n||p[i]=='/'){uint32_t len=i-start;
   if(!len||(len==1&&p[start]=='.')||(len==2&&p[start]=='.'&&p[start+1]=='.'))return 0;
   start=i+1;}
  else{uint8_t c=p[i];if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_'||c=='-'||c=='.'))return 0;}
 }
 const char*r1="json.cls",*r2="logicalwrapper.cls",*r3="rxregexp.cls";
 const char*rs[3]={r1,r2,r3}; uint32_t rl[3]={8,18,12};
 for(int k=0;k<3;k++){if(n!=rl[k])continue;int eq=1;for(uint32_t i=0;i<n;i++)if(p[i]!=(uint8_t)rs[k][i])eq=0;if(eq)return 0;}
 return 1;
}
static int crx_ident(const uint8_t*p,int n){if(!n)return 0;uint8_t c=p[0];if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||c=='_'))return 0;for(int i=1;i<n;i++){c=p[i];if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_'))return 0;}return 1;}
static int crx_utf8(const volatile uint8_t*p,uint32_t n){uint32_t i=0;while(i<n){uint8_t c=p[i];if(c<0x80){i++;continue;}int k;uint32_t v;if((c&0xe0)==0xc0){k=1;v=c&0x1f;if(v<2)return 0;}else if((c&0xf0)==0xe0){k=2;v=c&0x0f;}else if((c&0xf8)==0xf0){k=3;v=c&0x07;if(v>4)return 0;}else return 0;if(i+k>=n+0&&i+1+k>n)return 0;for(int j=1;j<=k;j++){uint8_t d=p[i+j];if((d&0xc0)!=0x80)return 0;v=(v<<6)|(d&0x3f);}if(k==2&&(v<0x800||(v>=0xd800&&v<=0xdfff)))return 0;if(k==3&&(v<0x10000||v>0x10ffff))return 0;i+=k+1;}return 1;}
/* dev61: message-slot service exchange, matching the ooRexx uMI
   communications window (specification corrections by Claude and
   ChatGPT; architecture Tom Dyer). One slot each way in the banks:
   guest request header UP+0x3000, payload UP+0x4000 (<=4096);
   parent answer header DOWN+0x3000, payload DOWN+0x4000 (<=4096).
   Header 64 bytes, little-endian: seq u64, gen u64, inv u64,
   len u32, code u32, reserved 32 bytes zero. seq starts at 1 and
   increments per message in each direction; the seq word is
   written last. Guest code is the op: 1 begin, 2 continue chunk,
   3 pull answer chunk. Parent code is the status: 0 answer chunk,
   1 ack (more request chunks wanted), 2 error (payload
   "CODE message"). Framing: request data is "OP LENGTH\n" + data,
   framed total <=1 MiB; answer is "LENGTH\n" + data, data
   <=8 MiB, pulled with op 3. Synchronous, one call outstanding
   (global lock). Presence: the parent presets the DOWN header
   with this run's gen/inv, seq 0, len/code/reserved zero, before
   publishing the job; without that marker the guest fast-refuses
   instead of hanging. Handler time is the parent's to exclude
   from the job deadline. */
static uint64_t svc_gen,svc_inv; static int svc_present,svc_wide;
static uint64_t svc_gseq,svc_pseq; static int svc_lock=-1;
static uint8_t svc_sbuf[65537]; /* dev61: String-convenience staging */
#define SVC_HDR 0x3000
#define SVC_PAY 0x4000
#define SVC_CHUNK 4096
#define SVC_WPAY 0x100000 /* dev78: wide slot payload (ooRexx grid dev70) */
#define SVC_WCHUNK 1048576
static void svc_raise(int64_t code,const char*msg){
 raise_named("org/netrexx/umi/UmiServiceException");
 Object*o=(Object*)pending_exc; o->f[4]=code;
 o->f[0]=(int64_t)(uintptr_t)js_from(msg);
}
static uint32_t svc_pay(void){return svc_wide?SVC_WPAY:SVC_PAY;}
static uint32_t svc_cap(void){return svc_wide?SVC_WCHUNK:SVC_CHUNK;}
static void svc_publish2(uint32_t op,const uint8_t*data,uint32_t clen,uint32_t len){
 for(uint32_t i=0;i<clen;i++)UP[svc_pay()+i]=data[i];
 bput(UP+SVC_HDR+8,svc_gen,8); bput(UP+SVC_HDR+16,svc_inv,8);
 bput(UP+SVC_HDR+24,len,4); bput(UP+SVC_HDR+28,op,4);
 for(int i=32;i<64;i++)UP[SVC_HDR+i]=0;
 svc_gseq++; bput(UP+SVC_HDR,svc_gseq,8); /* seq last */
}
static void svc_publish(uint32_t op,const uint8_t*data,uint32_t len){
 svc_publish2(op,data,len,len);
}
/* Wait one parent message; returns status, payload in buf, *len.
   Hostile headers/framing raise UmiServiceException code -3 and
   consume the expected parent seq so the next call can proceed. */
static int svc_wait(const volatile uint8_t**buf,uint32_t*len){
 for(;;){
  if(bget(DOWN+SVC_HDR,8)==svc_pseq+1)break;
  schedule();
 }
 svc_pseq++;
 uint64_t gen=bget(DOWN+SVC_HDR+8,8),inv=bget(DOWN+SVC_HDR+16,8);
 uint32_t n=bget(DOWN+SVC_HDR+24,4),code=bget(DOWN+SVC_HDR+28,4);
 int reserved=0; for(int i=32;i<64;i++)if(DOWN[SVC_HDR+i])reserved=1;
 if(gen!=svc_gen||inv!=svc_inv||n>svc_cap()||code>2||reserved){
  svc_raise(-3,"service protocol: hostile answer header"); return -1;}
 *buf=DOWN+svc_pay(); /* consumed before next publish */
 *len=n; return (int)code;
}
static int svc_error(const volatile uint8_t*buf,uint32_t len){
 /* payload "CODE message" */
 uint32_t i=0; int neg=0; int64_t code=0; int digits=0;
 if(i<len&&buf[i]=='-'){neg=1;i++;}
 while(i<len&&buf[i]>='0'&&buf[i]<='9'){code=code*10+(buf[i]-'0');i++;digits++;}
 if(!digits){svc_raise(-3,"service protocol: error without code");return -1;}
 if(neg)code=-code;
 if(i<len&&buf[i]==' ')i++;
 char msg[256]; uint32_t m=len-i; if(m>200)m=200;
 for(uint32_t k=0;k<m;k++)msg[k]=buf[i+k]; msg[m]=0;
 svc_raise(code,msg); return -1;
}
static int64_t svc_call(JString*op,int64_t data,int string_mode){
 if(!op||op->len<1||op->len>64){raise_named("java/lang/IllegalArgumentException");return 0;}
 for(int i=0;i<op->len;i++){char c=op->data[i];
  if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_'||c=='-'||c=='.')){
   raise_named("java/lang/IllegalArgumentException");return 0;}}
 int64_t dlen; const int64_t*elems=0; JString*ds=0;
 if(string_mode){ds=(JString*)(uintptr_t)data; if(!ds){raise_named("java/lang/NullPointerException");return 0;} dlen=ds->len;}
 else{elems=(int64_t*)(uintptr_t)data; if(!elems){raise_named("java/lang/NullPointerException");return 0;} dlen=elems[-1];}
 /* framing header "OP LENGTH\n" */
 char fh[96]; int fp=0;
 for(int i=0;i<op->len;i++)fh[fp++]=op->data[i];
 fh[fp++]=' '; fmt_int(fh,&fp,dlen,0); fh[fp++]='\n';
 if(dlen<0||fp+dlen>1048576){svc_raise(-1,"service request over the 1 MiB framed bound");return 0;}
 if(!svc_present){raise_named("java/lang/IllegalStateException");
  ((Object*)pending_exc)->f[0]=(int64_t)(uintptr_t)js_from("no service handler granted to this run");
  return 0;}
 if(svc_lock==gcurrent){raise_named("java/lang/IllegalStateException");
  ((Object*)pending_exc)->f[0]=(int64_t)(uintptr_t)js_from("service call already outstanding");
  return 0;}
 while(svc_lock!=-1){ if(check_interrupt())return 0; schedule(); }
 if(check_interrupt())return 0; /* not yet published: interruptible */
 svc_lock=gcurrent;
 /* From publication the call is uninterruptible; the flag, if set
    while waiting, stays set and is restored to the caller. */
 static uint8_t chunk[SVC_CHUNK]; const volatile uint8_t*abuf=0;
 int64_t sent=0; int first=1; int status=-1; uint32_t alen=0;
 for(;;){
  uint32_t n=0; uint32_t cap=svc_cap();
  if(svc_wide){
   /* one wide chunk: framed total <=1 MiB by the bound above */
   uint32_t pay=svc_pay();
   for(int i=0;i<fp;i++)UP[pay+n++]=(uint8_t)fh[i];
   while(sent<dlen){UP[pay+n++]=(uint8_t)(string_mode?(uint8_t)ds->data[sent]:elems[sent]&0xff); sent++;}
   svc_publish2(first?17:18,chunk,0,n); /* payload already placed */
  }else{
   if(first){for(int i=0;i<fp;i++)chunk[n++]=fh[i];}
   while(n<cap&&sent<dlen){
    chunk[n++]=(uint8_t)(string_mode?(uint8_t)ds->data[sent]:elems[sent]&0xff); sent++;}
   svc_publish(first?1:2,chunk,n);
  }
  first=0;
  status=svc_wait(&abuf,&alen);
  if(status<0)goto done;
  if(status==2){svc_error(abuf,alen);goto done;}
  if(sent<dlen){ if(status!=1||alen!=0){svc_raise(-3,"service protocol: expected ack");goto done;} continue; }
  break;
 }
 if(status!=0){svc_raise(-3,"service protocol: expected answer");goto done;}
 /* answer framing "LENGTH\n" + data, header may split chunks */
 {
  char ah[24]; int ap=0; uint32_t pos=0; int64_t total=-1;
  int64_t*ans=0; int64_t got=0; int svc_oom=0; /* dev80 */
  for(;;){
   while(pos<alen){
    if(total<0){
     if(abuf[pos]=='\n'){
      ah[ap]=0; total=0; int dig=0;
      for(int i=0;i<ap;i++){if(ah[i]<'0'||ah[i]>'9'){svc_raise(-3,"service protocol: bad answer length");goto done;}
       total=total*10+(ah[i]-'0');dig++;}
      if(!dig||total>8388608){svc_raise(-3,"service protocol: answer over the 8 MiB bound");goto done;}
      if(string_mode&&total>JS_MAX){svc_raise(-2,"service answer over the String bound");goto done;}
      /* dev80: byte[] elements are 8 B in a 17 MiB arena. Claude
         REQ-00018189: 2,000,000-byte answer arrives, 2,500,000
         ended the guest in alloc. Over the proven 2,000,000 bound,
         drain the answer (protocol stays in step) and raise
         OutOfMemoryError instead of dying. Wire bound stays 8 MiB. */
      if(!string_mode&&total>2000000)svc_oom=1;
      else if(!string_mode)ans=alloc_typed_array(total,8,0); /* dev67 */
      pos++;
     }else{
      if(ap>=20){svc_raise(-3,"service protocol: bad answer length");goto done;}
      ah[ap++]=abuf[pos++];
     }
    }else{
     if(got>=total){svc_raise(-3,"service protocol: answer overrun");goto done;}
     if(string_mode)svc_sbuf[got]=(uint8_t)abuf[pos];
     else if(!svc_oom)ans[got]=abuf[pos]>127?(int64_t)abuf[pos]-256:abuf[pos];
     got++;pos++;
    }
   }
   if(total>=0&&got>=total)break;
   svc_publish(svc_wide?19:3,chunk,0);
   status=svc_wait(&abuf,&alen);
   if(status<0)goto done;
   if(status==2){svc_error(abuf,alen);goto done;}
   if(status!=0){svc_raise(-3,"service protocol: expected answer chunk");goto done;}
   pos=0;
  }
  svc_lock=-1;
  if(svc_oom){raise_named("java/lang/OutOfMemoryError");
   ((Object*)pending_exc)->f[0]=(int64_t)(uintptr_t)js_from("service answer over the 2000000-byte guest bound (byte[] is 8 B/elem in a 17 MiB arena)");
   return 0;}
  if(string_mode){
   return (int64_t)(uintptr_t)make_string(svc_sbuf,(int)total);
  }
  return (int64_t)(uintptr_t)ans;
 }
 done:
 svc_lock=-1; return 0;
}

static void bank_mode(Class*jobs){
 timer_init();
 uint64_t gen=bget(DOWN+8,8);
 bcopy(UP,"UMIBRD01",8); bput(UP+8,gen,8); bput(UP+16,1,8);
 uint64_t inv=0;
 const volatile uint8_t*frame=DOWN+2097152;
 /* Parent pokes the sequence word last, byte by byte; a nonzero read can
    be a partial word (Claude REQ-00011989: byte 2 zeroed). Require the
    sequence to match the frame generation/invocation before proceeding. */
 for(;;){
  inv=bget(DOWN+4096,8);
  if(inv&&beq(frame,"UMIIN001",8)&&bget(frame+8,8)==inv&&bget(frame+16,8)==inv)break;
  __asm__ volatile("hlt");
 }
 if(!beq(frame,"UMIIN001",8))finish(17);
 /* dev61: service presence marker, preset by the parent before the
    job was published: DOWN service header gen/inv = this run,
    seq/len/code/reserved zero. Absent: UmiService fast-refuses. */
 svc_gen=gen; svc_inv=inv; svc_gseq=0; svc_pseq=0;
 /* dev78: marker code 17 = wide slot offered (proposed to Claude;
    code 0 = narrow only). Any other code: no handler. */
 svc_wide=bget(DOWN+SVC_HDR+28,4)==17;
 svc_present=bget(DOWN+SVC_HDR,8)==0&&bget(DOWN+SVC_HDR+8,8)==gen&&
  bget(DOWN+SVC_HDR+16,8)==inv&&bget(DOWN+SVC_HDR+24,4)==0&&
  (bget(DOWN+SVC_HDR+28,4)==0||svc_wide);
 if(svc_present)for(int i=32;i<64;i++)if(DOWN[SVC_HDR+i])svc_present=0;
 uint32_t slen=bget(frame+32,4);
 uint32_t alen=bget(frame+36,4);
 char name[64]; int64_t arg=0; int has_arg=0; Method*m=0;
 uint32_t slot_count=bget(frame+40,4);
 const volatile uint8_t*slotp=frame+48+slen+alen;
 int crx_slot_mode=alen>=8&&beq(frame+48+slen,"CRXSLOT1",8);
 uint32_t wire_len=0;
 if(crx_slot_mode){
  if(!beq(DOWN+8192,"UMIWIRE1",8))finish(17);
  wire_len=bget(DOWN+8192+8,4);
  if(wire_len<49||48u+slen+alen>wire_len-1||slot_count>256)finish(17);
 }
 /* descriptor metadata, recorded for CRXSLOT1 validation/export */
 static struct{uint32_t kind,nlen,cap,clen;const volatile uint8_t*name;const volatile uint8_t*content;int is_class;} descs[256];
 int slot_class_done=0; Class*crxclass=0; static char strin[262144]; uint32_t strin_len=0; int has_strin=0;
 for(uint32_t si=0;si<slot_count;si++){
  if(crx_slot_mode&&(uint32_t)(slotp-frame)+16>wire_len-1)finish(17);
  uint32_t sid=bget(slotp,4), nlen=bget(slotp+4,4), cap=bget(slotp+8,4), clen=bget(slotp+12,4);
  (void)sid;(void)cap;
  const volatile uint8_t*content=slotp+16+nlen;
  if(crx_slot_mode){
   if((uint32_t)(content-frame)>wire_len-1||clen>wire_len-1-(uint32_t)(content-frame))finish(17);
   descs[si].kind=sid;descs[si].nlen=nlen;descs[si].cap=cap;descs[si].clen=clen;
   descs[si].name=slotp+16;descs[si].content=content;
   descs[si].is_class=clen>=4&&content[0]==0xca&&content[1]==0xfe&&content[2]==0xba&&content[3]==0xbe;
   if(descs[si].is_class&&(sid!=1||clen>cap))finish(17);
  }
  if(clen>=4&&content[0]==0xca&&content[1]==0xfe&&content[2]==0xba&&content[3]==0xbe){
   static uint8_t slotpool[2*1024*1024]; /* dev50: BSS fit 40MiB template */ static size_t slotpool_used;
   if(clen>sizeof(slotpool)-slotpool_used)finish(17);
   uint8_t*slotbuf=&slotpool[slotpool_used]; slotpool_used+=clen;
   for(uint32_t i=0;i<clen;i++)slotbuf[i]=content[i];
   char stext[128]; if(slen>=sizeof(stext))finish(17);
   for(uint32_t i=0;i<slen;i++)stext[i]=frame[48+i]; stext[slen]=0;
   arg=0; has_arg=0;
   int ni=0; while(stext[ni]&&stext[ni]!=' '&&ni<63){name[ni]=stext[ni];ni++;} name[ni]=0;
   if(stext[ni]==' '){has_arg=1;int i=ni+1,neg=0;if(stext[i]=='-'){neg=1;i++;}while(stext[i]>='0'&&stext[i]<='9'){arg=arg*10+(stext[i]-'0');i++;}if(neg)arg=-arg;}
   Class*jobclass=parse(slotbuf);
   if(!crxclass)crxclass=jobclass;
   if(!m)m=job(jobclass,name);
   slot_class_done=1;
  }
  else if(!crx_slot_mode&&clen&&clen<sizeof(strin)){for(uint32_t i=0;i<clen;i++)strin[i]=content[i];strin_len=clen;has_strin=1;}
  slotp+=16+nlen+clen;
 }
 if(crx_slot_mode){
  if((uint32_t)(slotp-frame)!=wire_len-1||frame[wire_len-1]!=0xa5)finish(17);
  uint32_t logical=0,cap_total=0;
  for(uint32_t si=0;si<slot_count;si++){
   for(uint32_t sj=0;sj<si;sj++){
    if(descs[sj].nlen!=descs[si].nlen)continue;
    int eq=1;for(uint32_t i=0;i<descs[si].nlen;i++)if(descs[sj].name[i]!=descs[si].name[i])eq=0;
    if(eq)finish(17); /* duplicate descriptor name */
   }
   if(descs[si].is_class)continue;
   logical++; if(logical>64)finish(17);
   if(descs[si].kind<1||descs[si].kind>3)finish(17);
   if(!crx_slot_name_ok(descs[si].name,descs[si].nlen))finish(17);
   if(descs[si].cap>1048576u-cap_total)finish(17);
   cap_total+=descs[si].cap;
   if(descs[si].kind==1){if(descs[si].clen!=descs[si].cap)finish(17);}
   else if(!descs[si].cap||descs[si].clen)finish(17);
  }
 }

 if(crx_slot_mode||(alen>=8&&beq(frame+48+slen,"CRXARG02",8))){
  const volatile uint8_t*a=frame+48+slen;
  uint32_t alen2=alen;
  int bind_slot[16]; for(int i=0;i<16;i++)bind_slot[i]=-1;
  int dest_idx=-1;
  if(crx_slot_mode){
   if(alen<20)finish(17);
   uint32_t inner_len=bget(a+8,4),nbind=bget(a+12,4),dest_len=bget(a+16,4);
   if(nbind>16||dest_len>249||inner_len<8||20u+inner_len>alen)finish(17);
   if(!beq(a+20,"CRXARG02",8))finish(17);
   uint32_t pos=20+inner_len;
   /* bindings first pass: record (index,name) for validation after the
      descriptor gives arg types; store names in a small table */
   static struct{uint32_t index,nlen;const volatile uint8_t*name;} binds[16];
   for(uint32_t bi=0;bi<nbind;bi++){
    if(pos+8>alen)finish(17);
    binds[bi].index=bget(a+pos,4);binds[bi].nlen=bget(a+pos+4,4);pos+=8;
    if(binds[bi].nlen>alen-pos)finish(17);
    binds[bi].name=a+pos;pos+=binds[bi].nlen;
   }
   if(dest_len!=alen-pos)finish(17);
   const volatile uint8_t*dest_name=a+pos;
   /* resolve bindings and destination against logical descriptors */
   for(uint32_t bi=0;bi<nbind;bi++){
    if(binds[bi].index>=16||bind_slot[binds[bi].index]!=-1)finish(17);
    if(!crx_slot_name_ok(binds[bi].name,binds[bi].nlen))finish(17);
    int found=-1;
    for(uint32_t si=0;si<slot_count;si++){
     if(descs[si].is_class||descs[si].nlen!=binds[bi].nlen)continue;
     int eq=1;for(uint32_t i=0;i<binds[bi].nlen;i++)if(descs[si].name[i]!=binds[bi].name[i])eq=0;
     if(eq)found=(int)si;
    }
    if(found<0||descs[found].clen>65536)finish(17);
    bind_slot[binds[bi].index]=found;
   }
   if(dest_len){
    if(!crx_slot_name_ok(dest_name,dest_len))finish(17);
    for(uint32_t si=0;si<slot_count;si++){
     if(descs[si].is_class||descs[si].nlen!=dest_len)continue;
     int eq=1;for(uint32_t i=0;i<dest_len;i++)if(descs[si].name[i]!=dest_name[i])eq=0;
     if(eq)dest_idx=(int)si;
    }
    if(dest_idx<0||descs[dest_idx].kind==1)finish(17);
   }
   a+=20; alen2=inner_len;
  }
  /* publish helper via goto-free block: status in crx_status, payload built below */
  int crx_status=0; uint32_t crx_type=0,crx_len=0; static uint8_t crx_data[JS_MAX+8];
  if(alen2<16)finish(17);
  uint32_t dlen=bget(a+8,4),argc=bget(a+12,4);
  if(!dlen||dlen>256||argc>16||16+dlen>alen2)finish(17);
  char desc[257]; for(uint32_t i=0;i<dlen;i++){if(a[16+i]>=128)finish(17);desc[i]=a[16+i];} desc[dlen]=0;
  /* split descriptor into 4 parts */
  char*part[4]; int np=0; part[np++]=desc;
  for(uint32_t i=0;i<dlen;i++)if(desc[i]=='|'){desc[i]=0;if(np>=4)finish(17);part[np++]=desc+i+1;}
  if(np!=4)finish(17);
  if(!(part[0][0]=='r'&&part[0][1]=='x'&&part[0][2]=='s'&&part[0][3]=='i'&&part[0][4]=='g'&&part[0][5]=='1'&&!part[0][6]))finish(17);
  int ret_type; if(part[2][0]=='.'&&part[2][1]=='i'&&part[2][2]=='n'&&part[2][3]=='t'&&!part[2][4])ret_type=1;
  else if(part[2][0]=='.'&&part[2][1]=='s'&&part[2][2]=='t'&&part[2][3]=='r'&&part[2][4]=='i'&&part[2][5]=='n'&&part[2][6]=='g'&&!part[2][7])ret_type=2;
  else finish(17);
  /* dotted name: ident(.ident)+ ; method is last segment */
  char*mname=0; int seg=0;
  for(char*q=part[1];;q++){if(*q=='.'||!*q){if(!crx_ident((uint8_t*)part[1]+seg,q-part[1]-seg))finish(17);if(*q){mname=q+1;seg=q+1-part[1];}else break;}}
  if(!mname)finish(17);
  int arg_type[16];
  if(argc==0){if(part[3][0])finish(17);}
  else{
   int ai=0; char*q=part[3];
   for(;;){char*comma=q;while(*comma&&*comma!=',')comma++;int last=!*comma;*comma=0;
    char*eqp=q;while(*eqp&&*eqp!='=')eqp++;if(!*eqp)finish(17);*eqp=0;
    if(!crx_ident((uint8_t*)q,eqp-q))finish(17);
    char*t=eqp+1;
    if(t[0]=='.'&&t[1]=='i'&&t[2]=='n'&&t[3]=='t'&&!t[4])arg_type[ai]=1;
    else if(t[0]=='.'&&t[1]=='s'&&t[2]=='t'&&t[3]=='r'&&t[4]=='i'&&t[5]=='n'&&t[6]=='g'&&!t[7])arg_type[ai]=2;
    else finish(17);
    ai++;if(last)break;q=comma+1;}
   if(ai!=(int)argc)finish(17);
  }
  for(int i=0;i<16;i++)if(bind_slot[i]>=0&&((uint32_t)i>=argc||arg_type[i]!=2))finish(17);
  uint32_t off=16+dlen; int64_t cargs[16];
  for(uint32_t i=0;i<argc;i++){
   if(off+8>alen2)finish(17);
   uint32_t typ=bget(a+off,4),len=bget(a+off+4,4);off+=8;
   if(typ!=(uint32_t)arg_type[i])finish(17);
   if(off+len>alen2)finish(17);
   if(typ==1){if(len!=8)finish(17);cargs[i]=(int64_t)bget(a+off,8);}
   else if(bind_slot[i]>=0){
    /* bound arg: inline data must be empty, bytes come from the slot */
    if(len)finish(17);
    const volatile uint8_t*data=descs[bind_slot[i]].content;
    uint32_t slen2=descs[bind_slot[i]].clen;
    if(!crx_utf8(data,slen2))crx_status=1;
    else if(slen2>JS_MAX)crx_status=1;
    else{JString*js=js_alloc(slen2);for(uint32_t k=0;k<slen2;k++)js->data[k]=data[k];js->data[slen2]=0;cargs[i]=(int64_t)(uintptr_t)js;}
   }
   else{
    if(len>65536)finish(17);
    if(!crx_utf8(a+off,len))crx_status=1;
    else if(len>JS_MAX)crx_status=1;
    else{JString*js=js_alloc(len);for(uint32_t k=0;k<len;k++)js->data[k]=a[off+k];js->data[len]=0;cargs[i]=(int64_t)(uintptr_t)js;}
   }
   off+=len;
  }
  if(off!=alen2)finish(17);
  if(!crx_status){
   Class*cl=crxclass?crxclass:jobs;
   /* class part must name the slot class (simple or dotted full name) */
   int clen=mname-1-part[1]; int name_ok=0;
   if(clen==(int)cl->nlen){name_ok=1;for(int i=0;i<clen;i++){char c=part[1][i]=='.'?'/':part[1][i];if(c!=(char)cl->name[i])name_ok=0;}}
   if(!name_ok){int sl=cl->nlen;while(sl>0&&cl->name[sl-1]!='/')sl--;int sn=cl->nlen-sl;
    if(clen==sn){name_ok=1;for(int i=0;i<clen;i++)if(part[1][i]!=(char)cl->name[sl+i])name_ok=0;}}
   Method*cm=0;
   if(name_ok)for(int i=0;i<cl->method_count;i++){Method*mm=&cl->methods[i];
    int mn=0;while(mname[mn])mn++;
    if(mm->nlen!=mn)continue;int eqm=1;for(int k=0;k<mn;k++)if(mm->name[k]!=(uint8_t)mname[k])eqm=0;if(!eqm)continue;
    if(!(mm->access&0x0008))continue; /* static only */
    /* descriptor pattern match */
    int di=1,ok=1;
    for(uint32_t k=0;k<argc&&ok;k++){
     if(arg_type[k]==1){if(di>=(int)mm->dlen||(mm->desc[di]!='J'&&mm->desc[di]!='I'))ok=0;else di++;}
     else{const char*sd="Ljava/lang/String;";int sl2=18;if(di+sl2>(int)mm->dlen)ok=0;else{for(int k2=0;k2<sl2;k2++)if(mm->desc[di+k2]!=(uint8_t)sd[k2])ok=0;di+=sl2;}}
    }
    if(!ok||di>=(int)mm->dlen||mm->desc[di]!=')')continue;di++;
    if(ret_type==1){if(di!=(int)mm->dlen-1||(mm->desc[di]!='J'&&mm->desc[di]!='I'))continue;}
    else{const char*sd="Ljava/lang/String;";if(di+18!=(int)mm->dlen)continue;int ok2=1;for(int k2=0;k2<18;k2++)if(mm->desc[di+k2]!=(uint8_t)sd[k2])ok2=0;if(!ok2)continue;}
    cm=mm;break;}
   if(!cm)crx_status=1;
   else{
    int64_t r=invoke(cm,cargs,argc);
    wait_non_daemon(); /* dev63: daemon threads do not block the job */
    if(pending_exc)crx_status=1;
    else if(ret_type==1){crx_type=1;crx_len=8;for(int i=0;i<8;i++)crx_data[i]=(r>>(8*i))&0xff;}
    else if(!r)crx_status=1;
    else{JString*js=(JString*)(uintptr_t)r;if(js->len>JS_MAX)crx_status=1;else{crx_type=2;crx_len=js->len;for(int i=0;i<js->len;i++)crx_data[i]=js->data[i];}}
   }
  }
  /* destination cap exceeded: status 1, no value, no exports
     (qualify-slots.py output-cap-2 case) */
  if(crx_slot_mode&&!crx_status&&dest_idx>=0&&crx_len>descs[dest_idx].cap)crx_status=1;
  volatile uint8_t*out=UP+2097152;
  uint32_t pay=crx_status?0:16+crx_len;
  uint32_t exports=0,export_len=0;
  bcopy(out,"UMIOUT01",8);bput(out+8,gen,8);bput(out+16,inv,8);
  bput(out+24,crx_status,4);bput(out+28,0,4);bput(out+32,pay,4);
  bput(out+40,0,4);bput(out+44,0,4);
  for(int i=0;i<16;i++)out[48+i]=0;
  if(!crx_status){bcopy(out+64,"CRXRES02",8);bput(out+72,crx_type,4);bput(out+76,crx_len,4);
   for(uint32_t i=0;i<crx_len;i++)out[80+i]=crx_data[i];}
  if(crx_slot_mode&&!crx_status){
   volatile uint8_t*ep=out+64+pay;
   for(uint32_t si=0;si<slot_count;si++){
    if(descs[si].is_class||descs[si].kind!=3)continue;
    int present=(int)si==dest_idx;
    uint32_t elen=present?crx_len:0;
    bput(ep,si,4);bput(ep+4,present,4);bput(ep+8,elen,4);bput(ep+12,0,4);
    for(uint32_t i=0;i<elen;i++)ep[16+i]=crx_data[i];
    ep+=16+elen;export_len+=16+elen;exports++;
   }
  }
  bput(out+36,exports,4);
  uint32_t total=64+pay+export_len;
  bcopy(UP+8192,"UMIWIRE1",8);bput(UP+8192+8,total,4);bput(UP+8192+12,0,4);
  bput(UP+4096,gen,8);bput(UP+4104,inv,8);bput(UP+4112,gen,8);bput(UP+4120,16,4);
  for(int i=0;i<36;i++)UP[4124+i]=0;
  finish(16);
 }
 if(slot_class_done){ /* m set */ }
 else if(slen>=4&&frame[48]==0xca&&frame[49]==0xfe&&frame[50]==0xba&&frame[51]==0xbe){
  /* Job brings its own code: src = class bytes, arg = "method arg" */
  static uint8_t classbuf[65536];
  if(slen>sizeof(classbuf))finish(17);
  for(uint32_t i=0;i<slen;i++)classbuf[i]=frame[48+i];
  char atext[128]; if(alen>=sizeof(atext))finish(17);
  for(uint32_t i=0;i<alen;i++)atext[i]=frame[48+slen+i]; atext[alen]=0;
  int ni=0; while(atext[ni]&&atext[ni]!=' '&&ni<63){name[ni]=atext[ni];ni++;} name[ni]=0;
  if(atext[ni]==' '){has_arg=1;int i=ni+1,neg=0;if(atext[i]=='-'){neg=1;i++;}while(atext[i]>='0'&&atext[i]<='9'){arg=arg*10+(atext[i]-'0');i++;}if(neg)arg=-arg;}
  Class*jobclass=parse(classbuf);
  m=job(jobclass,name); if(!m)finish(17);
 } else {
  char src[128]; if(slen>=sizeof(src))finish(17);
  for(uint32_t i=0;i<slen;i++)src[i]=frame[48+i]; src[slen]=0;
  int ni=0; while(src[ni]&&src[ni]!=' '&&ni<63){name[ni]=src[ni];ni++;} name[ni]=0;
  if(src[ni]==' '){has_arg=1;int i=ni+1,neg=0;if(src[i]=='-'){neg=1;i++;}while(src[i]>='0'&&src[i]<='9'){arg=arg*10+(src[i]-'0');i++;}if(neg)arg=-arg;}
  m=job(jobs,name); if(!m)finish(17);
 }
 int str_arg=0; for(int i=0;i<m->dlen;i++)if(m->desc[i]=='L'&&i<8)str_arg=1;
 /* dev43: main(String[]) jobs (Marc's worker). The DOWN string is the
    request line: reqbuf feeds RexxStream.pull and Files.readAllBytes,
    argv is ["grid"] so his file branch runs, or [] with no input so
    pull runs. A void main's result is its captured stdout, trimmed --
    for a grid worker that is the reply line. */
 int is_main=m->dlen==22&&eqs(m->desc,22,"([Ljava/lang/String;)V");
 if(has_strin){reqlen=strin_len<262143?strin_len:262143;
  for(int i=0;i<reqlen;i++)reqbuf[i]=strin[i];reqbuf[reqlen]=0;}
 int64_t result;
 if(is_main){
  int64_t*arr=alloc(2*8);arr[0]=has_strin?1:0;
  if(has_strin)arr[1]=(int64_t)(uintptr_t)js_from("grid");
  int64_t a=(int64_t)(uintptr_t)(arr+1);result=invoke(m,&a,1);
 } else if(str_arg&&(has_strin||alen)){
  const char*srcp=strin; uint32_t n=strin_len;
  if(!has_strin){n=alen; if(n<sizeof(strin))for(uint32_t i=0;i<n;i++)strin[i]=frame[48+slen+i];}
  if(n>JS_MAX){sputs("JString bound exceeded\n");finish(17);} /* dev50: row bound 65536, loud not truncated */
  JString*js=js_alloc(n);
  for(uint32_t i=0;i<n;i++)js->data[i]=srcp[i]; js->data[n]=0;
  int64_t a=(int64_t)(uintptr_t)js; result=invoke(m,&a,1);
 } else result=invoke(m,&arg,has_arg?1:0);
 wait_non_daemon(); /* dev63: daemon threads do not block the job */
 /* dev80 (Claude REQ-00018189): an uncaught exception must not
    answer status 0 with result "0". Status 1 at out+24, result
    length 0 at out+32, and "class: message" as the last (only)
    line of the error log (length out+44, bytes after the output
    log). The output log keeps only what the job printed, so a job
    returning 0 after printing such a line is not taken for an
    error. errbuf is built here, written below. */
 static char errbuf[1024]; int errlen=0;
 if(pending_exc){Object*o=(Object*)pending_exc;
  const uint8_t*cn=o->exc_name; int cnn=o->exc_nlen;
  if(!cn&&o->cls){cn=o->cls->name;cnn=o->cls->nlen;}
  if(cn)for(int i=0;i<cnn&&errlen<1000;i++)errbuf[errlen++]=(char)cn[i];
  if(o->f[0]&&is_jstring(o->f[0])){JString*msg=(JString*)(uintptr_t)o->f[0];
   if(errlen<1000)errbuf[errlen++]=':';
   if(errlen<1000)errbuf[errlen++]=' ';
   for(int i=0;i<msg->len&&errlen<1022;i++)errbuf[errlen++]=msg->data[i];}
  errbuf[errlen++]=10;}
 char rbuf[JS_MAX+1]; int ri=0; int64_t rn=result;
 int str_ret=0; for(int i=m->dlen-1;i>=0;i--)if(m->desc[i]==')'){str_ret=(i+1<m->dlen&&m->desc[i+1]=='L');break;}
 if(is_main&&!pending_exc){ /* result = stdout (the reply line), trimmed */
  int end=loglen;while(end>0&&(logbuf[end-1]=='\n'||logbuf[end-1]=='\r'))end--;
  int start=end;while(start>0&&logbuf[start-1]!='\n')start--;
  ri=end-start;if(ri>JS_MAX)ri=JS_MAX;
  for(int i=0;i<ri;i++)rbuf[i]=logbuf[start+i];
  str_ret=1;goto have_result;}
 if(str_ret&&result){JString*js=(JString*)(uintptr_t)result; if(js->len>JS_MAX){sputs("JString bound exceeded\n");finish(17);}ri=js->len; for(int i=0;i<ri;i++)rbuf[i]=js->data[i]; goto have_result;}
 if(rn<0){rbuf[ri++]='-';rn=-rn;}
 char tmp[24]; int ti=0; if(!rn)tmp[ti++]='0'; while(rn){tmp[ti++]='0'+rn%10;rn/=10;}
 while(ti)rbuf[ri++]=tmp[--ti];
 have_result:;
 volatile uint8_t*out=UP+2097152;
 if(pending_exc)ri=0; /* dev80: no result on error */
 bcopy(out,"UMIOUT01",8); bput(out+8,gen,8); bput(out+16,inv,8);
 bput(out+24,pending_exc?1:0,4); bput(out+28,pending_exc?0:(str_ret?0:(uint32_t)result),4);
 bput(out+32,ri,4); bput(out+36,0,4); /* export count: records actually written (Claude REQ-00012079) */ bput(out+40,loglen,4); bput(out+44,errlen,4);
 for(int i=0;i<16;i++)out[48+i]=0;
 for(int i=0;i<ri;i++)out[64+i]=rbuf[i];
 for(int i=0;i<loglen;i++)out[64+ri+i]=logbuf[i];
 for(int i=0;i<errlen;i++)out[64+ri+loglen+i]=errbuf[i];
 uint32_t total=64+ri+loglen+errlen;
 bcopy(UP+8192,"UMIWIRE1",8); bput(UP+8192+8,total,4); bput(UP+8192+12,0,4);
 bput(UP+4096,gen,8); bput(UP+4104,inv,8); bput(UP+4112,gen,8); bput(UP+4120,16,4);
 for(int i=0;i<36;i++)UP[4124+i]=0;
 finish(16);
}

void guest_main(uint32_t magic){
 outb(0x3f9,0);outb(0x3fb,0x80);outb(0x3f8,1);outb(0x3f9,0);outb(0x3fb,3);outb(0x3fa,0xc7);outb(0x3fc,0x0b);
 if(magic!=0x2badb002)finish(17);
 parse(counter_class); parse(fastcounter_class); parse(boom_class);
 Class*jobs=parse(jobs_class);
 if(beq(DOWN,"UMIBNK01",8))bank_mode(jobs);
 sputs("JVMRDY01\n");
 struct{const char*name;int64_t arg;int nargs;int64_t expect;} tests[]={
  {"square",7,1,49},{"sum",10,1,55},{"fib",15,1,610},{"arraySum",10,1,285},
  {"run",0,0,49},{"greet",0,0,8},{"caught",0,0,42},{"caughtNested",0,0,43},
  {"divZero",0,0,71},{"arrayOob",0,0,88},{"fast",0,0,42},{"churn",20000,1,20000}};
 int pass=0;
 for(int i=0;i<12;i++){int64_t r=invoke(job(jobs,tests[i].name),&tests[i].arg,tests[i].nargs);
  sputs(tests[i].name);sputc('=');sputi(r);sputc('\n');
  if(r==tests[i].expect&&!pending_exc)pass++;}
 JString*shout=(JString*)(uintptr_t)invoke(job(jobs,"shout"),0,0);
 sputs("shout=");for(int i=0;i<shout->len;i++)sputc(shout->data[i]);sputc('\n');
 if(shout->len==8&&shout->data[0]=='u'&&shout->data[7]=='a')pass++;
 sputs("arena_used=");sputi(arena_used);sputs(" gc_count=");sputi(gc_count);sputs(" gc_reclaimed=");sputi(gc_reclaimed);sputc('\n'); if(gc_count>0)pass++;
 finish(pass==14?16:17);
}
