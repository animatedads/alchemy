/* Independently compiled native dependency. Initialized data and BSS
 * are generation-private; unsigned addition intentionally wraps mod 2^64. */
#include "counter_dependency.h"
static uint64_t total=17;
static uint64_t count;
uint64_t counter_push(uint64_t value){++count;return total+=value;}
uint64_t counter_total(void){return total;}
uint64_t counter_count(void){return count;}
uint64_t counter_seed(void){return 17;}
void counter_reset(void){total=counter_seed();count=0;}
