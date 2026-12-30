#include "Platform.hpp"
#include <pthread.h>
#include <cassert>
#include <cstdio>
alignas(16) static unsigned char stacks[3][512*1024];
struct Clock { uint64_t now=1; };
static uint64_t now(void *p) { return static_cast<Clock*>(p)->now; }
static void idle(void *p,uint64_t t) { auto &c=*static_cast<Clock*>(p); assert(t>c.now); c.now=t; }
int main() {
 pthread_attr_t a; assert(!pthread_getattr_np(pthread_self(),&a)); void *low=nullptr; size_t size=0; assert(!pthread_attr_getstack(&a,&low,&size)); pthread_attr_destroy(&a);
 Clock c; umi::Activities scheduler; assert(scheduler.init(low,size,{now,idle,&c}));
 for(unsigned i=0;i<1000;++i) { auto rc=umi::platform_selftest(scheduler,stacks,sizeof stacks[0]); if(rc) { std::printf("FAIL platform %u at %u\n",rc,i); return 1; } }
 for(unsigned i=0;i<1000;++i) { auto rc=umi::descriptor_selftest(scheduler,stacks,sizeof stacks[0]); if(rc) { std::printf("FAIL descriptor %u at %u\n",rc,i); return 1; } }
 std::puts("PASS 1000 native SysActivity descriptor suites, 20000 self-close/reap cycles and actual stack bounds");
 assert(scheduler.close()); std::puts("PASS 1000 platform suites, 20000 detach/reap cycles, thread identity, bounded creation, timed waits and joins");
}
