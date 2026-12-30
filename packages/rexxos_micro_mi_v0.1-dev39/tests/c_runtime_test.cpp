#include "heap.h"
#include "MemoryPort.hpp"
#include <cassert>
#include <cstdio>
namespace umi { unsigned c_runtime_selftest(Heap &); }
alignas(16) static unsigned char arena[2*1024*1024];
int main() { umi::Heap h; assert(h.init(arena,sizeof arena)); assert(umi::bind_memory(h));
  for(int i=0;i<1000;++i) assert(umi::c_runtime_selftest(h)==0);
  std::puts("PASS 1000 C ABI suites: allocation, resize, failure preservation, zeroing and byte/string primitives including copy, append, reverse search, substring and duplication"); }
