#include "MemoryPort.hpp"
#include <stdint.h>
namespace umi {
static Heap *arena=nullptr;
bool bind_memory(Heap &h) { if(arena || !h.valid()) return false; arena=&h; return true; }
void *allocate_result(size_t size) { return arena?arena->allocate(size):nullptr; }
void *allocate_zeroed(size_t count,size_t bytes) {
    if(bytes && count>SIZE_MAX/bytes) return nullptr;
    auto n=count*bytes;
    auto p=static_cast<unsigned char *>(allocate_result(n));
    if(p) for(size_t i=0;i<n;++i) p[i]=0;
    return p;
}
void *allocate_segment(size_t size) { return allocate_zeroed(1,size); }
bool release_memory(void *p) { return !p || (arena && arena->release(p)); }
void *resize_memory(void *p,size_t n) { return arena?arena->resize(p,n):nullptr; }
unsigned memory_port_selftest(Heap &h) {
    auto before=h.available();
    auto p=static_cast<unsigned char *>(allocate_result(4096));
    if(!p || (reinterpret_cast<uintptr_t>(p)&15)) return 1;
    for(size_t i=0;i<4096;++i) p[i]=0xA5;
    if(!release_memory(p)) return 2;
    auto q=static_cast<unsigned char *>(allocate_segment(4096));
    if(q!=p) return 3;
    for(size_t i=0;i<4096;++i) if(q[i]) return 4;
    if(release_memory(q+1) || !release_memory(q) || release_memory(q) || !release_memory(nullptr)) return 5;
    if(allocate_zeroed(SIZE_MAX,2) || allocate_segment(SIZE_MAX) || allocate_result(SIZE_MAX)) return 6;
    auto z=allocate_zeroed(0,SIZE_MAX);
    if(!z || !release_memory(z)) return 7;
    auto full=allocate_result(before);
    if(!full || allocate_result(1) || allocate_segment(1) || !release_memory(full)) return 8;
    return h.valid() && h.available()==before?0:9;
}
}
