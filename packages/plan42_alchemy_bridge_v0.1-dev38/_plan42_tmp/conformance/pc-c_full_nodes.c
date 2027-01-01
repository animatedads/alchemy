/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: FullNodesRegina */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/6VWwY4aMQz9FZQzqkrb00p73K564YDa0wohz8Qw6WaSaZKhIDT/3jgkMLAz
bNge0ODE9rOfHScHVmveSmQP7Hsr5VxztAvcCAVsyhRJ7OHlwBTUpPK8eHr6+WP+7Pd04+VS
K+u84PYNbVtnvLAF2XrpcFSRwqEBOaLEKpRSs66bHlih+T6A4a4xZC9x7egbwXcJdQuGdfF/
3ZJrIzaVG4cUyp0hv3TJ1qBrjWLdcpoguG4Lz0Xa160TisQGDNQr8mYJZRd9dnGHOPKL3s/R
5aqHe5FZhFEJgWMpweBIpHnpzAJ5I5xdF6xPnS9eCa7PXjLOKdzkhp+UJn36wCfmPbFNe8VN
yiAHXOqNKCeNQYtmi5xd+/WV8FHxfk5gNnawBiGyZcoFZOinWPlTRyQA/HNnt30L7YbS4uo/
Mi2MfkU1lGaQxZrdPEA5QOLxRkGTw8idGGwnOI4CHV13A9Guja4zifuczNfarAyoDbWSddhk
2s+6YyxZyl+7aciFUrtg8vQnEePbwhsMNVjixmE9RE9O51xWpDhTGAv8obr6eB7fP6tvwh6o
nlDjoFLYHp8vjK6Pwv9KtuwXEqGs2IlrwqS80vQdHYtclBlz8Vqr0ZYOum7prP/VxpeLgWwq
CJPoTKdQHHe5fAY/lFLxu0cfHyr50e/AzEvAqYVKLSWWTui7CSZyA42Z0UMvOBYHU3YnqUkB
51nrdRWYPWlXqO5wol/Z0EUApraXZ+6eOVmDK6vhm6ABR7H6xcWv+cfvHI5raKW7iaD8E4oW
7vF7DCq+ZiiLEOLIA6UGod59nkTdMIT7L5Sw/uaRstWCBwjbYOnl2acZ6/4BZN47mhcKAAA=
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

static void double_(long x);
static void p42_user_main(const char * name);

static P42_UNUSED const const char * GREETING = "hello";

static void double_(long x) {
    p42_unresolved("return value: C routines are void in this backend");
}

static void p42_user_main(const char * name) {
    long n = 21;
    p42_unresolved("concat outside output: C strings are not built in this backend");
    /* not reached: 8 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    const char *arg_name = p42_arg(argc, argv, 1, "");
    p42_user_main(arg_name);
    return 0;
}
