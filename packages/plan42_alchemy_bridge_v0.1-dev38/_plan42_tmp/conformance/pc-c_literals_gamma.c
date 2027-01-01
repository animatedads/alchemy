/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: ConformanceLiterals */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/61UTY8aMQz9K24uCxJFWqmrqkg97aGXSu0dUBUSw0w3k6SJBxah+e91wgDT
MrPbRT3l69l+frF9EBqjCqWn0lkx49P2EwTcBIyRb2D0aGStEUbffB3hYfowHs9g5ZxBacGU
hEGaCKMvH0AFGQsoLVCBvLz3wSl2At/3VLCjDVrGkgvjCdtZBLQ6Mi6W7D1SKO0mTgCrFWqN
Gn7VjpAvdKmIURqfk1kkqBIkxKL0E5CgpDFgMRKbcGgJaxcqSSDDpq7Q0lRMROV0bZBze3Q2
P1uFX1vm/GwdKyBm84NYOb3PG3z2QcwOwuCa0mpllewT2nnebGUQTbtXzipJ/BLKTTGMPsED
Uh2saJaTE452pcITNriaWBw+ehlklXixo2Uz6bBr7fZ4jqBRGRmSFe19eksfxKetNDUmShnV
/tYQikKNTQrU+rfuv7pfs9pH/1cy95tzTVysRWIH7uksO+vka8o68g/oju4dXbr/VK7FzcEz
91ei53vrqKvLlZJ/lELL6C1EcuM4iwubd7RzV5Te6DHKPSxE7ja9ECCthrvIvWjwrs91m5Ee
LI3Ur6+Xxt+op6RN6kVeP7JC3Sxy8/9rOscvWv3sqK97qyE77Unwpvo4zqSXqkM5Y1AdZ+yQ
zzTeLk7nQhpfSL5YIck0AgQbVJ3Edi4M5Ja2yCX746ZsuIhhOKO+0uVpG9NKl8N8mObJSZrd
aW62I+80Cc/9cRzliSVW3kg6Qz4fqHnXx62NWEmW4IWBmhktk0H0qBh0P70XzW+khtpTCgcA
AA==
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

static void twice(const char * s);
static void p42_user_main(const char * word);

static void twice(const char * s) {
    p42_unresolved("return value: C routines are void in this backend");
}

static void p42_user_main(const char * word) {
    bool yes = true;
    bool no = false;
    if (yes) {
        p42_puts_safe("true ok");
    }
    if (!(no)) {
        p42_puts_safe("false ok");
    }
    p42_puts_safe("line one\nline two");
    p42_puts_safe("say \"quoted\" and 'single'");
    p42_unresolved("list or dict value: only for_each and in carry lists in C");
    void * d = NULL;
    /* not reached: 3 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    const char *arg_word = p42_arg(argc, argv, 1, "");
    p42_user_main(arg_word);
    return 0;
}
