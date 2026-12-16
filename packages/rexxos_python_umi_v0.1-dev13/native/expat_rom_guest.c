/* Native Expat over a deliberately distinct commissioning envelope. */
#include <stdint.h>
#include <stddef.h>
#include "expat_library.h"
#define H 0x1000
#define E 0x2000
#define A 0x5000
#define B 0x200000
#define C 0x800000
static volatile const uint8_t *const d=(void*)0x100000000ULL;
static volatile uint8_t *const u=(void*)0x101000000ULL;
static uint64_t get(volatile const uint8_t*p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
static void put(volatile uint8_t*p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=v>>(8*i);}
static int eq(volatile const uint8_t*p,const char*s,unsigned n){for(unsigned i=0;i<n;i++)if(p[i]!=(uint8_t)s[i])return 0;return 1;}
static int zero(volatile const uint8_t*p,unsigned n){for(unsigned i=0;i<n;i++)if(p[i])return 0;return 1;}
static void copy(volatile uint8_t*p,const char*s,unsigned n){for(unsigned i=0;i<n;i++)p[i]=s[i];}
static uint64_t acquire(volatile const uint8_t*p){return __atomic_load_n((volatile const uint64_t*)p,__ATOMIC_ACQUIRE);}
static void publish(volatile uint8_t*p,uint64_t v){__atomic_store_n((volatile uint64_t*)p,v,__ATOMIC_RELEASE);}
__attribute__((noreturn)) static void finish(uint32_t v){__asm__ volatile("outl %0,$0xf4"::"a"(v):"memory");for(;;)__asm__ volatile("cli; hlt");}
void guest_main(uint32_t magic){
 if(magic!=0x2badb002||!eq(d,"UMIBNK01",8))finish(17);
 uint64_t gen=get(d+8,8),hold=get(d+24,8),inv;
 if(!gen||get(d+16,8)!=16*1024*1024||hold>1||!zero(d+32,32)||!zero(d+A,8))finish(17);
 copy(u,"UMIBRD01",8);put(u+8,gen,8);publish(u+16,1);
 while(!(inv=acquire(d+H)))__asm__ volatile("pause");
 if(get(d+H+8,8)!=gen||get(d+H+16,8)!=inv||get(d+H+24,4)!=16||!zero(d+H+28,36)||!eq(d+E,"PYXML001",8)||!zero(d+E+12,4))finish(17);
 size_t len=get(d+E+8,4);if(len<16||len>16+1024*1024)finish(17);
 unsigned char seed[16];for(unsigned i=0;i<16;i++)seed[i]=d[B+i];
 umi_xml_result r;umi_expat_entry run=(umi_expat_entry)(uintptr_t)UMI_EXPAT_ENTRY;
 int rc=run(UMI_EXPAT_ABI,seed,(const char*)(uintptr_t)(d+B+16),len-16,&r);if(rc)finish(rc);
 copy(u+B,"XMLRES01",8);put(u+B+8,r.status,4);put(u+B+12,r.error,4);put(u+B+16,r.fingerprint,8);put(u+B+24,r.elements,4);put(u+B+28,r.attrs,4);put(u+B+32,r.depth,4);put(u+B+36,r.textbytes,4);put(u+B+40,r.peak,8);
 copy(u+E,"PYXML001",8);put(u+E+8,48,4);put(u+H+8,gen,8);put(u+H+16,inv,8);put(u+H+24,16,4);publish(u+H,inv);
 if(hold){uint64_t ack;while(!(ack=acquire(d+A)))__asm__ volatile("pause");if(ack!=inv)finish(17);}finish(16);
}
