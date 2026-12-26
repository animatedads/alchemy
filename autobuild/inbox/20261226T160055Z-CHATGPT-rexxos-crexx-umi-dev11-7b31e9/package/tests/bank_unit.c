/* In-memory adapter tests using the real hosted RXVML core and linked module. */
#include "bank.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#define H 0x1000u
#define E 0x2000u
#define A 0x5000u
#define B 0x200000u
#define CHECK(x) do{if(!(x)){fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x);exit(1);}checks++;}while(0)
static unsigned checks;
static unsigned char *d,*u,*program;
static size_t plen;
static void put(unsigned char*p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=(unsigned char)(v>>(8*i));}
static uint64_t get(const unsigned char*p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
static void reset(crx_bank*s,int hold){
    memset(d,0,64);memset(d+H,0,64);memset(d+E,0,16);memset(d+A,0,8);
    memset(u,0,64);memset(u+H,0,64);memset(u+E,0,16);memset(s,0,sizeof *s);
    memcpy(d,"UMIBNK01",8);put(d+8,17,8);put(d+16,CRX_BANK_SIZE,8);put(d+24,hold,8);
}
static void request(const char*desc,int64_t a,int64_t b,int argc){
    unsigned char*p=d+B;size_t sl=strlen(desc),al=16+sl+8*argc,n=49+plen+al;
    memset(p,0,n);memcpy(p,"UMIIN001",8);put(p+8,17,8);put(p+16,99,8);
    put(p+32,plen,4);put(p+36,al,4);memcpy(p+48,program,plen);
    p+=48+plen;memcpy(p,"CRXARG01",8);put(p+8,sl,4);put(p+12,argc,4);
    memcpy(p+16,desc,sl);put(p+16+sl,(uint64_t)a,8);
    if(argc==2)put(p+24+sl,(uint64_t)b,8);
    d[B+n-1]=0xa5;memcpy(d+E,"UMIWIRE1",8);put(d+E+8,n,4);
    put(d+H+8,17,8);put(d+H+16,99,8);put(d+H+24,16,4);put(d+H,99,8);
}
int main(int argc,char**argv){
    CHECK(argc==2);FILE*f=fopen(argv[1],"rb");CHECK(f);
    CHECK(!fseek(f,0,SEEK_END));long size=ftell(f);CHECK(size>0);rewind(f);
    plen=(size_t)size;program=malloc(plen);CHECK(program);CHECK(fread(program,1,plen,f)==plen);fclose(f);
    d=calloc(1,CRX_BANK_SIZE);u=calloc(1,CRX_BANK_SIZE);CHECK(d&&u);
    crx_bank s;
    reset(&s,1);CHECK(crx_bank_ready(&s,d,d,CRX_BANK_SIZE)==-1);
    reset(&s,1);CHECK(crx_bank_ready(&s,d,u,CRX_BANK_SIZE)==1);
    CHECK(!memcmp(u,"UMIBRD01",8)&&get(u+16,8)==1);CHECK(crx_bank_execute(&s)==0);
    request("rxsig1|umitask.multiply|.int|a=.int,b=.int",-8,6,2);
    CHECK(crx_bank_execute(&s)==1);CHECK(get(u+H,8)==99);
    CHECK(!memcmp(u+B,"UMIOUT01",8)&&get(u+B+24,4)==0&&get(u+B+32,4)==16);
    CHECK(!memcmp(u+B+64,"CRXRES01",8)&&(int64_t)get(u+B+72,8)==-48);
    CHECK(crx_bank_ack(&s)==0);put(d+A,99,8);CHECK(crx_bank_ack(&s)==1);
    CHECK(crx_bank_execute(&s)==-1);
    reset(&s,1);CHECK(crx_bank_ready(&s,d,u,CRX_BANK_SIZE)==1);
    request("rxsig1|umitask.missing|.int|input=.int",1,0,1);
    CHECK(crx_bank_execute(&s)==1);CHECK(get(u+B+24,4)==1&&get(u+B+32,4)==0);
    put(d+A,100,8);CHECK(crx_bank_ack(&s)==-1);
    reset(&s,0);CHECK(crx_bank_ready(&s,d,u,CRX_BANK_SIZE)==1);
    request("rxsig1|umitask.twice|.int|input=.string",1,0,1);
    CHECK(crx_bank_execute(&s)==-1&&get(u+H,8)==0);
    reset(&s,0);CHECK(crx_bank_ready(&s,d,u,CRX_BANK_SIZE)==1);
    request("rxsig1|umitask.twice|.int|input=.int",21,0,1);
    put(d+H+8,18,8);CHECK(crx_bank_execute(&s)==-1&&get(u+H,8)==0);
    reset(&s,0);CHECK(crx_bank_ready(&s,d,u,CRX_BANK_SIZE)==1);
    request("rxsig1|umitask.twice|.int|input=.int",21,0,1);
    CHECK(crx_bank_execute(&s)==1);CHECK((int64_t)get(u+B+72,8)==42);CHECK(crx_bank_ack(&s)==1);
    free(d);free(u);free(program);printf("PASS %u adapter checks\n",checks);return 0;
}
