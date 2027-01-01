/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v16_union */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/8VWy3LbIBT9FYa13KnTNm2977aTVbvodDJIunLIIGAAyQ+N/r0XISvY8ttN
sjLcA/ec+0JuaA42M1w7riSd0QfB5Oc7Mv1wPyOMVBKtZDIhazBqUnAhIEej44JYpwxunEqI
kkAEr4GUUKZgEpIpzRFbcPdEuLPbYMGNdf2OWHAkXZGfP34nSKcVlw6tAaQJLVVeCUBZ9fT+
sRODRqlQMp39aWjBQeRhKVnpzzHE3Ur7JbqibTIg6Q7yN9kgD4x7LqVxbZ2psnBv7FyHg72X
7lpEoF0E+k2EyYPkv5ioYIc9oSHUGW7Be0lVvoqF1JsLOWSCGX+/7vzMGsrM3ItGBoSs3aWQ
sKCt9wlLbfz5SKFKnyPLQFIzH0tYM+cMTysHg0VVTlchY+GEtXzexYtKwN1IMYTVQYJjdzDx
Eu6Xdwql74Sro+mLdCisu0HCCPrURpWNO3dUWAFFLJmN9F4ZxAFLWXmVhs+fYtb0tVj31Kz3
tTgyHDudspcWH69VyOSJJnjFjJ5o++nHrUqHbsLfy8UtrhCXvkUONqZCmZL5J9FBqQVz3lvD
WtKkLT3cA9XpB/LkEH49PITfjg7hpU/vmTNSXTuZ4/Qsj6Rnf8TfzxmI8AW8VPU2M8tz86iK
yD2qPUreB2LAX/ISbhN0xvRN91Vxuc/vOPXr///pPrN/1rf2z8uflpJxufFmEObSi9TMsLIL
wB+1GjKE8Y8kbf8B3JGGfWUKAAA=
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
    const char * v = "";
    /* not reached: 16 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    p42_unresolved("top-level struct: the C backend runs routines and constants only");
    p42_unresolved("top-level struct: the C backend runs routines and constants only");
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
