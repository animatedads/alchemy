#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
typedef enum : uint8_t { Lo = 1, Hi = 200 } E8; enum Big { Neg = -1, Max = INT_MAX }; typedef enum { F1 = 1 << 0, F2 = 1 << 1, FA = F1 | F2 } Fl; int main(void) { E8 e = Hi; printf("%d %zu\n", e, sizeof e); enum Big b = Neg; printf("%d %zu %d\n", b, sizeof b, b < 0); Fl f = F1; f |= F2; printf("%d\n", f == FA); f &= ~F1; printf("%d\n", f); enum { Q = sizeof(int) * 2 }; int z[Q]; printf("%zu\n", sizeof z); e = (E8)300; printf("%d\n", e); return 0; }
