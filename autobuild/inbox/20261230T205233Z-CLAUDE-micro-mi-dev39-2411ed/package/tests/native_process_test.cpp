#include "NativeProcess.hpp"
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
#include <limits.h>
#include <unistd.h>
#ifndef UMI_NATIVE_PROBE
#include <stdio.h>
extern "C" int umi_rand() noexcept;
extern "C" void umi_srand(unsigned) noexcept;
extern "C" clock_t umi_clock() noexcept;
extern "C" pid_t umi_getpid() noexcept;
#define R umi_rand
#define S umi_srand
#define T umi_clock
#define PID umi_getpid
#else
extern "C" int rand() noexcept;
extern "C" void srand(unsigned) noexcept;
extern "C" clock_t clock() noexcept;
extern "C" pid_t getpid() noexcept;
#define R rand
#define S srand
#define T clock
#define PID getpid
#endif
namespace {
struct CPU{uint64_t value;bool available;};
bool sample(void*p,uint64_t&v){auto c=static_cast<CPU*>(p);v=c->value;return c->available;}
int run(){
#define C(x) do{if(!(x))return __LINE__%250+1;}while(0)
    C(PID()==1);C(T()==clock_t(-1));CPU cpu{0,true};C(!umi::bind_cpu_accounting(nullptr,nullptr));C(umi::bind_cpu_accounting(sample,&cpu));C(!umi::bind_cpu_accounting(sample,&cpu));C(T()==0);
    for(unsigned i=0;i<1000;++i){int values[128];S(i);for(auto &v:values){v=R();C(v>=0);}S(i);for(auto v:values)C(v==R());cpu.value+=i;C(T()==clock_t(cpu.value));C(T()==clock_t(cpu.value));}
    umi::reset_native_random();int first=R();S(1);C(R()==first);S(0);int a=R();C(R()!=a);S(0);C(R()==a);
    --cpu.value;C(T()==clock_t(-1));++cpu.value;C(T()==clock_t(-1));
    return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run();}
#else
int main(){int r=run();fprintf(stderr,"native process: %s (%d)\n",r?"FAIL":"PASS 1000 repeatability/accounting suites",r);return r;}
#endif
