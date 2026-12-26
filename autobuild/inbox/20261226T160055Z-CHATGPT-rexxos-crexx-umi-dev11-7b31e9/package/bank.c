#include "bank.h"
#include "task.h"
#include "task2.h"
#include "slots.h"
#include "service.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define H 0x1000u
#define E 0x2000u
#define A 0x5000u
#define B 0x200000u
#define SLOT_FRAME_MAX (CRX_SLOT_BYTES+CRX_SLOT_MAX*(16u+CRX_SLOT_NAME))
#define ARG_FRAME_MAX (CRX2_CAP+20u+(CRX_TASK_ARG_MAX+1u)*CRX_SLOT_NAME+8u*CRX_TASK_ARG_MAX)
enum { IDLE, WAITING, COMPLETE, RETIRED, FAULT };
static int fail(crx_bank *s){s->state=FAULT;return -1;}
static uint64_t get(const unsigned char*p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
static void put(unsigned char*p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=(unsigned char)(v>>(8*i));}
static int zero(const unsigned char*p,size_t n){while(n--)if(*p++)return 0;return 1;}
static uint64_t acquire(const unsigned char*p){return __atomic_load_n((const uint64_t*)p,__ATOMIC_ACQUIRE);}
static void publish(unsigned char*p,uint64_t v){__atomic_store_n((uint64_t*)p,v,__ATOMIC_RELEASE);}
static int independent(const void*a,size_t an,const void*b,size_t bn){
    uintptr_t x=(uintptr_t)a,y=(uintptr_t)b;
    return x&&y&&an<=UINTPTR_MAX-x&&bn<=UINTPTR_MAX-y&&(x+an<=y||y+bn<=x);
}
int crx_bank_ready(crx_bank*s,const void*down,void*up,size_t size){
    if(!s)return -1;
    if(s->state!=IDLE||size!=CRX_BANK_SIZE||((uintptr_t)down&7)||((uintptr_t)up&7)||
       !independent(down,size,up,size)||!independent(s,sizeof *s,down,size)||!independent(s,sizeof *s,up,size))return fail(s);
    const unsigned char*d=down;unsigned char*u=up;
    uint64_t gen=get(d+8,8),hold=get(d+24,8);
    if(memcmp(d,"UMIBNK01",8)||!gen||get(d+16,8)!=size||hold>1||!zero(d+32,32)||
       acquire(d+A)||acquire(d+H)||!zero(u,64)||!zero(u+H,64)||!zero(u+E,16))return fail(s);
    s->down=d;s->up=u;s->generation=gen;s->hold=(unsigned)hold;s->state=WAITING;
    memcpy(u,"UMIBRD01",8);put(u+8,gen,8);publish(u+16,1);return 1;
}
int crx_bank_execute(crx_bank*s){
    if(!s)return -1;
    if(s->state!=WAITING)return fail(s);
    const unsigned char*d=s->down;unsigned char*u=s->up;
    uint64_t inv=acquire(d+H);if(!inv)return 0;
    size_t n=get(d+E+8,4);
    if(get(d+H+8,8)!=s->generation||get(d+H+16,8)!=inv||get(d+H+24,4)!=16||
       !zero(d+H+28,36)||memcmp(d+E,"UMIWIRE1",8)||!zero(d+E+12,4)||
       n<49||n>CRX_PROGRAM_CAP+49+ARG_FRAME_MAX+SLOT_FRAME_MAX||acquire(d+A))return fail(s);
    /* Interpret a private copy. The parent owns DOWN immutability and fencing. */
    unsigned char*frame=malloc(n);if(!frame)return fail(s);
    memcpy(frame,d+B,n);
    size_t program=get(frame+32,4),arglen=get(frame+36,4),count=get(frame+40,4);
    if(memcmp(frame,"UMIIN001",8)||get(frame+8,8)!=s->generation||get(frame+16,8)!=inv||
       frame[n-1]!=0xa5||!zero(frame+44,4)||program<8||program>CRX_PROGRAM_CAP||
       arglen>ARG_FRAME_MAX||count>CRX_SLOT_MAX||49+program+arglen>n||
       n-49-program-arglen>SLOT_FRAME_MAX||memcmp(frame+48,"cReXx008",8)){
        free(frame);return fail(s);
    }
    const unsigned char *args=frame+48+program,*descs=args+arglen;
    size_t desc_len=n-49-program-arglen;
    crx_task task;crx2_task task2;crx_slots slots;
    int slotted=arglen>=8&&!memcmp(args,"CRXSLOT1",8);
    int modern=slotted||(arglen>=8&&!memcmp(args,"CRXARG02",8));
    if((!slotted&&(count||desc_len))||
       (slotted?!crx_slots_decode(&slots,&task2,args,arglen,descs,desc_len,count):
        modern?!crx2_decode(&task2,args,arglen):
        arglen&&!crx_task_decode(&task,args,arglen))){free(frame);return fail(s);}
    s->invocation=inv; /* available to the service-page callback for this run */
    rxvml_context*ctx=rxvml_create(NULL,0);
    if(!ctx){free(frame);return fail(s);}
    int loaded=rxvml_load_module_buffer(ctx,frame+48,program),result=-1;
    if(loaded>0&&crx_service_register(ctx,s)!=0){
        const char *why=NULL;(void)rxvml_last_error(ctx,&why);
        fprintf(stderr,"CREXX service callback registration failed: %s\n",why?why:"no RXVML diagnostic");
        s->service_available=0;
    }
    unsigned char typed[16],*dynamic=NULL;size_t dynamic_len=0;
    int rc=loaded>0?(modern?crx2_invoke(ctx,&task2,&dynamic,&dynamic_len):
                    arglen?crx_task_invoke(ctx,&task,typed):rxvml_run(ctx,0,NULL,&result)):-1;
    rxvml_destroy(ctx);
    char output[32];unsigned len=0,exports=0;size_t export_len=0;
    if(!rc){
        if(modern){len=(unsigned)dynamic_len;}
        else if(arglen){memcpy(output,typed,16);len=16;}
        else{int written=snprintf(output,sizeof output,"%d",result);
             if(written<0||(size_t)written>=sizeof output){free(frame);return fail(s);}
             len=(unsigned)written;}
    }
    memset(u+B,0,64);memcpy(u+B,"UMIOUT01",8);put(u+B+8,s->generation,8);put(u+B+16,inv,8);
    if(!rc&&slotted&&!crx_slots_export(&slots,dynamic,dynamic_len,u+B+64+len,
                                      CRX_SLOT_MAX*16u+CRX2_STRING_MAX,&export_len,&exports)){
        rc=-1;len=0;exports=0;export_len=0;
    }
    if(len)memcpy(u+B+64,modern?dynamic:(unsigned char*)output,len);
    printf("CREXX RXBIN loaded=%d rc=%d typed=%d legacy=%d\n",loaded,rc,arglen!=0,result);
    put(u+B+24,rc!=0,4);put(u+B+32,len,4);put(u+B+36,exports,4);
    free(dynamic);free(frame);
    memcpy(u+E,"UMIWIRE1",8);put(u+E+8,64+len+export_len,4);put(u+E+12,0,4);
    put(u+H+8,s->generation,8);put(u+H+16,inv,8);put(u+H+24,16,4);memset(u+H+28,0,36);
    s->invocation=inv;s->state=COMPLETE;publish(u+H,inv);return 1;
}
int crx_bank_ack(crx_bank*s){
    if(!s)return -1;
    if(s->state!=COMPLETE)return fail(s);
    if(s->hold){uint64_t ack=acquire(s->down+A);if(!ack)return 0;if(ack!=s->invocation)return fail(s);}
    s->state=RETIRED;return 1;
}
