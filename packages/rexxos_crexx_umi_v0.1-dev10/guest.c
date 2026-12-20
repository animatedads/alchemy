/* Freestanding BIOS entry. The bank adapter owns the one-job lifecycle. */
#include <stdint.h>
#include "arena.h"
#include "memory_abi.h"
#include "bank.h"
static umi_arena arena;
static _Alignas(64) unsigned char heap[8*1024*1024];
extern int pyumi_stdio_init(void);
static __attribute__((noreturn)) void finish(unsigned rc){
    __asm__ volatile("outl %0,$0xf4"::"a"(rc):"memory");
    for(;;)__asm__ volatile("cli; hlt");
}
void guest_main(uint32_t magic){
    if(magic!=0x2badb002||!umi_arena_init(&arena,heap,sizeof heap)||
       !pyumi_bind_memory_abi(&arena)||!pyumi_stdio_init())finish(17);
    static crx_bank bank;
    if(crx_bank_ready(&bank,(void*)UINT64_C(0x100000000),(void*)UINT64_C(0x101000000),CRX_BANK_SIZE)!=1)finish(17);
    int rc;
    while((rc=crx_bank_execute(&bank))==0)__asm__ volatile("pause");
    if(rc<0||!umi_arena_check(&arena))finish(17);
    while((rc=crx_bank_ack(&bank))==0)__asm__ volatile("pause");
    finish(rc==1?16:17);
}
