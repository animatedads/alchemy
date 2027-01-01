#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int main(void) { printf("%d %d %d %d\n", __builtin_popcount(255), __builtin_clz(1), __builtin_ctz(8), __builtin_popcountll(~0ULL)); int r; printf("%d\n", __builtin_add_overflow(INT_MAX, 1, &r)); printf("%d\n", __builtin_mul_overflow(6, 7, &r)); printf("%d\n", r); if (__builtin_expect(r == 42, 1)) puts("likely"); printf("%x\n", __builtin_bswap32(0x11223344)); printf("%zu\n", offsetof(struct { char c; long l; }, l)); printf("%d\n", __builtin_types_compatible_p(int, long)); printf("%d\n", __builtin_constant_p(3)); printf("%d\n", __builtin_ffs(12)); printf("%d\n", __builtin_parity(7)); int64_t q; printf("%d\n", __builtin_sub_overflow((int64_t)INT64_MIN, (int64_t)1, &q)); printf("%llx\n", __builtin_bswap64(1)); if (0) __builtin_unreachable(); printf("%d\n", __builtin_strcmp("a", "a")); printf("%d\n", __builtin_choose_expr(1, 3, "x")); return 0; }
