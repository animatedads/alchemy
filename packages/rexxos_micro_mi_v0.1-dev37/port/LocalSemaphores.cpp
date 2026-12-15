#include "oorexxapi.h"
#include "activity.h"
#include "LocalSemaphores.hpp"
namespace {
constexpr int invalid=6, timeout_rc=121, busy=170;
constexpr unsigned objects=32, handles=64, max_name=64;
struct Sem { bool used,mutex,manual; unsigned refs,waiters; char name[max_name+1]; umi::Event event; umi::Mutex lock; };
struct Handle { uintptr_t token; Sem *sem; };
Sem pool[objects]{};
Handle table[handles]{};
uintptr_t next=1;
// Exact local names; empty or omitted means unnamed. No OS lookup.
bool valid(const char *name) {
    if(!name) return true;
    for(unsigned i=0;name[i];++i) if(i>=max_name || static_cast<unsigned char>(name[i])<32 || static_cast<unsigned char>(name[i])>126) return false;
    return true;
}
bool equal(const char *a,const char *b) { while(*a&&*a==*b){++a;++b;}return *a==*b; }
Sem *named(const char *name) { if(!name||!*name) return nullptr; for(auto &s:pool) if(s.used&&equal(name,s.name)) return &s; return nullptr; }
Handle *find(uintptr_t id,bool mutex) { if(!id) return nullptr; for(auto &h:table) if(h.token==id&&h.sem&&h.sem->mutex==mutex) return &h; return nullptr; }
uintptr_t attach(Sem &s) {
    if(!next) return 0;
    for(auto &h:table) if(!h.token) { h={next++,&s}; ++s.refs; return h.token; }
    return 0;
}
uintptr_t create(const char *name,bool mutex,bool manual) {
    if(!umi::Activities::active()||!valid(name)||named(name)) return 0;
    for(auto &s:pool) if(!s.used) {
        s={}; s.used=true; s.mutex=mutex; s.manual=manual;
        if(name) for(unsigned i=0;name[i];++i) s.name[i]=name[i];
        auto id=attach(s); if(!id) s={}; return id;
    }
    return 0;
}
uintptr_t open_named(const char *name,bool mutex) {
    if(!umi::Activities::active()||!valid(name)) return 0;
    auto s=named(name); return s&&s->mutex==mutex?attach(*s):0;
}
int close_handle(uintptr_t id,bool mutex) {
    auto h=find(id,mutex); if(!h) return invalid;
    auto &s=*h->sem;
    // Also refuse close after wakeup but before the waiting call resumes.
    if(s.waiters||s.lock.held()) return busy;
    *h={}; if(!--s.refs) s={}; return 0;
}
int operate(uintptr_t id,bool mutex,bool post) {
    auto h=find(id,mutex); auto a=umi::Activities::active(); if(!h||!a) return invalid;
    auto &s=*h->sem;
    if(mutex) return s.lock.unlock(*a)?0:invalid;
    if(post) s.event.post(*a); else s.event.reset(); return 0;
}
int wait(uintptr_t id,bool mutex,int ms) {
    auto h=find(id,mutex); auto a=umi::Activities::active(); if(!h||!a||ms< -1) return invalid;
    auto &s=*h->sem; ++s.waiters;
    umi::Wait rc;
    if(ms==-1) rc=(mutex?s.lock.lock(*a):s.event.wait(*a))?umi::Wait::signaled:umi::Wait::blocked;
    else if(ms==0) rc=(mutex?s.lock.try_lock(*a):s.event.posted())?umi::Wait::signaled:umi::Wait::timeout;
    else rc=mutex?s.lock.lock_for(*a,uint64_t(ms)*1000):s.event.wait_for(*a,uint64_t(ms)*1000);
    --s.waiters;
    if(rc==umi::Wait::signaled) { if(!mutex&&!s.manual) s.event.reset(); return 0; }
    return rc==umi::Wait::timeout?timeout_rc:busy;
}
RexxObjectPtr created(RexxCallContext *c,uintptr_t id) { return id?c->Uintptr(id):c->NullString(); }
}
namespace umi {
// Parent invocation coordinator must first quiesce all job activities.
// Do not invalidate a live waiter or mutex owner. Tokens never reset.
bool reset_local_semaphores() {
    for(auto &s:pool) if(s.waiters||s.lock.held()) return false;
    for(auto &h:table) h={};
    for(auto &s:pool) s={};
    return true;
}
}
RexxRoutine2(RexxObjectPtr,SysCreateEventSem,OPTIONAL_CSTRING,name,OPTIONAL_CSTRING,reset) { return created(context,create(name,false,reset!=nullptr)); }
RexxRoutine1(RexxObjectPtr,SysCreateMutexSem,OPTIONAL_CSTRING,name) { return created(context,create(name,true,false)); }
RexxRoutine1(uintptr_t,SysOpenEventSem,CSTRING,name) { (void)context; return open_named(name,false); }
RexxRoutine1(uintptr_t,SysOpenMutexSem,CSTRING,name) { (void)context; return open_named(name,true); }
RexxRoutine1(int,SysCloseEventSem,uintptr_t,h) { (void)context; return close_handle(h,false); }
RexxRoutine1(int,SysCloseMutexSem,uintptr_t,h) { (void)context; return close_handle(h,true); }
RexxRoutine1(int,SysPostEventSem,uintptr_t,h) { (void)context; return operate(h,false,true); }
RexxRoutine1(int,SysResetEventSem,uintptr_t,h) { (void)context; return operate(h,false,false); }
RexxRoutine1(int,SysReleaseMutexSem,uintptr_t,h) { (void)context; return operate(h,true,false); }
RexxRoutine2(int,SysWaitEventSem,uintptr_t,h,OPTIONAL_int,ms) { return wait(h,false,argumentOmitted(2)?-1:ms); }
RexxRoutine2(int,SysRequestMutexSem,uintptr_t,h,OPTIONAL_int,ms) { return wait(h,true,argumentOmitted(2)?-1:ms); }
