/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v16_blocks_loops */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/8VVUU/CMBD+K02fiQGCPPCmhgeDEWP0yRhyrGVr6Hqzu6GG7L97nQMBmaJG
fdrt+t31u9537VIqnUfeZGTQyYG8suB6XdE56g8EiNPr4clIgFNsn40vb84vb4eCEiARoyBk
r0XMBBaUG6VDwMX4bCQyyHOGeSziRBiSLZmiKqzm/ItOfzK1GM3zSQjNec0hU5CDu6Wconqu
DAdpABMSWEZgxj9KRxa85t8F2IKXl69+a0j7Clb722XZ2sj13qjCInRkHOPL+1b4USGh1TMK
33p/s9p7AV6Wta0f2OtNnFAzhU65QpuZ3GJTOadew/xXNu41blxnzleZrYbF7xTf3eVQ2SwJ
EztGEfhY00Z31+3cIbDV/U0SoNQBLWAZhOp2667E94+0XlnNPKYfKbhOOUM/8eDioHrC5oB+
2aqohK6F0vRT5g+hzIObFVSF1FD303FrOFX3wYm6H53m3llfFf652g/hwrfXV2R/yJC0/3hI
9pa3OSC0MyDNF8PeI7L0ec3H65ofE8OvwXeU+kY4BbNmwi8NX+ZBrBl4SMNrch+geaYjXubX
TJYvKvsnC+oGAAA=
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
    long total = 0;
    long p42_step_0 = 1;
    if (p42_step_0 == 0) p42_abort("for_range step must not be zero");
    for (long i = 0; (p42_step_0 > 0) ? (i < (6)) : (i > (6)); i = p42_checked_add(i, p42_step_0)) {
        p42_unresolved("block: no C form in this backend");
        /* not reached: 1 more statement(s) of this block are not written */
    }
    printf("%ld\n", total);
    long n = 0;
    while ((n < 5)) {
        n = p42_checked_add(n, 1);
        p42_unresolved("block: no C form in this backend");
    }
    printf("%ld\n", total);
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
