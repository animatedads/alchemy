/* native_x86.c - the processor itself as witness for the x86-64 module.
 * Reads cases written by random_x86.rex, single-steps each instruction on the real CPU (trap flag)
 * and compares registers, defined flags, RIP and every byte of the scratch memory.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   gcc -O1 -o native_x86 native_x86.c   */
#define _GNU_SOURCE
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <ucontext.h>
#define SCRATCH 0x100000000ull
#define SIZE 0x4000
#define CODE 0x200000000ull
typedef unsigned long long u64;
static const int G[16]={REG_RAX,REG_RCX,REG_RDX,REG_RBX,REG_RSP,REG_RBP,REG_RSI,REG_RDI,REG_R8,REG_R9,REG_R10,REG_R11,REG_R12,REG_R13,REG_R14,REG_R15};
static const char*N[16]={"RAX","RCX","RDX","RBX","RSP","RBP","RSI","RDI","R8","R9","R10","R11","R12","R13","R14","R15"};
static int vec; static u64 xi[33],xo[33]; static struct _fpstate fkeep;
static u64 in[16],out[16],inflags,outflags,outrip; static int got,phase,steps; static ucontext_t home;
static void h(int s,siginfo_t*i,void*v){ ucontext_t*u=v; greg_t*g=u->uc_mcontext.gregs;
  if(phase==0){ home.uc_mcontext=u->uc_mcontext; static struct _libc_fpstate f; (void)f;
    for(int k=0;k<16;k++)g[G[k]]=in[k]; g[REG_RIP]=CODE; g[REG_EFL]=0x202|0x100|inflags; phase=1; fkeep=*(struct _fpstate*)u->uc_mcontext.fpregs;
    if(vec){ struct _libc_fpstate*q=u->uc_mcontext.fpregs; for(int k=0;k<16;k++){ memcpy(&q->_xmm[k],&xi[2*k+1],8); memcpy((char*)&q->_xmm[k]+8,&xi[2*k],8);} q->mxcsr=xi[32]; } steps=0; return; }
  if(s==SIGTRAP && (u64)g[REG_RIP]==CODE && ++steps<100000) return;      /* REP: next iteration */
  for(int k=0;k<16;k++)out[k]=g[G[k]]; outflags=g[REG_EFL]; outrip=g[REG_RIP]; got=s;
  if(vec){ struct _libc_fpstate*q=u->uc_mcontext.fpregs; for(int k=0;k<16;k++){ memcpy(&xo[2*k+1],&q->_xmm[k],8); memcpy(&xo[2*k],(char*)&q->_xmm[k]+8,8);} xo[32]=q->mxcsr; memcpy(q,&fkeep,416); }
  greg_t keep[NGREG]; memcpy(keep,home.uc_mcontext.gregs,sizeof keep);
  for(int k=0;k<NGREG;k++) if(k!=REG_CSGSFS) g[k]=keep[k];
  phase=2; }
static unsigned hx(const char*p){unsigned v;sscanf(p,"%2x",&v);return v;}
int main(int c,char**v){
  unsigned char*m=mmap((void*)SCRATCH,SIZE,3,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED,-1,0),*code=mmap((void*)CODE,4096,7,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED,-1,0);
  static unsigned char want[SIZE],init[SIZE]; for(int i=0;i<SIZE;i++)init[i]=(i*167+(i>>5)*13+7)&255;
  stack_t ss={.ss_sp=malloc(1<<16),.ss_size=1<<16}; sigaltstack(&ss,0);
  struct sigaction a={.sa_sigaction=h,.sa_flags=SA_SIGINFO|SA_ONSTACK|SA_NODEFER}; int sg[]={SIGTRAP,SIGFPE,SIGSEGV,SIGILL,SIGBUS,SIGUSR1}; for(int i=0;i<6;i++)sigaction(sg[i],&a,0);
  static char line[1<<20]; int n=0,bad=0,ref=0; FILE*f=fopen(v[1],"r"); if(!f)return 2;
  /* text \t code \t 16 regs \t flags \t verdict \t 16 regs \t known \t flags \t mask \t rip \t writes */
  while(fgets(line,sizeof line,f)){ char*p[14]={0}; int k=0; char*s=strtok(line,"\t\n"); while(s&&k<14){p[k++]=s;s=strtok(0,"\t\n");} n++;
    memcpy(m,init,SIZE); memcpy(want,init,SIZE); memset(code,0xCC,64); for(int i=0;p[1][2*i];i++)code[i]=hx(p[1]+2*i);
    char*q=p[2]; for(int i=0;i<16;i++)in[i]=strtoull(q,&q,16); inflags=strtoull(p[3],&q,16); vec=*q==' '; if(vec)for(int i=0;i<33;i++)xi[i]=strtoull(q,&q,16);
    phase=0; raise(SIGUSR1); __asm__ volatile(""::: "memory");
    const char*sig=got==SIGTRAP?"OK":got==SIGFPE?"DIVIDE":got==SIGSEGV||got==SIGBUS?"SEGV":got==SIGILL?"ILL":"OTHER";
    if(strcmp(p[4],"OK")){ ref++; if(strcmp(p[4],sig)&&strcmp(p[4],"SKIP")){bad++;printf("%s: ours %s, processor %s\n",p[0],p[4],sig);} continue; }
    if(got!=SIGTRAP){bad++;printf("%s: ours OK, processor %s\n",p[0],sig);continue;}
    int b=0; q=p[5]; char*kq=p[6];
    for(int i=0;i<16;i++){u64 w=strtoull(q,&q,16),kn=strtoull(kq,&kq,16); if((w^out[i])&kn){if(!b)printf("%s:",p[0]);printf(" %s %llx, processor %llx;",N[i],w,out[i]);b=1;}}
    u64 wf=strtoull(p[7],0,16),mk=strtoull(p[8],0,16),wr=strtoull(p[9],0,16);
    if((wf^outflags)&mk){if(!b)printf("%s:",p[0]);printf(" flags %llx, processor %llx, of %llx;",wf,outflags&mk,mk);b=1;}
    if(wr!=outrip){if(!b)printf("%s:",p[0]);printf(" rip %llx, processor %llx;",wr,outrip);b=1;}
    if(k>10){ q=p[10]; while(*q&&*q!='-'){ char*e; u64 ad=strtoull(q,&e,16); e++; while(*e&&*e!=','){want[ad-SCRATCH]=hx(e);ad++;e+=2;} q=*e?e+1:e; } }
    if(memcmp(want,m,SIZE)){int i=0;while(want[i]==m[i])i++;if(!b)printf("%s:",p[0]);printf(" memory +%x is %02x, processor %02x;",i,want[i],m[i]);b=1;}
    if(vec&&p[11]){ q=p[11]; char*z=p[12]; for(int i=0;i<33;i++){u64 w=strtoull(q,&q,16),kn=i<32?strtoull(z,&z,16):~0ull; if((w^xo[i])&kn){if(!b)printf("%s:",p[0]); if(i<32)printf(" XMM%d.%s %llx, processor %llx, was %llx;",i/2,i&1?"low":"high",w,xo[i],xi[i]); else printf(" MXCSR %llx, processor %llx, was %llx;",w,xo[i],xi[i]); b=1;}} }
    if(b){puts("");bad++;} }
  printf("%d instructions on this processor, %d refused by both or skipped, %d differences\n",n,ref,bad); return bad!=0; }
