/* Architecture Tom Dyer. Native C allocation API over the interpreter arena. */
#include <stddef.h>
#include <errno.h>
#include "memory_abi.h"
static umi_arena *bound;
int pyumi_bind_memory_abi(umi_arena *a){
    if(bound||!a||!a->base||!umi_arena_check(a))return 0;
    bound=a;return 1;
}
static void *checked(void*p){if(!p)errno=ENOMEM;return p;}
void *malloc(size_t n){return checked(bound?umi_alloc(bound,n):0);}
void *calloc(size_t n,size_t s){return checked(bound?umi_calloc(bound,n,s):0);}
void free(void*p){if(!p)return;if(!bound)__builtin_trap();umi_free(bound,p);}
void *realloc(void*p,size_t n){
    if(!p)return malloc(n);
    if(!bound)__builtin_trap();
    if(!n){free(p);return 0;}
    return checked(umi_realloc(bound,p,n));
}
