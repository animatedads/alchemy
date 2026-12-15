#include "activity.h"
namespace umi {
namespace {
struct Controls { uint16_t x87; uint32_t mxcsr; };
Controls read_controls() {
    Controls c{};
    asm volatile("fnstcw %0":"=m"(c.x87));
    asm volatile("stmxcsr %0":"=m"(c.mxcsr));
    return c;
}
void write_controls(Controls c) {
    asm volatile("fldcw %0"::"m"(c.x87));
    asm volatile("ldmxcsr %0"::"m"(c.mxcsr));
}
Controls rounding(Controls c,unsigned n) {
    c.x87=static_cast<uint16_t>((c.x87&~0xc00u)|(n<<10));
    c.mxcsr=(c.mxcsr&~0x6000u)|(n<<13); return c;
}
bool same_round(Controls a,Controls b) {
    return (a.x87&0xc00)==(b.x87&0xc00) && (a.mxcsr&0x6000)==(b.mxcsr&0x6000);
}
struct Worker { Activities *a; unsigned mode; unsigned errors=0; unsigned steps=0; };
void worker(void *p) {
    auto &w=*static_cast<Worker *>(p);
    auto initial=read_controls();
    if(initial.x87!=0x37f || initial.mxcsr!=0x1f80) ++w.errors;
    auto expected=rounding(initial,w.mode); write_controls(expected);
    // Exact binary fractions. Volatile values force actual scalar SSE2 arithmetic.
    volatile double value=1.25, add=0.5;
    for(unsigned i=0;i<16;++i) {
        value=value+add;
        w.a->yield();
        if(!same_round(read_controls(),expected) || value!=1.25+0.5*(i+1)) ++w.errors;
        ++w.steps;
    }
    // Deliberately leave nondefault controls behind to test reuse isolation.
}
}
unsigned fp_selftest(Activities &a,void *s1,void *s2,size_t bytes) {
    auto original=read_controls(); auto expected=rounding(original,3); write_controls(expected);
    Worker x{&a,1},y{&a,2}; auto i=a.spawn(s1,bytes,worker,&x),j=a.spawn(s2,bytes,worker,&y);
    if(!i || !j) { write_controls(original); return 1; }
    unsigned errors=0;
    for(unsigned k=0;k<16;++k) { a.yield(); if(!same_round(read_controls(),expected)) ++errors; }
    if(!a.join(i)||!a.join(j)||x.errors||y.errors||x.steps!=16||y.steps!=16) ++errors;
    Worker z{&a,0}; auto k=a.spawn(s1,bytes,worker,&z);
    if(!k||!a.join(k)||z.errors||z.steps!=16) ++errors;
    if(!same_round(read_controls(),expected)) ++errors;
    write_controls(original);
    return errors?2:0;
}
}
