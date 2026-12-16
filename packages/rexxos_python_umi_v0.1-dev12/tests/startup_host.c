/* Hosted fixture only. The actual startup and bank adapter do not perform
 * this file I/O. One interpreter/process and one invocation. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "python_startup.h"
#include "python_bank.h"
#define H 0x1000u
#define E 0x2000u
#define A 0x5000u
#define B 0x200000u
static void put(unsigned char*p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=(unsigned char)(v>>(8*i));}
static uint64_t get(const unsigned char*p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=(uint64_t)p[i]<<(8*i);return v;}
int main(int argc,char **argv){
    if(argc!=3)return 2;
    unsigned char *down=calloc(1,PYUMI_BANK_SIZE),*up=calloc(1,PYUMI_BANK_SIZE);
    if(!down||!up)return 2;
    FILE *in=fopen(argv[1],"rb");
    if(!in)return 2;
    size_t n=fread(down+B,1,PYUMI_PAYLOAD_CAP,in);
    if(ferror(in)||fgetc(in)!=EOF||fclose(in)||n<49)return 2;
    uint64_t gen=get(down+B+8,8),inv=get(down+B+16,8);
    memcpy(down,"UMIBNK01",8);put(down+8,gen,8);put(down+16,PYUMI_BANK_SIZE,8);put(down+24,1,8);
    pyumi_bank bank={0};void* handler=pyumi_native_start();
    if(!handler){pyumi_startup_stats st;pyumi_native_stats(&st);fprintf(stderr,"START REFUSED phase=%u peak=%zu valid=%u\n",st.phase,st.peak,st.arena_valid);return 4;}
    if(pyumi_bank_ready(&bank,down,up,PYUMI_BANK_SIZE)!=1)return 5;
    if(pyumi_bank_execute(&bank,handler)!=0)return 5;
    memcpy(down+E,"UMIWIRE1",8);put(down+E+8,n,4);
    put(down+H+8,gen,8);put(down+H+16,inv,8);put(down+H+24,16,4);put(down+H,inv,8);
    int run=pyumi_bank_execute(&bank,handler);
    if(run!=1){fprintf(stderr,"BANK REFUSED\n");if(!pyumi_native_stop(handler))return 8;fprintf(stderr,"REFUSAL STOP PASS\n");return 6;}
    if(pyumi_bank_ack(&bank)!=0)return 7;
    put(down+A,inv,8);if(pyumi_bank_ack(&bank)!=1)return 7;
    if(!pyumi_native_stop(handler))return 8;
    pyumi_startup_stats st;pyumi_native_stats(&st);
    fprintf(stderr,"START/STOP PASS capacity=%zu peak=%zu live=%zu failures=%zu phase=%u valid=%u\n",st.capacity,st.peak,st.live,st.failures,st.phase,st.arena_valid);
    if(pyumi_native_start()||pyumi_native_stop(handler))return 9;
    uint64_t len=get(up+E+8,4);
    if(memcmp(up+E,"UMIWIRE1",8)||get(up+H,8)!=inv||!len||len>PYUMI_PAYLOAD_CAP)return 10;
    FILE *out=fopen(argv[2],"wb");
    if(!out||fwrite(up+B,1,(size_t)len,out)!=len||fclose(out))return 11;
    free(up);free(down);return 0;
}
