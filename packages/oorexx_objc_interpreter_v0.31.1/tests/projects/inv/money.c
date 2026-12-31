#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "money.h"
const money_t MONEY_ZERO = { .amount = 0, .currency = "GBP" };
static int calls;
money_t money_make(pence_t a, const char *c) { money_t m = MONEY_ZERO; m.amount = a; strncpy(m.currency, c, sizeof m.currency - 1); calls++; return m; }
int money_add(money_t *into, const money_t *what) { if (strcmp(into->currency, what->currency)) return -1; into->amount += what->amount; return 0; }
pence_t money_percent(pence_t of, unsigned bp, enum rounding r)
{
    lldiv_t q = lldiv(of * bp, 10000);
    switch (r) {
    case ROUND_HALF_EVEN: if (q.rem * 2 > 10000 || (q.rem * 2 == 10000 && (q.quot & 1))) q.quot++; break;
    case ROUND_UP: if (q.rem) q.quot++;
    /* fall through */
    case ROUND_DOWN: break;
    }
    return q.quot;
}
char *money_format(money_t m, char *buf, size_t n)
{
    char digits[32], out[48], *o = out; int len = snprintf(digits, sizeof digits, "%lld", llabs(m.amount) / 100), i;
    for (i = 0; i < len; i++) { *o++ = digits[i]; if ((len - i - 1) % 3 == 0 && i + 1 < len) *o++ = ','; }
    *o = 0; snprintf(buf, n, "%s%s %s.%02lld", m.amount < 0 ? "-" : "", m.currency, out, llabs(m.amount) % 100); return buf;
}
