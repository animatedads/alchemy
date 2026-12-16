#ifndef COUNTER_DEPENDENCY_H
#define COUNTER_DEPENDENCY_H
#include <stdint.h>
uint64_t counter_push(uint64_t value);
uint64_t counter_total(void);
uint64_t counter_count(void);
uint64_t counter_seed(void);
void counter_reset(void);
#endif
