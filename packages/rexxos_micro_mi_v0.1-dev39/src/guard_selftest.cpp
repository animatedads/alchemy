#include "activity.h"
extern "C" int __cxa_guard_acquire(uint64_t *);
extern "C" void __cxa_guard_release(uint64_t *);
extern "C" void __cxa_guard_abort(uint64_t *);
namespace umi {
namespace {
struct Shared { Activities *a; uint64_t guard=0; unsigned runs=0, observed=0, errors=0; bool abort_first=false; };
void initializer(void *arg) {
    auto &s=*static_cast<Shared*>(arg);
    if(__cxa_guard_acquire(&s.guard)) {
        ++s.runs; s.a->yield();
        if(s.abort_first && s.runs==1) { __cxa_guard_abort(&s.guard); return; }
        s.observed=42; __cxa_guard_release(&s.guard);
    }
    if(s.observed!=42) ++s.errors;
}
// Actual compiler-emitted guard calls; no hand-wired equivalent in this path.
unsigned generated_calls=0;
__attribute__((noinline)) unsigned generate(Activities &a) { ++generated_calls; a.yield(); return 91; }
__attribute__((noinline)) unsigned get_static(Activities &a) { static unsigned value=generate(a); return value; }
void generated_worker(void *arg) { auto &s=*static_cast<Shared*>(arg); if(get_static(*s.a)!=91) ++s.errors; }
}
unsigned guard_selftest(Activities &a,void *s1,void *s2,size_t bytes) {
    uint64_t direct=0;
    if(!__cxa_guard_acquire(&direct)) return 1;
    __cxa_guard_abort(&direct);
    if(!__cxa_guard_acquire(&direct)) return 2;
    __cxa_guard_release(&direct);
    if(__cxa_guard_acquire(&direct)) return 3;
    for(unsigned abort=0;abort<2;++abort) {
        Shared s{&a}; s.abort_first=abort!=0;
        auto i=a.spawn(s1,bytes,initializer,&s),j=a.spawn(s2,bytes,initializer,&s);
        if(!i||!j||!a.join(i)||!a.join(j)||s.errors||s.runs!=abort+1||s.observed!=42||__cxa_guard_acquire(&s.guard)) return 4+abort;
    }
    Shared s{&a}; auto i=a.spawn(s1,bytes,generated_worker,&s),j=a.spawn(s2,bytes,generated_worker,&s);
    if(!i||!j||!a.join(i)||!a.join(j)||s.errors||generated_calls!=1||get_static(a)!=91) return 6;
    return 0;
}
}
