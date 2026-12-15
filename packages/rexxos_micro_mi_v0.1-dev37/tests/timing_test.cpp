#include "activity.h"
#include <pthread.h>
#include <cassert>
#include <cstdio>
#include <chrono>
#include <thread>
#include <initializer_list>
alignas(16) static unsigned char stacks[2][512*1024];
struct Virtual { uint64_t t=100, calls=0; };
static uint64_t vnow(void *p) { return static_cast<Virtual*>(p)->t; }
static void vidle(void *p,uint64_t deadline) { auto &v=*static_cast<Virtual*>(p); assert(deadline>v.t); v.t=deadline; ++v.calls; }
struct Race { umi::Activities *a; Virtual *v; umi::Event event; uint64_t advance; umi::Wait result=umi::Wait::blocked; };
static void waiter(void *p) { auto &r=*static_cast<Race *>(p); r.result=r.event.wait_for(*r.a,100); }
static void poster(void *p) { auto &r=*static_cast<Race *>(p); r.v->t+=r.advance; r.event.post(*r.a); }
static uint64_t realnow(void *) { using namespace std::chrono; return duration_cast<microseconds>(steady_clock::now().time_since_epoch()).count(); }
static void realidle(void *,uint64_t deadline) { using namespace std::chrono; auto n=realnow(nullptr); if(deadline>n) std::this_thread::sleep_for(microseconds(deadline-n)); }
int main() {
    pthread_attr_t attr; assert(!pthread_getattr_np(pthread_self(),&attr)); void *low=nullptr; size_t size=0; assert(!pthread_attr_getstack(&attr,&low,&size)); pthread_attr_destroy(&attr);
    Virtual v; umi::Activities a; assert(a.init(low,size,{vnow,vidle,&v}));
    for(unsigned i=0;i<1000;++i) { auto rc=umi::timing_selftest(a,stacks[0],stacks[1],sizeof stacks[0]); if(rc) { std::printf("FAIL timing %u iteration %u\n",rc,i); return 1; } }
    assert(v.t==4000100 && v.calls==3000);
    for(uint64_t delta: {99ULL,100ULL,101ULL}) {
        Race r{&a,&v,{},delta}; auto x=a.spawn(stacks[0],sizeof stacks[0],waiter,&r); auto y=a.spawn(stacks[1],sizeof stacks[1],poster,&r);
        assert(x && y && a.join(x) && a.join(y)); assert(r.result==(delta<100?umi::Wait::signaled:umi::Wait::timeout));
    }
    v.t=UINT64_MAX-10; assert(a.deadline_after(100)==UINT64_MAX); umi::Event end; assert(end.wait_for(a,100)==umi::Wait::timeout && v.t==UINT64_MAX); assert(a.close());
    assert(a.init(low,size,{realnow,realidle,nullptr})); auto start=realnow(nullptr); assert(!umi::timing_selftest(a,stacks[0],stacks[1],sizeof stacks[0])); assert(realnow(nullptr)-start>=4000); assert(a.close());
    std::puts("PASS 1000 deterministic timed-wait suites, 3000 idle deadlines, deadline ties, saturation, and host monotonic clock smoke");
}
