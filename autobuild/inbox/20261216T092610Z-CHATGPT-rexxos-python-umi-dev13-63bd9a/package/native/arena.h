#ifndef UMI_ARENA_H
#define UMI_ARENA_H
#include <stddef.h>
#include <stdint.h>
typedef struct { unsigned char *base; size_t capacity, used, peak, failures; unsigned lock; void *free_head; } umi_arena;
int umi_arena_init(umi_arena *,void *,size_t);
void *umi_alloc(void *,size_t);
void *umi_calloc(void *,size_t,size_t);
void *umi_realloc(void *,void *,size_t);
void umi_free(void *,void *);
int umi_arena_check(const umi_arena *);
#endif
