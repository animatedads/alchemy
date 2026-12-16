#include <stdint.h>
#include <stdio.h>
#include <stddef.h>
#include "arena.h"
#include "memory_abi.h"
#include "rxvml.h"
static umi_arena arena;
static _Alignas(64) unsigned char heap[8*1024*1024];
extern int pyumi_stdio_init(void);
extern const unsigned char _binary_witness_rxbin_start[], _binary_witness_rxbin_end[];
static __attribute__((noreturn)) void finish(unsigned rc) {
    __asm__ volatile("outl %0,$0xf4"::"a"(rc):"memory");
    for(;;)__asm__ volatile("cli; hlt");
}
void guest_main(uint32_t magic) {
    if(magic!=0x2badb002 || !umi_arena_init(&arena,heap,sizeof heap) || !pyumi_bind_memory_abi(&arena) || !pyumi_stdio_init()) finish(17);
    puts("CREXX GUEST START");
    rxvml_context *ctx=rxvml_create(NULL,0);
    if(!ctx)finish(17);
    int loaded=rxvml_load_module_buffer(ctx,_binary_witness_rxbin_start,_binary_witness_rxbin_end-_binary_witness_rxbin_start),result=-1;
    int rc=loaded>0?rxvml_run(ctx,0,NULL,&result):-1;
    printf("CREXX RXBIN loaded=%d rc=%d result=%d\n",loaded,rc,result);
    rxvml_destroy(ctx);
    if(rc||result!=63||!umi_arena_check(&arena))finish(17);
    puts("CREXX PASS");
    finish(16);
}
