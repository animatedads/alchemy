/* program.c - a complete small program: output, exit code, data, recursion.  For elf.sh.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
static const char msg[]="hello from an ELF file\n"; static int count[300]; int table[3]={2,3,5};
__attribute__((noinline)) int fib(int n){return n<2?n:fib(n-1)+fib(n-2);}
int sum(void){int s=0;for(int i=0;i<300;i++)count[i]=i;for(int i=0;i<300;i++)s+=count[i]*table[i%3];return s;}
#if defined __x86_64__
static long sys(long n,long a,long b,long c){long r;__asm__ volatile("syscall":"=a"(r):"a"(n),"D"(a),"S"(b),"d"(c):"rcx","r11","memory");return r;}
#define W 1
#define X 60
#elif defined __riscv
static long sys(long n,long a,long b,long c){register long a7 __asm__("a7")=n,a0 __asm__("a0")=a,a1 __asm__("a1")=b,a2 __asm__("a2")=c;__asm__ volatile("ecall":"+r"(a0):"r"(a7),"r"(a1),"r"(a2):"memory");return a0;}
#define W 64
#define X 93
#elif defined __powerpc64__
static long sys(long n,long a,long b,long c){register long r0 __asm__("r0")=n,r3 __asm__("r3")=a,r4 __asm__("r4")=b,r5 __asm__("r5")=c;__asm__ volatile("sc":"+r"(r3):"r"(r0),"r"(r4),"r"(r5):"memory","cr0","r6","r7","r8","r9","r10","r11","r12","ctr","xer");return r3;}
#define W 4
#define X 1
#elif defined __arm__
static long sys(long n,long a,long b,long c){register long r7 __asm__("r7")=n,r0 __asm__("r0")=a,r1 __asm__("r1")=b,r2 __asm__("r2")=c;__asm__ volatile("swi 0":"+r"(r0):"r"(r7),"r"(r1),"r"(r2):"memory");return r0;}
#define W 4
#define X 1
#endif
#ifdef W
void _start(void){sys(W,1,(long)msg,23);sys(X,(fib(10)+sum())&127,0,0);for(;;);}
#else
int _start(void){return fib(10)+sum();}
#endif
