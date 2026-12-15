// Genuine GCC runtime tests: compiler-generated exception tables, RTTI,
// unwinding/destructors, rethrow and independent exception state.
#include "activity.h"
#include "heap.h"
#include <exception>
extern "C" int pthread_mutex_lock(void *);
extern "C" int pthread_mutex_unlock(void *);
extern "C" int pthread_cond_broadcast(void *);
extern "C" int pthread_cond_wait(void *,void *);
extern "C" int pthread_once(int *,void (*)());
namespace umi {
namespace {
struct Base { virtual ~Base() {} }; struct Derived : Base { int n=42; }; struct Other : Base {};
struct Cleanup { unsigned *count; ~Cleanup() { ++*count; } };
__attribute__((noinline)) void raise(int n,unsigned &count) { Cleanup c{&count}; throw n; }
__attribute__((noinline)) int cast(Base *p) { auto q=dynamic_cast<Derived*>(p); return q?q->n:0; }
struct SyncCase { Activities *a; int lock=0, cond=0, once=0; unsigned called=0, result=0; bool ready=false; };
SyncCase *once_case=nullptr;
void once_fn() { auto &c=*once_case; ++c.called; c.a->yield(); }
void sync_first(void *arg) {
    auto &c=*static_cast<SyncCase*>(arg);
    if(pthread_once(&c.once,once_fn)||pthread_mutex_lock(&c.lock)) { c.result=1; return; }
    while(!c.ready) if(pthread_cond_wait(&c.cond,&c.lock)) { c.result=2; return; }
    if(pthread_mutex_unlock(&c.lock)) c.result=3;
}
void sync_second(void *arg) {
    auto &c=*static_cast<SyncCase*>(arg);
    if(pthread_once(&c.once,once_fn)||pthread_mutex_lock(&c.lock)) { c.result=4; return; }
    c.ready=true;
    if(pthread_cond_broadcast(&c.cond)||pthread_mutex_unlock(&c.lock)) c.result=5;
}
struct Case { Activities *a; int n; unsigned rc; unsigned count; };
struct UnwindCleanup { Case &c; ~UnwindCleanup() { ++c.count; if(c.a->exception_state().uncaught!=1) c.rc=10; c.a->yield(); if(c.a->exception_state().uncaught!=1) c.rc=11; } };
__attribute__((noinline)) void raise_worker(Case &c) { UnwindCleanup cleanup{c}; throw c.n; }
void worker(void *p) {
    auto &c=*static_cast<Case*>(p);
    try { raise_worker(c); }
    catch(int value) {
        if(value!=c.n || c.count!=1 || !c.a->exception_state().caught || c.a->exception_state().uncaught) { c.rc=1; return; }
        auto ep=std::current_exception(); if(!ep) { c.rc=2; return; }
        auto old=c.a->exception_state().caught; c.a->yield();
        if(c.a->exception_state().caught!=old) { c.rc=3; return; }
        try { std::rethrow_exception(ep); } catch(int again) { if(again!=value) c.rc=4; } catch(...) { c.rc=5; }
        try { throw; } catch(int again) { if(again!=value) c.rc=6; } catch(...) { c.rc=7; }
    } catch(...) { c.rc=8; }
    if(c.a->exception_state().caught || c.a->exception_state().uncaught) c.rc=9;
}
}
unsigned eh_selftest(Activities &a,void *s1,void *s2,size_t bytes,Heap &heap,unsigned cycles) {
    Derived d; Other o; if(cast(&d)!=42||cast(&o)!=0) return 10;
    unsigned count=0; try { raise(17,count); } catch(int n) { if(n!=17||count!=1) return 11; } catch(...) { return 12; }
    auto baseline=heap.available();
    for(unsigned i=0;i<cycles;++i) {
        Case x{&a,41,0,0},y{&a,73,0,0}; auto t1=a.spawn(s1,bytes,worker,&x),t2=a.spawn(s2,bytes,worker,&y);
        if(!t1||!t2||!a.join(t1)||!a.join(t2)) return 13;
        if(x.rc||y.rc||x.count!=1||y.count!=1) return 20+x.rc+16*y.rc;
        if(a.exception_state().caught||a.exception_state().uncaught||!heap.valid()||heap.available()!=baseline) return 14;
        SyncCase c{&a}; once_case=&c;
        t1=a.spawn(s1,bytes,sync_first,&c); t2=a.spawn(s2,bytes,sync_second,&c);
        if(!t1||!t2||!a.join(t1)||!a.join(t2)||c.result||c.called!=1||!c.ready) return 15;
        once_case=nullptr;
    }
    return 0;
}
}
