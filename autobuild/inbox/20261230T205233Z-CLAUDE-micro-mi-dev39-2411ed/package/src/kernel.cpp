#include <stdint.h>
#include <stddef.h>
#include "heap.h"
#include "image.h"
#include "activity.h"
#include "clock.h"
#include "Platform.hpp"
#include "MemoryPort.hpp"
#include "SavedImage.hpp"
#include "../mailbox/guest.hpp"
extern "C" unsigned char stack_bottom[], stack_top[];
namespace umi { unsigned c_runtime_selftest(Heap &);
#ifdef UMI_EXPERIMENTAL_EH
unsigned stl_selftest(Heap&,Activities&,void*,void*,size_t,unsigned);
unsigned eh_selftest(Activities&,void*,void*,size_t,Heap&,unsigned);
#endif
}
alignas(16) static unsigned char activity_stacks[3][512*1024];
extern "C" const uint8_t umi_image_start[], umi_image_end[];
extern "C" void (*__init_array_start[])();
extern "C" void (*__init_array_end[])();
static volatile unsigned ctor_mark;
struct BootCtor { BootCtor() { ctor_mark=0x42; } };
static BootCtor boot_ctor;
alignas(16) static unsigned char arena[2*1024*1024];
// No external operating system or fabricated Rexx execution.
static inline void out8(uint16_t p, uint8_t v) { asm volatile("outb %0,%1"::"a"(v),"Nd"(p)); }
static inline uint8_t in8(uint16_t p) { uint8_t v; asm volatile("inb %1,%0":"=a"(v):"Nd"(p)); return v; }
static void serial_init() {
    out8(0x3f9,0); out8(0x3fb,0x80); out8(0x3f8,1); out8(0x3f9,0);
    out8(0x3fb,3); out8(0x3fa,0xc7); out8(0x3fc,0x0b);
}
static void puts(const char *s) {
    while (*s) {
        unsigned n=1000000; while (n && !(in8(0x3fd)&0x20)) --n;
        if (!n) return;
        out8(0x3f8,static_cast<uint8_t>(*s++));
    }
}
extern "C" void kernel_main(uint32_t magic, uint32_t info) {
    serial_init();
    if (magic != 0x2badb002 || info == 0) { puts("UMI BOOT FAIL multiboot\r\n"); return; }
    puts("UMI BOOT PASS x86_64\r\n");
#ifndef UMI_EXPERIMENTAL_EH
    for(auto p=__init_array_start;p!=__init_array_end;++p) (*p)();
    if(ctor_mark!=0x42) { puts("UMI CTOR FAIL\r\n"); return; }
    puts("UMI CTOR PASS\r\n");
#endif
    umi::Heap heap;
    if(!heap.init(arena,sizeof arena) || umi::heap_selftest(heap)) { puts("UMI HEAP FAIL\r\n"); return; }
    puts("UMI HEAP PASS 2MiB\r\n");
    if(!umi::bind_cxx_heap(heap) || !umi::cxx_heap_selftest(heap)) { puts("UMI CXX HEAP FAIL\r\n"); return; }
    puts("UMI CXX HEAP PASS\r\n");
    if(umi::memory_port_selftest(heap)) { puts("UMI MEMORY PORT FAIL\r\n"); return; }
    puts("UMI MEMORY PORT PASS RESULT SEGMENT\r\n");
    if(umi::c_runtime_selftest(heap)) { puts("UMI C ABI FAIL\r\n"); return; }
    puts("UMI C ABI PASS ALLOC STRING EXTENDED\r\n");
#ifdef UMI_EXPERIMENTAL_EH
    // GCC emergency exception pool needs heap before static constructors.
    for(auto p=__init_array_start;p!=__init_array_end;++p) (*p)();
    if(ctor_mark!=0x42) { puts("UMI CTOR FAIL\r\n"); return; }
    puts("UMI CTOR PASS\r\n");
#endif
    umi::ImageView image{};
    auto image_size=reinterpret_cast<uintptr_t>(umi_image_end)-reinterpret_cast<uintptr_t>(umi_image_start);
    if(!umi::open_image(umi_image_start,image_size,image)) { puts("UMI IMAGE FAIL\r\n"); return; }
    puts("UMI IMAGE PASS SOURCE ONLY\r\n");
    if(umi::saved_image_selftest(1000)) { puts("UMI SAVED IMAGE FAIL\r\n"); return; }
    puts("UMI SAVED IMAGE PASS FRAMING ONLY\r\n");
    umi::Activities activities;
    auto root_bytes=reinterpret_cast<uintptr_t>(stack_top)-reinterpret_cast<uintptr_t>(stack_bottom);
    if(!activities.init(stack_bottom,root_bytes) || umi::activity_selftest(activities,activity_stacks[0],activity_stacks[1],activity_stacks[2],sizeof activity_stacks[0]) || !activities.close()) { puts("UMI ACTIVITY FAIL\r\n"); return; }
    puts("UMI ACTIVITY PASS COOPERATIVE ONLY\r\n");
    if(!activities.init(stack_bottom,root_bytes) || umi::fp_selftest(activities,activity_stacks[0],activity_stacks[1],sizeof activity_stacks[0]) || !activities.close()) { puts("UMI FP FAIL\r\n"); return; }
    puts("UMI FP PASS X87 SSE2\r\n");
    if(!activities.init(stack_bottom,root_bytes) || umi::guard_selftest(activities,activity_stacks[0],activity_stacks[1],sizeof activity_stacks[0]) || !activities.close()) { puts("UMI GUARD FAIL\r\n"); return; }
    puts("UMI CXX GUARD PASS\r\n");
    umi::PcClock clock;
    if(!clock.init()) { puts("UMI CLOCK FAIL\r\n"); return; }
    auto source=clock.source();
    auto before=source.now(source.context);
    if(!activities.init(stack_bottom,root_bytes,source) || umi::timing_selftest(activities,activity_stacks[0],activity_stacks[1],sizeof activity_stacks[0]) || !activities.close() || source.now(source.context)-before<4000) { puts("UMI TIMED WAIT FAIL\r\n"); return; }
    puts("UMI TIMED WAIT PASS PIT/TSC\r\n");
    if(!activities.init(stack_bottom,root_bytes,source) || umi::platform_selftest(activities,activity_stacks,sizeof activity_stacks[0]) || !activities.close()) { puts("UMI PLATFORM FAIL\r\n"); return; }
    puts("UMI PLATFORM PASS THREAD EVENT MUTEX\r\n");
    if(!activities.init(stack_bottom,root_bytes,source) || umi::descriptor_selftest(activities,activity_stacks,sizeof activity_stacks[0]) || !activities.close()) { puts("UMI SYSACTIVITY FAIL\r\n"); return; }
    puts("UMI SYSACTIVITY PASS NATIVE DESCRIPTOR\r\n");
#ifdef UMI_EXPERIMENTAL_EH
    if(!activities.init(stack_bottom,root_bytes,source) || umi::eh_selftest(activities,activity_stacks[0],activity_stacks[1],sizeof activity_stacks[0],heap,1000) || !activities.close()) { puts("UMI EH FAIL\r\n"); return; }
    puts("UMI EH PASS GCC STATIC RUNTIME\r\n");
    if(!activities.init(stack_bottom,root_bytes,source) || umi::stl_selftest(heap,activities,activity_stacks[0],activity_stacks[1],sizeof activity_stacks[0],4) || !activities.close()) { puts("UMI STL UTF8 FAIL\r\n"); return; }
    puts("UMI STL UTF8 PASS GCC CONTAINERS UPSTREAM UTF8PROC\r\n");
#endif
    if(umi_mail::guest_selftest(4)) { puts("UMI MAILBOX FAIL\r\n"); return; }
    puts("UMI MAILBOX PASS LOAD RUN FIXTURE ONLY\r\n");
    puts("UMI STAGE MU1-PRE; INTERPRETER NOT LINKED; MI NOT REGISTERED\r\n");
}
