#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#define LOG(fmt, ...) printf("[%s] " fmt "\n", __func__, ##__VA_ARGS__)
#define COUNT(...) (sizeof((int[]){__VA_ARGS__}) / sizeof(int))
int sum(int n, ...) { va_list a, b; va_start(a, n); va_copy(b, a); int s = 0; for (int i = 0; i < n; i++) s += va_arg(a, int); for (int i = 0; i < n; i++) s += va_arg(b, int); va_end(b); va_end(a); return s; }
void out(const char *f, ...) { char b[64]; va_list a; va_start(a, f); int n = vsnprintf(b, sizeof b, f, a); va_end(a); printf("%d:%s\n", n, b); } double mix(const char *k, ...) { va_list a; va_start(a, k); double t = 0; for (; *k; k++) switch (*k) { case 'i': t += va_arg(a, int); break; case 'd': t += va_arg(a, double); break; case 's': t += strlen(va_arg(a, char *)); break; case 'l': t += va_arg(a, long); } va_end(a); return t; }
int main(void) { printf("%d\n", sum(3, 1, 2, 3)); out("%s-%03d", "x", 7); printf("%g\n", mix("idsl", 1, 2.5, "four", 10L)); LOG("plain"); LOG("%d and %s", 5, "five"); printf("%zu\n", COUNT(1, 2, 3)); return 0; }
