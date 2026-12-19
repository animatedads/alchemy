/* An RXBIN 008 execution witness. Produces the module using upstream's writer
 * (not the source compiler); then exercises the real in-memory VM interface. */
#include "rxbin.h"
#include "rxvml.h"
#include <stddef.h>
#include <stdio.h>
#define OP(i,n) {.instruction={i,n}}
#define I(i) {.iconst=(i)}
static int write_witness(const char *file, int a, int b) {
    module_file m;
    union { proc_constant align; unsigned char bytes[64]; } pool={0};
    proc_constant *p=(proc_constant*)pool.bytes;
    bin_code instructions[]={OP(1,2),I(1),I(a),OP(16,3),I(1),I(1),I(b),OP(44,1),I(1)};
    init_module(&m);
    m.name="umiwitness"; m.description="Arithmetic VM witness";
    p->base.type=PROC_CONST; p->base.size_in_pool=sizeof(pool.bytes);
    p->next=-1; p->locals=2; p->start=0; p->exposed=SIZE_MAX; strcpy(p->name,"main");
    m.header.proc_head=0; m.header.expose_head=m.header.meta_head=-1;
    m.header.instruction_size=sizeof(instructions)/sizeof(*instructions);
    m.header.constant_size=sizeof(pool.bytes); m.instructions=instructions; m.constant=pool.bytes;
    FILE *f=fopen(file,"wb"); if(!f)return 1;
    int rc=write_module(&m,f); fclose(f); return rc!=0;
}
static int run_witness(const char *file, int expected) {
    unsigned char data[65536];
    FILE *f=fopen(file,"rb"); if(!f)return 1;
    size_t n=fread(data,1,sizeof(data),f); if(ferror(f)||!feof(f)){fclose(f);return 1;} fclose(f);
    rxvml_context *ctx=rxvml_create(NULL,0); if(!ctx)return 1;
    int loaded=rxvml_load_module_buffer(ctx,data,n), result=-1;
    int rc=loaded>0?rxvml_run(ctx,0,NULL,&result):-1;
    if(rc!=0){const char *err=NULL;rxvml_last_error(ctx,&err);fprintf(stderr,"error: %s\n",err?err:"unknown");}
    printf("RXBIN bytes=%zu loaded=%d rc=%d result=%d expected=%d\n",n,loaded,rc,result,expected);
    rxvml_destroy(ctx);
    return rc!=0||result!=expected;
}
int main(int argc,char **argv) {if(argc!=4)return 2; int a=atoi(argv[2]),b=atoi(argv[3]); if(a < -1000 || a > 1000 || b < -1000 || b > 1000)return 2; return write_witness(argv[1],a,b)||run_witness(argv[1],a*b);}
