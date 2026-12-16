/* Common RexxOS bank commissioning personality. RXBIN bytes in program field.
 * Typed task mode uses CRXARG01 in the argument field; each
 * generation is retired after exactly one submission. */
#include <stdint.h>
#include <stdio.h>
#include <stddef.h>
#include <string.h>
#include <stdlib.h>
#include "arena.h"
#include "memory_abi.h"
#include "rxvml.h"
#include "task.h"
#define N (16u<<20)
#define H 0x1000u
#define E 0x2000u
#define A 0x5000u
#define B 0x200000u
#define CAP (256u<<10)
static umi_arena arena;
static _Alignas(64) unsigned char heap[8*1024*1024];
extern int pyumi_stdio_init(void);
static __attribute__((noreturn)) void finish(unsigned rc) {
    __asm__ volatile("outl %0,$0xf4"::"a"(rc):"memory");
    for(;;)__asm__ volatile("cli; hlt");
}
static uint64_t get(const unsigned char*p,unsigned size){uint64_t v=0;for(unsigned i=0;i<size;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
static void put(unsigned char*p,uint64_t v,unsigned size){for(unsigned i=0;i<size;i++)p[i]=(unsigned char)(v>>(8*i));}
static int zero(const unsigned char*p,size_t n){while(n--)if(*p++)return 0;return 1;}
static uint64_t acquire(const unsigned char*p){return __atomic_load_n((const uint64_t*)p,__ATOMIC_ACQUIRE);}
static void publish(unsigned char*p,uint64_t v){__atomic_store_n((uint64_t*)p,v,__ATOMIC_RELEASE);}
void guest_main(uint32_t magic) {
    if(magic!=0x2badb002 || !umi_arena_init(&arena,heap,sizeof heap) || !pyumi_bind_memory_abi(&arena) || !pyumi_stdio_init()) finish(17);
    const unsigned char*d=(void*)UINT64_C(0x100000000);
    unsigned char*u=(void*)UINT64_C(0x101000000);
    uint64_t gen=get(d+8,8),hold=get(d+24,8);
    if(memcmp(d,"UMIBNK01",8)||!gen||get(d+16,8)!=N||hold>1||!zero(d+32,32)||acquire(d+A)||acquire(d+H)||!zero(u,64)||!zero(u+H,64)||!zero(u+E,16))finish(17);
    memcpy(u,"UMIBRD01",8);put(u+8,gen,8);publish(u+16,1);
    uint64_t inv;while(!(inv=acquire(d+H)))__asm__ volatile("pause");
    uint64_t n=get(d+E+8,4);
    if(get(d+H+8,8)!=gen||get(d+H+16,8)!=inv||get(d+H+24,4)!=16||!zero(d+H+28,36)||memcmp(d+E,"UMIWIRE1",8)||!zero(d+E+12,4)||n<49||n>CAP+49+CRX_TASK_CAP||acquire(d+A)) finish(17);
    /* Preserve a private snapshot before interpreting the program bytes. */
    unsigned char *frame=malloc(n);if(!frame)finish(17);memcpy(frame,d+B,n);
    if(memcmp(frame,"UMIIN001",8)||get(frame+8,8)!=gen||get(frame+16,8)!=inv||frame[n-1]!=0xa5||!zero(frame+40,8))finish(17);
    size_t program=get(frame+32,4), arglen=get(frame+36,4);
    if(program<8||program>CAP||arglen>CRX_TASK_CAP||n!=49+program+arglen||memcmp(frame+48,"cReXx008",8))finish(17);
    crx_task task;
    if(arglen&&!crx_task_decode(&task,frame+48+program,arglen))finish(17);
    rxvml_context *ctx=rxvml_create(NULL,0);if(!ctx)finish(17);
    int loaded=rxvml_load_module_buffer(ctx,frame+48,program),result=-1;
    unsigned char typed[16];
    int rc=loaded>0?(arglen?crx_task_invoke(ctx,&task,typed):rxvml_run(ctx,0,NULL,&result)):-1;
    rxvml_destroy(ctx);free(frame);
    if(!umi_arena_check(&arena))finish(17);
    /* UMIOUT01: status, application rc, result length, export/log counts.
       This witness uses the program's integer result as a decimal string. */
    char output[32];unsigned len=0;
    if(!rc){if(arglen){memcpy(output,typed,16);len=16;}else{int written=snprintf(output,sizeof output,"%d",result);if(written<0||written>=sizeof output)finish(17);len=written;}}
    printf("CREXX RXBIN loaded=%d rc=%d typed=%d legacy=%d\n",loaded,rc,arglen!=0,result);
    memset(u+B,0,64);memcpy(u+B,"UMIOUT01",8);put(u+B+8,gen,8);put(u+B+16,inv,8);put(u+B+24,rc!=0,4);put(u+B+32,len,4);memcpy(u+B+64,output,len);
    memcpy(u+E,"UMIWIRE1",8);put(u+E+8,64+len,4);
    put(u+H+8,gen,8);put(u+H+16,inv,8);put(u+H+24,16,4);publish(u+H,inv);
    if(hold){uint64_t ack;while(!(ack=acquire(d+A)))__asm__ volatile("pause");if(ack!=inv)finish(17);}
    finish(16);
}
