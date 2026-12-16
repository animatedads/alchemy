/* Architecture Tom Dyer. Typed CPython adapter for the exact estate ROM1
 * admission code. Fixed, parent-provisioned commissioning personality.
 * No job-supplied function address or general dynamic loader. */
#include <stdint.h>
#include <stddef.h>
#include "../estate/dev37/rom1/RomLibraries.hpp"
#include "rom1_manifest.h"
namespace {
constexpr uintptr_t base_a=0x102000000ULL,base_b=0x102200000ULL;
constexpr size_t page=4096,slot=2*1024*1024;
const char* const names_a[]={"umi_sum","umi_accumulate"};
const char* const names_b[]={"umi_product"};
const umi::RomLibrary libs[]={
 {"math-a.so",reinterpret_cast<const unsigned char*>(base_a),ROM1_A_BYTES,names_a,2},
 {"math-b.so",reinterpret_cast<const unsigned char*>(base_b),ROM1_B_BYTES,names_b,1}
};
using Binary=unsigned long (*)(unsigned long,unsigned long);
using Accumulate=unsigned long (*)(unsigned long*,unsigned long);
Binary sum_fn=nullptr,product_fn=nullptr;
Accumulate accumulate_fn=nullptr;
bool installed=false;
alignas(4096) uint64_t pt[2][512];
extern "C" uint64_t pd4[];
bool eq(const char*a,const char*b){while(*a&&*a==*b){++a;++b;}return *a==*b;}
bool map_exec(unsigned i,umi::RomLayout l){
 if(i>=2||!l.exec_size||l.exec_offset%page||l.exec_offset>=slot||l.exec_size>slot-l.exec_offset)return false;
 uintptr_t b=reinterpret_cast<uintptr_t>(libs[i].base);
 size_t first=l.exec_offset/page,last=(l.exec_offset+l.exec_size+page-1)/page;
 for(size_t j=0;j<512;j++)pt[i][j]=(b+j*page)|1ULL|((j>=first&&j<last)?0ULL:(1ULL<<63));
 // Supervisor-only, R/O at both levels. Flush the previous large-page entry.
 pd4[16+i]=reinterpret_cast<uintptr_t>(pt[i])|1ULL;
 uintptr_t cr3;asm volatile("mov %%cr3,%0":"=r"(cr3));asm volatile("mov %0,%%cr3"::"r"(cr3):"memory");
 return true;
}
}
// C linkage for the Python C API adapter; no Python.h in the freestanding C++ TU.
extern "C" int pyumi_rom1_register(void);
extern "C" unsigned long pyumi_rom1_sum(unsigned long a,unsigned long b){return sum_fn(a,b);}
extern "C" unsigned long pyumi_rom1_product(unsigned long a,unsigned long b){return product_fn(a,b);}
extern "C" unsigned long pyumi_rom1_accumulate(unsigned long *state,unsigned long v){return accumulate_fn(state,v);}
// Exact common ROM1 validator calls this boot-time adapter. Unlike ooRexx
// SysLibrary, this Python personality exposes only three typed entry points.
namespace umi {
bool bind_libraries(const StaticLibrary *p,size_t n){
 if(installed||!p||n!=2||!p[0].name||!p[1].name||!eq(p[0].name,"math-a.so")||!eq(p[1].name,"math-b.so")||p[0].count!=2||p[1].count!=1)return false;
 if(!eq(p[0].symbols[0].name,"umi_sum")||!eq(p[0].symbols[1].name,"umi_accumulate")||!eq(p[1].symbols[0].name,"umi_product"))return false;
 sum_fn=reinterpret_cast<Binary>(p[0].symbols[0].address);
 accumulate_fn=reinterpret_cast<Accumulate>(p[0].symbols[1].address);
 product_fn=reinterpret_cast<Binary>(p[1].symbols[0].address);
 return sum_fn&&accumulate_fn&&product_fn;
}
}
extern "C" int pyumi_rom1_init(void){
 if(installed||ROM1_A_BYTES>slot||ROM1_B_BYTES>slot)return 0;
 umi::RomLayout l[2]{};
 for(unsigned i=0;i<2;i++)if(!umi::inspect_rom(libs[i],l[i]))return 0;
 if(!umi::bind_rom_libraries(nullptr,0,libs,2))return 0;
 for(unsigned i=0;i<2;i++)if(!map_exec(i,l[i]))return 0;
 installed=true;
 return pyumi_rom1_register();
}
