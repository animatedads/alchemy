/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v14_objects */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/61Y3Y6bPBB9Fcs3vUGRtt9eRepFpX2AqvruqhVyYEjcBRvZZuk24t07NjgY
wl82kaIANp45c3w8HnOmKehE8dJwKeie/siZeP5KnnbPe8KFNkwkQAxoE5H0Q7CCJ4QZo/ih
wsaIJDnTmsiMMPLO8gqwheU5MZKYE5CSKRCmfemLJgWYk0wjUomSJW9cHCOSSRUDS05EvoMi
GvCf5WhKcXbIQdOIFjKtckBk70/PsTz8hsTYZiERN93/OtPWant/kOmHu5EljkCv/CjwZcPU
EQy2aMizHUYB2Ojw0v2Zuuc97ZrdSARAm+Y18n1xzAU3cez7W5/4hBGywvp2pmk34LWJAizw
p1TWjxuZc2ND7P3T3W5Hm86uAlMpQQPPugT2tuZ22l8OmQmv3mLAQR9sd59IkTCDPYofT2YB
NdHsQxMkaXYgcm4RToRy+D2CM4Wki7WZp6YV7gHW2enHfBe8cHG0oK0w2wGoU4fWMjmpKM9q
F9a8bOZVo6sSVGwXyCVKZ9X6XBIsLrfkTU9I9tLxCNFG3txN6q2lzO6Xbz/gRR6nZyecvH6+
fNsQsxeIt5QC2lKDRX+Zxpm4fsKffl6uur9axC2+AWQBtVXsBUGZMy7uQPH/CbMkDZ0NBXzx
N1Ln9CIZrLt0adF1j7IyZWXo5xwMYt/mZKvoUnkkXBMm8OfoGNuyhEmRWhPXxK3TwHXs976+
LbsJYgvMoSQIdwvCTkfbSBxBhFxDfDs2Ic08vs+ELQXYasDUst31cY9ej/xXF7pfy58l4TOA
T0yTLu8tAG2BzBoJDKyLCz3GtoS6B3GNaeEewP342/DeJDMh53GGgXszK5hd9zbIuHcOKZ5I
ZClkrMrNIn7hHD6QyyVgj9SY9n6CvWba7n/N9RQEdcW6q8tp4J6Ebj5KsPnoZTlT+kp2BHcS
lzUZB7UJ12Fxel1ttNXTjRL3uG0efXlcFvVmv6/ubg9nZFhf3E3KfAQhL+6+PRVeil+3L2Rc
aXuo0OACfg3kjG6LpdrpaaV667rQ/GAFjA5LHsC17NN0gr0O54i98aq4L9x5V9EC7PmI24oO
rythH7bFiSf6wh0EETBu3Ma+fmYNOR+aTRnCw+GBOz6CUgd99XYUHFHUzZQYsbwIq/E1bSFX
8+pCokZs98VyqSADpSDd2Z4diKrAweZygOQINq50n0v99xFnXjmRWDLqmUOaJ0+E3zUeQ55o
vj2GvMWFGc3vU0NOow2z1O7f83mqlptn6i8vb5kj0c1Rb68ISliF5HEB4UHYvYqH5QS78dsb
bf4B5PW4QJgTAAA=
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
    const char * d = "";
    /* not reached: 20 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    p42_unresolved("top-level class: the C backend runs routines and constants only");
    p42_unresolved("top-level class: the C backend runs routines and constants only");
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
