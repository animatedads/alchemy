#include "task.h"
#include "rxsignature.h"
#include <string.h>
#include <stdio.h>
static uint64_t get(const unsigned char *p,unsigned n){
    uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;
}
static void put(unsigned char *p,uint64_t v,unsigned n){
    for(unsigned i=0;i<n;i++)p[i]=(unsigned char)(v>>(8*i));
}
int crx_task_decode(crx_task *t,const void *bytes,size_t n){
    const unsigned char *p=bytes;
    if(!t||!p||n<16||n>CRX_TASK_CAP||memcmp(p,"CRXARG01",8))return 0;
    size_t len=get(p+8,4),argc=get(p+12,4);
    if(!len||len>CRX_TASK_DESCRIPTOR_MAX||argc>CRX_TASK_ARG_MAX||n!=16+len+argc*8)return 0;
    memset(t,0,sizeof(*t));
    for(size_t i=0;i<len;i++)if(p[16+i]<33||p[16+i]>126)return 0;
    memcpy(t->descriptor,p+16,len);
    rx_callable_signature sig;
    if(!rx_sig_parse_descriptor(t->descriptor,&sig)){rx_sig_free(&sig);return 0;}
    int ok=sig.name&&*sig.name&&strchr(sig.name,'.')&&sig.return_type&&!strcmp(sig.return_type,".int")&&sig.arg_count==argc;
    for(size_t i=0;ok&&i<argc;i++){
        const rx_callable_arg *a=&sig.args[i];
        if(!a->name||!*a->name||!a->type||strcmp(a->type,".int")||a->is_ref||a->is_optional||a->is_vararg)ok=0;
    }
    rx_sig_free(&sig);
    if(!ok)return 0;
    t->argc=argc;
    for(size_t i=0;i<argc;i++){
        uint64_t value=get(p+16+len+i*8,8);
        memcpy(&t->argv[i],&value,8);
    }
    return 1;
}
int crx_task_invoke(rxvml_context *ctx,const crx_task *t,unsigned char output[16]){
    rxvml_value *args[CRX_TASK_ARG_MAX]={0}, *result=NULL;
    int rc=-1;
    if(!ctx||!t||!output||t->argc>CRX_TASK_ARG_MAX)return -1;
    memset(output,0,16);
    for(size_t i=0;i<t->argc;i++){
        args[i]=rxvml_value_new(ctx);if(!args[i])goto done;
        rxvml_set_int(args[i],t->argv[i]);
    }
    rxinteger v=0;
    if(rxvml_call_procedure_descriptor(ctx,t->descriptor,t->argc,args,&result)!=0||!result||rxvml_to_int(ctx,result,&v))goto done;
    memcpy(output,"CRXRES01",8);put(output+8,(uint64_t)v,8);rc=0;
done:
    if(rc){const char *err=NULL;rxvml_last_error(ctx,&err);fprintf(stderr,"CREXX task failure: %s\n",err?err:"unknown");}
    if(result)rxvml_value_free(result);
    for(size_t i=0;i<t->argc;i++)if(args[i])rxvml_value_free(args[i]);
    return rc;
}
