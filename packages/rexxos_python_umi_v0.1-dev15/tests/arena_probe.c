#include "arena.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#define N 128
static _Alignas(16) unsigned char backing[1024*1024];
static uint32_t seed=1;
static uint32_t random32(void){seed=seed*1664525u+1013904223u;return seed;}
int main(void){
 umi_arena a; assert(umi_arena_init(&a,backing,sizeof backing));
 void *p[N]={0}; size_t sizes[N]={0}; unsigned char tag[N]={0};
 for(unsigned step=0;step<50000;step++){
  unsigned i=random32()%N; size_t n=(random32()>>8)%16384+1;
  if(p[i]){for(size_t k=0;k<sizes[i];k++)assert(((unsigned char*)p[i])[k]==tag[i]);}
  unsigned op=(random32()>>16)%3;
  if(!p[i]){p[i]=umi_calloc(&a,n,1);if(p[i]){for(size_t k=0;k<n;k++)assert(((unsigned char*)p[i])[k]==0);sizes[i]=n;tag[i]=(unsigned char)random32();memset(p[i],tag[i],n);}}
  else if(op==0){umi_free(&a,p[i]);p[i]=0;sizes[i]=0;}
  else {void*q=umi_realloc(&a,p[i],n);if(q){for(size_t k=0;k<(n<sizes[i]?n:sizes[i]);k++)assert(((unsigned char*)q)[k]==tag[i]);p[i]=q;sizes[i]=n;memset(q,tag[i],n);}else {for(size_t k=0;k<sizes[i];k++)assert(((unsigned char*)p[i])[k]==tag[i]);}}
  assert(umi_arena_check(&a));
 }
 for(unsigned i=0;i<N;i++)umi_free(&a,p[i]);
 assert(a.used==0&&umi_arena_check(&a));assert(!umi_alloc(&a,SIZE_MAX));assert(!umi_calloc(&a,SIZE_MAX,2));
 void*q=umi_alloc(&a,sizeof backing-128);assert(q);assert(!umi_alloc(&a,256));umi_free(&a,q);assert(a.used==0&&umi_arena_check(&a));
 printf("PASS 50000 allocator transitions; coalescing, overflow, exhaustion, preservation; peak=%zu failures=%zu\n",a.peak,a.failures);
}
