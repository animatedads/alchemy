#include "activity.h"
#include <pthread.h>
#include <cstdio>
#include <cassert>
alignas(16) static unsigned char stacks[2][512*1024];
int main() {
    pthread_attr_t attr; assert(pthread_getattr_np(pthread_self(),&attr)==0);
    void *low=nullptr; size_t size=0; assert(pthread_attr_getstack(&attr,&low,&size)==0); pthread_attr_destroy(&attr);
    umi::Activities a; assert(a.init(low,size));
    for(unsigned i=0;i<1000;++i) { auto rc=umi::guard_selftest(a,stacks[0],stacks[1],sizeof stacks[0]); if(rc) { std::printf("FAIL guard %u at %u\n",rc,i); return 1; } }
    assert(a.close()); std::puts("PASS 1000 C++ guard suites, competing initialization, abort/retry and compiler-generated local static");
}
