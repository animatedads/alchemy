/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v14_pointers */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/8VZ246bOhT9FYunHimtJmk67cnj+YK+V6PIgMm4NcaxzYRMxL/X5hYDtoEk
p30YDeDL3mvtq51LECMRccwkzmiwC74TSLcbsP603QGWYSoRFwAKwAiMkAAf3iDHMCRIrADB
QgIsUaqeOYoyHoMEIxKLf1btUpAliUASQBqDGCcJ4ohGqJ0uwAnLV/AGSY5AlLHzCkDAs1xi
irRMWA8FqyDN4pwgpd7bertv1VLfaaa0D3Y/LkEtuXqkMNVTCzUuz0w/qvlBuepGzoORl1U7
8l1vrUYzpl6E5HlULxzvrvSniF83qlfquVGWq6fdpttUwoNwSvwvKyzywiw+m9I6nWIUEcg1
JTU1u0v7naNEfWWS62/NMtguU1YLylLvXL1CIfCBap0gPyC5bJd5osOHiA6doofE1BOuvIoT
ZO1Y41J6d8hhqu1YgQqDlx7ZNyjInAoSlCxeXCsQx+o7x4fX63qiwoxDcjX7ujTBhnnqBcsG
QFvyMlnt6fWskein0gglAoXXN6vwNyDTHuTmWbGyb2ZOUDTDXB2qkSVsqE01bMTPMpzHu6up
FjpcVl3OiPKCKKOxBSizgSTSxGixYs8XT69YpV0NDxWMzyGRI5lzamY4kad7XSr8DqqmD5y0
lThAZfWgNCfTMbMp3UrKE46QT0NqD6Ficfisy0ElWrZ8U5rWUF4mjFiIY+02vdw11LMx7/SK
8yizVm8RJBXVDUVNom2JrfQaK6j+O3XRadgptXlJMp5C7UCq2VCNiNQzL7AEl7DsRCuFWN4r
82yK3Pl8WTm3hpmTpypHT/D04E0dfDvoonkqPIxVjd7V18Z+/dR51dhpPWOfPWPbpw56lUEW
+j6mMSp8hUztHf40c4tBgUlWvVHpUdQTH236czN/vMVRJ8CtF4O7sUU7+rvDsS+se1Z8NAwn
yXxWm+JKutN1+ejOGB72uDXfGdo7qiB39VH6lGWp8McpOaOya2ciEGq/+jA44trSifwPxLbJ
7mhBOWITEYH2c6G1B1Tpxld7WrKIMQawABrYDL58nRvtQ66/YXKlpNGr2eN9Kqk0a+cDeddA
qlWzgbzbgCzDAT04+iXAljzcjqeVVn2vGJ76KToFZosWeuQPCi20odX3GoE3uZplupfqQusp
RUqOw1xW/jmRa/8tZ/ViPaFwUmh4l9J39nTwjqZuwXWI2Y7W8HzHQWg/yC+w1NfS0ridbzCO
i7fi3mZ4kR6+EzH0RFDoj6AZBZUVU5WuFVVMJxYjRxj3dF2GWBzQ3aXhIGSKeWZd4lBfvBou
7rqaO8zb9O5aswmdv/XybrGZn3ntmtyRep2W2jzeVM9/xFSbx9rq8w2l5ZHuH/4580V/MWLi
v+cCMwo1uETqL7YW7M41QqxN9O15/7z9SDDNi48Hmuvb97PUv91s218/8Duqy4/5m40reyee
3GC70ktyGu11vfBcIdiOqroCqBM9MjdO7MfPt+yX9czQrEohpp4Lxhc9VTCknC1QP74F5W9n
GlG6mRsAAA==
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

static void swap(const char * a, const char * b);
static void bump(const char * p);
static void sum_list(const char * p, const char * n);
static void twice(long n);
static void p42_user_main(void);

static void swap(const char * a, const char * b) {
    p42_unresolved("deref: no C form in this backend");
    const char * t = "";
    /* not reached: 2 more statement(s) of this block are not written */
}

static void bump(const char * p) {
    p42_unresolved("assign to an index or attribute: no C form in this backend");
}

static void sum_list(const char * p, const char * n) {
    long total = 0;
    p42_unresolved("ptr_offset: no C form in this backend");
    const char * last = "";
    /* not reached: 2 more statement(s) of this block are not written */
}

static void twice(long n) {
    p42_unresolved("return value: C routines are void in this backend");
}

static void p42_user_main(void) {
    p42_unresolved("function pointers have no form in the C target");
}

int main(int argc, char **argv) {
    p42_unresolved("top-level struct: the C backend runs routines and constants only");
    p42_unresolved("top-level struct: the C backend runs routines and constants only");
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
