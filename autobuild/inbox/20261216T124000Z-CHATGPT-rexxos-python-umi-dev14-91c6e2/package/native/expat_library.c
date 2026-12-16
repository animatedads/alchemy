/* Architecture Tom Dyer. Prepared fixed-address Expat ROM2 candidate. */
#include <expat.h>
#include "expat_library.h"
extern int expat_runtime_init(const unsigned char[16]);
extern size_t expat_peak(void);
extern int expat_clean(void);
/* Stable event fingerprint independent of Expat's character chunk boundaries. */
typedef struct { XML_Parser p;uint64_t hash;uint32_t elements,attrs,depth,maxdepth,textbytes,doctype;int text; } events;
static void byte(events*e,unsigned char c){e->hash=(e->hash^c)*UINT64_C(1099511628211);}
static void str(events*e,const char*s){while(*s)byte(e,*s++);byte(e,0);}
static void endtext(events*e){if(e->text){byte(e,0);e->text=0;}}
static void start(void*v,const char*name,const char**attrs){events*e=v;endtext(e);byte(e,'S');str(e,name);e->elements++;if(++e->depth>e->maxdepth)e->maxdepth=e->depth;for(;*attrs;attrs+=2){byte(e,'A');str(e,attrs[0]);str(e,attrs[1]);e->attrs++;}byte(e,';');}
static void end(void*v,const char*name){events*e=v;endtext(e);byte(e,'E');str(e,name);e->depth--;}
static void text(void*v,const char*s,int n){events*e=v;if(!e->text){byte(e,'T');e->text=1;}for(int i=0;i<n;i++)byte(e,s[i]);e->textbytes+=(uint32_t)n;}
static void doctype(void*v,const char*n,const char*s,const char*p,int internal){(void)n;(void)s;(void)p;(void)internal;events*e=v;e->doctype=1;XML_StopParser(e->p,XML_FALSE);}
/* Caller and manifest are trusted native commissioning components. */
__attribute__((section(".entry"))) int umi_expat_run(unsigned abi,const unsigned char*seed,const char*src,size_t n,umi_xml_result*out){
 if(abi!=UMI_EXPAT_ABI||!seed||!src||!out||n>1024*1024||!expat_runtime_init(seed))return 17;
 events e={.hash=UINT64_C(14695981039346656037)};e.p=XML_ParserCreateNS(NULL,'|');if(!e.p)return 24;
 if(!XML_SetHashSalt16Bytes(e.p,seed)){XML_ParserFree(e.p);return 24;}
 XML_SetUserData(e.p,&e);XML_SetElementHandler(e.p,start,end);XML_SetCharacterDataHandler(e.p,text);XML_SetStartDoctypeDeclHandler(e.p,doctype);
 int ok=XML_Parse(e.p,src,(int)n,1)==XML_STATUS_OK;endtext(&e);
 uint32_t error=XML_GetErrorCode(e.p);XML_ParserFree(e.p);if(!expat_clean())return 24;
 *out=(umi_xml_result){.status=ok?0:e.doctype?2:1,.error=error,.fingerprint=ok?e.hash:0,.elements=ok?e.elements:0,.attrs=ok?e.attrs:0,.depth=ok?e.maxdepth:0,.textbytes=ok?e.textbytes:0,.peak=expat_peak()};return 0;
}
