/* Provider is an independently provisioned native library, not a module. */
#include "abi_graph.h"
#include "counter_dependency.h"
const struct provider_header provider_header __attribute__((section(".provider_header"),used))={
 PROVIDER_MAGIC,PROVIDER_ABI,PROVIDER_DATA,
 {(uintptr_t)counter_push,(uintptr_t)counter_total,(uintptr_t)counter_count,
  (uintptr_t)counter_seed,(uintptr_t)counter_reset}
};
struct rom2_state_header provider_state_header __attribute__((section(".state_header"),used))={
 PROVIDER_STATE_MAGIC,PROVIDER_ABI
};
