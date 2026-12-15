#include "oorexxapi.h"
#include "oorexxerrors.h"
#include "activity.h"
#include "NativeTimers.hpp"
namespace {
constexpr uint64_t day_us=86400000000ULL;
struct Timer { uintptr_t id=0; bool ticker=false, waiting=false, cancelled=false; umi::Event event; };
Timer timers[32];
uintptr_t next_id=1;
Timer *find(void *p,bool ticker) {
    auto id=reinterpret_cast<uintptr_t>(p);
    if(id) for(auto &t:timers) if(t.id==id&&t.ticker==ticker) return &t;
    return nullptr;
}
Timer *allocate(bool ticker) {
    if(!next_id || next_id==UINTPTR_MAX) return nullptr;
    for(auto &t:timers) if(!t.id) { t=Timer{}; t.id=next_id++; t.ticker=ticker; return &t; }
    return nullptr;
}
int fail(RexxMethodContext *c) { c->RaiseException0(Rexx_Error_System_resources); return -1; }
bool duration(wholenumber_t days,wholenumber_t ms,uint64_t &us) {
    // Ticker rounds its millisecond remainder, so 86400000 is legal.
    if(days<0||ms<0||ms>86400000) return false;
    auto tail=static_cast<uint64_t>(ms)*1000;
    if(static_cast<uint64_t>(days)>(UINT64_MAX-tail)/day_us) return false;
    us=static_cast<uint64_t>(days)*day_us+tail; return true;
}
bool clock_ok(umi::Activities *a,uint64_t us) {
    uint64_t now;
    return a&&a->sample_clock(now)&&us<=UINT64_MAX-now;
}
void publish(RexxMethodContext *c,Timer &t) {
    c->SetObjectVariable("EVENTSEMHANDLE",c->NewPointer(reinterpret_cast<void *>(t.id)));
    c->SetObjectVariable("TIMERSTARTED",c->True());
}
int wait_timer(RexxMethodContext *c,Timer &t,uint64_t us,umi::Activities &a) {
    t.waiting=true;
    auto result=t.event.wait_for(a,us);
    t.waiting=false;
    if(!t.ticker || t.cancelled || result==umi::Wait::blocked) t=Timer{};
    return result==umi::Wait::blocked?fail(c):0;
}
int stop(RexxMethodContext *c,void *handle,bool ticker) {
    auto *t=find(handle,ticker); auto *a=umi::Activities::active();
    if(!t||!a) return fail(c);
    t->cancelled=true;
    if(t->waiting) t->event.post(*a); else *t=Timer{};
    return 0;
}
}
namespace umi {
bool reset_native_timers() {
    for(auto &t:timers) if(t.waiting) return false;
    for(auto &t:timers) t=Timer{};
    return true;
}
}
RexxMethod2(int,alarm_startTimer,wholenumber_t,numdays,wholenumber_t,alarmtime) {
    uint64_t us; auto *a=umi::Activities::active();
    if(!duration(numdays,alarmtime,us)||!clock_ok(a,us)) return fail(context);
    auto *t=allocate(false); if(!t) return fail(context);
    t->waiting=true; // protect publication against a cooperative cancel/reset
    publish(context,*t);
    return wait_timer(context,*t,us,*a);
}
RexxMethod1(int,alarm_stopTimer,POINTER,eventSemHandle) { return stop(context,eventSemHandle,false); }
RexxMethod0(int,ticker_createTimer) {
    if(!clock_ok(umi::Activities::active(),0)) return fail(context);
    auto *t=allocate(true); if(!t) return fail(context);
    publish(context,*t); return 0;
}
RexxMethod3(int,ticker_waitTimer,POINTER,eventSemHandle,wholenumber_t,numdays,wholenumber_t,alarmtime) {
    auto *t=find(eventSemHandle,true); auto *a=umi::Activities::active(); uint64_t us;
    if(!t||t->waiting||!duration(numdays,alarmtime,us)||!clock_ok(a,us)) return fail(context);
    return wait_timer(context,*t,us,*a);
}
RexxMethod1(int,ticker_stopTimer,POINTER,eventSemHandle) { return stop(context,eventSemHandle,true); }
