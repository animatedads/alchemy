/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: RegressionCallInIf */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/5VRy2rDMBD8FaFendCWnnwrOQVy6rWYotjrZEFaqXqEBON/70p1Eoe2hJ6k
3R3NzI4G2UFoPbqIlmQt32DnIQQuatEqrQUc3dQQSAE7ENiL1lKH+YUwKURBNgowGMVDgder
181mKStpbJc03LCumHNN656nZFla1u+D3NruVC7WMdhDTJ4YcFA68etBauhjPkmZzHbkWUEe
lJfjdDdJc9vjbl+gpacxglf6SvU8jmNTnXk6m7ZsbyLwNkWkXDrllfmIJ5ftDSxXS6SYlcok
e+ZmM1Yz5zmRuVXld9+7TVp047mZipxwdj1JXyydl4LP+zu98FKVBB2g6OUP+BtcFBdIC+xr
0SvUFym24FK8WsP8RXEP9F9Wp0L4yTqL3Siku6HTb6GTLDzBQcvjp+WjHL8A+TAnAcACAAA=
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
static void p42_user_main(long n);

static void double_(long x) {
    p42_unresolved("return value: C routines are void in this backend");
}

static void p42_user_main(long n) {
    p42_unresolved("call inside an expression: C routines are void in this backend (double)");
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    long arg_n = p42_parse_long(p42_arg(argc, argv, 1, "0"));
    p42_user_main(arg_n);
    return 0;
}
