/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v14_bits */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/71XwY7iMAz9lSinXams2k4pQ6/7A3MfIRQaA5FC0klSYIX67+t0obAMTAuF
ORHq2O/Zr07cHeVgcyMKJ7SiGX2TTCUxiX4lGZkJtxEWiC7AMKeNJT9KNdOl4sAJU5zMxRZX
G8Hd8mdANoYVAflNnClVzpxQC8LFWlgMXO82sGICfU1AYMtyRzZLLYGocjUDY2lAV5qXEpDE
OkqmCO6fKY38aPa+ozPN/9QL2BaGZjsqYe78ry7QRQqHJCV6rJksMUgUV8E/E0aaIj6ajFgs
v3IJq4OPLl1ROloF98Fp851o2/5wTSyl3dHnWqxhD+YHT7uU7aSTHjUaRKMjVocCxT2g0pvf
tXg4vEEPKxYKOM3mTFpolSfEwHVT0uz17pziMLxJKi/sGc3eHKIeHPAU6kahG5UkHifjdBSP
h4dQjHc5UhqR/elIr5XoJe5N8FipcvYwXlHagde11g2P6p2B/KfNlxgtfdd0eH3nTPG6eW6f
n+HhhfVUvHvSGzwOr1N6g4fUcy61Nt8n37OF631a3DERvCTDdPQ6blIsuxyYvkcvYCq2gloV
tvBDWG3mkEtmoH06iPzNtjcy63sebY6ZBbiTmE2QQ16XMNfM0Otz1SMnjbSqqtNqt7E5Kdan
wfQygk+ApMSC+xRkEtBc49RwktMtVek0cKRJI7SCj/b99XsBeBlMb8svl3ChTJP9fzGv1/us
/PfAISmDW4Xyr1fBDFv5mX/it9oCcjTjBwmt/gKUiCwjrQwAAA==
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
    p42_unresolved("bit_and: no C form in this backend");
    /* not reached: 24 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
