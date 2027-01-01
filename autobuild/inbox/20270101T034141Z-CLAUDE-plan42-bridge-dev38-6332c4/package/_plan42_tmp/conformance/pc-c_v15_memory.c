/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v15_memory */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/71XS4/TMBD+K5FPIFWIXXaF6A2h5bQCxBWtVk48aQ2ObWxnH6ry3xk7Sesm
TtIuglMde17ffDNjd0cY2MJw7biSZE2+CSqvLrOLN9fr7OPt7ddPmSozA4UyzGZUMv8p6yoH
Y1cZzQSXv4Dhj3VZXnPhgswjFX7XbY2qN9tMKy5dUPj8/eYme0WFVcEOF6/JilSK1QLQ98PF
9X0FlTLPuCsVBkbWP3ak5CBYu5S0CoJU1IAy7ln7T7ROmtX+VMKTOxxqZ0hzt+oPv6BZPFQa
19aZumhVc8WeYw+yl2FQCGq8Sut0vSOFqtEhLoKA4AiNioPARdOpUiFUcQgkeG68s/bUWr7x
bhw1Gwj2BuhU/nPvhYGBEvc8mvU4ygdqvOnOsnOG57VDb1HUQ+OR2mJEXUb/SUBboGwUDzzp
abPd2oCrjYy51bXd9pJYeY5Lj1RTQytfPr2rNoK7FO1xMAnmwz5WbRvkXjmdvWN3qI37dspZ
C2xHBJRx4nkKeFX7ajN8s52rwreNz0w4LLASvUaXki5R4bw0qjqhlEtl7g2Vm9B0alrhKhBs
QuRRRzrlgtRsXkfG3jaRCT2jPldJSyT1oe2NDRg4Cj1mgTIWs3B27+qlVplpzKA8hH9yky57
xsIolGSJdOhUKiT8HhVk1yXtx+OWCyBxY7e9gL8Lqc5flNtEJYxBHkq7ouG+gEoL6rz+jjbZ
Lm/2ALFxdH10xxQghH35HXE1cUeEm2xuIKdAq7K0MOPssneG8ved8DBjR3jalDWLDfq+maR0
hpyEq47n/wnu7+gX1Lq5ebYQ9LuXMnJeYSSC7fO9wOyHI2YHM2BkLwLDeFkmxmKS82Fuh5ex
gdkknzv2ThsKnYnSAJxi4eTLP4GpNTE9a8fvg7PH7TSWFCNJ+Yk3T18b6fpBnAKoBTbqofPh
LqHlZfwGrCiXM2/AOy9qNRR4jP9xSPMHNT09JwANAAA=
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

static void push(const char * head, const char * value);
static void p42_user_main(void);

static void push(const char * head, const char * value) {
    p42_unresolved("alloc: no C form in this backend");
    const char * n = "";
    /* not reached: 3 more statement(s) of this block are not written */
}

static void p42_user_main(void) {
    p42_unresolved("None: no C value in this backend");
    const char * head = "";
    /* not reached: 15 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    p42_unresolved("top-level struct: the C backend runs routines and constants only");
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
