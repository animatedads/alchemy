/* unicorn_m3.c FILE - QEMU's Cortex-M3 (through Unicorn) as witness.  A line of FILE: name, number of instructions, code, 15 registers,
 * xPSR, 256 bytes of memory at 20000100; then what oorexx_asm_machine found: registers, xPSR flags, PC, memory.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <unicorn/unicorn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define RAM 0x20000000u
#define AT 0x20000100u
#define CODE 0x08001000u
static int hex(const char*s,unsigned char*o){int n=0;while(s[0]>' '&&s[1]>' '){unsigned v;sscanf(s,"%2x",&v);o[n++]=v;s+=2;}return n;}
static uint32_t w32(const char*s,int i){char t[9];memcpy(t,s+8*i,8);t[8]=0;return strtoul(t,0,16);}
int main(int c,char**v){ uc_engine*u; if(uc_open(UC_ARCH_ARM,UC_MODE_THUMB|UC_MODE_MCLASS,&u))return 2; uc_ctl_set_cpu_model(u,UC_CPU_ARM_CORTEX_M3);
  int R[15]; for(int i=0;i<13;i++)R[i]=UC_ARM_REG_R0+i; R[13]=UC_ARM_REG_SP; R[14]=UC_ARM_REG_LR;
  uc_mem_map(u,0x08000000,0x10000,7); uc_mem_map(u,RAM,0x5000,7); static char l[4096]; long n=0,bad=0; FILE*f=fopen(v[1],"r");
  while(fgets(l,sizeof l,f)){ char name[64],code[40],r[200],m[600],r2[200],m2[600]; int k; unsigned psr,psr2,pc2;
    if(sscanf(l,"%63s %d %39s %199s %x %599s %199s %x %x %599s",name,&k,code,r,&psr,m,r2,&psr2,&pc2,m2)!=10){printf("cannot read %s",l);return 2;}
    unsigned char b[300],got[300]; memset(b,0,32); hex(code,b); for(int i=strlen(code)/2;i<32;i+=2){b[i]=0;b[i+1]=0xbf;} uc_mem_write(u,CODE,b,32); uc_ctl_remove_cache(u,CODE,CODE+32);
    hex(m,b); uc_mem_write(u,AT,b,256); uint32_t x=psr|0x01000000; uc_reg_write(u,UC_ARM_REG_XPSR,&x);
    for(int i=0;i<15;i++){uint32_t q=w32(r,i);uc_reg_write(u,R[i],&q);}
    (void)k; /* QEMU does not count IT */ uc_err e=uc_emu_start(u,CODE|1,0xfffffffe,0,1); uint32_t pc; uc_reg_read(u,UC_ARM_REG_PC,&pc); uc_reg_read(u,UC_ARM_REG_XPSR,&x); n++; int w=0; char why[400]=""; int p=0;
    for(int i=0;i<15;i++){uint32_t q,z=w32(r2,i);uc_reg_read(u,R[i],&q); if(q!=z){w=1;p+=snprintf(why+p,350-p," r%d %x, QEMU %x;",i,z,q);} if(p>300)break;}
    if((x^psr2)&0xF8000000){w=1;p+=snprintf(why+p,390-p," flags %02x, QEMU %02x;",psr2>>24,x>>24&0xF8);}
    if((pc&~1u)!=pc2){w=1;p+=snprintf(why+p,390-p," pc %x, QEMU %x;",pc2,pc);}
    hex(m2,b); uc_mem_read(u,AT,got,256); if(memcmp(b,got,256)){w=1; int i=0;while(b[i]==got[i])i++;p+=snprintf(why+p,390-p," memory +%x %02x, QEMU %02x;",i,b[i],got[i]);}
    if(e&&!w&&e!=UC_ERR_FETCH_UNMAPPED){w=1;p+=snprintf(why+p,390-p," QEMU error %d",e);}
    if(w){bad++; if(bad<25)printf("%s %s:%s\n",name,code,why);} }
  printf("%ld instructions on QEMU's Cortex-M3, %ld differ\n",n,bad); return bad>0; }
