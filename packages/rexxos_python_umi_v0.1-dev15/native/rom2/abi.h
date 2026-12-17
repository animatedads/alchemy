/* RexxOS fixed-address commissioning profile, architecture Tom Dyer.
 * Native modules are trusted generation provisioning, not job-provided code. */
#ifndef PYUMI_ROM2_ABI_H
#define PYUMI_ROM2_ABI_H
#include <stdint.h>
#define ROM2_TEXT UINT64_C(0x102000000)
#define ROM2_CONST UINT64_C(0x102200000)
#define ROM2_DATA UINT64_C(0x103000000)
#define ROM2_CAP UINT64_C(0x200000)
#define ROM2_ABI UINT64_C(0x0003130500000001)
#define ROM2_MAGIC UINT64_C(0x3130304d4f523250)
#define ROM2_STATE_MAGIC UINT64_C(0x3130304154414432)
struct rom2_header {
 uint64_t magic,abi,entry,data;
 uint64_t module_create,as_ulong,from_ulong,err_occurred,build_value;
};
struct rom2_state_header { uint64_t magic,abi; };
#endif
