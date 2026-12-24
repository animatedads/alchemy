#include "NativeStdio.hpp"
#include "LogSlots.hpp"
#include <stdio.h>
#include <stdarg.h>
#include <stdint.h>
#include <stddef.h>
#include <limits.h>
#ifdef UMI_NATIVE_PROBE
#define P snprintf
#define F fprintf
#define W fwrite
#define FL fflush
#define V vfprintf
#define VP vprintf
#define PR printf
#define OUT stdout
#define ERR stderr
extern "C" int __isoc23_sscanf(const char*,const char*,...);
#define SC __isoc23_sscanf
#else
extern "C" int umi_snprintf(char*,size_t,const char*,...);
extern "C" int umi_fprintf(FILE*,const char*,...);
extern "C" size_t umi_fwrite(const void*,size_t,size_t,FILE*);
extern "C" int umi_fflush(FILE*);
extern "C" int umi_vfprintf(FILE*,const char*,va_list);
extern "C" int umi_vprintf(const char*,va_list);
extern "C" int umi_printf(const char*,...);
extern "C" FILE *umi_stdout,*umi_stderr;
extern "C" int umi___isoc23_sscanf(const char*,const char*,...);
#define P umi_snprintf
#define F umi_fprintf
#define W umi_fwrite
#define FL umi_fflush
#define V umi_vfprintf
#define VP umi_vprintf
#define PR umi_printf
#define OUT umi_stdout
#define ERR umi_stderr
#define SC umi___isoc23_sscanf
#endif
namespace {
bool equal(const char *a,const char *b){while(*a&&*a==*b){++a;++b;}return *a==*b;}
int via(FILE*f,const char*fmt,...){va_list ap;va_start(ap,fmt);int r=V(f,fmt,ap);va_end(ap);return r;}
int viaout(const char*fmt,...){va_list ap;va_start(ap,fmt);int r=VP(fmt,ap);va_end(ap);return r;}
uint64_t hash=14695981039346656037ull;
void hash_text(const char *s){do{hash^=static_cast<unsigned char>(*s);hash*=1099511628211ull;}while(*s++);}
int run(){char b[256];
#define CHECK(x) do {if(!(x)) return __LINE__%250+1;}while(0)
    CHECK(P(b,sizeof b,"%02d/%02d/%04d %2.2d:%2.2d:%2.2d.%6.6d",1,2,2026,3,4,5,6)==26);
    CHECK(equal(b,"01/02/2026 03:04:05.000006"));
    CHECK(P(b,5,"%s","abcdef")==6&&equal(b,"abcd"));
    CHECK(P(nullptr,0,"%s","abcdef")==6);
    CHECK(P(b,sizeof b,"%+08d|%-6.3s|%#08x|%#.0o|%.0u",-32,"December",42u,0u,0u)==27);
    CHECK(equal(b,"-0000032|Dec   |0x00002a|0|"));
    CHECK(P(b,sizeof b,"%lld %zu %zd",LLONG_MIN,SIZE_MAX,ptrdiff_t(-5))==44);
    CHECK(equal(b,"-9223372036854775808 18446744073709551615 -5"));
    CHECK(P(b,sizeof b,"%.*g",18,0.1)==20&&equal(b,"0.100000000000000006"));
    CHECK(P(b,sizeof b,"%.2g",9.99)==2&&equal(b,"10"));
    CHECK(P(b,sizeof b,"%.1g",2.5)==1&&equal(b,"2"));
    CHECK(P(b,sizeof b,"%.1g",3.5)==1&&equal(b,"4"));
    CHECK(P(b,sizeof b,"%g",-0.0)==2&&equal(b,"-0"));
    CHECK(P(b,sizeof b,"%f",1.0)==-1);
    int untouched=123;CHECK(P(b,sizeof b,"%n",&untouched)==-1&&untouched==123);
    CHECK(P(b,sizeof b,"%999999999d",1)==-1);
    void *p=nullptr;CHECK(SC("0x1234","0x%p",&p)==1&&reinterpret_cast<uintptr_t>(p)==0x1234);
    CHECK(SC("0xFFFFFFFFFFFFFFFF","%p",&p)==1&&reinterpret_cast<uintptr_t>(p)==UINTPTR_MAX);
    CHECK(SC("0x10000000000000000","%p",&p)==0&&reinterpret_cast<uintptr_t>(p)==UINTPTR_MAX);
    CHECK(SC("no","0x%p",&p)==0);CHECK(SC("123","%d",&p)==0);
    // Seeded raw binary64 values including subnormals; compare native output
    // with the C locale host formatter in hosted mode. Standalone shares the
    // exact dataset and checks a digest independently captured from host.
    uint64_t state=0x72b62a40e9a801f5ull;
    for(unsigned i=0;i<4000;++i){state^=state<<13;state^=state>>7;state^=state<<17;uint64_t bits=state;if(i%11==0)bits&=~(uint64_t(2047)<<52);if(i%13==0)bits|=uint64_t(2047)<<52;double value;__builtin_memcpy(&value,&bits,8);int precision=1+int(i%18);int n=P(b,sizeof b,"%.*g",precision,value);CHECK(n>=0);
#ifndef UMI_NATIVE_PROBE
        char reference[256];int rn=snprintf(reference,sizeof reference,"%.*g",precision,value);if(rn!=n||!equal(b,reference)){fprintf(stderr,"sample %u bits=%llx got=%s ref=%s\n",i,(unsigned long long)bits,b,reference);return 249;}
#endif
        hash_text(b);
    }
    CHECK(umi::init_log_slots(1));CHECK(umi::bind_native_stdio(umi::log_console_sink,nullptr));CHECK(!umi::bind_native_stdio(umi::log_console_sink,nullptr));
    CHECK(PR("runtime %d",7)==9);CHECK(umi::begin_log_attempt(1));
    CHECK(F(ERR,"error %02x",42u)==8);CHECK(via(OUT,"job %s","ok")==6);CHECK(viaout(" %d",9)==2);
    const char data[]={0,'X','\n'};CHECK(W(data,1,sizeof data,OUT)==3);CHECK(W(data,SIZE_MAX,2,OUT)==0);FILE foreign{};CHECK(F(&foreign,"bad")==-1);CHECK(FL(OUT)==0&&FL(nullptr)==0);
    CHECK(umi::finish_log_attempt(1));umi::LogView v;CHECK(umi::view_log(umi::LogSlot::JobOutput,v)&&v.length==11&&v.bytes[8]==0&&v.bytes[9]=='X');CHECK(umi::view_log(umi::LogSlot::JobErrors,v)&&v.length==8);CHECK(umi::view_log(umi::LogSlot::RuntimeEvents,v)&&v.length==9);CHECK(umi::release_log_attempt(1));
#ifdef UMI_NATIVE_PROBE
    CHECK(hash==UMI_FORMAT_HASH);
#else
    fprintf(stderr,"4000 host differential binary64 samples PASS; digest=%016llx\n",(unsigned long long)hash);
#endif
    return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run();}
#else
int main(){int r=run();if(r)fprintf(stderr,"failure code %d\n",r);return r;}
#endif
