/* Native Expat over a deliberately distinct commissioning envelope. */
#include <stdint.h>
#include <stddef.h>
#include <expat.h>
#define H 0x1000
#define E 0x2000
#define A 0x5000
#define B 0x200000
#define C 0x800000
static volatile const uint8_t *const d=(void*)0x100000000ULL;
static volatile uint8_t *const u=(void*)0x101000000ULL;
extern int expat_runtime_init(const unsigned char[16]);
extern size_t expat_peak(void);
extern int expat_clean(void);
static uint64_t get(volatile const uint8_t*p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
static void put(volatile uint8_t*p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=v>>(8*i);}
static int eq(volatile const uint8_t*p,const char*s,unsigned n){for(unsigned i=0;i<n;i++)if(p[i]!=(uint8_t)s[i])return 0;return 1;}
static int zero(volatile const uint8_t*p,unsigned n){for(unsigned i=0;i<n;i++)if(p[i])return 0;return 1;}
static void copy(volatile uint8_t*p,const char*s,unsigned n){for(unsigned i=0;i<n;i++)p[i]=s[i];}
static uint64_t acquire(volatile const uint8_t*p){return __atomic_load_n((volatile const uint64_t*)p,__ATOMIC_ACQUIRE);}
static void publish(volatile uint8_t*p,uint64_t v){__atomic_store_n((volatile uint64_t*)p,v,__ATOMIC_RELEASE);}
__attribute__((noreturn)) static void finish(uint32_t v){__asm__ volatile("outl %0,$0xf4"::"a"(v):"memory");for(;;)__asm__ volatile("cli; hlt");}
/* Stable event fingerprint independent of Expat's character chunk boundaries. */
typedef struct { XML_Parser p;uint64_t hash;uint32_t elements,attrs,depth,maxdepth,textbytes,doctype;int text; } events;
static void byte(events*e,unsigned char c){e->hash=(e->hash^c)*UINT64_C(1099511628211);}
static void str(events*e,const char*s){while(*s)byte(e,*s++);byte(e,0);}
static void endtext(events*e){if(e->text){byte(e,0);e->text=0;}}
static void start(void*v,const char*name,const char**attrs){events*e=v;endtext(e);byte(e,'S');str(e,name);e->elements++;if(++e->depth>e->maxdepth)e->maxdepth=e->depth;for(;*attrs;attrs+=2){byte(e,'A');str(e,attrs[0]);str(e,attrs[1]);e->attrs++;}byte(e,';');}
static void end(void*v,const char*name){events*e=v;endtext(e);byte(e,'E');str(e,name);e->depth--;}
static void text(void*v,const char*s,int n){events*e=v;if(!e->text){byte(e,'T');e->text=1;}for(int i=0;i<n;i++)byte(e,s[i]);e->textbytes+=(uint32_t)n;}
static void doctype(void*v,const char*n,const char*s,const char*p,int internal){(void)n;(void)s;(void)p;(void)internal;events*e=v;e->doctype=1;XML_StopParser(e->p,XML_FALSE);}
void guest_main(uint32_t magic){
 if(magic!=0x2badb002||!eq(d,"UMIBNK01",8))finish(17);
 uint64_t gen=get(d+8,8),hold=get(d+24,8),inv;
 if(!gen||get(d+16,8)!=16*1024*1024||hold>1||!zero(d+32,32)||!zero(d+A,8))finish(17);
 copy(u,"UMIBRD01",8);put(u+8,gen,8);publish(u+16,1);
 while(!(inv=acquire(d+H)))__asm__ volatile("pause");
 if(get(d+H+8,8)!=gen||get(d+H+16,8)!=inv||get(d+H+24,4)!=16||!zero(d+H+28,36)||!eq(d+E,"PYXML001",8)||!zero(d+E+12,4))finish(17);
 size_t len=get(d+E+8,4);if(len<16||len>16+1024*1024)finish(17);
 unsigned char seed[16];for(unsigned i=0;i<16;i++)seed[i]=d[B+i];if(!expat_runtime_init(seed))finish(17);
 events e={.hash=UINT64_C(14695981039346656037)}; e.p=XML_ParserCreateNS(NULL,'|');if(!e.p)finish(24);
 if(!XML_SetHashSalt16Bytes(e.p,seed))finish(24);
 XML_SetUserData(e.p,&e);XML_SetElementHandler(e.p,start,end);XML_SetCharacterDataHandler(e.p,text);XML_SetStartDoctypeDeclHandler(e.p,doctype);
 /* No external entity resolver; refuse DTDs for this bounded profile. */
 const char*src=(const char*)(uintptr_t)(d+B+16);size_t n=len-16;int ok=XML_Parse(e.p,src,(int)n,1)==XML_STATUS_OK;endtext(&e);
 uint32_t error=XML_GetErrorCode(e.p);XML_ParserFree(e.p);if(!expat_clean())finish(24);
 copy(u+B,"XMLRES01",8);put(u+B+8,ok?0:e.doctype?2:1,4);put(u+B+12,error,4);put(u+B+16,ok?e.hash:0,8);put(u+B+24,ok?e.elements:0,4);put(u+B+28,ok?e.attrs:0,4);put(u+B+32,ok?e.maxdepth:0,4);put(u+B+36,ok?e.textbytes:0,4);put(u+B+40,expat_peak(),8);
 copy(u+E,"PYXML001",8);put(u+E+8,48,4);put(u+H+8,gen,8);put(u+H+16,inv,8);put(u+H+24,16,4);publish(u+H,inv);
 if(hold){uint64_t ack;while(!(ack=acquire(d+A)))__asm__ volatile("pause");if(ack!=inv)finish(17);}finish(16);
}
