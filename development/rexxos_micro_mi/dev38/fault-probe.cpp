// Commissioning exception reporting; no dependency on Rexx or its heap.
// Architecture Tom Dyer. Implementation ChatGPT.
#include <stdint.h>
#include <stddef.h>
extern "C" void umi_fault_0(),umi_fault_6(),umi_fault_7(),umi_fault_8(),umi_fault_10(),umi_fault_11(),umi_fault_12(),umi_fault_13(),umi_fault_14(),umi_fault_16(),umi_fault_17(),umi_fault_19();
namespace {
struct __attribute__((packed)) Gate { uint16_t lo,sel; uint8_t ist,attr; uint16_t mid; uint32_t hi,zero; };
struct __attribute__((packed)) Idtr { uint16_t limit; uint64_t addr; };
alignas(16) Gate gates[256]{};
void gate(unsigned v,void(*fn)()){
    uintptr_t p=reinterpret_cast<uintptr_t>(fn);
    gates[v]={uint16_t(p),8,0,0x8e,uint16_t(p>>16),uint32_t(p>>32),0};
}
void put(uint8_t c){asm volatile("outb %0,%1"::"a"(c),"Nd"(uint16_t(0xe9)):"memory");}
void text(const char* s){while(*s)put(uint8_t(*s++));}
void hex(uint64_t v){for(int i=60;i>=0;i-=4)put(uint8_t("0123456789abcdef"[(v>>i)&15]));}
}
extern "C" void umi_fault_init(){
    gate(0,umi_fault_0);gate(6,umi_fault_6);gate(7,umi_fault_7);
    gate(8,umi_fault_8);gate(10,umi_fault_10);gate(11,umi_fault_11);
    gate(12,umi_fault_12);gate(13,umi_fault_13);gate(14,umi_fault_14);
    gate(16,umi_fault_16);gate(17,umi_fault_17);gate(19,umi_fault_19);
    Idtr p{uint16_t(sizeof gates-1),reinterpret_cast<uintptr_t>(gates)};
    asm volatile("lidt %0"::"m"(p):"memory");
    text("IDT READY\n");
}
extern "C" void umi_trace(const char* s,uint64_t v){text(s);put(' ');hex(v);put('\n');}
