/* unicorn_chip.c riscv|ch32|arm|thumb CASEFILE - QEMU (through Unicorn) as witness for the RISC-V and ARM modules.
 * Reads cases written by random_chip.rex and compares registers, defined flags, PC and the scratch memory.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <unicorn/unicorn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define SCRATCH 0x20000000u
#define SIZE 0x4000
#define CODE 0x10000000u
static unsigned hx(const char*p){unsigned v;sscanf(p,"%2x",&v);return v;}
static int trap; static void on(uc_engine*u,uint32_t n,void*d){trap=1;uc_emu_stop(u);}
int main(int c,char**v){ uc_engine*u; uc_hook k1; int e16=!strcmp(v[1],"ch32"),rv=e16||!strcmp(v[1],"riscv"),th=!strcmp(v[1],"thumb"),N=e16?16:rv?32:15,R[32];
  if(uc_open(rv?UC_ARCH_RISCV:UC_ARCH_ARM,rv?UC_MODE_RISCV32:th?UC_MODE_THUMB:UC_MODE_ARM,&u))return 2;
  if(!rv)uc_ctl_set_cpu_model(u,UC_CPU_ARM_926);
  for(int i=0;i<N;i++)R[i]=rv?UC_RISCV_REG_X0+i:i<13?UC_ARM_REG_R0+i:i==13?UC_ARM_REG_SP:UC_ARM_REG_LR;
  uc_mem_map(u,CODE,0x1000,7); uc_mem_map(u,SCRATCH,SIZE,7); uc_hook_add(u,&k1,UC_HOOK_INTR,on,0,1,0);
  static unsigned char want[SIZE],init[SIZE],m[SIZE],code[64]; for(int i=0;i<SIZE;i++)init[i]=(i*167+(i>>5)*13+7)&255;
  static char line[1<<20]; int n=0,bad=0,ref=0; FILE*f=fopen(v[2],"r"); if(!f)return 2;
  while(fgets(line,sizeof line,f)){ char*p[12]; int k=0; char*s=strtok(line,"\t\n"); while(s&&k<12){p[k++]=s;s=strtok(0,"\t\n");} n++;
    if(strcmp(p[4],"OK")){ref++;continue;}
    memset(code,0,64); int len=strlen(p[1])/2; for(int i=0;i<len;i++)code[i]=hx(p[1]+2*i);
    uc_mem_write(u,CODE,code,64); uc_mem_write(u,SCRATCH,init,SIZE); memcpy(want,init,SIZE); uc_ctl_remove_cache(u,CODE,CODE+64);
    uint32_t in[32],out[32],cpsr=strtoul(p[3],0,16)|0x10|(th?0x20:0),pc; char*q=p[2]; for(int i=0;i<N;i++)in[i]=strtoul(q,&q,16);
    if(!rv)uc_reg_write(u,UC_ARM_REG_CPSR,&cpsr);
    for(int i=0;i<N;i++)uc_reg_write(u,R[i],&in[i]);
    trap=0; uc_err e=uc_emu_start(u,CODE+th,0xfffffffe,0,1);
    for(int i=0;i<N;i++)uc_reg_read(u,R[i],&out[i]); uc_reg_read(u,rv?UC_RISCV_REG_PC:UC_ARM_REG_PC,&pc); if(!rv)uc_reg_read(u,UC_ARM_REG_CPSR,&cpsr);
    int b=0; char*kq=p[6]; q=p[5]; uint32_t wr=strtoul(p[9],0,16);
    if((e&&e!=UC_ERR_FETCH_UNMAPPED&&e!=UC_ERR_INSN_INVALID)||trap){printf("%s: ours OK, QEMU error %d trap %d\n",p[0],e,trap);bad++;continue;}
    for(int i=0;i<N;i++){uint32_t w=strtoul(q,&q,16),kn=strtoul(kq,&kq,16); if((w^out[i])&kn){if(!b)printf("%s:",p[0]);printf(" r%d %x, QEMU %x;",i,w,out[i]);b=1;}}
    uint32_t wf=strtoul(p[7],0,16),mk=strtoul(p[8],0,16);
    if(!rv&&((wf^cpsr)&mk)){if(!b)printf("%s:",p[0]);printf(" flags %x, QEMU %x, of %x;",wf,cpsr&mk,mk);b=1;}
    if(wr!=(pc&~1u)){if(!b)printf("%s:",p[0]);printf(" pc %x, QEMU %x;",wr,pc);b=1;}
    q=p[10]; while(*q&&*q!='-'){ char*x; uint32_t ad=strtoul(q,&x,16); x++; while(*x&&*x!=','){want[ad-SCRATCH]=hx(x);ad++;x+=2;} q=*x?x+1:x; }
    uc_mem_read(u,SCRATCH,m,SIZE);
    if(memcmp(want,m,SIZE)){int i=0;while(want[i]==m[i])i++;if(!b)printf("%s:",p[0]);printf(" memory +%x is %02x, QEMU %02x;",i,want[i],m[i]);b=1;}
    if(b){printf("   in %s flags %s\n",p[2],p[3]);bad++;} }
  printf("%d %s instructions on QEMU, %d refused here, %d differences\n",n,v[1],ref,bad); return bad!=0; }
