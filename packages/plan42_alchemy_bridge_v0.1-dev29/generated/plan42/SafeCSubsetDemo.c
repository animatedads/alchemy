/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: SafeCSubsetDemo */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/6VVTY/aMBD9K5HPaFW6Pa3UQ0V76KFSJXpbITQ4k8TCX7Ud1FWU/96ZQCAs
2TR0DxDseZ733syYNCLHKIPySTkrnsRPDfbTxyxCgdlqucx2IPdo8ywat0faNl7jg1gI4/Ja
Ix1YE3K1rncR01c0jkLWUUrx9NwIC4Yh3399+7GmgPO0kM7GRIv04jmmVbc6gK5p2RwxWiUM
oN9CPQvQvgLa2GHiRwnGgNi07aIRO5e/dOT4xwfOCKGM/DyKOYvqHidNBwgXrpiCoEzHSOGC
gU4uknNIDKhQa5c1nKAVPdDVyddJsIITgXS1TT1DjlJDwAuLsjNsX4E+TNtTA29q1BhnmzSm
PjdqtiOIUZV26EFjkQYirtC3Qvo0eU6BoMoqzazDsm3bzUIUwZnZlbuY3gawJfchJvSzGWnf
zQQ/tovOLXfhqmHnH/01SMrSAfZCi3ykgsRj3h7RUwB//7t+jD8LFLvLFKii03gzS0w8V8fk
RNFvGir6vp0r8q3sHVeerzt9JN3zQTsRZCXOFWeho7dkTl20K5XMfMCI4YD5mOA3GjVv1MuE
d476IxcXdcTtOwwVoPS4m+EI/BeBspnbT9VJOq1RHl8tcxu90lDnXKkvQVYElqnr+KuZnP77
7r1Z8WrSIZh4fRvv8UvzLSvMs5PEEeMeEmXgF+kZ806uHAuodZoks7XWvNHnv6dGHU+X7nTK
gLL9qUBsynISDwHMls8PXqZ9oi7IdT3ubzhb9CgJsXxYivYvcJZDHWUIAAA=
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

static void p42_user_main(const char * name);

static P42_UNUSED const char *ITEMS_DATA[] = {"alpha", "beta", "gamma"};
static P42_UNUSED const p42_str_list ITEMS = {ITEMS_DATA, sizeof(ITEMS_DATA) / sizeof(ITEMS_DATA[0])};

static void p42_user_main(const char * name) {
    printf("hello %s\n", name);
    long count = 0;
    long p42_step_0 = 1;
    if (p42_step_0 == 0) p42_abort("for_range step must not be zero");
    for (long i = 0; (p42_step_0 > 0) ? (i < (3)) : (i > (3)); i = p42_checked_add(i, p42_step_0)) {
        printf("i=%ld\n", i);
        count = p42_checked_add(count, 1);
    }
    static P42_UNUSED const char *p42_list_0[] = {"a", "b", "c"};
    for (size_t p42_list_0_i = 0; p42_list_0_i < sizeof(p42_list_0) / sizeof(p42_list_0[0]); p42_list_0_i++) {
        const char *item = p42_list_0[p42_list_0_i];
        if (p42_streq(item, "b")) {
            continue;
        }
        printf("item=%s\n", item);
    }
    if ((count >= 3)) {
        p42_puts_safe("logic preserved");
    } else {
        p42_puts_safe("logic failed");
    }
    if (p42_str_in(name, (const char *[]){"Claude", "Architect"}, 2)) {
        p42_puts_safe("in ok");
    }
    if (p42_streq(name, "Claude")) {
        p42_puts_safe("matched Claude");
    }
    else {
        p42_puts_safe("matched default");
    }
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    const char *arg_name = p42_arg(argc, argv, 1, "");
    p42_user_main(arg_name);
    return 0;
}
