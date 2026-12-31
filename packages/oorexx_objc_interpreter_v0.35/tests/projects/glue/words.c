#include "tally.h"
#include <ctype.h>
#include <string.h>
#include <stdio.h>
extern int depth; int depth; int depth;
static void line(const char *k, long n, void *c) { long *best = c; if (n > *best) *best = n; }
static size_t next(const char **p, char *out, size_t room) { size_t n = 0; while (**p && !isalpha((unsigned char)**p)) ++*p; while (isalpha((unsigned char)**p)) { if (n + 1 < room) out[n++] = (char)tolower((unsigned char)**p); ++*p; } out[n] = '\0'; return n; }
int count_words(TallyRef t, const char *s) { char w[TallyMax + 1]; int n = 0; depth++; for (; next(&s, w, sizeof w); n++) TallyAdd(t, w, 1); shared_buffer[n % 8] += n; return n; }
long most(ConstTallyRef t) { long b = 0; TallyEach(t, line, &b); return b; }
const char *label(long n) { return tally_labels[n > 2 ? 2 : n]; }
