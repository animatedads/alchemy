/* qemu_m68k.c - QEMU's MC68000 (through the Unicorn library) as witness for the 68000 module.
 * Reads cases written by random_m68k.rex, runs one instruction each, compares registers, defined
 * flags, PC and every byte of the scratch memory.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   gcc -o qemu_m68k qemu_m68k.c -lunicorn */
#include <unicorn/unicorn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define SCRATCH 0x20000
#define SIZE 0x4000
#define CODE 0x1000
static unsigned hx(const char*p){unsigned v;sscanf(p,"%2x",&v);return v;}
static int intr; static void onintr(uc_engine*u,uint32_t n,void*d){intr=n;uc_emu_stop(u);}
int main(int c,char**v){ uc_engine*u; uc_hook hk;
  if(uc_open(UC_ARCH_M68K,UC_MODE_BIG_ENDIAN,&u))return 2; uc_ctl_set_cpu_model(u,0); /* 0 is the MC68000: the names in the Unicorn 2.1.4 header are one off, MOVEM -(An) shows it */
  uc_mem_map(u,0,0x1000000,UC_PROT_ALL); uc_hook_add(u,&hk,UC_HOOK_INTR,onintr,0,1,0);
  static unsigned char want[SIZE],init[SIZE],m[SIZE]; for(int i=0;i<SIZE;i++)init[i]=(i*167+(i>>5)*13+7)&255;
  static char line[1<<20]; int n=0,bad=0,ref=0,known=0; FILE*f=fopen(v[1],"r"); if(!f)return 2;
  while(fgets(line,sizeof line,f)){ char*p[12]; int k=0; char*s=strtok(line,"\t\n"); while(s&&k<12){p[k++]=s;s=strtok(0,"\t\n");} n++;
    if(!strcmp(p[1],"4E77")){ref++;continue;}   /* this QEMU does not know RTR; tests/test_machine.rex does */
    static unsigned char code[4096]; for(int i=0;i<4096;i+=2){code[i]=0x4e;code[i+1]=0x71;} for(int i=0;p[1][2*i];i++)code[i]=hx(p[1]+2*i);
    uc_mem_write(u,CODE,code,4096); uc_ctl_remove_cache(u,0,0x1000000); uc_mem_write(u,SCRATCH,init,SIZE); memcpy(want,init,SIZE);
    if(strcmp(p[4],"OK")&&strcmp(p[4],"TRAP")){ref++;continue;}
    uint32_t in[16],out[16]; char*q=p[2]; for(int i=0;i<16;i++)in[i]=strtoul(q,&q,16); uint32_t fl=strtoul(p[3],0,16),sr,pc=CODE;
    uc_reg_write(u,UC_M68K_REG_SR,&fl);
    for(int i=0;i<16;i++)uc_reg_write(u,i<8?UC_M68K_REG_D0+i:UC_M68K_REG_A0+i-8,&in[i]);
    /* QEMU keeps flags lazily; MOVE SR,$30000 where the program goes next makes it work them out */
    uint32_t next=strcmp(p[4],"OK")?0:strtoul(p[9],0,16); int look=next&&!(next>=SCRATCH-16&&next<SCRATCH+SIZE); unsigned char mv[6]={0x40,0xf9,0,3,0,0};
    if(look) uc_mem_write(u,next,mv,6);
    /* QEMU does not drop the top 8 address bits on a return, the chip has only 24 lines */
    if(!strcmp(p[1],"4E75")){uint32_t t=in[15]; want[t-SCRATCH]=0; uc_mem_write(u,t,&want[t-SCRATCH],1);}
    intr=0; uc_err e=uc_emu_start(u,CODE,0xfffffe,0,1+look);
    if(!strcmp(p[4],"TRAP")){ref++;if(!intr&&!e){bad++;printf("%s: ours traps, QEMU does not\n",p[0]);}continue;}
    if(e||intr){bad++;printf("%s: ours OK, QEMU error %d trap %d\n",p[0],e,intr);continue;}
    for(int i=0;i<16;i++)uc_reg_read(u,i<8?UC_M68K_REG_D0+i:UC_M68K_REG_A0+i-8,&out[i]);
    uc_reg_read(u,UC_M68K_REG_PC,&pc); unsigned char z[4]={0}; if(look){pc-=6; uc_mem_read(u,0x30000,z,2); uc_mem_write(u,0x30000,"\xff\xff",2);} sr=z[0]<<8|z[1];
    int b=0; q=p[5];
    for(int i=0;i<16;i++){uint32_t w=strtoul(q,&q,16); if(w!=out[i]){if(!b)printf("%s:",p[0]);printf(" %c%d %x, QEMU %x;",i<8?'D':'A',i&7,w,out[i]);b=1;}}
    uint32_t wf=strtoul(p[7],0,16),mk=strtoul(p[8],0,16)&~((code[0]==0xE1&&code[1]>=0xC0)?2u:0u),wr=strtoul(p[9],0,16);
    if(look&&((wf^sr)&mk)){if(!b)printf("%s:",p[0]);printf(" flags %x, QEMU %x, of %x (D regs in %s, flags in %x);",wf,sr&mk,mk,p[2],fl);b=1;}
    if(wr!=(pc&0xffffff)){if(!b)printf("%s:",p[0]);printf(" pc %x, QEMU %x;",wr,pc);b=1;}
    q=p[10]; while(*q&&*q!='-'){ char*x; uint32_t ad=strtoul(q,&x,16); x++; while(*x&&*x!=','){want[ad-SCRATCH]=hx(x);ad++;x+=2;} q=*x?x+1:x; }
    uc_mem_read(u,SCRATCH,m,SIZE);
    if(memcmp(want,m,SIZE)){int i=0;while(want[i]==m[i])i++;if(!b)printf("%s:",p[0]);printf(" memory +%x is %02x, QEMU %02x;",i,want[i],m[i]);b=1;}
    /* Known defect of this QEMU: for ASL ASR LSL LSR of a memory word it takes "logical" from bit 3 of
       the operation word, which in that form is part of the address mode.  Those cases are counted apart.
       It also never sets V for ASL of a memory word (the rule is only: did the top bit change), so that
       one flag is not compared there. */
    unsigned op=code[0]<<8|code[1]; if((op&0xFCC0)==0xE0C0 && !!(op&8)!=!!(op&0x200)){ known+=b; if(b)puts(" [QEMU defect: memory shift]"); continue; }
    if(b){puts("");bad++;} }
  printf("%d instructions on QEMU's MC68000, %d refused, %d in the known QEMU memory-shift defect, %d differences\n",n,ref,known,bad); return bad!=0; }
