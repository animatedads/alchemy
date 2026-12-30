#include "heap.h"
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <cstring>
#include <random>
#define CHECK(x) do { if(!(x)) { std::fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); return 1; } } while(0)
int main() {
    alignas(16) static unsigned char arena[2*1024*1024];
    umi::Heap h; CHECK(!h.init(arena+1,sizeof arena-1)); CHECK(h.init(arena,sizeof arena)); CHECK(!h.init(arena,sizeof arena));
    CHECK(umi::heap_selftest(h)==0); const auto initial=h.available();
    struct Slot { unsigned char *p=nullptr; size_t n=0; unsigned char value=0; } slots[128];
    std::mt19937 rng(13938);
    for(unsigned k=0;k<50000;k++) {
        auto &s=slots[rng()%128]; size_t n=1+rng()%8192;
        if(s.p) {
            for(size_t i=0;i<s.n;i++) CHECK(s.p[i]==s.value);
            if(rng()%2) { CHECK(h.release(s.p)); s={}; }
            else { auto q=static_cast<unsigned char*>(h.resize(s.p,n)); if(q) { for(size_t i=0;i<(s.n<n?s.n:n);i++) CHECK(q[i]==s.value); s.p=q; s.n=n; std::memset(q,s.value,n); } }
        } else { auto p=static_cast<unsigned char*>(h.allocate(n)); if(p) { CHECK((reinterpret_cast<uintptr_t>(p)&15)==0); s={p,n,static_cast<unsigned char>(rng())}; std::memset(p,s.value,n); } }
        CHECK(h.valid());
    }
    for(auto &s:slots) if(s.p) CHECK(h.release(s.p));
    CHECK(h.valid()); CHECK(h.available()==initial); std::printf("PASS 50000 deterministic operations, full recovery %zu bytes\n",initial);
}
