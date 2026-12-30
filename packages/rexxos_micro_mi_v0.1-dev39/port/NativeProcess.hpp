#pragma once
#include <stdint.h>
namespace umi {
// Optional CPU-consumption source, in microseconds. Must measure consumption,
// not wall time or elapsed time across a scheduler wait. One bind/generation.
using CpuAccounting = bool(*)(void*,uint64_t&);
bool bind_cpu_accounting(CpuAccounting source,void* context) noexcept;
// Reset only when the runtime has quiesced; legacy PRNG is NOT entropy.
void reset_native_random() noexcept;
}
