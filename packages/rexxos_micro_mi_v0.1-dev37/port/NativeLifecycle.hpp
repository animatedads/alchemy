#pragma once
namespace umi {
// Private process environment, no inheritance. Call reset only when quiesced.
constexpr unsigned environment_slots = 32;
constexpr unsigned environment_name_max = 63;
constexpr unsigned environment_value_max = 1023;
void reset_environment() noexcept;
}

#include <stddef.h>
namespace umi {
constexpr size_t environment_snapshot_size = environment_slots*(environment_name_max+1+environment_value_max+1);
bool save_environment(void *,size_t) noexcept;
bool restore_environment(const void *,size_t) noexcept;
}
