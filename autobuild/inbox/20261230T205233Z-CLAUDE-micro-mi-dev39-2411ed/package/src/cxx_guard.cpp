#include "activity.h"
// Itanium C++ ABI local-static guards for the single-vCPU cooperative runtime.
// First byte is the ABI publication flag. Ownership is kept separately, so
// full-width activity identities are preserved and never packed into the guard.
namespace {
struct Entry { uint64_t *key; umi::ActivityId owner; };
Entry pending[32]{};
[[noreturn]] void fault() { __builtin_trap(); }
unsigned char &published(uint64_t *g) { return *reinterpret_cast<unsigned char *>(g); }
umi::ActivityId owner() { auto a=umi::Activities::active(); return a?a->current():0; }
Entry *find(uint64_t *g) { for(auto &e:pending) if(e.key==g) return &e; return nullptr; }
void finish(uint64_t *g,bool success) {
    if(!g) fault();
    auto e=find(g); if(!e || e->owner!=owner() || published(g)) fault();
    if(success) published(g)=1;
    *e=Entry{};
    if(auto a=umi::Activities::active()) a->wake_all(g);
}
}
extern "C" int __cxa_guard_acquire(uint64_t *g) {
    if(!g) fault();
    for(;;) {
        if(published(g)) return 0;
        auto e=find(g);
        if(!e) {
            for(auto &slot:pending) if(!slot.key) { slot={g,owner()}; return 1; }
            fault(); // bounded resource exhausted; never report false success
        }
        auto a=umi::Activities::active();
        if(e->owner==owner() || !a || !a->park(g)) fault(); // recursion/deadlock
    }
}
extern "C" void __cxa_guard_release(uint64_t *g) { finish(g,true); }
extern "C" void __cxa_guard_abort(uint64_t *g) { finish(g,false); }
