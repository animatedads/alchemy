/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: HelloMathRegina */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/5VTwU7DMAz9lSjnMWDiNIkTQsABhIAbmpCbeG20NAlJOm2a+u843TIKrAMO
U5b4vWf72d1wiUF45aKyhk/5cw1as0cN5mLCnLelh5o1ASWLloXaLvAkYogsVsiuNISgBHvC
1Yqd0lEqA6wAsUAjx3zEaysbjaR6i1rbe4jVFkMhYykvn75uuIE6QW6erq9f7h5uKGYd3YU1
IdJlCbpJ8SpJ8Ha04YWV646JK+f5dMM1zmM6d0qrLLEET4Tt/7rR9OxVWXXQ7k2riB70Z5JJ
m+EeY+MNb2ejrCptU1AvOW6bqEy6OiCHUieUd/alvB3RZI5EocEnTly7FFGm1+BgTedtUs29
gi+P2rbteUiMsy6YK0tHnzf79F5A3HtHvbomdkyKyL7l38sxh/Vop5L7O9P2ZuYE+P77bC66
4aAO+GX2A31qW9JiFp721fzoI5el5mkWFSH+rOg8BvRLlD9FD67m3p8BVXqoL/szSQ//mQmF
lRku+5Wnj62gn0jbuUXNrX9DEFUH8zlpb9drUObYpnewWSIEh4JA5+Mz3n4Ah3Kl+ksEAAA=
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
    fputs(GREETING, stdout);
    fputs(" ", stdout);
    fputs(name, stdout);
    fputc('\n', stdout);
    p42_unresolved("call inside an expression: C routines are void in this backend (double)");
    /* not reached: 1 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    const char *arg_name = p42_arg(argc, argv, 1, "");
    p42_user_main(arg_name);
    return 0;
}
