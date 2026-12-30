#include "oorexxapi.h"
#include "activity.h"
#include "LocalSemaphores.hpp"
#ifndef UMI_NATIVE_PROBE
#include <pthread.h>
#include <cstdio>
#else
extern "C" char stack_bottom[],stack_top[];
#endif
#define DECL(n) REXX_TYPED_ROUTINE_PROTOTYPE(n)
DECL(SysCreateEventSem) DECL(SysCreateMutexSem) DECL(SysOpenEventSem) DECL(SysOpenMutexSem)
DECL(SysCloseEventSem) DECL(SysCloseMutexSem) DECL(SysPostEventSem) DECL(SysResetEventSem)
DECL(SysReleaseMutexSem) DECL(SysWaitEventSem) DECL(SysRequestMutexSem)
#define CHECK(c) do { if(!(c)) return __LINE__; } while(0)
namespace {
using Fn=uint16_t *(*)(RexxCallContext *,ValueDescriptor *);
// Only object conversion is a fixture. Every call uses actual typed routine entry.
RexxObjectPtr RexxEntry wrap(RexxThreadContext *,uintptr_t n) { return reinterpret_cast<RexxObjectPtr>(n); }
RexxThreadInterface api{};
RexxThreadContext thread{};
uintptr_t create(Fn f,const char *n=nullptr,const char *m=nullptr) {
    ValueDescriptor d[3]{}; d[1].value.value_OPTIONAL_CSTRING=n; d[2].value.value_OPTIONAL_CSTRING=m;
    RexxCallContext c{&thread,nullptr,d}; f(&c,d); return reinterpret_cast<uintptr_t>(d[0].value.value_RexxObjectPtr);
}
uintptr_t open(Fn f,const char *n) { ValueDescriptor d[2]{}; d[1].value.value_CSTRING=n; RexxCallContext c{&thread,nullptr,d}; f(&c,d); return d[0].value.value_uintptr_t; }
int call(Fn f,uintptr_t id,int ms=0,bool omit=false) {
    ValueDescriptor d[3]{}; d[1].value.value_uintptr_t=id; d[2].value.value_OPTIONAL_int=ms; d[2].flags=omit?0:ARGUMENT_EXISTS;
    RexxCallContext c{&thread,nullptr,d}; f(&c,d); return d[0].value.value_int;
}
struct FakeClock {uint64_t now=0;};
uint64_t now(void *p) { return static_cast<FakeClock *>(p)->now; }
void idle(void *p,uint64_t t) { static_cast<FakeClock *>(p)->now=t; }
alignas(16) unsigned char stacks[2][128*1024];
struct Job {uintptr_t id; Fn f; int ms; bool omit; int result=999; bool unlock=false; };
void worker(void *p) { auto &j=*static_cast<Job *>(p); j.result=call(j.f,j.id,j.ms,j.omit); if(j.unlock&&j.result==0&&call(SysReleaseMutexSem,j.id)) j.result=998; }
unsigned suite(umi::Activities &a,FakeClock &clock) {
    auto e=create(SysCreateEventSem,"E","manual"), m=create(SysCreateMutexSem,"M"); CHECK(e&&m&&e!=m);
    CHECK(!create(SysCreateEventSem,"E")&&!open(SysOpenMutexSem,"E"));
    auto e2=open(SysOpenEventSem,"E"),m2=open(SysOpenMutexSem,"M"); CHECK(e2&&m2&&e2!=e&&m2!=m);
    CHECK(call(SysPostEventSem,m)==6&&call(SysReleaseMutexSem,e)==6);
    CHECK(call(SysWaitEventSem,e)==121); auto t=clock.now; CHECK(call(SysWaitEventSem,e,3)==121&&clock.now==t+3000);
    CHECK(!call(SysPostEventSem,e)&&!call(SysWaitEventSem,e2)&&!call(SysWaitEventSem,e)); CHECK(!call(SysResetEventSem,e2));
    Job j{e2,SysWaitEventSem,0,true}; auto w=a.spawn(stacks[0],sizeof stacks[0],worker,&j); CHECK(w&&a.yield()&&j.result==999);
    CHECK(call(SysCloseEventSem,e)==170&&!umi::reset_local_semaphores()); CHECK(!call(SysPostEventSem,e)); CHECK(call(SysCloseEventSem,e)==170);
    CHECK(a.join(w)&&j.result==0); CHECK(!call(SysCloseEventSem,e)&&call(SysPostEventSem,e)==6); CHECK(!call(SysCloseEventSem,e2));
    CHECK(!call(SysRequestMutexSem,m)&&!call(SysRequestMutexSem,m2)); CHECK(!umi::reset_local_semaphores());
    Job k{m2,SysRequestMutexSem,2,false,999,true}; w=a.spawn(stacks[0],sizeof stacks[0],worker,&k); CHECK(w&&a.join(w)&&k.result==121);
    CHECK(!call(SysReleaseMutexSem,m)&&call(SysCloseMutexSem,m)==170); k={m2,SysRequestMutexSem,0,true,999,true}; w=a.spawn(stacks[0],sizeof stacks[0],worker,&k); CHECK(w&&a.yield()&&k.result==999);
    CHECK(!call(SysReleaseMutexSem,m)&&a.join(w)&&k.result==0); CHECK(!call(SysCloseMutexSem,m)&&!call(SysCloseMutexSem,m2));
    auto autoevent=create(SysCreateEventSem); CHECK(autoevent); CHECK(!call(SysPostEventSem,autoevent)&&!call(SysWaitEventSem,autoevent)&&call(SysWaitEventSem,autoevent)==121);
    CHECK(umi::reset_local_semaphores()&&call(SysPostEventSem,autoevent)==6);
    uintptr_t ids[32]; for(auto &id:ids) {id=create(SysCreateMutexSem);CHECK(id);} CHECK(!create(SysCreateMutexSem)); CHECK(umi::reset_local_semaphores());
    auto x=create(SysCreateMutexSem,"handles"); CHECK(x); for(unsigned i=1;i<64;++i) CHECK(open(SysOpenMutexSem,"handles")); CHECK(!open(SysOpenMutexSem,"handles")); CHECK(umi::reset_local_semaphores());
    CHECK(call(SysRequestMutexSem,x)==6); return 0;
}
unsigned run() {
    api.UintptrToObject=wrap; thread.functions=&api;
    Fn fns[]={SysCreateEventSem,SysCreateMutexSem,SysOpenEventSem,SysOpenMutexSem,SysCloseEventSem,SysCloseMutexSem,SysPostEventSem,SysResetEventSem,SysReleaseMutexSem,SysWaitEventSem,SysRequestMutexSem};
    for(auto f:fns) CHECK(f(nullptr,nullptr));
    umi::Activities a; FakeClock clock;
#ifdef UMI_NATIVE_PROBE
    CHECK(a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{now,idle,&clock}));
#else
    pthread_attr_t attr; void *base=nullptr; size_t bytes=0; CHECK(!pthread_getattr_np(pthread_self(),&attr)); CHECK(!pthread_attr_getstack(&attr,&base,&bytes)); CHECK(!pthread_attr_destroy(&attr)); CHECK(a.init(base,bytes,{now,idle,&clock}));
#endif
    for(unsigned i=0;i<1000;++i) { auto rc=suite(a,clock); if(rc) return rc; }
    CHECK(a.close()); return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main() {return run();}
#else
int main() {auto rc=run(); if(rc){std::printf("FAIL line %u\n",rc);return 1;}std::puts("PASS 1000 typed legacy semaphore lifecycle and cooperative timeout/handoff suites");return 0;}
#endif
