#ifndef CRX_TASK2_H
#define CRX_TASK2_H
#include "task.h"
#define CRX2_STRING_MAX (64u*1024u)
#define CRX2_CAP (128u*1024u)
#define CRX2_INT 1u
#define CRX2_STRING 2u
typedef struct { unsigned type; const unsigned char *data; size_t size; } crx2_value;
typedef struct {
    char descriptor[CRX_TASK_DESCRIPTOR_MAX+1];
    unsigned result_type;
    size_t count;
    crx2_value args[CRX_TASK_ARG_MAX];
} crx2_task;
/* Argument spans borrow the private request snapshot until invocation completes. */
int crx2_decode(crx2_task *,const void *,size_t);
int crx2_invoke(rxvml_context *,const crx2_task *,unsigned char **,size_t *);
#endif
