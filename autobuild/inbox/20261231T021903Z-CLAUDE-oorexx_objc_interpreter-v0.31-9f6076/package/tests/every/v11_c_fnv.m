#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
static uint32_t fnv(const void *p, size_t n) { const uint8_t *b = p; uint32_t h = 2166136261u; while (n--) { h ^= *b++; h *= 16777619u; } return h; } typedef struct { int32_t x, y; } K; typedef struct { K k; int v; bool used; } Slot; static Slot tab[16];
static int *at(K k) { for (uint32_t i = fnv(&k, sizeof k) & 15;; i = (i + 1) & 15) { if (!tab[i].used) { tab[i].used = true; tab[i].k = k; return &tab[i].v; } if (memcmp(&tab[i].k, &k, sizeof k) == 0) return &tab[i].v; } }
int main(void) { printf("%08x %08x\n", fnv("hello", 5), fnv("", 0)); double d = 3.25; printf("%08x\n", fnv(&d, sizeof d)); for (int i = 0; i < 12; i++) *at((K){i % 4, i / 6}) += i; int s = 0; for (int i = 0; i < 16; i++) if (tab[i].used) s += tab[i].v * (tab[i].k.x + 1); printf("%d\n", s); return 0; }
