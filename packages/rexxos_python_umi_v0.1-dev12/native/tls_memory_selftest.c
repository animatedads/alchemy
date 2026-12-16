/* Native target ABI witness, not a Python evaluator or a Python job. */
#include <stdint.h>
#include <stdlib.h>
#include <errno.h>
#include "memory_abi.h"
static _Alignas(16) unsigned char heap[32768];
static umi_arena arena;
static _Thread_local volatile uint64_t seed=UINT64_C(0xfedcba9876543210);
static _Thread_local volatile uint64_t zero;
static _Thread_local _Alignas(32) volatile unsigned char block[32];
int text_selftest(void){
    uintptr_t fp;
    __asm__ volatile("mov %%fs:0,%0":"=r"(fp));
    if(!fp||seed!=UINT64_C(0xfedcba9876543210)||zero||((uintptr_t)&block&31))return 0;
    for(unsigned i=0;i<32;i++)if(block[i])return 0;
    if(malloc(1)||errno!=ENOMEM)return 0;
    if(!umi_arena_init(&arena,heap,sizeof heap)||!pyumi_bind_memory_abi(&arena)||pyumi_bind_memory_abi(&arena))return 0;
    for(unsigned loop=0;loop<1000;loop++){
        unsigned char *p=calloc(32,4);if(!p)return 0;
        for(unsigned i=0;i<128;i++)if(p[i])return 0;
        for(unsigned i=0;i<128;i++)p[i]=(unsigned char)(i^loop);
        p=realloc(p,1024);if(!p)return 0;
        for(unsigned i=0;i<128;i++)if(p[i]!=(unsigned char)(i^loop))return 0;
        if(realloc(p,65536)||errno!=ENOMEM)return 0;
        for(unsigned i=0;i<128;i++)if(p[i]!=(unsigned char)(i^loop))return 0;
        free(p);volatile size_t empty=0;p=malloc(empty);if(!p)return 0;
        if(realloc(p,0))return 0;
        if(!umi_arena_check(&arena)||arena.used)return 0;
        zero++;block[loop&31]^=1;seed^=loop;
    }
    volatile size_t big=SIZE_MAX;
    if(calloc(big,2)||errno!=ENOMEM||zero!=1000||arena.used||!umi_arena_check(&arena))return 0;
    return 1;
}
