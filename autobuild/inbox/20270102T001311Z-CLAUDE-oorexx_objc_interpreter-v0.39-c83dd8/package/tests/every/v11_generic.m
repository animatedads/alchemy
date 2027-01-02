#include <stdio.h>
#include <assert.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#define kind(x) _Generic((x), int: "int", long: "long", double: "double", char *: "string", const char *: "const string", float: "float", unsigned: "unsigned", default: "other")
_Static_assert(sizeof(int) == 4, "int"); static_assert(sizeof(long) == 8, "long");
int main(void) { const char *c = "x"; char b[3] = "ab"; short s = 1; printf("%s %s %s %s %s %s %s %s %s\n", kind(1), kind(1L), kind(1.0), kind(b), kind(c), kind(1.0f), kind(1u), kind(s), kind('a')); printf("%s %s\n", kind(s + s), kind((char)1)); printf("%zu %zu %zu\n", _Alignof(int), _Alignof(double), _Alignof(char)); _Alignas(16) char q[3]; printf("%d\n", (int)((uintptr_t)q % 16)); return 0; }
