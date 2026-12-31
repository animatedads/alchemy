#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
struct sb { char *p; int n, cap; }; static void addf(struct sb *s, const char *f, ...) __attribute__((format(printf, 2, 3))); static void addf(struct sb *s, const char *f, ...) { va_list a, b; va_start(a, f); va_copy(b, a); int k = vsnprintf(NULL, 0, f, a); va_end(a); if (s->n + k + 1 > s->cap) { s->cap = (s->n + k + 1) * 2; s->p = realloc(s->p, s->cap); } vsnprintf(s->p + s->n, k + 1, f, b); va_end(b); s->n += k; }
static int split(char *s, char **out, int max) { int n = 0; for (char *t = strtok(s, ", "); t && n < max; t = strtok(NULL, ", ")) out[n++] = t; return n; } int main(void) { struct sb s = {0}; for (int i = 0; i < 5; i++) addf(&s, "%d%s", i * 11, i < 4 ? ", " : ""); printf("[%s] %d\n", s.p, s.n); char *w[8]; int n = split(s.p, w, 8), t = 0; while (n--) t += atoi(w[n]); printf("%d %s\n", t, w[2]); free(s.p); return 0; }
