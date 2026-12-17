#ifndef PYUMI_MEMORY_ABI_H
#define PYUMI_MEMORY_ABI_H
#include "arena.h"
/* One binding per native guest; all libc and CPython domain allocations share
 * the same bounded arena. Not a host malloc interposer. */
int pyumi_bind_memory_abi(umi_arena *);
#endif
