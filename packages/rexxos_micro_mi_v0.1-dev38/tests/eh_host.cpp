#include "activity.h"
#include "heap.h"
#include "SavedImage.hpp"
#include "../mailbox/guest.hpp"
extern "C" unsigned char stack_bottom[],stack_top[];
extern "C" void (*__init_array_start[])();
extern "C" void (*__init_array_end[])();
extern "C" void __cxa_finalize(void*) noexcept;
namespace umi { unsigned stl_selftest(Heap&,Activities&,void*,void*,size_t,unsigned); unsigned eh_selftest(Activities&,void*,void*,size_t,Heap&,unsigned); }
alignas(16) static unsigned char arena[2*1024*1024], stacks[2][512*1024];
extern "C" int eh_host_main() {
    umi::Heap heap; if(!heap.init(arena,sizeof arena)||!umi::bind_cxx_heap(heap)) return 1;
    for(auto p=__init_array_start;p!=__init_array_end;++p) (*p)();
    umi::Activities a;
    if(!a.init(stack_bottom,reinterpret_cast<uintptr_t>(stack_top)-reinterpret_cast<uintptr_t>(stack_bottom))) return 2;
    unsigned rc=umi::eh_selftest(a,stacks[0],stacks[1],sizeof stacks[0],heap,1000);
    if(!rc) { auto stl=umi::stl_selftest(heap,a,stacks[0],stacks[1],sizeof stacks[0],100); if(stl) rc=40+stl; }
    if(!a.close()) return 3;
    if(!rc && umi_mail::guest_selftest(1000)) rc=4;
    if(!rc && umi::saved_image_selftest(10000)) rc=5;
    __cxa_finalize(nullptr);
    return rc;
}
