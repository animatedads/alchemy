#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
#define BIT(n) (1u << (n))
#define FIELD(v, hi, lo) (((v) >> (lo)) & (BIT((hi) - (lo) + 1) - 1))
enum flags { F_A = BIT(0), F_B = BIT(3), F_ALL = F_A | F_B }; typedef unsigned long word; enum { W = CHAR_BIT * sizeof(word) }; static void set(word *b, int i) { b[i / W] |= 1ul << i % W; } static int cnt(const word *b, int n) { int c = 0; for (int i = 0; i < n; i++) for (word w = b[i]; w; w &= w - 1) c++; return c; }
int main(void) { word b[3] = {0}; int k[] = {0, 63, 64, 130, 130}; for (int i = 0; i < 5; i++) set(b, k[i]); printf("%d %lx %lx\n", cnt(b, 3), b[0], b[2]); printf("%x %d\n", FIELD(0xABCDEFu, 15, 8), W); enum flags f = F_ALL & ~F_A; printf("%d %d\n", f, !!(f & F_B)); uint8_t r = 0xB1; r = (r & 0xF0) >> 4 | (r & 0x0F) << 4; r = (r & 0xCC) >> 2 | (r & 0x33) << 2; r = (r & 0xAA) >> 1 | (r & 0x55) << 1; printf("%x\n", r); int8_t c = (int8_t)0x80; printf("%d %d %u\n", c >> 3, (uint8_t)c >> 3, (unsigned)c); printf("%d\n", (int)((uint32_t)-5 % 3)); return 0; }
