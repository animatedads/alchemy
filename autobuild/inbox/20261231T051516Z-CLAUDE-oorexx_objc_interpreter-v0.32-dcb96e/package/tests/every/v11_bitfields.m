#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
struct F { unsigned a : 3; signed b : 4; unsigned : 0; unsigned c : 9; bool d : 1; }; int main(void) { struct F f = {.a = 7, .b = -3, .c = 300, .d = 1}; f.a++; f.b -= 6; printf("%u %d %u %d %zu\n", f.a, f.b, f.c, f.d, sizeof f); f.c = 1000; printf("%u\n", f.c); f.a = 5; printf("%d\n", f.a - 6 < 0); struct { uint8_t x : 4, y : 4; } g = {15, 1}; printf("%d %d %zu\n", g.x, g.y, sizeof g); return 0; }
