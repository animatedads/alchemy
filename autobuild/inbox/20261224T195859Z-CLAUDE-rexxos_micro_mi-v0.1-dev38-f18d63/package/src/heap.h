#pragma once
#include <stddef.h>
namespace umi {
// Single-threaded arena. No implicit global allocator and no external dependencies.
class Heap {
    struct alignas(16) Block { size_t span; Block *next; bool free; };
    Block *head_ = nullptr;
    size_t capacity_ = 0;
    Block *find(void *p) const;
    void split(Block *b, size_t n);
    void merge();
public:
    bool init(void *base, size_t bytes);
    void *allocate(size_t bytes);
    bool release(void *p);
    void *resize(void *p, size_t bytes);
    size_t available() const;
    bool valid() const;
};
unsigned heap_selftest(Heap &h);
bool bind_cxx_heap(Heap &);
bool cxx_heap_selftest(Heap &);
}
