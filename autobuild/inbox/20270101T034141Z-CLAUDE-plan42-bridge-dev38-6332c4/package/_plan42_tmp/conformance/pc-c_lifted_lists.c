/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: PyLists */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/81Y247iOBD9lchPvRLLkIRwW+0f7MO8t1oZkziQbcfO2MkwCOXft8q5OekG
uoEZ7RPYsavOOS6Xyz6RSIofTOlUilAXtNBkcyJplvNwy2X0Cs3ZhOhClVFRKspDIWMGnR70
lkKXeS5VweKQ/cwV02ilnmF/Q7MsY6KoPx2oEqnYQeP5pZoQMBepNC9gKtmQr8diL4WTybjk
zKmxgQ0nFYV0qPOVUzH3nFzJnaKZo3MWpUkaUZw9JRMCTtQRzGQ0FdCszRiz/6Qa/E9Ig//5
RLYyPpo/iB1ZyxxG8rRgwBNG/qC8ZA1IQTM0o7+XFGjCRzM2ZhGHNjRzAzsExWhN5AS68lAm
iWYF2cwRWRzaXe6i7uOpYEKaId1fcFhQtcNhlssGzwWc1eQdVmAI+faGToSzBE3/bHlkJdpR
6W5fd1cvHWNY1YQpxeIpBwGnNM8BdDvPhEmpGamaDuPzqhqrt2p466Eai16NRYVwEiWz89xn
LYBEqlBRsbttTS6gCHBN4JcI41XVOk1amceRoRjsFnFbYKyGIJY9iGXVMe4cojjbUsMIrcO8
VLnUrN9HSSki9Ot8a8aDm2/WtrI3lZJlAWZwGw3DHeZ0vOoxSIzCBjSBJchLy9PEmz6KiGwS
yjXD3R1JRQupzHaHtoRvouS8sRBSIWRhtMHMAwRr6XQ7Sqc7QaGHmf2WOD2mJ/EHBt4VhWef
Uth/fw/BbM6iJkVB8GW40K/s+IGITEXMMFJaTZNU6eIRCcSbDVm4bk/Dde0U0rrsEsj9dPrI
v8Xan+45dTj9ReJ4ljieLU7j8Q5t3rCxxbmct8zM7b+WJzNO8zRC3phwLnjtZcvSOObsIcLN
R8L5lnC+LVzns5Pul3K1Ra2PtBMJE9cK7zDx+vUME9/GGCZznNAk6wEAzgQuWXd+ZBTnw4ic
Q9kCfSdwU02n8ONVTm3xb2j4FeTRUhT4f151R+AdmX8x1t6qCdx5ZSn9vxTgwydRmWVUHT9x
DNUTLp1BNaHfeg7VoJ6M5xsPoosLPrtYzp3bKgGugvkUUW6qukatwWluV7QPyRreiMjKIrIa
lrPkTRzfS2ZQhrV0YGReFrdVYP6Izdpis34nE2FxTc5DbcK3uh/ZWGc85vr/A2RnLgmE8nxP
oWPLCkqsq81BqvghF5txEe1ZdYk3qEtal9cuNmPM12mSHQXNyYjds/vSEqQa9/Nj1sAqLTy7
tBjVEi3bi7XE28Loijgt03dyBTl8di+srl9TPStFeXOT81ObHabDxjVCDVsodnThJY3RaP+Q
e/MAkF+1l7MDOVeiXo+ZmsPZcTCM9Mv0kG29HHEKLE7BLfXkWfCAqUNcl16PwD+qtj3r4uwt
PlwY4KPNx6uC5onnXEnwO2sBhPJ0Yw1wSTt3abTTslRRczlp3+pw+bpHOeewZ4o5oKtOt5z9
5dQwHHyfcYA039LotRmk2PcyhfccYniDDXiKa3klKdSCtboFg+eyLxBtogB0X/JjiO8/eppj
GQZLsivpzrwPGU9+HzbmBS6EzyomG0AIeus99YIFDA6CeEaXzFtEs9kiXq1itgiC9dYPaLD2
/Wi19dcsDmZusPTodrVmQRL5vusG0Yq6fsICVBif/MCUO52T6j9CGUFZvRQAAA==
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

static void squares_of(const char * n);
static void summary(const char * items);
static void p42_user_main(void);

static void squares_of(const char * n) {
    p42_unresolved("list or dict value: only for_each and in carry lists in C");
    p42_str_list squares = (p42_str_list){NULL, 0};
    /* not reached: 2 more statement(s) of this block are not written */
}

static void summary(const char * items) {
    p42_unresolved("index of a dict or computed value: no C form in this backend");
    const char * first = "";
    /* not reached: 3 more statement(s) of this block are not written */
}

static void p42_user_main(void) {
    p42_unresolved("call inside an expression: C routines are void in this backend (squares_of)");
    const char * sq = "";
    /* not reached: 7 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
