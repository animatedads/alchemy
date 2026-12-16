/* Architecture Tom Dyer. Native Expat commissioning runtime, not general libc. */
#include <stddef.h>
#include <stdint.h>
#include <stdarg.h>
#include <limits.h>
#include "arena.h"
static _Alignas(16) unsigned char memory[4*1024*1024];
static umi_arena arena;
static _Alignas(16) unsigned char tls[64];
static int error;
void *stderr=(void*)1;
static void debug(char c){__asm__ volatile("outb %0,$0xe9"::"a"(c));}
__attribute__((noreturn)) static void fault(char c){debug(c);__asm__ volatile("outl %0,$0xf4"::"a"(0x19):"memory");for(;;)__asm__ volatile("cli; hlt");}
int expat_runtime_init(const unsigned char seed[16]){
 uint64_t guard=0;for(unsigned i=0;i<8;i++)guard|=(uint64_t)seed[i]<<(8*i);
 if(!guard)return 0;
 for(unsigned i=0;i<8;i++)tls[40+i]=seed[i];
 uintptr_t p=(uintptr_t)tls;__asm__ volatile("wrmsr"::"c"(0xc0000100u),"a"((uint32_t)p),"d"((uint32_t)(p>>32)):"memory");
 uint64_t cr0;__asm__ volatile("mov %%cr0,%0":"=r"(cr0));cr0&=~UINT64_C(12);cr0|=2;__asm__ volatile("mov %0,%%cr0"::"r"(cr0):"memory");
 unsigned mxcsr=0x1f80;__asm__ volatile("fninit; ldmxcsr %0"::"m"(mxcsr):"memory");
 return umi_arena_init(&arena,memory,sizeof memory);
}
size_t expat_peak(void){return arena.peak;}
int expat_clean(void){return arena.used==0&&umi_arena_check(&arena);}
void *malloc(size_t n){return umi_alloc(&arena,n);}
void *realloc(void*p,size_t n){if(!n){umi_free(&arena,p);return 0;}return umi_realloc(&arena,p,n);}
void free(void*p){umi_free(&arena,p);}
void *memcpy(void*d,const void*s,size_t n){unsigned char*a=d;const unsigned char*b=s;for(size_t i=0;i<n;i++)a[i]=b[i];return d;}
void *memmove(void*d,const void*s,size_t n){unsigned char*a=d;const unsigned char*b=s;if((uintptr_t)a>(uintptr_t)b){while(n){n--;a[n]=b[n];}}else for(size_t i=0;i<n;i++)a[i]=b[i];return d;}
void *memset(void*d,int c,size_t n){unsigned char*a=d;for(size_t i=0;i<n;i++)a[i]=(unsigned char)c;return d;}
int memcmp(const void*a,const void*b,size_t n){const unsigned char*x=a,*y=b;for(size_t i=0;i<n;i++)if(x[i]!=y[i])return (int)x[i]-y[i];return 0;}
size_t strlen(const char*s){size_t n=0;while(s[n])n++;return n;}
int strcmp(const char*a,const char*b){while(*a&&*a==*b){a++;b++;}return (unsigned char)*a-(unsigned char)*b;}
int *__errno_location(void){return &error;}
/* Deliberately empty environment, no host filesystem or OS entropy. */
char *getenv(const char*s){(void)s;return 0;}
int open(const char*p,int f,...){(void)p;(void)f;error=38;return -1;}
long read(int f,void*p,size_t n){(void)f;(void)p;(void)n;error=38;return -1;}
int close(int f){(void)f;error=38;return -1;}
long getrandom(void*p,size_t n,unsigned flags){(void)p;(void)n;(void)flags;error=38;return -1;}
int getentropy(void*p,size_t n){(void)p;(void)n;error=38;return -1;}
uint32_t arc4random(void){fault('R');}
void arc4random_buf(void*p,size_t n){(void)p;(void)n;fault('R');}
/* No fake success for unsupported library debug output or assertion paths. */
int __fprintf_chk(void*f,int flag,const char*fmt,...){(void)f;(void)flag;(void)fmt;fault('F');}
int fputs(const char*s,void*f){(void)s;(void)f;fault('F');}
size_t fwrite(const void*p,size_t s,size_t n,void*f){(void)p;(void)s;(void)n;(void)f;fault('F');}
void __stack_chk_fail(void){fault('S');}
void __assert_fail(const char*a,const char*f,unsigned l,const char*fn){(void)a;(void)f;(void)l;(void)fn;fault('A');}
static int digit(unsigned char c){if(c>='0'&&c<='9')return c-'0';if(c>='a'&&c<='z')return c-'a'+10;if(c>='A'&&c<='Z')return c-'A'+10;return -1;}
unsigned long strtoul(const char*s,char**end,int base){const char*start=s;while(*s==' '||(*s>='\t'&&*s<='\r'))s++;int neg=*s=='-';if(*s=='-'||*s=='+')s++;if(base!=0&&(base<2||base>36)){error=22;if(end)*end=(char*)start;return 0;}if((base==0||base==16)&&s[0]=='0'&&(s[1]=='x'||s[1]=='X')&&digit(s[2])>=0&&digit(s[2])<16){s+=2;base=16;}if(!base)base=*s=='0'?8:10;const char*first=s;unsigned long v=0;int overflow=0,d;while((d=digit(*s))>=0&&d<base){if(v>(ULONG_MAX-(unsigned)d)/(unsigned)base)overflow=1;else v=v*(unsigned)base+(unsigned)d;s++;}if(end)*end=(char*)(s==first?start:s);if(overflow){error=34;return ULONG_MAX;}return neg?0-v:v;}
