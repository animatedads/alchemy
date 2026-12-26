#ifndef CRX_SLOTS_H
#define CRX_SLOTS_H
#include "task2.h"
#define CRX_SLOT_MAX 64u
#define CRX_SLOT_BYTES (1u<<20)
#define CRX_SLOT_NAME 249u
typedef struct { unsigned kind,cap; const unsigned char *name,*data; size_t name_len,size; } crx_slot;
typedef struct { size_t count; crx_slot items[CRX_SLOT_MAX]; int destination; } crx_slots;
/* All spans borrow the immutable private request snapshot. */
int crx_slots_decode(crx_slots *,crx2_task *,const unsigned char *wrapper,size_t wrapper_len,
                     const unsigned char *descs,size_t desc_len,size_t count);
/* Publish exports after the response header and result, within the supplied
 * capacity. No writes are made when the result exceeds the destination. */
int crx_slots_export(const crx_slots *,const unsigned char *result,size_t result_len,
                     unsigned char *out,size_t capacity,size_t *written,unsigned *count);
#endif
