#ifndef CREXX_UMI_BANK_H
#define CREXX_UMI_BANK_H
#include <stddef.h>
#include <stdint.h>
#define CRX_BANK_SIZE (16u << 20)
#define CRX_PROGRAM_CAP (256u << 10)
/* Private state, zero-initialize once for each generation. DOWN is immutable
 * after publication. UP and DOWN must be disjoint, pinned bank mappings. */
typedef struct {
    const unsigned char *down;
    unsigned char *up;
    uint64_t generation, invocation, service_seq;
    unsigned hold, state, service_available;
} crx_bank;
/* 1 success, 0 pending, -1 permanent fault. */
int crx_bank_ready(crx_bank *,const void *down,void *up,size_t size);
int crx_bank_execute(crx_bank *);
int crx_bank_ack(crx_bank *);
#endif
