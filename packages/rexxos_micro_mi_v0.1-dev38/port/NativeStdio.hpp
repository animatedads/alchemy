#pragma once
#include <stddef.h>
namespace umi {
// Bind once before interpreter startup. The sink must consume the bytes synchronously.
// Production binds routed_console_sink, never a host FILE or descriptor.
using StdioSink=bool (*)(void *,int,const char *,size_t);
bool bind_native_stdio(StdioSink,void *);
}
