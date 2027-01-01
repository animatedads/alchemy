/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v15_loops */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/81WTW/bMAz9K4JOGxAMTdZcsuNWYAWKdocVOwxFoESMo1SWPIlOVwT676Nc
x/1yZCddgJ7MiNSj+PgYacMl+LlTBSpr+IT/0MKcjtjw03jCri9/nl8wBI+ezWBhHTAVTSvv
2YcTVgjvwbO7JRiGS2Bza6SKMEx5hq4ERiYYdPcfv7BvV9Nf388vzmo4sUBwhDZgwkj29Yoy
XV6fscwSINoKLgbyAc+tLDXQydbD8VRbW3haNJZOzSe/NzwepjKMyGPULXltQYaEuRYO6Oda
6JJcm4d1rSiz0I/rJyEMnuBUQVSZygzFoHAZYI3bAGlYYPy+zLkWjofaFlLSslPZEnfnHoYQ
bgY8MtcXN0Poxo01PbhKg0rzWCH8LVwXuC2xKLEKr8PyI/GZJ/jMj8RnfjCfn7v5zPvxafbm
c9iPUJMg1ByJ0FZcjd2w44ZPaad3S0UD3kKp6UepOlCi9Xa0WPmOoXKVaIp6U1NeJacWoTLk
TvSrNSX86c44avqlFhX1O+rdcrmr5mdcJ+puPW/Yt7I+SjxNK5EK89U3kWuWLHALT9dnLuKB
EPJCC4zRGxHYZhYS2l69TdsewBxJ2jX0rk4/zZxo9HbXDqGPGvbo5ndSrfvvbbb6ctYirdUL
aYWEqleJOlf/+6+1D34fYT+OLL2w2mh7N9Q3F3Gvd83e47pKjOsrlR4yrdTE7RtAqAbOkVuZ
OG6FcCKPr9WbGOoLmJObHtg8/AM8z9sffQsAAA==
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
    long k = 0;
    while (!((k >= 0))) {
        k = p42_checked_add(k, 1);
    }
    printf("%ld\n", k);
    long m = 0;
    while (!((m >= 3))) {
        m = p42_checked_add(m, 1);
    }
    printf("%ld\n", m);
    long n = 10;
    p42_unresolved("do_while: no C form in this backend");
    /* not reached: 9 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
