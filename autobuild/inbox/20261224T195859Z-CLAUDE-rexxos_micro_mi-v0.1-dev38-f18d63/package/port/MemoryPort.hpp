#pragma once
#include "heap.h"
namespace umi {
// Same arena as ordinary C++ allocation. No OS heap or fallback.
bool bind_memory(Heap &);
void *allocate_result(size_t);
void *allocate_segment(size_t);
void *allocate_zeroed(size_t count,size_t bytes);
bool release_memory(void *);
void *resize_memory(void *,size_t);
unsigned memory_port_selftest(Heap &);
}
