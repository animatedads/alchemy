// Experimental static GCC/glibc archive bridge. No general POSIX ABI claim.
#include "activity.h"
#include <dlfcn.h>
#include <stddef.h>
#include <stdint.h>
#include <limits.h>
namespace {
[[noreturn]] void fault() { __builtin_trap(); }
umi::ExceptionState bootstrap{};
umi::ExceptionState &state() { auto a=umi::Activities::active(); return a?a->exception_state():bootstrap; }
umi::ActivityId owner() { auto a=umi::Activities::active(); return a?a->current():1; }
struct Lock { void *key; umi::ActivityId held; };
Lock locks[32]{};
Lock *find(void *p) { for(auto &l:locks) if(l.key==p) return &l; return nullptr; }
struct Finalizer { void (*fn)(void*); void *arg; void *dso; };
Finalizer finalizers[128]{};
unsigned nfinalizers=0;
}
extern "C" void * __cxa_get_globals() { return &state(); }
extern "C" void * __cxa_get_globals_fast() { return &state(); }
extern "C" int *__errno_location() noexcept { return &state().error; }
extern "C" [[noreturn]] void abort() noexcept { fault(); }
namespace __gnu_cxx { [[noreturn]] void __verbose_terminate_handler() { fault(); } }
// No environment exists in this image. The GCC emergency pool uses its defaults.
extern "C" char *secure_getenv(const char *) noexcept { return nullptr; }
static int digit(char c) { if(c>='0'&&c<='9') return c-'0'; if(c>='a'&&c<='z') return c-'a'+10; if(c>='A'&&c<='Z') return c-'A'+10; return -1; }
static unsigned long parse(const char *p,char **end,int base,bool binary) {
    const char *original=p;
    if(end) *end=const_cast<char*>(p);
    if(base && (base<2 || base>36)) { state().error=22; return 0; }
    while(*p==' '||(*p>='\t'&&*p<='\r')) ++p;
    bool negative=*p=='-'; if(*p=='-'||*p=='+') ++p;
    if(*p=='0' && (base==0||base==16) && (p[1]=='x'||p[1]=='X') && digit(p[2])>=0 && digit(p[2])<16) { base=16; p+=2; }
    else if(binary && *p=='0' && (base==0||base==2) && (p[1]=='b'||p[1]=='B') && (p[2]=='0'||p[2]=='1')) { base=2; p+=2; }
    else if(!base) base=*p=='0'?8:10;
    unsigned long value=0; bool any=false,overflow=false;
    for(int d;(d=digit(*p))>=0 && d<base;++p) { any=true; if(value>(ULONG_MAX-static_cast<unsigned>(d))/static_cast<unsigned>(base)) overflow=true; else if(!overflow) value=value*static_cast<unsigned>(base)+static_cast<unsigned>(d); }
    if(end) *end=const_cast<char*>(any?p:original);
    if(overflow) { state().error=34; return ULONG_MAX; }
    return negative?0UL-value:value;
}
extern "C" unsigned long __isoc23_strtoul(const char *s,char **e,int b) noexcept { return parse(s,e,b,true); }
extern "C" unsigned long strtoul(const char *s,char **e,int b) noexcept { return parse(s,e,b,false); }
// Runtime-private static mutex and condition keys, not glibc pthread objects.
extern "C" int pthread_mutex_lock(void *p) {
    if(!p) return 22;
    for(;;) {
        auto l=find(p); if(!l) { for(auto &e:locks) if(!e.key) { e={p,owner()}; return 0; } return 11; }
        auto a=umi::Activities::active(); if(l->held==owner() || !a || !a->park(p)) return 35;
    }
}
extern "C" int pthread_mutex_unlock(void *p) {
    auto l=find(p); if(!l || l->held!=owner()) return 1;
    *l=Lock{}; if(auto a=umi::Activities::active()) a->wake_all(p); return 0;
}
extern "C" int pthread_cond_broadcast(void *p) { if(!p) return 22; if(auto a=umi::Activities::active()) a->wake_all(p); return 0; }
extern "C" int pthread_cond_wait(void *p,void *m) {
    auto a=umi::Activities::active(); if(!a || !p || !m) return 22;
    int rc=pthread_mutex_unlock(m); if(rc) return rc;
    bool ok=a->park(p); rc=pthread_mutex_lock(m); return rc?rc:(ok?0:35);
}
extern "C" int pthread_once(int *p,void (*fn)()) {
    if(!p || !fn) return 22;
    for(;;) { if(*p==2) return 0; if(*p==0) { *p=1; fn(); *p=2; if(auto a=umi::Activities::active()) a->wake_all(p); return 0; } auto a=umi::Activities::active(); if(!a || !a->park(p)) return 35; }
}
// Static link's real unwind index, not a pretend dynamic loader.
extern "C" const char __umi_map_start[],__umi_map_end[],__umi_eh_header[];
extern "C" int _dl_find_object(void *p,struct dl_find_object *out) noexcept {
    auto v=reinterpret_cast<uintptr_t>(p);
    if(!out || v<reinterpret_cast<uintptr_t>(__umi_map_start)||v>=reinterpret_cast<uintptr_t>(__umi_map_end)) return -1;
    *out={}; out->dlfo_map_start=const_cast<char*>(__umi_map_start); out->dlfo_map_end=const_cast<char*>(__umi_map_end); out->dlfo_eh_frame=const_cast<char*>(__umi_eh_header); return 0;
}
extern "C" { void *__dso_handle=&__dso_handle; }
extern "C" int __cxa_atexit(void (*fn)(void*),void *arg,void *dso) noexcept {
    if(!fn || nfinalizers>=128) return -1;
    finalizers[nfinalizers++]={fn,arg,dso}; return 0;
}
extern "C" void __cxa_finalize(void *dso) noexcept {
    for(unsigned i=nfinalizers;i;) { auto &e=finalizers[--i]; if(e.fn && (!dso||e.dso==dso)) { auto fn=e.fn; auto arg=e.arg; e.fn=nullptr; fn(arg); } }
}
