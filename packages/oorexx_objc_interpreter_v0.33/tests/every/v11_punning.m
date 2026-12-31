#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int main(void) { uint32_t u = 0x11223344; unsigned char *b = (unsigned char *)&u; printf("%02x %02x\n", b[0], b[3]); b[1] = 0xff; printf("%x\n", u); float f = 1.5f; uint32_t i; memcpy(&i, &f, 4); printf("%08x\n", i); double d = -2.0; const unsigned char *x = (const unsigned char *)&d; for (size_t k = 0; k < sizeof d; k++) printf("%02x", x[k]); printf("\n");
 struct { char c; int n; short s; } s; memset(&s, 0, sizeof s); s.c = 'A'; s.n = 258; s.s = -1; unsigned char *y = (unsigned char *)&s; for (size_t k = 0; k < sizeof s; k++) printf("%02x", y[k]); printf("\n"); unsigned h = 5381; const char *raw = (const char *)&s; for (size_t k = 0; k < sizeof s; k++) h = h * 33 + (unsigned char)raw[k]; printf("%u\n", h); int one = 1; printf("%s\n", *(char *)&one ? "little" : "big"); return 0; }
