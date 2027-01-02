#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
struct person { char name[12]; int age; }; static int by_age(const void *a, const void *b) { const struct person *p = a, *q = b; return (p->age > q->age) - (p->age < q->age); } static int by_name(const void *a, const void *b) { return strcmp(((const struct person *)a)->name, ((const struct person *)b)->name); } static int strp(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); } static void swap(void *a, void *b, size_t n) { char *p = a, *q = b; while (n--) { char t = *p; *p++ = *q; *q++ = t; } } static void rev(void *base, size_t n, size_t w) { char *lo = base, *hi = lo + (n - 1) * w; while (lo < hi) { swap(lo, hi, w); lo += w; hi -= w; } }
int main(void) { struct person p[] = { {"Zoe", 30}, {"Adam", 41}, {"Mia", 7} }; qsort(p, 3, sizeof *p, by_age); for (int i = 0; i < 3; i++) printf("%s ", p[i].name); qsort(p, 3, sizeof p[0], by_name); rev(p, 3, sizeof *p); for (int i = 0; i < 3; i++) printf("%s%d ", p[i].name, p[i].age); printf("\n"); char *w[] = {"pear", "fig", "apple"}; qsort(w, 3, sizeof(char *), strp); printf("%s %s\n", w[0], w[2]); struct person key = {"Mia"}, *f = bsearch(&key, (qsort(p, 3, sizeof *p, by_name), p), 3, sizeof *p, by_name); printf("%d\n", f ? f->age : -1); return 0; }
