/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: PyCounter */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/81Y23KjOBD9FZVeJqliPWAb37byNK9btfM+lSJCCJuNLLG6JHG5/O/bQmCw
YxJfZqb2DYS6+5zT3bRgi6kUL0zpQopEG2I0XmxxsS55knJJn+E2DLA2ylJjFeGJkBmDxWga
YCu0LUupDMsS9lYqpp0Xb9F95tyyNRPGP3olShRiCTc/HncBBndUFaUBU7zAfxU5mPxBOdEa
AbRcqjURlKG8eAMADN1l7GUeoG+c2Azu/i6tRvEgvr9fIGKMKlJrmA6cqQctVYAylhPLDSxn
BTUIXBdL4QANcIDXMrOcQejvm2/SCsMULNYsf2xx69ThDXBqdSGAaVJaVUrtDc1KCuQxP9VO
npAXFtggIxFB3zkR46HfVcVlYJX5IKnMNtWFkxE8cpIy7mCQtQugGc8HzZosYcVTgLuyip1A
qohXcAsJ5YnMc80MXswCzESWdJeGE7/GgYaQeDEO8P4S0mGIWrpt2yb4Pm76Tw1lD6KRBoPd
C+G23b4L9lwg+8occaFOo1/AJW65xKe47OOex8VD332YdZ9G9JQkhShMkvTl3e9zic85WdbF
VMNqbBswfq9ThCiyTprydUQ8JLioNvICKo247NSQw92utnIRGoZNCr3xY6O0c5MxKhWBLqkR
KQZd5npYWM7BAjJDXN9BMICBGqR3znOAKscBqvw+hPdOu0+SOL4oiaOdK6Sj7thiznJzupQy
p5oqliv3PN04QL+i7kZHkGct5NntdXcRwW6nvdvus3lda8WHFOctxXm3RdqY5/VJatflNT3i
7M7oD5Cktzmik80BFrd0hMNVd0O6eYiu7YF+tacf9cBhqRyMCJAYwrfV0qcKfnBF1GfTW1qU
aHdtZPWeVK2PG2puPD9UIRq2MkTD9w3yf2J/XvXrlXy9pvqd3enqb0v5lip2/qsqvrJ+P8xc
VIlTM2nPWF5IdxzyXOA81sDzdzX0flLPbPMqlTtDbXeOoi4yC0fUulceP2cSXsZkeLoV4W3v
j3E9JbYqgIqTwJN9p4Fgr51BRZtlYMtBB3zV+2R0xGLSycekM6KqcPu2+ilM2om0d/j+NV4N
woqq6HKua7vpyMrNNfxd1g74Tzv8p6cg9nGOd78f/HHyOseLaPaxvs2L4jyI0prSmutAHvdJ
Z2RF8wOQp4Xd7tqaz35GzUfhIaJh2OncsFvzWbfme9F9TmHaYfDjy/OXx0uPlqdYjI9YRB0W
0cHhEsw4o/WHs+ME78MPJt3zPu2FyNjbwYGzj19Xg9vD3Vxz0yNtuu/m4ScjOLeiAo+e1qQQ
fUNYATxwMGg/WN3u/XnaP+3O3oMBRfRGULzICdcsuHQGu0B358zf8DJlorhSRkurKPO+mj8+
/vRS/9pBrysGP1hANV2knP2JPAzkfgYhoMRTQp/rTYr9awvFXBXkBWe1VPCTxOivuZIwE0T2
tdwk1M+HQbmpPkPF0pKl2+ldj9oqgHGvNgk8VhleACSQT6/IMJ7A5jwi4ZRNGGXjeDTOw5CN
aUrHk2hEo3lOCWERpTROJ1nKZnQ4Ymk6GWbTOE7JaEhmqZNUlwwSg6NBiHf/AVUMQEz0EgAA
PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

#include <errno.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#if defined(__GNUC__) || defined(__clang__)
#define P42_UNUSED __attribute__((unused))
#else
#define P42_UNUSED
#endif
typedef struct { const char **data; size_t len; } p42_str_list;
static void p42_unresolved(const char *what) { printf("Plan42 unresolved C implementation: %s\n", what); fflush(stdout); exit(99); }
static inline void p42_abort(const char *msg) { fputs(msg ? msg : "Plan42 C runtime abort", stderr); fputc('\n', stderr); exit(42); }
static inline const char *p42_arg(int argc, char **argv, int idx, const char *fallback) { return (idx >= 0 && idx < argc && argv[idx]) ? argv[idx] : fallback; }
static inline long p42_parse_long(const char *s) { char *end = NULL; errno = 0; long v = strtol(s ? s : "0", &end, 10); if (errno || (end && *end)) p42_abort("invalid integer argument"); return v; }
static inline bool p42_streq(const char *a, const char *b) { return strcmp(a ? a : "", b ? b : "") == 0; }
static inline bool p42_str_in(const char *item, const char **items, size_t len) { for (size_t i = 0; i < len; i++) if (p42_streq(item, items[i])) return true; return false; }
static inline long p42_checked_add(long a, long b) {
#if defined(__GNUC__) || defined(__clang__)
    long r; if (__builtin_add_overflow(a, b, &r)) p42_abort("checked add overflow"); return r;
#else
    if ((b > 0 && a > LONG_MAX - b) || (b < 0 && a < LONG_MIN - b)) p42_abort("checked add overflow"); return a + b;
#endif
}
static inline long p42_checked_sub(long a, long b) {
#if defined(__GNUC__) || defined(__clang__)
    long r; if (__builtin_sub_overflow(a, b, &r)) p42_abort("checked sub overflow"); return r;
#else
    if ((b < 0 && a > LONG_MAX + b) || (b > 0 && a < LONG_MIN + b)) p42_abort("checked sub overflow"); return a - b;
#endif
}
static inline long p42_checked_mul(long a, long b) {
#if defined(__GNUC__) || defined(__clang__)
    long r; if (__builtin_mul_overflow(a, b, &r)) p42_abort("checked mul overflow"); return r;
#else
    if (a == 0 || b == 0) return 0; if (a == LONG_MIN && b == -1) p42_abort("checked mul overflow"); if (b == LONG_MIN && a == -1) p42_abort("checked mul overflow");
    if (a > 0) { if (b > 0) { if (a > LONG_MAX / b) p42_abort("checked mul overflow"); } else { if (b < LONG_MIN / a) p42_abort("checked mul overflow"); } }
    else { if (b > 0) { if (a < LONG_MIN / b) p42_abort("checked mul overflow"); } else { if (a != 0 && b < LONG_MAX / a) p42_abort("checked mul overflow"); } } return a * b;
#endif
}
static inline long p42_checked_div(long a, long b) { if (b == 0) p42_abort("division by zero"); return a / b; }
static inline long p42_checked_mod(long a, long b) { if (b == 0) p42_abort("modulo by zero"); return a % b; }
static inline void p42_puts_safe(const char *s) { fputs(s ? s : "", stdout); fputc('\n', stdout); }

static void p42_user_main(void);

static void p42_user_main(void) {
    p42_unresolved("new: no C form in this backend");
    const char * c = "";
    /* not reached: 6 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    p42_unresolved("top-level class: the C backend runs routines and constants only");
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
