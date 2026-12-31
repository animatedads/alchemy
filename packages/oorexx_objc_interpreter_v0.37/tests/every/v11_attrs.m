#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
static void done(int *p) { printf("cleanup %d\n", *p); } __attribute__((constructor)) static void early(void) { puts("early"); } __attribute__((destructor)) static void late(void) { puts("late"); } __attribute__((unused, noinline)) static int f(int a) { __attribute__((cleanup(done))) int x = a; if (a > 1) return a; { int y __attribute__((cleanup(done))) = 50; } x++; return x; }
struct __attribute__((packed)) P { char c; int n; }; struct A { char c; } __attribute__((aligned(8))); [[maybe_unused]] static int zz; static void bye(void) { puts("atexit"); }

int main(void) { atexit(bye); printf("%d %d\n", f(1), f(2)); printf("%zu %zu\n", sizeof(struct P), sizeof(struct A)); return 0; }
