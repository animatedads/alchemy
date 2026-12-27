/* simavr_one.c CHIP FILE - single instructions on simavr.  A line of FILE: case, pc, words, 32 registers, SREG, SP, RAMPZ, EIND,
 * address:bytes of memory; then the state that oorexx_asm_machine found.  Compared: registers, SREG, SP, PC, clocks, that memory.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <simavr/sim_avr.h>
#include <simavr/sim_core.h>
static int hex(const char*s,uint8_t*o){int n=0;while(s[0]>' '&&s[1]>' '){unsigned v;sscanf(s,"%2x",&v);o[n++]=v;s+=2;}return n;}
int main(int c,char**v){
  avr_t*a=avr_make_mcu_by_name(v[1]); avr_init(a); a->log=0; FILE*f=fopen(v[2],"r"); static char l[4096]; long n=0,bad=0,off=0;
  while(fgets(l,sizeof l,f)){
    char name[64],w[32],r[80],m[140],r2[80],m2[140]; unsigned pc,sreg,sp,rz,ei,at,pc2,sreg2,sp2,rz2,cy2;
    if(sscanf(l,"%63s %x %31s %79s %x %x %x %x %x %139s %x %79s %x %x %x %x %139s",name,&pc,w,r,&sreg,&sp,&rz,&ei,&at,m,&pc2,r2,&sreg2,&sp2,&rz2,&cy2,m2)!=17){printf("cannot read: %s",l);return 2;}
    uint8_t b[80],b2[80]; int k=hex(w,b); memset(a->flash,0,0x2000); memcpy(a->flash+pc,b,k); a->codeend=a->flashend;
    for(int i=0;i<64;i++)a->flash[at+i]=0x35*i+7;
    hex(r,a->data); int mk=hex(m,b); memcpy(a->data+at,b,mk);
    for(int i=0;i<8;i++)a->sreg[i]=sreg>>i&1; a->data[0x5f]=sreg; a->data[0x5d]=sp; a->data[0x5e]=sp>>8;
    if(a->rampz)a->data[a->rampz]=rz; if(a->eind)a->data[a->eind]=ei;
    a->interrupt_state=0; a->state=cpu_Running; a->pc=pc; avr_cycle_count_t t=a->cycle; a->run_cycle_limit=1; a->run_cycle_count=1;
    avr_flashaddr_t np=avr_run_one(a); unsigned s=0; for(int i=0;i<8;i++)s|=(a->sreg[i]&1)<<i;
    /* the cycle counter gets the first clock in the run loop, not in avr_run_one, for some versions */
    unsigned cy=a->cycle-t; unsigned spn=a->data[0x5d]|a->data[0x5e]<<8; hex(r2,b); hex(m2,b2); int e=0; n++;
    if(np!=pc2){e|=1;} if(memcmp(a->data,b,32))e|=2; if(s!=sreg2)e|=4; if(spn!=sp2)e|=8; if(memcmp(a->data+at,b2,mk))e|=16;
    if(a->rampz&&a->data[a->rampz]!=rz2)e|=32;
    if(cy!=cy2){off++; if(off<6)printf("%s clocks: here %u, simavr %u\n",name,cy2,cy);}
    if(e){bad++; if(bad<12){printf("%s %s:%s%s%s%s%s%s pc %x/%x sreg %02x/%02x sp %x/%x\n  before %s\n  here   %s\n  simavr ",name,w,e&1?" PC":"",e&2?" registers":"",e&4?" SREG":"",e&8?" SP":"",e&16?" memory":"",e&32?" RAMPZ":"",pc2,np,sreg2,s,sp2,spn,r,r2);
      for(int i=0;i<32;i++)printf("%02X",a->data[i]); puts("");}}
  }
  printf("%ld instructions on simavr's %s, %ld differ, %ld with other clocks\n",n,v[1],bad,off); return bad>0;
}
