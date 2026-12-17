#include "task2.h"
#include "rxsignature.h"
#include <stdlib.h>
#include <string.h>
/* Counted VM view also represents an empty string with no allocated buffer. */
extern int rxvm_string_view(void *,const char **,size_t *);
static uint64_t read_le(const unsigned char *p,unsigned n){
    uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;
}
static void write_le(unsigned char *p,uint64_t v,unsigned n){
    for(unsigned i=0;i<n;i++)p[i]=(unsigned char)(v>>(8*i));
}
static unsigned type_of(const char *s){
    if(s&&!strcmp(s,".int"))return CRX2_INT;
    if(s&&!strcmp(s,".string"))return CRX2_STRING;
    return 0;
}
int crx2_decode(crx2_task *t,const void *bytes,size_t n){
    const unsigned char *p=bytes;
    if(!t||!p||n<16||n>CRX2_CAP||memcmp(p,"CRXARG02",8))return 0;
    size_t len=read_le(p+8,4),count=read_le(p+12,4);
    if(!len||len>CRX_TASK_DESCRIPTOR_MAX||count>CRX_TASK_ARG_MAX||len>n-16)return 0;
    memset(t,0,sizeof *t);
    for(size_t i=0;i<len;i++)if(p[16+i]<33||p[16+i]>126)return 0;
    memcpy(t->descriptor,p+16,len);
    rx_callable_signature sig;
    if(!rx_sig_parse_descriptor(t->descriptor,&sig)){rx_sig_free(&sig);return 0;}
    int ok=sig.name&&strchr(sig.name,'.')&&sig.arg_count==count;
    t->result_type=type_of(sig.return_type);
    if(!t->result_type)ok=0;
    size_t pos=16+len;
    for(size_t i=0;ok&&i<count;i++){
        const rx_callable_arg *a=&sig.args[i];
        if(!a->name||!*a->name||a->is_ref||a->is_optional||a->is_vararg||n-pos<8){ok=0;break;}
        unsigned type=(unsigned)read_le(p+pos,4);
        size_t size=read_le(p+pos+4,4);pos+=8;
        if(!type||type!=type_of(a->type)||size>n-pos||
           (type==CRX2_INT&&size!=8)||(type==CRX2_STRING&&size>CRX2_STRING_MAX)){ok=0;break;}
        t->args[i]=(crx2_value){type,p+pos,size};pos+=size;
    }
    rx_sig_free(&sig);
    if(!ok||pos!=n)return 0;
    t->count=count;return 1;
}
int crx2_invoke(rxvml_context *ctx,const crx2_task *t,unsigned char **out,size_t *len){
    rxvml_value *args[CRX_TASK_ARG_MAX]={0},*result=NULL;
    int rc=-1;
    if(!ctx||!t||!out||!len||t->count>CRX_TASK_ARG_MAX)return -1;
    *out=NULL;*len=0;
    for(size_t i=0;i<t->count;i++){
        args[i]=rxvml_value_new(ctx);if(!args[i])goto done;
        const crx2_value *v=&t->args[i];
        if(v->type==CRX2_INT&&v->size==8){
            uint64_t bits=read_le(v->data,8);rxinteger number;
            memcpy(&number,&bits,8);rxvml_set_int(args[i],number);
        }else if(v->type==CRX2_STRING&&v->size<=CRX2_STRING_MAX){
            if(rxvml_set_str(args[i],(const char*)v->data,v->size))goto done;
        }else goto done;
    }
    if(rxvml_call_procedure_descriptor(ctx,t->descriptor,t->count,args,&result)||!result)goto done;
    const char *bytes=NULL;size_t size=0;unsigned char integer[8];
    if(t->result_type==CRX2_INT){
        rxinteger v;if(rxvml_to_int(ctx,result,&v))goto done;
        write_le(integer,(uint64_t)v,8);bytes=(const char*)integer;size=8;
    }else if(t->result_type==CRX2_STRING){
        if(rxvm_string_view((void *)result,&bytes,&size)||size>CRX2_STRING_MAX||(!bytes&&size))goto done;
    }else goto done;
    unsigned char *buf=malloc(16+size);if(!buf)goto done;
    memcpy(buf,"CRXRES02",8);write_le(buf+8,t->result_type,4);write_le(buf+12,size,4);
    if(size)memcpy(buf+16,bytes,size);
    *out=buf;*len=16+size;rc=0;
done:
    if(result)rxvml_value_free(result);
    for(size_t i=0;i<t->count;i++)if(args[i])rxvml_value_free(args[i]);
    return rc;
}
