#pragma once
#include <stddef.h>
#include <stdint.h>
namespace umi {
// Explicitly routed library console writes; no ambient global stdout owner.
// A trusted native call wrapper supplies the context, never RUN data.
constexpr size_t library_log_capacity=16384, library_log_header=32;
using LibraryLogClock=bool (*)(void *,uint64_t &); // monotonic microseconds since generation origin
struct LibraryLogContext { uint64_t generation,invocation; size_t library; };
struct LibraryLogView { const char *name; const unsigned char *bytes; size_t length;
 uint64_t generation,dropped_records,dropped_bytes,last_sequence; };
bool init_library_logs(uint64_t,const char *const *,size_t,LibraryLogClock,void *);
bool begin_library_log_attempt(uint64_t);
bool finish_library_log_attempt(uint64_t);
bool library_log_context(size_t,LibraryLogContext &);
// C-callable callback: return 1 if a whole chunk was recorded, 0 otherwise.
extern "C" int umi_library_console(void *,int,const char *,size_t);
// Caller must have quiesced the guest and collected a stable private copy.
// No active attempt; clearing preserves sequence and timestamp continuity.
bool view_library_log(size_t,LibraryLogView &);
bool clear_library_log(size_t,uint64_t expected_last_sequence);
}
