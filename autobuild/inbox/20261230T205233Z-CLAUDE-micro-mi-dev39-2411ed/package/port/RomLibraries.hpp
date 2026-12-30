#pragma once
#include <stddef.h>
#include <stdint.h>
#include "StaticLibraries.hpp"
namespace umi {
// Trusted parent-provisioned immutable ELF file, with its PT_LOAD pages at
// base+p_vaddr. Parent verifies identity and installs R/RX mappings before bind.
// No job-provided addresses, loader search, relocations or dynamic linking.
struct RomLibrary { const char *name; const unsigned char *base; size_t bytes;
                    const char *const *exports; size_t count; };
struct RomLayout { size_t exec_offset, exec_size; };
// Read-only structural admission for the deliberately narrow ROM1 profile.
// Does not prove code safety or authenticate the parent manifest.
bool inspect_rom(const RomLibrary &, RomLayout &);
// Combine static and approved ROM entries at generation startup, once only.
// All inputs and names must remain valid and immutable for the generation.
bool bind_rom_libraries(const StaticLibrary *,size_t,const RomLibrary *,size_t);
}
