#pragma once
#include <stddef.h>
namespace umi {
// Trusted boot-time static linking catalog. All addresses are supplied by the
// native image, never by a job or mailbox. Tables live for the generation.
struct StaticSymbol { const char *name; void *address; };
struct StaticLibrary { const char *name; const StaticSymbol *symbols; size_t count; };
bool bind_libraries(const StaticLibrary *,size_t);
}
