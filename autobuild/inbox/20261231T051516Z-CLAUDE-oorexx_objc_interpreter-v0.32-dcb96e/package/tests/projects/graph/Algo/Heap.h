#include <stdbool.h>
#include <stddef.h>
typedef struct heap { size_t n, room; int (*less)(const void *, const void *); struct slot { double key; void *item; } at[]; } heap;
heap *heap_new(size_t room); bool heap_push(heap **h, double key, void *item); void *heap_pop(heap *h, double *key);
