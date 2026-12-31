#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
static int open_(int k) { printf("open%d ", k); return k == 3 ? -1 : k; } static void close_(int k) { printf("close%d ", k); } static int work(int last) { int a = -1, b = -1, c = -1, rc = -1; if ((a = open_(1)) < 0) goto out; if ((b = open_(2)) < 0) goto out_a; if ((c = open_(last)) < 0) goto out_b; rc = a + b + c; close_(c); out_b: close_(b); out_a: close_(a); out: printf("-> %d\n", rc); return rc; }
static void freep(void *p) { void **q = p; printf("free(%s) ", *(char **)q); free(*q); }
#define autofree __attribute__((cleanup(freep)))
static size_t twice(const char *s) { autofree char *d = malloc(2 * strlen(s) + 1); strcpy(d, s); strcat(d, s); return strlen(d); } int main(void) { work(4); work(3); printf("%zu\n", twice("ab")); return 0; }
