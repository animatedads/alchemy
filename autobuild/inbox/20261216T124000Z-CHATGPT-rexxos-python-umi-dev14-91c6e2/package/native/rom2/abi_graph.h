/* Architecture Tom Dyer. Fixed two-node ROM2 graph commissioning witness. */
#ifndef PYUMI_ROM2_GRAPH_ABI_H
#define PYUMI_ROM2_GRAPH_ABI_H
#include "abi.h"
#define PROVIDER_TEXT UINT64_C(0x102400000)
#define PROVIDER_CONST UINT64_C(0x102600000)
#define PROVIDER_DATA UINT64_C(0x103200000)
#define GRAPH_ABI UINT64_C(0x0003130500000002)
#define PROVIDER_MAGIC UINT64_C(0x313030564f525032)
#define PROVIDER_STATE_MAGIC UINT64_C(0x3130305453565032)
#define PROVIDER_ABI UINT64_C(1)
struct provider_exports { uint64_t push,total,count,seed,reset; };
struct provider_header {
 uint64_t magic,abi,data;
 struct provider_exports exports;
};
struct rom2_graph_header {
 struct rom2_header module;
 uint64_t provider_abi,provider_header;
 struct provider_exports imports;
};
#endif
