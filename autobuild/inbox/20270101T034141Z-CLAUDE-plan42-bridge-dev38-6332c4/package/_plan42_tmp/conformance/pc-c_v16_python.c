/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v16_python */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/91XXWvbMBT9K0JPG5jQNF3L8jDIWAuFlpasXRklGMWWHa2yZGQ5HwT/90my
5diOP7L2bS+tLd2rc+7Vvec6e+jjxBMkloQzOIWPFLGLczAeXTog3skVZxPAGd1NgY89LpDk
IlELQPBUEoYTgJgPIqwM/QR8QiCRSBKvWAESvSkTxkGCafDZASjZMc+4zF5mt08O+H17fffD
LJgn92b+cO+Am4f5/ezJ/TW7e752wMvsbv780wG3948P8ydjAjZErpQbQJSgBDow4n5KseK/
Hl+6OW+1yrgKDk5f95DiNaZwelaxDFLmSc6pdmcoKgzVaVP4hnFcrKq3jUBxArOFA3msXkkU
cyHdQPAIZs7+cKAJjnBYszMmS+7vzOnlA97GAk4VnAgLXPtQgG7tMWskDtgeolRtFMnXQbCB
zWJPYJmK3PZwj63AATsN2eRIbxd+hDEsrKs1c2CMBIo0gIpooXNhI29zM4jHjAtTuSEe7kNQ
1Be1dFssigNZwdy24SHf1/GRcGVMzRolEguk414jmirXcTaU0IJlNS/eCVkpOqheJDmvJCGh
vhOpbgorblD30mh9IFXGta7FVcmc6xJGpOva/RytxkMfqo88LYMlhaM0RikdTuP5cBpjwWMs
5K6Sydx5IIR2+s0iXzdr3KMqz+r9Oy+Lg+HNYPvAXO4KMgeqkdK9HqY6ywfjCmZOo18ymg3U
dgs7gqlfvhkPDWg0q/NWzqx9wIUrEAt1CJJ3O0wyx6BqEppzwSjk0nJSyaJI4GqtWvrtRyo1
VeaNMKqyYf8rx6h2pRXUPBPlTrugUZLIOpCV9EbSilM8njLZ18kfEZ/3d01AkSntfPpUStDn
6ZLiE6Sns8DKpumgM+4eDgV4qa0bRCT8F/YiZT3UB5q8S7s76WqNtuzUYpzmY7vRaa6rH3IV
Xf6pzTCvdaJIKcgylfiEs0ttyw8eCOUiO5aaGqOKpNTKLJeikwjatupp5QGWV90Jz5up1tiH
hm6KdXjaBwnD25z5f+PfIZGk9lWUYOYf3X/Ye/sfpNiqoC2l3fy27TxWN3t21Pu1gBrf1j1F
3UlE/R+eP5PR+GL85WtlEkZIurY7kxh7PbNrdB7omoZLbeNxttbBqP2Bkbci8H143y4NnDcc
1tX7AM4mevrWffU3AY5iiqS2eN2jbAFe90vz18sWbfdwpNTFpb61Xaf10x9lXJV2ZYI2B1QH
a7T0DuVAsfkR1ETcICrSpLQK5fD4nZSJIAGsCTDpn1ULm2eoflXD7C88xkqpcg8AAA==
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

static void twice(const char * fn);
static void inc(long x);
static void count(const char * n);
static void double_(long x);
static void run(void);
static void p42_user_main(void);

static void twice(const char * fn) {
    p42_unresolved("routine: no C form in this backend");
    /* not reached: 1 more statement(s) of this block are not written */
}

static void inc(long x) {
    p42_unresolved("routine inc: decorators have no c form");
}

static void count(const char * n) {
    long p42_step_0 = 1;
    if (p42_step_0 == 0) p42_abort("for_range step must not be zero");
    for (long i = 0; (p42_step_0 > 0) ? (i < (3)) : (i > (3)); i = p42_checked_add(i, p42_step_0)) {
        p42_unresolved("expr: no C form in this backend");
    }
    p42_unresolved("yield: no C form in this backend");
    const char * got = "";
    /* not reached: 1 more statement(s) of this block are not written */
}

static void double_(long x) {
    p42_unresolved("routine double: async has no c form");
}

static void run(void) {
    p42_unresolved("routine run: async has no c form");
}

static void p42_user_main(void) {
    p42_unresolved("call inside an expression: C routines are void in this backend (inc)");
    /* not reached: 7 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    p42_unresolved("top-level import_from: the C backend runs routines and constants only");
    p42_unresolved("top-level import: the C backend runs routines and constants only");
    p42_unresolved("top-level class: the C backend runs routines and constants only");
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
