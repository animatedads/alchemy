#include "heap.h"
#include "MemoryPort.hpp"
#include <new>
namespace {
[[noreturn]] void fail() { __builtin_trap(); }
}
namespace umi {
bool bind_cxx_heap(Heap &heap) { return bind_memory(heap); }
}
void *operator new(size_t n) { auto p=umi::allocate_result(n); if(!p) {
#ifdef UMI_THROWING_NEW
    throw std::bad_alloc();
#else
    fail();
#endif
} return p; }
void *operator new[](size_t n) { return ::operator new(n); }
void operator delete(void *p) noexcept { if(!umi::release_memory(p)) fail(); }
void operator delete[](void *p) noexcept { ::operator delete(p); }
void operator delete(void *p,size_t) noexcept { ::operator delete(p); }
void operator delete[](void *p,size_t) noexcept { ::operator delete(p); }
namespace umi {
struct AllocProbe { virtual ~AllocProbe() = default; virtual unsigned value() { return 42; } };
__attribute__((noinline)) static unsigned destroy(AllocProbe *p) { auto v=p->value(); delete p; return v; }
bool cxx_heap_selftest(Heap &heap) { const auto before=heap.available(); auto p=new AllocProbe; if(heap.available()>=before) return false; return destroy(p)==42 && heap.available()==before && heap.valid(); }
}
