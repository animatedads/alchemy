#include "heap.h"
#include "activity.h"
#include <vector>
#include <deque>
#include <unordered_map>
#include <new>
#include <stdexcept>
#include <stdint.h>
#include "utf8proc.h"
namespace umi {
namespace {
struct ActivityCase { Activities *a; unsigned base; unsigned result=0; };
void stl_worker(void *arg) {
    auto &c=*static_cast<ActivityCase*>(arg);
    std::vector<unsigned> v; std::deque<unsigned> q; std::unordered_map<unsigned,unsigned> m;
    for(unsigned i=0;i<128;++i) {
        v.push_back(c.base+i); q.push_back(c.base+i); m.emplace(i,c.base+i);
        if(!c.a->yield()) { c.result=1; return; }
    }
    for(unsigned i=0;i<128;++i) {
        if(v[i]!=c.base+i||q.front()!=c.base+i||m.at(i)!=c.base+i) { c.result=2; return; }
        q.pop_front();
    }
    try { (void)v.at(128); c.result=3; } catch(const std::out_of_range &) { c.a->yield(); } catch(...) { c.result=4; }
}
}
unsigned stl_selftest(Heap &heap,Activities &activities,void *s1,void *s2,size_t stack_bytes,unsigned cycles) {
    const size_t before=heap.available();
    for(unsigned c=0;c<cycles;++c) {
        {
            std::vector<uint64_t> v;
            std::deque<uint64_t> q;
            std::unordered_map<uint64_t,uint64_t> m;
            for(uint64_t i=0;i<257;++i) { v.push_back(i+c); q.push_back(i+c); m.emplace(i,i+c); }
            m.reserve(1024);
            for(uint64_t i=0;i<257;++i) {
                if(v[i]!=i+c || q.front()!=i+c || m.find(i)==m.end() || m.at(i)!=i+c) return 1;
                q.pop_front();
            }
            for(uint64_t i=0;i<257;++i) if(m.erase(i)!=1) return 2;
            if(!q.empty()||!m.empty()) return 3;
            try { (void)v.at(v.size()); return 4; } catch(const std::out_of_range &) {} catch(...) { return 5; }
            try { v.reserve(v.max_size()+1); return 6; } catch(const std::length_error &) {} catch(...) { return 7; }
            const auto original=v.size();
            try { v.reserve(heap.available()+1); return 8; } catch(const std::bad_alloc &) {} catch(...) { return 9; }
            if(v.size()!=original || v[0]!=c || v[256]!=256+c) return 10;
        }
        if(heap.available()!=before || !heap.valid()) return 11;
    }
    // Real independent live containers and catch frames across native activity switches.
    for(unsigned i=0;i<cycles;++i) {
        ActivityCase x{&activities,1000},y{&activities,2000};
        auto a=activities.spawn(s1,stack_bytes,stl_worker,&x), b=activities.spawn(s2,stack_bytes,stl_worker,&y);
        if(!a||!b||!activities.join(a)||!activities.join(b)||x.result||y.result||heap.available()!=before||!heap.valid()) return 16;
    }
    // A fully occupied arena: GCC's emergency exception storage must remain usable.
    void *held[1024]{}; unsigned count=0;
    for(size_t request=65536; request; request=request==1?0:request/2) {
        while(count<1024) { void *p=heap.allocate(request); if(!p) break; held[count++]=p; }
    }
    if(count==1024 || heap.allocate(1)) return 17;
    bool caught=false;
    try { void *p=::operator new(16); ::operator delete(p); } catch(const std::bad_alloc &) { caught=true; }
    while(count) if(!heap.release(held[--count])) return 18;
    if(!caught||heap.available()!=before||!heap.valid()) return 19;
    // Real upstream UTF-8 decoder: exhaustive scalar round trip and truncated sequences.
    for(int32_t u=0;u<=0x10ffff;++u) {
        if(u>=0xd800 && u<=0xdfff) continue;
        uint8_t b[4]{}; int32_t decoded=-1;
        auto n=utf8proc_encode_char(u,b);
        if(n<1 || n>4 || utf8proc_iterate(b,n,&decoded)!=n || decoded!=u) return 12;
        for(decltype(n) cut=1;cut<n;++cut) if(utf8proc_iterate(b,cut,&decoded)>=0) return 13;
    }
    const uint8_t invalid[][4]={{0xc0,0x80,0,0},{0xed,0xa0,0x80,0},{0xf4,0x90,0x80,0x80},{0x80,0,0,0},{0xff,0,0,0}};
    for(const auto &b:invalid) { int32_t u=0; if(utf8proc_iterate(b,4,&u)>=0) return 14; }
    return heap.available()==before && heap.valid()?0:15;
}
}
