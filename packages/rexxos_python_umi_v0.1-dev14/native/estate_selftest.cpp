/* Commission pinned ooRexx estate C-runtime sources as a shared platform
 * candidate, not an alternative personality-specific console or parent. */
#include "NativeStdio.hpp"
#include "NativeProcess.hpp"
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <time.h>
#include <string.h>
#include <stdint.h>
extern "C" int rand() noexcept;
extern "C" void srand(unsigned int) noexcept;
struct Capture {char data[64];size_t n;int stream;unsigned calls;};
static Capture cap{};
static bool sample(void* v,int stream,const char* p,size_t n){
    auto &c=*static_cast<Capture*>(v);
    if(n>=sizeof c.data)return false;
    memcpy(c.data,p,n);c.data[n]=0;c.n=n;c.stream=stream;++c.calls;return true;
}
static bool cpu(void* v,uint64_t &out){out=*static_cast<uint64_t*>(v);return true;}
extern "C" int estate_selftest(void){
    if(getpid()!=1||clock()!=clock_t(-1))return 0;
    static uint64_t t=17;
    if(!umi::bind_cpu_accounting(cpu,&t)||clock()!=17||umi::bind_cpu_accounting(cpu,&t))return 0;
    t=25;if(clock()!=25)return 0;
    t=24;if(clock()!=clock_t(-1))return 0;
    t=30;if(clock()!=clock_t(-1))return 0;
    srand(136);int a=rand(),b=rand();srand(136);if(rand()!=a||rand()!=b)return 0;
    if(!umi::bind_native_stdio(sample,&cap)||umi::bind_native_stdio(sample,&cap))return 0;
    if(fprintf(stdout,"%d %s",42,"ready")!=8||cap.stream!=1||strcmp(cap.data,"42 ready"))return 0;
    if(fprintf(stderr,"%.3g",1.25)!=4||cap.stream!=2||strcmp(cap.data,"1.25"))return 0;
    if(fwrite("ABC",1,3,stdout)!=3||cap.stream!=1||cap.n!=3||strcmp(cap.data,"ABC"))return 0;
    unsigned calls=cap.calls;
    const char badformat[]="%f";
    if(fprintf(stderr,badformat,1.25)>=0||cap.calls!=calls)return 0;
    static const char oversized[16385]={};
    if(fwrite(oversized,1,sizeof oversized,stdout)||cap.calls!=calls)return 0;
    char tiny[4];if(snprintf(tiny,sizeof tiny,"%s","abcdef")!=6||strcmp(tiny,"abc"))return 0;
    return fflush(stdout)==0&&fflush(stderr)==0;
}
