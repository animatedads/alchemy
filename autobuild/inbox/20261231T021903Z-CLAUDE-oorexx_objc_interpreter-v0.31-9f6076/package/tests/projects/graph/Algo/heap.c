#include "Heap.h"
#include <stdlib.h>
#include <assert.h>
#define SWAP(a, b) do { __typeof__(a) t_ = (a); (a) = (b); (b) = t_; } while (0)
heap *heap_new(size_t room) { heap *h = malloc(sizeof *h + room * sizeof h->at[0]); if (h) *h = (heap){ .room = room }; return h; }
bool heap_push(heap **p, double k, void *i) { heap *h = *p; if (h->n == h->room) { h = realloc(h, sizeof *h + (h->room * 2) * sizeof(struct slot)); if (!h) return false; h->room *= 2; *p = h; } size_t c = h->n++; h->at[c] = (struct slot){ k, i }; while (c && h->at[(c - 1) / 2].key > h->at[c].key) { SWAP(h->at[c], h->at[(c - 1) / 2]); c = (c - 1) / 2; } return true; }
void *heap_pop(heap *h, double *k) { if (!h->n) return NULL; struct slot top = h->at[0]; h->at[0] = h->at[--h->n]; for (size_t c = 0, d; (d = 2 * c + 1) < h->n; c = d) { if (d + 1 < h->n && h->at[d + 1].key < h->at[d].key) d++; if (h->at[c].key <= h->at[d].key) break; SWAP(h->at[c], h->at[d]); } if (k) *k = top.key; assert(top.item); return top.item; }
