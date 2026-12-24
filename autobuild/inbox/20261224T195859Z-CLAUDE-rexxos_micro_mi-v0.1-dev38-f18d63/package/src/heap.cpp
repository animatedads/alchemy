#include "heap.h"
#include <stdint.h>
#include <new>
namespace umi {
static constexpr size_t alignment=16;
static bool rounded(size_t n, size_t &result) {
    if (n > SIZE_MAX-(alignment-1)) return false;
    result=(n?n:1); result=(result+alignment-1)&~(alignment-1); return true;
}
bool Heap::init(void *base, size_t bytes) {
    if (head_ || !base || (reinterpret_cast<uintptr_t>(base)&15) || bytes > UINTPTR_MAX-reinterpret_cast<uintptr_t>(base)) return false;
    bytes &= ~size_t(15);
    if (bytes < sizeof(Block)+alignment) return false;
    capacity_=bytes; head_=::new(base) Block{bytes-sizeof(Block),nullptr,true}; return true;
}
Heap::Block *Heap::find(void *p) const {
    for(auto b=head_;b;b=b->next) if(static_cast<void*>(b+1)==p) return b;
    return nullptr;
}
void Heap::split(Block *b,size_t n) {
    if(b->span-n < sizeof(Block)+alignment) return;
    auto q=::new(static_cast<void*>(reinterpret_cast<unsigned char*>(b+1)+n)) Block{b->span-n-sizeof(Block),b->next,true};
    b->span=n; b->next=q;
}
void Heap::merge() {
    for(auto b=head_;b && b->next;) {
        if(b->free && b->next->free) { b->span+=sizeof(Block)+b->next->span; b->next=b->next->next; }
        else b=b->next;
    }
}
void *Heap::allocate(size_t bytes) {
    size_t n; if(!rounded(bytes,n)) return nullptr;
    for(auto b=head_;b;b=b->next) if(b->free && b->span>=n) { split(b,n); b->free=false; return b+1; }
    return nullptr;
}
bool Heap::release(void *p) {
    if(!p) return true;
    auto b=find(p); if(!b || b->free) return false;
    b->free=true; merge(); return true;
}
void *Heap::resize(void *p,size_t bytes) {
    if(!p) return allocate(bytes);
    auto b=find(p); if(!b || b->free) return nullptr;
    if(!bytes) { release(p); return nullptr; }
    size_t n; if(!rounded(bytes,n)) return nullptr;
    if(b->span>=n) { split(b,n); merge(); return p; }
    if(b->next && b->next->free && b->span+sizeof(Block)+b->next->span>=n) {
        b->span+=sizeof(Block)+b->next->span; b->next=b->next->next; split(b,n); return p;
    }
    auto q=allocate(bytes); if(!q) return nullptr;
    for(size_t i=0;i<b->span;i++) static_cast<unsigned char*>(q)[i]=static_cast<unsigned char*>(p)[i];
    release(p); return q;
}
size_t Heap::available() const { size_t n=0; for(auto b=head_;b;b=b->next) if(b->free) n+=b->span; return n; }
bool Heap::valid() const {
    if(!head_) return false;
    auto base=reinterpret_cast<uintptr_t>(head_); auto end=base+capacity_;
    for(auto b=head_;b;) {
        auto addr=reinterpret_cast<uintptr_t>(b);
        if(addr<base || addr>end-sizeof(Block) || (addr&15) || b->span<16 || (b->span&15) || b->span>end-addr-sizeof(Block)) return false;
        auto next=addr+sizeof(Block)+b->span;
        if(!b->next) return next==end;
        if(next>end-sizeof(Block) || reinterpret_cast<uintptr_t>(b->next)!=next) return false;
        if(b->free && b->next->free) return false;
        b=b->next;
    }
    return false;
}
unsigned heap_selftest(Heap &h) {
    size_t before=h.available(); if(!h.valid() || before<4096) return 1;
    auto a=static_cast<unsigned char*>(h.allocate(17)); auto b=h.allocate(80); auto c=h.allocate(1);
    if(!a || !b || !c || (reinterpret_cast<uintptr_t>(a)&15)) return 2;
    for(unsigned i=0;i<17;i++) a[i]=static_cast<unsigned char>(i+3);
    if(!h.release(b) || h.release(b)) return 3;
    auto grow=static_cast<unsigned char*>(h.resize(a,64)); if(grow!=a) return 4;
    for(unsigned i=0;i<17;i++) if(grow[i]!=i+3) return 5;
    if(h.allocate(SIZE_MAX) || h.resize(grow,SIZE_MAX) || h.release(grow+1)) return 6;
    auto moved=static_cast<unsigned char*>(h.resize(grow,1024)); if(!moved || moved==grow) return 7;
    for(unsigned i=0;i<17;i++) if(moved[i]!=i+3) return 8;
    if(h.resize(moved,8)!=moved || !h.valid()) return 9;
    if(!h.release(c) || !h.release(moved) || h.available()!=before || !h.valid()) return 10;
    auto full=h.allocate(before); if(!full || h.allocate(1) || !h.release(full) || h.available()!=before) return 11;
    return 0;
}
}
