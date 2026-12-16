/* Architecture Tom Dyer. BIOS3 one-vCPU periodic wake source.
 * No interrupt code calls CPython or the allocator. Timer starts masked,
 * then becomes the only allowed IRQ. Unexpected exceptions terminate. */
#include "guest_timer.h"
#include <stddef.h>
static inline void out8(uint16_t p,uint8_t v){__asm__ volatile("outb %0,%1"::"a"(v),"Nd"(p):"memory");}
static inline void io_delay(void){out8(0x80,0);}
static inline void pic(uint16_t p,uint8_t v){out8(p,v);io_delay();}
struct __attribute__((packed)) gate {uint16_t lo,selector;uint8_t ist,attr;uint16_t mid;uint32_t hi,reserved;};
struct __attribute__((packed)) idtr {uint16_t limit;uint64_t base;};
_Static_assert(sizeof(struct gate)==16,"gate layout");
_Static_assert(sizeof(struct idtr)==10,"IDTR layout");
static _Alignas(16) struct gate idt[256];
volatile uint64_t pyumi_irq_ticks;
extern void pyumi_timer_irq(void);
extern void pyumi_unexpected_irq(void);
extern void pyumi_spurious_master(void);
extern void pyumi_spurious_slave(void);
static void gate(unsigned i,void(*entry)(void)){
 uintptr_t p=(uintptr_t)entry;
 idt[i]=(struct gate){(uint16_t)p,8,0,0x8e,(uint16_t)(p>>16),(uint32_t)(p>>32),0};
}
static void virtual_wire(void){
 unsigned a,b,c,d;__asm__ volatile("cpuid":"=a"(a),"=b"(b),"=c"(c),"=d"(d):"0"(1u),"2"(0u));
 if(!(d&(1u<<9)))return; // legacy PIC directly feeds INTR
 uint32_t lo,hi;__asm__ volatile("rdmsr":"=a"(lo),"=d"(hi):"c"(0x1bu));
 // BIOS3 uses reset xAPIC base. No runtime migration or arbitrary APIC base.
 if(hi||(lo&0xfffff000u)!=0xfee00000u||(lo&0x400u))pyumi_unexpected_irq();
 if(!(lo&0x800u)){lo|=0x800u;__asm__ volatile("wrmsr"::"a"(lo),"d"(hi),"c"(0x1bu):"memory");}
 volatile uint32_t *apic=(volatile uint32_t*)(uintptr_t)0xfee00000u;
 apic[0x80/4]=0; /* TPR */
 apic[0x320/4]=1u<<16; /* local timer unused */
 apic[0x350/4]=7u<<8; /* unmasked LINT0 ExtINT */
 apic[0x360/4]=1u<<16; /* mask LINT1 */
 apic[0xf0/4]=0x1ff; /* software enable, spurious vector FF */
}
void pyumi_timer_init(void){
 __asm__ volatile("cli":::"memory");
 for(unsigned i=0;i<256;i++)gate(i,pyumi_unexpected_irq);
 gate(0x20,pyumi_timer_irq);gate(0x27,pyumi_spurious_master);gate(0x2f,pyumi_spurious_slave);gate(0xff,pyumi_spurious_master);
 struct idtr p={sizeof(idt)-1,(uintptr_t)idt};
 __asm__ volatile("lidt %0"::"m"(p):"memory");
 // Remap legacy PIC, mask all IRQ other than master IRQ0; leave cascade masked.
 pic(0x21,0xff);pic(0xa1,0xff);
 pic(0x20,0x11);pic(0xa0,0x11);
 pic(0x21,0x20);pic(0xa1,0x28);
 pic(0x21,4);pic(0xa1,2);
 pic(0x21,1);pic(0xa1,1);
 pic(0xa1,0xff);pic(0x21,0xff);
 pyumi_irq_ticks=0;
 // 1193182 Hz / 1193 ≈ 1000.15 Hz. Channel 2 remains calibration-only.
 out8(0x43,0x34);out8(0x40,1193&255);out8(0x40,1193>>8);
 virtual_wire();pic(0x21,0xfe);
}
uint64_t pyumi_timer_ticks(void){return __atomic_load_n(&pyumi_irq_ticks,__ATOMIC_RELAXED);}
void pyumi_timer_wait(void){
 // STI's interrupt shadow covers HLT, eliminating a lost-wake window.
 // On return from the interrupt gate IRET restores IF; immediately CLI.
 __asm__ volatile("sti; hlt; cli":::"memory");
}
void pyumi_timer_delay(unsigned ticks){
 uint64_t start=pyumi_timer_ticks();
 while(pyumi_timer_ticks()-start<ticks)pyumi_timer_wait();
}
