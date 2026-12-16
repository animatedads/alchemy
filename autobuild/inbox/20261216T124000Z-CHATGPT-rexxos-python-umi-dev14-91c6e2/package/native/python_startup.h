#ifndef PYUMI_STARTUP_H
#define PYUMI_STARTUP_H
#include <stddef.h>
/* Exactly one clean interpreter generation per process/guest. */
void *pyumi_native_start(void);
int pyumi_native_stop(void *handler);
typedef struct {
    size_t capacity, peak, live, failures;
    unsigned phase, arena_valid;
} pyumi_startup_stats;
void pyumi_native_stats(pyumi_startup_stats *out);
#endif
