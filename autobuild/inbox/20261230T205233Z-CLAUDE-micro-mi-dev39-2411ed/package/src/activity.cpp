#include "activity.h"
extern "C" void umi_switch(uintptr_t *, uintptr_t, void *, const void *);
namespace umi {
Activities *Activities::active_ = nullptr;
static constexpr uintptr_t guard = 0x79e459c9d4a14f32ULL;
[[noreturn]] static void fault() { __builtin_trap(); }
static uintptr_t stack_pointer() { uintptr_t p; asm volatile("mov %%rsp,%0":"=r"(p)); return p; }
int Activities::find(ActivityId id) const {
    if (!id) return -1;
    for(unsigned i=0;i<4;++i) if(slots_[i].state!=free_slot && slots_[i].id==id) return static_cast<int>(i);
    return -1;
}
bool Activities::init(void *root_low, size_t bytes, Clock clock) {
    auto low=reinterpret_cast<uintptr_t>(root_low); auto sp=stack_pointer();
    if((clock.now==nullptr)!=(clock.idle_until==nullptr) || active_ || !low || bytes<4096 || bytes>UINTPTR_MAX-low || sp<low || sp>=low+bytes) return false;
    for(auto &s:slots_) s=Slot{};
    current_=0; clock_=clock; last_=clock.now?clock.now(clock.context):0; slots_[0]={0,low,low+bytes,1,nullptr,nullptr,nullptr,running,false,0,Wait::blocked}; active_=this; return true;
}
ActivityId Activities::spawn(void *stack,size_t bytes,Entry entry,void *arg) {
    auto low=reinterpret_cast<uintptr_t>(stack);
    if(active_!=this || !low || (low&15) || (bytes&15) || bytes<4096 || bytes>UINTPTR_MAX-low || !entry || next_==UINT64_MAX) return 0;
    auto high=low+bytes;
    for(auto &s:slots_) if(s.state!=free_slot && low<s.high && s.low<high) return 0;
    for(unsigned i=1;i<4;++i) if(slots_[i].state==free_slot) {
        auto p=reinterpret_cast<uintptr_t *>(high)-8;
        for(unsigned j=0;j<8;++j) p[j]=0;
        p[6]=reinterpret_cast<uintptr_t>(&Activities::trampoline);
        *reinterpret_cast<uintptr_t *>(low)=guard;
        slots_[i]={reinterpret_cast<uintptr_t>(p),low,high,next_++,entry,arg,nullptr,ready,false,0,Wait::blocked};
        // A new activity gets the architectural reset x87 control word, empty
        // x87 stack, zero XMM registers and default MXCSR. No inherited data.
        auto &fp=slots_[i].fp;
        fp[0]=0x7f; fp[1]=0x03; fp[24]=0x80; fp[25]=0x1f;
        return slots_[i].id;
    }
    return 0;
}
bool Activities::bounds(uintptr_t &low,size_t &size) const {
    if(active_!=this) return false;
    auto &s=slots_[current_]; low=s.low+(current_?16:0); size=s.high-low; return true;
}
bool Activities::sample_clock(uint64_t &out) {
    if(active_!=this || !clock_.now) return false;
    uint64_t value=clock_.now(clock_.context);
    if(value<last_) return false;
    out=last_=value; return true;
}
uint64_t Activities::now() {
    uint64_t value;
    if(!sample_clock(value)) fault();
    return value;
}
uint64_t Activities::deadline_after(uint64_t us) {
    auto value=now(); return us>UINT64_MAX-value?UINT64_MAX:value+us;
}
void Activities::expire(uint64_t value) {
    for(auto &s:slots_) if(s.state==waiting && s.timed && value>=s.deadline) {
        s.timed=false; s.key=nullptr; s.result=Wait::timeout; s.state=ready;
    }
}
bool Activities::switch_next() {
    auto old=current_;
    auto &from=slots_[old];
    auto sp=stack_pointer();
    if(sp<from.low+128 || sp>=from.high || (old && *reinterpret_cast<uintptr_t *>(from.low)!=guard)) fault();
    for(;;) {
        if(clock_.now) expire(now());
        for(unsigned delta=1;delta<4;++delta) {
            auto n=(old+delta)%4; auto &to=slots_[n];
            if(to.state!=ready) continue;
            if(to.sp<to.low+128 || to.sp>to.high-56 || (n && *reinterpret_cast<uintptr_t *>(to.low)!=guard)) fault();
            if(from.state==running) from.state=ready;
            to.state=running; current_=n;
            umi_switch(&from.sp,to.sp,from.fp,to.fp);
            return true;
        }
        if(from.state==ready) { from.state=running; return true; }
        if(from.state==running) return false; // yield never sleeps a running activity
        bool found=false; uint64_t earliest=UINT64_MAX;
        for(auto &s:slots_) if(s.state==waiting && s.timed) {
            if(!found || s.deadline<earliest) earliest=s.deadline;
            found=true;
        }
        if(!found) return false;
        clock_.idle_until(clock_.context,earliest);
    }
}
bool Activities::yield() { return active_==this && switch_next(); }
Wait Activities::park_impl(const void *key,bool timed,uint64_t deadline) {
    if(active_!=this || !key || (timed && !clock_.now)) return Wait::blocked;
    if(timed && now()>=deadline) return Wait::timeout;
    auto &s=slots_[current_]; s.key=key; s.state=waiting; s.timed=timed; s.deadline=deadline; s.result=Wait::blocked;
    if(!switch_next()) { s.key=nullptr; s.timed=false; s.state=running; return Wait::blocked; }
    return s.result;
}
bool Activities::park(const void *key) { return park_impl(key,false,0)==Wait::signaled; }
Wait Activities::park_until(const void *key,uint64_t deadline) { return park_impl(key,true,deadline); }
void Activities::wake_all(const void *key) {
    if(active_!=this || !key) return;
    if(clock_.now) expire(now()); // deadline wins at equality
    for(auto &s:slots_) if(s.state==waiting && s.key==key) { s.key=nullptr; s.timed=false; s.result=Wait::signaled; s.state=ready; }
}
[[noreturn]] void Activities::trampoline() {
    auto &a=*active_; auto &s=a.slots_[a.current_];
    s.entry(s.arg); if(s.console_context) fault(); s.state=done; a.wake_all(&s);
    a.switch_next(); fault();
}
bool Activities::has_waiters(const void *key) const {
    for(auto &s:slots_) if(s.state==waiting && s.key==key) return true;
    return false;
}
bool Activities::finished(ActivityId id) const {
    auto n=find(id); return active_==this && n>0 && slots_[n].state==done;
}
bool Activities::join(ActivityId id) {
    if(active_!=this) return false;
    auto n=find(id); if(n<=0 || static_cast<unsigned>(n)==current_) return false;
    auto &s=slots_[n];
    while(s.id==id && s.state!=done) if(!park(&s)) return false;
    if(s.id!=id || s.state!=done) return false;
    if(*reinterpret_cast<uintptr_t *>(s.low)!=guard) fault();
    s=Slot{}; return true;
}
bool Activities::close() {
    if(active_!=this || current_!=0 || slots_[0].console_context) return false;
    for(unsigned i=1;i<4;++i) if(slots_[i].state!=free_slot) return false;
    active_=nullptr; return true;
}
bool Mutex::try_lock(Activities &a) {
    auto id=a.current(); if(!id) return false;
    if(owner_==id) { if(depth_==UINT32_MAX) return false; ++depth_; return true; }
    if(owner_) return false;
    owner_=id; depth_=1; return true;
}
bool Mutex::unlock(Activities &a) {
    if(!depth_ || owner_!=a.current()) return false;
    if(--depth_==0) { owner_=0; a.wake_all(this); } return true;
}
Wait Event::wait_for(Activities &a,uint64_t us) {
    if(posted_) return Wait::signaled;
    if(!a.has_clock()) return Wait::blocked;
    auto deadline=a.deadline_after(us);
    while(!posted_) { auto r=a.park_until(this,deadline); if(r!=Wait::signaled) return r; }
    return Wait::signaled;
}
Wait Mutex::lock_for(Activities &a,uint64_t us) {
    if(try_lock(a)) return Wait::signaled;
    if(!a.has_clock()) return Wait::blocked;
    auto deadline=a.deadline_after(us);
    for(;;) {
        auto r=a.park_until(this,deadline); if(r!=Wait::signaled) return r;
        if(try_lock(a)) return Wait::signaled;
    }
}
struct TimedFixture { Activities *a; Event event; Mutex mutex; uint64_t event_us=2000; Wait event_result=Wait::blocked, mutex_result=Wait::blocked; };
static void timeout_worker(void *arg) {
    auto &f=*static_cast<TimedFixture *>(arg);
    f.event_result=f.event.wait_for(*f.a,f.event_us);
    f.mutex_result=f.mutex.lock_for(*f.a,1000);
    if(f.mutex_result==Wait::signaled && !f.mutex.unlock(*f.a)) fault();
}
static void signal_worker(void *arg) { auto &f=*static_cast<TimedFixture *>(arg); f.event.post(*f.a); }
unsigned timing_selftest(Activities &a,void *s1,void *s2,size_t bytes) {
    if(!a.has_clock()) return 1;
    TimedFixture f{}; f.a=&a;
    if(f.event.wait_for(a,0)!=Wait::timeout || f.event.wait_for(a,1000)!=Wait::timeout) return 2;
    if(!f.mutex.try_lock(a)) return 3;
    auto x=a.spawn(s1,bytes,timeout_worker,&f);
    if(!x || !a.join(x) || f.event_result!=Wait::timeout || f.mutex_result!=Wait::timeout || !f.mutex.unlock(a)) return 4;
    f.event_us=1000000;
    auto y=a.spawn(s1,bytes,timeout_worker,&f); auto z=a.spawn(s2,bytes,signal_worker,&f);
    if(!y || !z || !a.join(y) || !a.join(z) || f.event_result!=Wait::signaled || f.mutex_result!=Wait::signaled) return 5;
    if(f.event.wait_for(a,0)!=Wait::signaled) return 6;
    return 0;
}
struct Fixture { Activities *a; Event start, finish; Mutex lock; unsigned count=0, errors=0; };
static void worker(void *arg) {
    auto &f=*static_cast<Fixture *>(arg); auto &a=*f.a;
    uintptr_t low=0; size_t len=0; auto sp=stack_pointer();
    if(!a.bounds(low,len) || sp<low || sp>=low+len || a.current()==1) ++f.errors;
    if(!f.start.wait(a)) ++f.errors;
    if(!f.lock.lock(a) || !f.lock.try_lock(a)) ++f.errors;
    a.yield();
    ++f.count;
    if(!f.lock.unlock(a) || !f.lock.unlock(a)) ++f.errors;
    if(!f.finish.wait(a)) ++f.errors;
}
unsigned activity_selftest(Activities &a,void *s1,void *s2,void *s3,size_t bytes) {
    Fixture f{}; f.a=&a;
    if(a.current()!=1 || f.start.wait(a) || f.lock.unlock(a)) return 1;
    auto x=a.spawn(s1,bytes,worker,&f); auto y=a.spawn(s2,bytes,worker,&f); auto z=a.spawn(s3,bytes,worker,&f);
    if(!x || !y || !z || x==y || y==z || a.spawn(s1,bytes,worker,&f) || a.join(1)) return 2;
    if(!a.yield() || f.count || f.start.posted()) return 3;
    f.start.post(a); if(!f.start.posted() || !f.start.wait(a)) return 4;
    if(!a.yield()) return 5;
    if(f.lock.try_lock(a) || f.lock.unlock(a)) return 6;
    f.finish.post(a);
    if(!a.join(x) || !a.join(y) || !a.join(z) || f.count!=3 || f.errors || a.join(x)) return 7;
    f.start.reset(); if(f.start.posted()) return 8;
    auto x2=a.spawn(s1,bytes,worker,&f); if(!x2 || x2==x || a.join(x)) return 9;
    f.start.post(a); if(!a.join(x2) || f.count!=4 || f.errors || a.yield()) return 10;
    return 0;
}
}
