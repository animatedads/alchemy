#pragma once
#include <stddef.h>
#include "rexx.h"
namespace umi {
// Native image provisioning only; no address supplied by a work envelope.
enum class CallbackKind { Exit, Subcom };
struct NamedCallback { CallbackKind kind; const char *name; REXXPFN entry; };
bool bind_callbacks(const NamedCallback *,size_t);
}
