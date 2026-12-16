#pragma once
#include <stdint.h>
#include <stddef.h>
namespace umi_mail {
// Fixed-size views into a private, stable input snapshot; no allocation.
struct Text { const char* p; uint32_t n; };
struct Bulk { uint64_t off,len; Text sha; };
enum class Op { Load, Run };
struct Invocation { Op op; uint64_t gen,inv,step,attempt,deadline_ms; Text package_sha,entry,job,keys; Bulk bulk; };
// Parse complete LF-terminated ASCII record, exact field set, no duplicates.
// The caller copies the slot input before parsing, and owns this snapshot.
bool parse(const char*,uint32_t,uint64_t gen,uint64_t inv,uint64_t input_capacity,Invocation&);
}
