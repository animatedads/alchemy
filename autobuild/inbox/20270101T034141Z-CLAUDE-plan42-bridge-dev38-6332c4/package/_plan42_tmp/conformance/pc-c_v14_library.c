/* Generated from Plan42 by plan42c.py -- safe C11 target */
/* Module: v14_library */
/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
H4sIAAAAAAAC/81abW/iOBD+K1Y+3UksKrTbXvut0q20H3Zv78NJd1JbVU48EHeNHdkOpUX8
93MCFKjiiQmGrSoV8Ns8M+OXecaeJwxMpnlhuZLJTfK3oPJiSAb9ixticyCCp5rqF2JpKoD8
ZmFme67QuP+MZ1UnV9sjspykoH93XbQqxznhk0I8lgZ6hEpWD2ToBMiolHUfQzTQLAdG0hfy
/cs/X3/8SaRySJJeMlGsFOCgTAcXjyvxrnhZfXM3T1LFXuov0g3p2lWdVOG+MMgE1eB+Tqko
XdV8WS64BU3Fpjwh5CsIoXrkX6UFIyRZLHrzBGaFrjpRPTb15+ZHg7Qp1cniobcuLzSMQGtg
fWM1l+P6o1g3XtujErQsGSk9odbVW3B11FZj3M3p4iFZt1ClLUqbxEcmPi40fTxod97ZMJvl
fDaru/hadPF0d0Df+X/AcBeqZ9CnFVkWRVyR+Zdv336gIjNacEsFf4WYcmkv7fUyzN093N2F
6xETECH2WRFCnpVmhtxbkoMGcloMSsK9dDDutfvINbhf7QAEl2BiovhUt3bFE9yDmPNSrDKr
lVpVGouq+KS4jKlcSqX7w9BRidXe/oVvneA2xAxOi1hSfJqMuGSnRTT7YHhaDJSpUgYt5Leo
Zw3NI89Yqq0hz9zmJK0n1O5QDkumnBGiKJe2aLcEU2HxqshHe6kHkq2Uk8dWrm1uV1B8qoEw
8BiqE1NgXPhriRsR1a2LwRgfc2sOsdTwbHiJGoKbWkgsFwuwruggyDTNBi2QqShyerDrKq8p
KV4IAnrbBsEH4cUQmZqXmGqvIy7E/nvc+8jda1kE1wUasj6VpnGOpBHk+ldxHz80m0G10o27
eXoY57hFYblAMOIpdX2FnkB5UFS/6u6IPsa320K3z35PnfurBmfvorZG5RsQ1nTTP2yjWSoJ
ferIDhIp1LJjgfBWXfnxcWlA23B8Xljtc8rX1YvNKG2h2/ztJOtjWkHD1J0H8DHBFaqI6h/v
FD6LhuEI5gmgmufYftXOJGtFXcr0RHvJFTYdJ2r6a2cjbknfPsdgdpqpiqAIJmlBydA9drdy
0h4w7T3qpDmtkR04Kp3tF0e5MIq4KIrMs0WQQ1uzQgWg/k1ui0IA1mDEx0nooj7gkGtTBIkI
hhG2o9XBxGImHah0N0S6hCDO1qb/GeKiNvIRYgAHNhZVpULE03twbL2baeHefBdTetuIKxQM
oQsgHQdZXev9hBfM0pW0lmu9Qc0L8HHSgHGGizdVqjtOnG6wsNOlUqDJM5WA/hjsIWdcKITX
VzTd5a4A4mGMgbUTlozWhN6qOheqj2HHbO8ookZtwDIY0VKcxNkYyOvro6HE4XqlukXbcJF0
jNO3I8DacieCGHFnOZDo7QHBXznGN5bYEMPPlNeQs+Dy/WHgVaQsWBXZtlKsVW+rLBV7P105
W+zEJ3UjagwfVzG9u22ptsbN2G+DCRjZLVq3I3ub11FW2VPzcb7dfLrTtDaI4xA3nRfTMhLy
GcqRhcfqdVCNX1fjJz+r78lDA0H1anJgovvT50b4jsXkfZqarnns806JwKEfSxCZ2x/LAJF4
VKIX6J1hH/HPSCilu3po2Ed0z4CLruYeIORt8Idf5jhjUe29krKzBpFMfkDiPeQmfpNQT5+2
lu8Oiu3lOwGbKxaQJPMIf/mFwjEC+7yNa5PFj4zLO9BG9vp1y1Ky/yFUs2j/wbyR8PZGCRVB
SUpItr8cjOFtMKyYwo55WYBpO8iVqoDATHhEVF7rv/l+bykC5EGvKbftv0k7x5nhbf23UhGr
phO6OSHd22Trnqy5nwXVdLm9VU1NAW4HT9yj52TxPy70PH4RLQAA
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
    const char * s = "  Hello, World  ";
    p42_unresolved("impl_use: preferred.string.strip has no C implementation");
    /* not reached: 71 more statement(s) of this block are not written */
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    p42_user_main();
    return 0;
}
