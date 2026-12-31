#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <stdatomic.h>
#include <assert.h>
_Atomic int n; atomic_int m = 3; static _Thread_local int tl = 4; __thread int t2 = 1; int main(void) { atomic_fetch_add(&n, 5); n++; int e = 6; bool ok = atomic_compare_exchange_strong(&n, &e, 9); printf("%d %d\n", ok, atomic_load(&n)); atomic_store(&m, 8); printf("%d\n", atomic_exchange(&m, 2)); tl += t2; printf("%d\n", tl); assert(tl == 5); atomic_flag f = ATOMIC_FLAG_INIT; printf("%d %d\n", atomic_flag_test_and_set(&f), atomic_flag_test_and_set(&f)); __sync_fetch_and_add(&e, 1); printf("%d\n", __atomic_add_fetch(&e, 1, __ATOMIC_SEQ_CST)); return 0; }
