#pragma once
#include <stddef.h>
namespace umi {
// Trusted generation provisioning, not the legacy PRNG. The provider must
// supply genuine entropy or fail. No retry through host devices.
using EntropySource = bool(*)(void*,unsigned char*,size_t);
bool bind_entropy(EntropySource,void*) noexcept;
using TerminationSink = void(*)(int);
bool bind_termination(TerminationSink) noexcept;
}
