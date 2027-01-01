/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v16_blocks */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/81XTW/bMAz9K4LO7tBkaw65bUNOK7qh2HYZgkKxaEerLLmSnLYL/N9HuXb8
ETtJhwXuJXEk8vGRjzSYLeVgQyNSJ7Sic/pNMvVhSibvZnPy6frr5y+EKU6uFx9/LsjFBeHC
QOjkc0AioxPiHjWRWqeWcIC0PGRkJXV4T4SygkNAdETcGohlCRCFH0EB+SjcGk1vF99/3N6g
gdFZvK58aUATzTMJyGgzmd0VhxZPlUa6dP5rS1eaPw88wFNq6HxLdYruUjgwTKLvhsnMA65E
TPPg5daAy4yi+TKgoVbce0mInP/2VNHiiZamG2Z2brHDUyPitRuOM80raxGhY4NfifxQIUtg
GzgLh0mXw5HS2IRJ2VecLuUXlU5ATAQ/gGfFH6ggsQGcUP5nygxLvMqY+LKvck67IkjhxyGU
zEAdc4jLZd7CKoyYtSJWaOOYicE1sHdgHS1asZt6MM5PEsSTKLFYpwOCsVhdYm0asrBhmY/F
QxHTzLX7/cBDCbc6PgqdhEVf8CSTzWRL098t08oWHo7XZdYdn9F6Bgvi362HmruEjLS5M0zF
fiCcHna4yoOCiq/PWeHFqH3dbuzVmRr7DbxLkB+Y/TGqxkWp+rZOfhTeVx1RWsz/szB96Y/8
su2m/5akmZ5JmMoFs7D1wOyFf++DF1eh30OC3U5Qbgr/jjw9G/Lk9ciDbdrTokfWK6UdMcDC
NfC9SLWQ5tVrW9GUpOit02Hrm4QJdWCvW3pTm0KI1/hPg+Z/AVYe2HGGDAAA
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

static void size(long x);
static void p42_user_main(void);

static void size(long x) {
    p42_unresolved("block: no C form in this backend");
    /* not reached: 1 more statement(s) of this block are not written */
}

static void p42_user_main(void) {
    long total = 0;
    p42_unresolved("block: no C form in this backend");
    /* not reached: 11 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
