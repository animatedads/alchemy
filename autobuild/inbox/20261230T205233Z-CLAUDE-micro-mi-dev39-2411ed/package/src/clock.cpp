#include "clock.h"
namespace umi {
static inline void out8(uint16_t port,uint8_t value) { asm volatile("outb %0,%1"::"a"(value),"Nd"(port)); }
static inline uint8_t in8(uint16_t port) { uint8_t v; asm volatile("inb %1,%0":"=a"(v):"Nd"(port)); return v; }
static inline uint64_t tsc() { uint32_t lo,hi; asm volatile("lfence; rdtsc; lfence":"=a"(lo),"=d"(hi)::"memory"); return (uint64_t(hi)<<32)|lo; }
static inline void relax() { asm volatile("pause":::"memory"); }
bool PcClock::init() {
    uint32_t a=1,b,c,d; asm volatile("cpuid":"+a"(a),"=b"(b),"=c"(c),"=d"(d));
    if(!(d&(1u<<4)) || !(d&(1u<<26))) return false; // TSC and SSE2 (lfence)
    // 11932 PIT ticks at 1.193182 MHz = approximately 10 ms.
    const uint8_t saved=in8(0x61);
    out8(0x61,saved&~3u); out8(0x43,0xb0); // channel 2, mode 0, lo/hi
    out8(0x42,0x9c); out8(0x42,0x2e);
    if(in8(0x61)&0x20) { out8(0x61,saved&~2u); return false; }
    const auto begin=tsc(); out8(0x61,(saved&~2u)|1u);
    unsigned budget=10000000;
    while(!(in8(0x61)&0x20) && --budget) relax();
    const auto end=tsc(); out8(0x61,saved&~2u);
    if(!budget || end<=begin) return false;
    auto frequency=(end-begin)/10000;
    if(!frequency || frequency>100000) return false;
    cycles_per_us_=frequency; origin_=end; return true;
}
uint64_t PcClock::read(void *p) {
    auto &self=*static_cast<PcClock *>(p); auto value=tsc();
    if(value<self.origin_) __builtin_trap();
    return (value-self.origin_)/self.cycles_per_us_;
}
void PcClock::idle(void *p,uint64_t deadline) {
    while(read(p)<deadline) relax(); // polling until interrupt support is justified
}
}
