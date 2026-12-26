#ifndef CREXX_UMI_TASK_H
#define CREXX_UMI_TASK_H
#include <stddef.h>
#include <stdint.h>
#include "rxvml.h"
#define CRX_TASK_DESCRIPTOR_MAX 256
#define CRX_TASK_ARG_MAX 16
#define CRX_TASK_CAP (16+CRX_TASK_DESCRIPTOR_MAX+8*CRX_TASK_ARG_MAX)
typedef struct {
    char descriptor[CRX_TASK_DESCRIPTOR_MAX+1];
    size_t argc;
    int64_t argv[CRX_TASK_ARG_MAX];
} crx_task;
/* Decode only required, non-reference .int arguments and .int return.
 * Return 1 on success, 0 on malformed/unsupported request. */
int crx_task_decode(crx_task *task,const void *data,size_t size);
/* The caller supplies an admitted, already-loaded context. Returns 0 only
 * after the actual RXVML invocation and integer extraction succeed. */
int crx_task_invoke(rxvml_context *ctx,const crx_task *task,unsigned char result[16]);
#endif
