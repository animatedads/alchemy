/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v15_python */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/7VWyW7bMBD9FYLHVCniLC3iW9D6EDSHIG5zKQJhLI1j1jQpkFQSIdC/l6SW
SIooG11OojjbmzczJF9pijpRLDNMCjqntxzE+SmZfbyISFaYjRRnRApezMny9m5x9ZUwQUA9
5jsURhMQKUmZzjgU2uqDgh0aVJqYDRhiYIt2hUShNkSu/bo1jsjy5vrLIl5+X9xG5O7qermI
769ufizIMzMbAiSBXCON6E6mOUeL7Wl2EVeY7K6QFjid/3ylK5kWfiFsdKtmrFRmdpFiwkE5
F0/AcytqVdZM6VbtCRQty6jjyG+D1uzRRTIWMpraceuJ49p0PPa91WtIU7ut2OOmq/rSD1w+
RJSJjtyxNeZtLVWMkGw8CuUdOdT4kql9QBSaXAnqQjVq0gBvVJXMDROOKF/CeMtEqp1PD8W7
shw4b17uaG8p9CoPPfoaRA1FA6r8ZwRkIkUCZoQwjdmgViGDJvKAE+m7W48F5SjeAIDPyEgX
03QCvaePwwqD9KW4hpwbz6DDPq87ijM7G571uovosY8xIL1BO6fbZ0d7VDmxf24Q+1WouWwY
qgz71Wi6Tk+MhQW202+t/w7ozHkcF52GRWdh0XlYdBEWfXIVqEW2VGW3/S1Tutd97/Lull1n
CiGlrb8EuIvTVLKZj0bdbme5oaPxAoydnHS1/4rgftKDDCbY/2/JUfDM+fbU3Sar+rBtq4D1
h6pytc3RUdfE3gyK1Qf7FosJL1uXwJ5Qs7IlIWWJ65ggJ9VET3Cyr4S9esvVr/09yFmC9XkT
Lv7B9b4c75ORTA4GF2vjC+o/B2AcibVWchc2PXeW/xbNsR2lSUpn5X5qQm2/SuzZ/oeoRqK2
Z3T11Dlg8LYTR9Y3LBZKSc/aoYO8mmypz+Fg906jDVddg8A0xpWpM7R3c7IZvtHaaRIpvkwV
adgYPpPh5ug7Aow9Qla5wXanCjYsgIVoimyQTPO2wjeijSq6V/8OmAjc/C7XB6eqM0ys2L6i
afkbZUCll2ILAAA=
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

static void total(const char * first, const char * rest);
static void label(const char * name, const char * sep, const char * options);
static void p42_user_main(void);

static void total(const char * first, const char * rest) {
    p42_unresolved("variadic parameter: rest");
}

static void label(const char * name, const char * sep, const char * options) {
    p42_unresolved("variadic parameter: options");
}

static void p42_user_main(void) {
    p42_unresolved("list: no C form in this backend");
    p42_str_list xs = (p42_str_list){NULL, 0};
    /* not reached: 8 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
