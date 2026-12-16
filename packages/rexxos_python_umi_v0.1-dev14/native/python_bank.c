/* This source is shared by the hosted stable-C-ABI witness and the eventual
 * native CPython guest. No stdio, malloc, fd, Linux or QEMU launcher here. */
#define Py_LIMITED_API 0x030C0000
#include <Python.h>
#include "python_bank.h"

#define H 0x1000u
#define E 0x2000u
#define A 0x5000u
#define B 0x200000u
enum {IDLE, WAITING, COMPLETE, RETIRED, FAULT};
static int fail(pyumi_bank *s){s->state=FAULT;return -1;}
static uint64_t get(const unsigned char *p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
static void put(unsigned char *p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=(unsigned char)(v>>(8*i));}
static int eq(const unsigned char*p,const char *v,unsigned n){for(unsigned i=0;i<n;i++)if(p[i]!=(unsigned char)v[i])return 0;return 1;}
static int zero(const unsigned char*p,unsigned n){for(unsigned i=0;i<n;i++)if(p[i])return 0;return 1;}
static void copy(unsigned char*d,const unsigned char*s,size_t n){for(size_t i=0;i<n;i++)d[i]=s[i];}
static uint64_t acquire(const unsigned char*p){return __atomic_load_n((const uint64_t*)p,__ATOMIC_ACQUIRE);}
static void publish(unsigned char*p,uint64_t v){__atomic_store_n((uint64_t*)p,v,__ATOMIC_RELEASE);}
static int independent(const void *a,size_t an,const void *b,size_t bn){
    uintptr_t x=(uintptr_t)a,y=(uintptr_t)b;
    return x&&y&&an<=UINTPTR_MAX-x&&bn<=UINTPTR_MAX-y&&(x+an<=y||y+bn<=x);
}
int pyumi_bank_ready(pyumi_bank *s,const void *down,void *up,size_t size){
    if(!s)return -1;
    if(s->state!=IDLE)return fail(s);
    if(size!=PYUMI_BANK_SIZE||((uintptr_t)down&7)||((uintptr_t)up&7)||
       !independent(down,size,up,size)||!independent(s,sizeof *s,down,size)||!independent(s,sizeof *s,up,size))return fail(s);
    const unsigned char*d=down;unsigned char*u=up;
    uint64_t gen=get(d+8,8),hold=get(d+24,8);
    if(!eq(d,"UMIBNK01",8)||!gen||get(d+16,8)!=size||hold>1||!zero(d+32,32)||
       acquire(d+A)||acquire(d+H)||!zero(u,64)||!zero(u+H,64)||!zero(u+E,16))return fail(s);
    s->down=d;s->up=u;s->generation=gen;s->hold=(unsigned)hold;s->state=WAITING;
    copy(u,(const unsigned char*)"UMIBRD01",8);put(u+8,gen,8);
    publish(u+16,1);return 1;
}
/* Verify structural arithmetic of the private response before exposing UP.
 * The common parent still independently treats all returned bytes as hostile. */
static int response_valid(const unsigned char*p,size_t n,uint64_t gen,uint64_t inv){
    if(n<64||n>PYUMI_PAYLOAD_CAP||!eq(p,"UMIOUT01",8)||get(p+8,8)!=gen||get(p+16,8)!=inv)return 0;
    uint64_t status=get(p+24,4),rc=get(p+28,4),result=get(p+32,4),count=get(p+36,4),out=get(p+40,4),err=get(p+44,4);
    if(status>1||rc||count>64||out>65536||err>65536||(status&&(result||count)))return 0;
    uint64_t off=64+result+out+err,last=0;
    if(off>n)return 0;
    for(uint64_t i=0;i<count;i++){
        if(n-off<16)return 0;
        uint64_t index=get(p+off,4),present=get(p+off+4,4),len=get(p+off+8,4);
        if(index>=64||(i&&index<=last)||present>1||(!present&&len)||get(p+off+12,4)||len>n-off-16)return 0;
        last=index;off+=16+len;
    }
    return off==n;
}
int pyumi_bank_execute(pyumi_bank*s,void *handler){
    if(!s)return -1;
    if(s->state!=WAITING||!handler)return fail(s);
    const unsigned char*d=s->down;unsigned char*u=s->up;
    uint64_t inv=acquire(d+H);
    if(!inv)return 0;
    uint64_t n=get(d+E+8,4);
    if(get(d+H+8,8)!=s->generation||get(d+H+16,8)!=inv||get(d+H+24,4)!=16||
       !zero(d+H+28,36)||!eq(d+E,"UMIWIRE1",8)||!zero(d+E+12,4)||n<49||n>PYUMI_PAYLOAD_CAP||
       !eq(d+B,"UMIIN001",8)||get(d+B+8,8)!=s->generation||get(d+B+16,8)!=inv||d[B+n-1]!=0xa5||
       acquire(d+A))return fail(s);
    /* CPython copies the exact payload into private immutable bytes. Parent
       must not write the published request until the generation retires. */
    PyObject* frame=PyBytes_FromStringAndSize((const char*)d+B,(Py_ssize_t)n);
    if(!frame){PyErr_Clear();return fail(s);}
    PyObject* reply=PyObject_CallFunctionObjArgs((PyObject*)handler,frame,NULL);
    Py_DecRef(frame);
    if(!reply){PyErr_Clear();return fail(s);}
    char* raw=NULL;Py_ssize_t length=0;
    int ok=PyBytes_AsStringAndSize(reply,&raw,&length)==0&&length>=0&&
        response_valid((const unsigned char*)raw,(size_t)length,s->generation,inv);
    if(ok){
        copy(u+B,(const unsigned char*)raw,(size_t)length);
        copy(u+E,(const unsigned char*)"UMIWIRE1",8);put(u+E+8,(uint64_t)length,4);put(u+E+12,0,4);
        put(u+H+8,s->generation,8);put(u+H+16,inv,8);put(u+H+24,16,4);
        for(unsigned i=28;i<64;i++)u[H+i]=0;
        s->invocation=inv;s->state=COMPLETE;
        publish(u+H,inv);
    }
    Py_DecRef(reply);
    if(!ok){PyErr_Clear();return fail(s);}
    return 1;
}
int pyumi_bank_ack(pyumi_bank*s){
    if(!s)return -1;
    if(s->state!=COMPLETE)return fail(s);
    if(s->hold){
        uint64_t ack=acquire(s->down+A);
        if(!ack)return 0;
        if(ack!=s->invocation)return fail(s);
    }
    s->state=RETIRED;return 1;
}
