#pragma once
#include <stddef.h>
#include <stdint.h>
namespace umi {
// Dedicated private append-only slots. Not part of the ordinary file catalogue.
// Calls are serialized by the single-vCPU cooperative runtime. Export only when quiesced.
enum class LogSlot : unsigned { RuntimeEvents, RuntimeErrors, JobOutput, JobErrors };
constexpr size_t log_slot_capacity=16384;
struct LogView { const unsigned char *bytes; size_t length; uint64_t dropped; uint64_t generation; uint64_t invocation; };
bool init_log_slots(uint64_t generation);
bool begin_log_attempt(uint64_t invocation);
bool finish_log_attempt(uint64_t invocation);
// Trusted transport calls after collecting the job's frozen log views, or explicit discard.
bool release_log_attempt(uint64_t invocation);
bool append_log(LogSlot, const char *, size_t);
bool view_log(LogSlot, LogView &);
// SysFile console callback: outside an attempt -> runtime; during attempt -> job.
bool log_console_sink(void *, int, const char *, size_t);
}
