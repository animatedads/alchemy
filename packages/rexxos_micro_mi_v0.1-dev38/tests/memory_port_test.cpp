#include "MemoryPort.hpp"
#include <cassert>
#include <cstdio>
#include <cstdint>
alignas(16) static unsigned char pool[2*1024*1024];
int main() {
    assert(!umi::allocate_result(1)); assert(!umi::allocate_segment(1));
    assert(!umi::release_memory(pool)); assert(umi::release_memory(nullptr));
    umi::Heap h; assert(h.init(pool,sizeof pool)); assert(umi::bind_memory(h)); assert(!umi::bind_memory(h));
    for(unsigned i=0;i<1000;++i) assert(umi::memory_port_selftest(h)==0);
    auto initial=h.available();
    for(unsigned i=0;i<1000;++i) {
        auto size=1+(i*499)%65536;
        auto p=static_cast<unsigned char *>(umi::allocate_zeroed(size,2)); assert(p);
        for(size_t j=0;j<size*2;++j) { assert(p[j]==0); p[j]=0xff; }
        assert(umi::release_memory(p));
    }
    assert(h.available()==initial && h.valid());
    std::puts("PASS 1000 memory port suites, 1000 variable-size zeroed segments, overflow, exhaustion and full recovery");
}
