/* MI <-> cREXX-µMI service-page client (mailbox ABI 2 / grid dev68). */
#include "service.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define SVC_HEADER 0x3000u
#define SVC_DATA   0x4000u
#define SVC_PAGE   4096u
#define SVC_REQ_MAX (1024u * 1024u)
#define SVC_ANS_MAX (8u * 1024u * 1024u)

static uint64_t rd(const unsigned char *p, unsigned n) {
    uint64_t v=0; for(unsigned i=0;i<n;i++) v|=(uint64_t)p[i]<<(8*i); return v;
}
static void wr(unsigned char *p,uint64_t v,unsigned n) {
    for(unsigned i=0;i<n;i++) p[i]=(unsigned char)(v>>(8*i));
}
static uint64_t seq_load(const unsigned char *p) {
    return __atomic_load_n((const uint64_t *)p,__ATOMIC_ACQUIRE);
}
static int zeroes(const unsigned char *p,size_t n) {
    while(n--) if(*p++) return 0;
    return 1;
}
static void seq_store(unsigned char *p,uint64_t v) {
    __atomic_store_n((uint64_t *)p,v,__ATOMIC_RELEASE);
}
static int op_valid(const char *p,size_t n) {
    if(!p||!n||n>64) return 0;
    for(size_t i=0;i<n;i++) {
        unsigned char c=(unsigned char)p[i];
        if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_'||c=='.'||c=='-')) return 0;
    }
    return 1;
}
static size_t decimal(char *p,size_t cap,size_t n) {
    char tmp[24]; size_t k=0;
    do { tmp[k++]=(char)('0'+n%10); n/=10; } while(n&&k<sizeof tmp);
    if(k+1>cap) return 0;
    for(size_t i=0;i<k;i++) p[i]=tmp[k-i-1];
    p[k]='\n'; return k+1;
}
static int reply(crx_bank *b,uint64_t sequence,unsigned char *dst,size_t cap,size_t *length,unsigned *status) {
    const unsigned char *d=b->down;
    for(;;) {
        uint64_t got=seq_load(d+SVC_HEADER);
        if(got==sequence) break;
        if(got>sequence) return -1;
        __asm__ volatile("pause");
    }
    /* Sequence is the parent's release publication. Snapshot the remaining header once. */
    unsigned char h[32]; memcpy(h,d+SVC_HEADER+8,sizeof h);
    if(rd(h,8)!=b->generation||rd(h+8,8)!=b->invocation||rd(h+16,4)>SVC_PAGE||rd(h+20,4)>2||!zeroes(h+24,8)) return -1;
    size_t n=(size_t)rd(h+16,4); unsigned st=(unsigned)rd(h+20,4);
    if(n>cap) return -1;
    if(n) memcpy(dst,d+SVC_DATA,n);
    *length=n; *status=st; return 0;
}
static int send_message(crx_bank *b,uint64_t sequence,unsigned op,const unsigned char *data,size_t n,
                        unsigned char *response,size_t response_cap,size_t *response_len,unsigned *status) {
    if(n>SVC_PAGE) return -1;
    unsigned char *u=b->up;
    if(n) memcpy(u+SVC_DATA,data,n);
    else memset(u+SVC_DATA,0,1);
    wr(u+SVC_HEADER+8,b->generation,8); wr(u+SVC_HEADER+16,b->invocation,8);
    wr(u+SVC_HEADER+24,n,4); wr(u+SVC_HEADER+28,op,4); memset(u+SVC_HEADER+32,0,32);
    seq_store(u+SVC_HEADER,sequence);
    return reply(b,sequence,response,response_cap,response_len,status);
}
static int exchange(crx_bank *b,const char *op,size_t op_len,const char *input,size_t input_len,
                    unsigned char **result,size_t *result_len,unsigned char **error,size_t *error_len) {
    if(!b||b->state!=1||!b->service_available||!op_valid(op,op_len)||input_len>SVC_REQ_MAX||(!input&&input_len)) return -1;
    unsigned char first[SVC_PAGE], resp[SVC_PAGE];
    memcpy(first,op,op_len); first[op_len]=' ';
    size_t dlen=decimal((char *)first+op_len+1,sizeof first-op_len-1,input_len);
    if(!dlen) return -1;
    size_t head=op_len+1+dlen;
    if(head>SVC_PAGE) return -1;
    size_t take=input_len<SVC_PAGE-head?input_len:SVC_PAGE-head;
    if(take) memcpy(first+head,input,take);
    size_t n=head+take, rn=0; unsigned st=0; uint64_t seq=b->service_seq;
    if(seq==UINT64_MAX) return -1;
    if(send_message(b,++seq,1,first,n,resp,sizeof resp,&rn,&st)) return -1;
    b->service_seq=seq;
    size_t sent=take;
    while(st==1) {
        if(sent>=input_len) return -1;
        take=input_len-sent; if(take>SVC_PAGE) take=SVC_PAGE;
        if(seq==UINT64_MAX||send_message(b,++seq,2,(const unsigned char *)input+sent,take,resp,sizeof resp,&rn,&st)) return -1;
        b->service_seq=seq;
        sent+=take;
    }
    if(st==2) { *error=(unsigned char *)malloc(rn?rn:1); if(!*error)return -1; memcpy(*error,resp,rn); *error_len=rn; return 1; }
    if(st!=0) return -1;
    size_t eol=0; while(eol<rn&&resp[eol]!='\n')eol++;
    if(eol==rn||eol>8) return -1;
    size_t total=0; for(size_t i=0;i<eol;i++) { if(resp[i]<'0'||resp[i]>'9'||total>(SVC_ANS_MAX-(resp[i]-'0'))/10)return -1; total=total*10+(resp[i]-'0'); }
    if(total>SVC_ANS_MAX) return -1;
    unsigned char *out=(unsigned char *)malloc(total?total:1); if(!out)return -1;
    size_t have=rn-eol-1; if(have>total) { free(out); return -1; }
    if(have)memcpy(out,resp+eol+1,have);
    while(have<total) {
        if(seq==UINT64_MAX||send_message(b,++seq,3,NULL,0,resp,sizeof resp,&rn,&st)||st!=0||!rn||rn>total-have) { free(out); return -1; }
        b->service_seq=seq;
        memcpy(out+have,resp,rn); have+=rn;
    }
    *result=out; *result_len=total; return 0;
}
static int service_function(rxvml_context *ctx,const rxvml_address_function_request_spans *req,
                            rxvml_address_function_response_spans *res,void *userdata) {
    (void)ctx;
    crx_bank *b=(crx_bank *)userdata;
    if(!req||!res) return -1;
    res->struct_size=sizeof *res;
    if(!b->service_available) {
        res->rc=1;res->has_result=0;res->condition_name="ERROR";
        res->diagnostic.data="MI service channel is not available for this invocation";
        res->diagnostic.length=strlen(res->diagnostic.data);return 0;
    }
    if(req->argc!=1||!req->function_name||!req->args) return -1;
    unsigned char *out=NULL,*err=NULL; size_t outn=0,errn=0;
    int rc=exchange(b,req->function_name,strlen(req->function_name),req->args[0].data,req->args[0].length,&out,&outn,&err,&errn);
    if(rc<0) { free(out);free(err);return -1; }
    if(rc>0) { res->rc=1;res->has_result=0;res->condition_name="ERROR";res->diagnostic.data=(const char *)err;res->diagnostic.length=errn;res->release=(void(*)(void *))free;res->release_userdata=err;return 0; }
    res->rc=0;res->has_result=1;res->result.data=(const char *)out;res->result.length=outn;res->release=(void(*)(void *))free;res->release_userdata=out;return 0;
}
int crx_service_register(rxvml_context *ctx,crx_bank *b) {
    unsigned char h[64];
    memcpy(h,b->down+SVC_HEADER,sizeof h);
    b->service_available=seq_load(b->down+SVC_HEADER)==0 && rd(h+8,8)==b->generation &&
        rd(h+16,8)==b->invocation && rd(h+24,4)==0 && rd(h+28,4)==0 && zeroes(h+32,32);
    /* Ordinary cREXX jobs have no service marker and need no ADDRESS library. */
    if(!b->service_available) return 0;
    return rxvml_address_register_callback_environment_spans(ctx,"UMISERVICE","crexx-umi-service",NULL,service_function,b);
}
