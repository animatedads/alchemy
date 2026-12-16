/* Architecture Tom Dyer; bounded private heap for trusted interpreter calls. */
#include "arena.h"
typedef struct block { size_t size; struct block *prev,*next; size_t free; struct block *fp,*fn; } block;
_Static_assert(sizeof(block)%16==0,"alignment");
#define ALIGN 16u
static void take(umi_arena*a){while(__atomic_exchange_n(&a->lock,1,__ATOMIC_ACQUIRE)) __asm__ volatile("pause");}
static void drop(umi_arena*a){__atomic_store_n(&a->lock,0,__ATOMIC_RELEASE);}
static void push(umi_arena*a,block*b){b->fp=0;b->fn=a->free_head;if(b->fn)b->fn->fp=b;a->free_head=b;}
static void unlink_free(umi_arena*a,block*b){if(b->fp)b->fp->fn=b->fn;else a->free_head=b->fn;if(b->fn)b->fn->fp=b->fp;b->fp=b->fn=0;}
int umi_arena_init(umi_arena*a,void*p,size_t n){
 if(!a||!p||((uintptr_t)p%ALIGN)||n<sizeof(block)+ALIGN||n%ALIGN)return 0;
 *a=(umi_arena){.base=p,.capacity=n}; block*b=p; *b=(block){.size=n-sizeof(block),.free=1};push(a,b);return 1;
}
static size_t rounded(size_t n){if(!n)n=1;return n>SIZE_MAX-(ALIGN-1)?0:(n+ALIGN-1)&~(size_t)(ALIGN-1);}
static void split(umi_arena*a,block*b,size_t n){if(b->size-n<sizeof(block)+ALIGN)return;block*t=(void*)((unsigned char*)(b+1)+n);*t=(block){.size=b->size-n-sizeof(block),.prev=b,.next=b->next,.free=1};if(t->next)t->next->prev=t;b->next=t;b->size=n;push(a,t);}
static void merge(umi_arena*a,block*b){block*t=b->next;if(t&&t->free){unlink_free(a,t);b->size+=sizeof(block)+t->size;b->next=t->next;if(b->next)b->next->prev=b;}}
static void *alloc_locked(umi_arena*a,size_t n){if(n)for(block*b=a->free_head;b;b=b->fn)if(b->size>=n){unlink_free(a,b);split(a,b,n);b->free=0;a->used+=b->size;if(a->used>a->peak)a->peak=a->used;return b+1;}a->failures++;return 0;}
static void free_locked(umi_arena*a,block*b){a->used-=b->size;b->free=1;push(a,b);merge(a,b);if(b->prev&&b->prev->free)merge(a,b->prev);}
void *umi_alloc(void*ctx,size_t n){umi_arena*a=ctx;take(a);void*p=alloc_locked(a,rounded(n));drop(a);return p;}
void umi_free(void*ctx,void*p){if(!p)return;umi_arena*a=ctx;take(a);free_locked(a,(block*)p-1);drop(a);}
void *umi_calloc(void*ctx,size_t n,size_t s){if(s&&n>SIZE_MAX/s){umi_arena*a=ctx;take(a);a->failures++;drop(a);return 0;}size_t z=n*s;unsigned char*p=umi_alloc(ctx,z);if(p)for(size_t i=0;i<z;i++)p[i]=0;return p;}
void *umi_realloc(void*ctx,void*p,size_t n){if(!p)return umi_alloc(ctx,n);umi_arena*a=ctx;take(a);block*b=(block*)p-1;size_t r=rounded(n);if(r&&r<=b->size){size_t old=b->size;split(a,b,r);a->used-=old-b->size;if(b->next&&b->next->free)merge(a,b->next);drop(a);return p;}if(r&&b->next&&b->next->free&&b->size+sizeof(block)+b->next->size>=r){size_t old=b->size;merge(a,b);split(a,b,r);a->used+=b->size-old;if(a->used>a->peak)a->peak=a->used;drop(a);return p;}unsigned char*q=alloc_locked(a,r);if(q){for(size_t i=0;i<b->size;i++)q[i]=((unsigned char*)p)[i];free_locked(a,b);}drop(a);return q;}
/* Quiescent validation only; allocator clients must pass valid owned pointers. */
int umi_arena_check(const umi_arena*a){size_t total=0,used=0,free_count=0;const block*prev=0;for(const block*b=(const void*)a->base;b;b=b->next){if((const unsigned char*)b!=a->base+total||a->capacity-total<sizeof(block)||b->prev!=prev||b->size%ALIGN||b->size>a->capacity-total-sizeof(block)||b->free>1||(prev&&prev->free&&b->free))return 0;total+=sizeof(block)+b->size;if(!b->free){used+=b->size;if(b->fp||b->fn)return 0;}else free_count++;prev=b;}size_t listed=0;prev=0;for(const block*b=a->free_head;b;b=b->fn){if(++listed>free_count||(uintptr_t)b<(uintptr_t)a->base||(uintptr_t)b-(uintptr_t)a->base>a->capacity-sizeof(block)||!b->free||b->fp!=prev)return 0;prev=b;}return total==a->capacity&&used==a->used&&listed==free_count;}
