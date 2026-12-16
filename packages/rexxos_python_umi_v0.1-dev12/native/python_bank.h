#ifndef PYUMI_BANK_H
#define PYUMI_BANK_H
#include <stddef.h>
#include <stdint.h>
/* Architecture Tom Dyer; Python guest C bridge ChatGPT. Standard banks/BIOS3.
 * No OS calls, allocation or embedded CPU-specific addresses. The guest must
 * supply a private zero-initialized state, disjoint mapped banks, and retained
 * CPython callable. A generation is single-use; parent owns writer fencing. */
#define PYUMI_BANK_SIZE (16u*1024u*1024u)
#define PYUMI_PAYLOAD_CAP (8u*1024u*1024u)
typedef struct {
    const unsigned char *down;
    unsigned char *up;
    uint64_t generation, invocation;
    unsigned hold, state;
} pyumi_bank;
/* Return 1 for success, 0 for pending (execute/ack), -1 for permanent fault. */
int pyumi_bank_ready(pyumi_bank *,const void *down,void *up,size_t size);
int pyumi_bank_execute(pyumi_bank *, void *handler);
int pyumi_bank_ack(pyumi_bank *);
#endif
