/* compiled64.c - C that needs 64-bit instructions: rotates, high products, counts, byte order, signed division.
 * Compiled by clang for powerpc64 and run by the chip, against the answer of this processor.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
typedef unsigned long long u64; typedef long long s64; typedef unsigned int u32;
static u64 rnd(u64*s){*s^=*s<<13;*s^=*s>>7;*s^=*s<<17;return *s;}
__attribute__((noinline)) static u64 rotl(u64 v,unsigned n){n&=63;return n?(v<<n)|(v>>(64-n)):v;}
__attribute__((noinline)) static u64 high(u64 a,u64 b){return (u64)(((unsigned __int128)a*b)>>64);}
__attribute__((noinline)) static s64 highs(s64 a,s64 b){return (s64)(((__int128)a*b)>>64);}
__attribute__((noinline)) static s64 quot(s64 a,s64 b){return b==0||(a==(s64)(1ull<<63)&&b==-1)?7:a/b+a%b;}
__attribute__((noinline)) static u64 mix(u64 a,u64 b,unsigned k){return (a>>(k&63))^(u64)((s64)b>>(k%61))^(a<<(k%59));}
struct pair{u64 a;int b;short c;signed char d;u64 e[3];};
__attribute__((noinline)) static s64 fields(struct pair*p,int n){s64 t=0;for(int i=0;i<n;i++){p[i].e[i%3]+=p[i].a;t+=p[i].b*(s64)p[i].c-p[i].d+(s64)p[i].e[(i+1)%3];}return t;}
int entry(void){
  volatile u64 seed=0x9E3779B97F4A7C15ull; u64 s=seed,h=0; struct pair p[5];
  for(int i=0;i<64;i++){u64 a=rnd(&s),b=rnd(&s);
    h=rotl(h,i)+high(a,b); h^=(u64)highs((s64)a,(s64)b); h+=(u64)quot((s64)a,(s64)(b>>(i%40)));
    h^=mix(a,b,i*7); h+=__builtin_popcountll(a)+__builtin_clzll(a|1)*3+__builtin_ctzll(b|(1ull<<63))*5; h^=__builtin_bswap64(b);
    h+=(u32)a%((u32)b|1); h-=(s64)(int)a/((int)(b|1)); }
  for(int i=0;i<5;i++){p[i].a=rnd(&s);p[i].b=(int)rnd(&s);p[i].c=(short)rnd(&s);p[i].d=(signed char)rnd(&s);for(int k=0;k<3;k++)p[i].e[k]=rnd(&s);}
  h^=(u64)fields(p,5);
  return (int)(h^(h>>32)); }
#ifdef NATIVE
#include <stdio.h>
int main(void){printf("%d\n",entry());}
#endif
