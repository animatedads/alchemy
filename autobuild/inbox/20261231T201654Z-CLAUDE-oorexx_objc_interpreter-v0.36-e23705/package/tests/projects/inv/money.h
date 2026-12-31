#pragma once
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef long long pence_t;
typedef struct money { pence_t amount; char currency[4]; } money_t;
enum rounding { ROUND_DOWN, ROUND_HALF_EVEN, ROUND_UP };
extern const money_t MONEY_ZERO;
money_t money_make(pence_t, const char *);
int money_add(money_t *into, const money_t *what);
pence_t money_percent(pence_t of, unsigned basis_points, enum rounding);
char *money_format(money_t, char *buf, size_t n);
#ifdef __cplusplus
}
#endif
