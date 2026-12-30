#include "oorexxapi.h"
#include "oorexxerrors.h"
#include "NativeTimers.hpp"
#include "activity.h"
#ifndef UMI_NATIVE_PROBE
#include <pthread.h>
#include <cstdio>
#else
extern "C" char stack_bottom[],stack_top[];
#endif
REXX_METHOD_PROTOTYPE(alarm_startTimer)
REXX_METHOD_PROTOTYPE(alarm_stopTimer)
REXX_METHOD_PROTOTYPE(ticker_createTimer)
REXX_METHOD_PROTOTYPE(ticker_waitTimer)
REXX_METHOD_PROTOTYPE(ticker_stopTimer)
#define CHECK(x) do {if(!(x)) return __LINE__;} while(0)
namespace {
using Fn=uint16_t *(*)(RexxMethodContext *,ValueDescriptor *);
struct Fixture { void *handle=nullptr; bool started=false; unsigned error=0; int rc=999; };
struct Clock {uint64_t now=0;};
RexxThreadInterface thread_api{};
struct TestThread { RexxThreadContext context; Fixture *fixture; };
MethodContextInterface method_api{};
Fixture &fixture(RexxThreadContext *p) {return *reinterpret_cast<TestThread *>(p)->fixture;}
RexxPointerObject RexxEntry pointer(RexxThreadContext *,void *p) {return reinterpret_cast<RexxPointerObject>(p);}
void RexxEntry set(RexxMethodContext *c,const char *name,RexxObjectPtr value) {
    auto &f=fixture(c->threadContext);
    if(name[0]=='E') f.handle=reinterpret_cast<void *>(value);
    else if(name[0]=='T') f.started=value==thread_api.RexxTrue;
}
void RexxEntry error(RexxThreadContext *c,size_t n) {fixture(c).error=n;}
uint64_t now(void *p) {return static_cast<Clock *>(p)->now;}
void idle(void *p,uint64_t t) {static_cast<Clock *>(p)->now=t;}
int call(Fixture &f,Fn fn,void *h=nullptr,wholenumber_t days=0,wholenumber_t ms=0) {
    ValueDescriptor d[4]{};
    if(fn==alarm_startTimer) {d[1].value.value_wholenumber_t=days;d[2].value.value_wholenumber_t=ms;}
    else {d[1].value.value_POINTER=h;d[2].value.value_wholenumber_t=days;d[3].value.value_wholenumber_t=ms;}
    TestThread thread{{},&f}; thread.context.functions=&thread_api; RexxMethodContext c{&thread.context,&method_api,d};
    f.error=0; fn(&c,d); return d[0].value.value_int;
}
struct Work {Fixture *f; Fn fn; void *h; wholenumber_t days,ms;};
void worker(void *p) {auto &w=*static_cast<Work *>(p); w.f->rc=call(*w.f,w.fn,w.h,w.days,w.ms);}
alignas(16) unsigned char stack[128*1024];
unsigned suite(umi::Activities &a,Clock &clock) {
    Fixture f; auto start=clock.now;
    CHECK(call(f,alarm_startTimer,nullptr,0,7)==0&&f.started&&clock.now==start+7000);
    CHECK(call(f,alarm_stopTimer,f.handle)==-1&&f.error==Rexx_Error_System_resources);
    CHECK(call(f,alarm_startTimer,nullptr,-1,0)==-1&&f.error==Rexx_Error_System_resources);
    CHECK(call(f,alarm_startTimer,nullptr,0,86400001)==-1);
    CHECK(call(f,alarm_startTimer,nullptr,INT64_MAX,0)==-1);
    start=clock.now; CHECK(call(f,alarm_startTimer,nullptr,2,1)==0&&clock.now==start+172800001000ULL);
    f=Fixture{}; Work w{&f,alarm_startTimer,nullptr,1,123}; start=clock.now;
    auto id=a.spawn(stack,sizeof stack,worker,&w); CHECK(id&&a.yield()&&f.started&&f.rc==999);
    CHECK(!umi::reset_native_timers());
    Fixture stopper; CHECK(call(stopper,alarm_stopTimer,f.handle)==0&&a.join(id)&&f.rc==0&&clock.now==start);
    CHECK(call(stopper,alarm_stopTimer,f.handle)==-1);
    CHECK(call(f,ticker_createTimer)==0&&f.started&&f.handle);
    auto h=f.handle; start=clock.now;
    CHECK(call(f,ticker_waitTimer,h,0,2)==0&&clock.now==start+2000);
    CHECK(call(f,ticker_waitTimer,h,0,3)==0&&clock.now==start+5000);
    CHECK(call(f,alarm_stopTimer,h)==-1);
    f.rc=999; w={&f,ticker_waitTimer,h,0,100}; id=a.spawn(stack,sizeof stack,worker,&w);
    CHECK(id&&a.yield()&&f.rc==999&&!umi::reset_native_timers());
    CHECK(call(stopper,ticker_waitTimer,h,0,1)==-1);
    CHECK(call(stopper,ticker_stopTimer,h)==0&&a.join(id)&&f.rc==0);
    CHECK(call(f,ticker_waitTimer,h,0,1)==-1&&call(f,ticker_stopTimer,h)==-1);
    CHECK(call(f,ticker_createTimer)==0&&f.handle!=h); h=f.handle;
    CHECK(call(f,ticker_stopTimer,h)==0&&call(f,ticker_waitTimer,h,0,1)==-1);
    void *handles[32]; for(auto &p:handles){CHECK(call(f,ticker_createTimer)==0);p=f.handle;}
    CHECK(call(f,ticker_createTimer)==-1&&f.error==Rexx_Error_System_resources);
    CHECK(umi::reset_native_timers()); for(auto p:handles) CHECK(call(f,ticker_stopTimer,p)==-1);
    CHECK(call(f,ticker_createTimer)==0&&call(f,ticker_stopTimer,f.handle)==0);
    return 0;
}
unsigned run() {
    thread_api.NewPointer=pointer; thread_api.RaiseException0=error;
    thread_api.RexxTrue=reinterpret_cast<RexxObjectPtr>(uintptr_t(1)); method_api.SetObjectVariable=set;
    Fn fns[]={alarm_startTimer,alarm_stopTimer,ticker_createTimer,ticker_waitTimer,ticker_stopTimer};
    for(auto fn:fns) CHECK(fn(nullptr,nullptr));
    Fixture f; CHECK(call(f,ticker_createTimer)==-1);
    umi::Activities a; Clock c;
#ifdef UMI_NATIVE_PROBE
    CHECK(a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{now,idle,&c}));
#else
    pthread_attr_t attr; void *base=nullptr;size_t bytes=0;
    CHECK(!pthread_getattr_np(pthread_self(),&attr));CHECK(!pthread_attr_getstack(&attr,&base,&bytes));CHECK(!pthread_attr_destroy(&attr));CHECK(a.init(base,bytes,{now,idle,&c}));
#endif
    for(unsigned i=0;i<1000;++i){auto rc=suite(a,c);if(rc)return rc;}
    c.now=UINT64_MAX-999;
    CHECK(call(f,alarm_startTimer,nullptr,0,1)==-1&&f.error==Rexx_Error_System_resources);
    CHECK(call(f,alarm_startTimer,nullptr,0,0)==0&&c.now==UINT64_MAX-999);
    CHECK(umi::reset_native_timers()&&a.close());
    return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run();}
#else
int main(){auto rc=run();if(rc){std::printf("FAIL line %u\n",rc);return 1;}std::puts("PASS 1000 typed Alarm/Ticker lifecycle and virtual clock suites");return 0;}
#endif
