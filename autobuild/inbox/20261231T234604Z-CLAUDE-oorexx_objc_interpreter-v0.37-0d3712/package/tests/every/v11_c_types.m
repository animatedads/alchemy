#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
#define SHOW(x) printf("%s=%s ", #x, _Generic((x), char: "char", signed char: "schar", unsigned char: "uchar", short: "short", int: "int", unsigned: "uint", long: "long", unsigned long: "ulong", float: "float", double: "double", char *: "str", int *: "pint", void *: "pvoid", default: "?"))
#define TYPE_MAX(t) ((t)-1 > 0 ? (t)-1 : (t)((1ULL << (sizeof(t) * 8 - 1)) - 1))
int main(void) { char c = 1; short s = 2; unsigned u = 3; long l = 4; float f = 5; int a[3]; SHOW(c); SHOW(c + c); SHOW(s << 1); SHOW(u - 1); SHOW(l * u); SHOW(f * 2); SHOW(f * 2.0); SHOW(a); SHOW(&a[1]); SHOW((void *)a); SHOW("s"); SHOW('x'); SHOW(1 ? c : s); SHOW(1 ? 1 : 2.0); SHOW(~c); SHOW(!l); SHOW(sizeof c); SHOW(0x80000000); SHOW(2147483648); printf("\n%lld %llu %d\n", (long long)TYPE_MAX(int), (unsigned long long)TYPE_MAX(uint16_t), (int)TYPE_MAX(signed char)); printf("%zu %zu %zu\n", sizeof(1 ? c : s), sizeof(a + 0), sizeof a[0]++); printf("%d\n", a[0] = sizeof(int[sizeof(short)])); return 0; }
