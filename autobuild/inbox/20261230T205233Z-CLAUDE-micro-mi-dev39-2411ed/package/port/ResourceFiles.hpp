#pragma once
#include <stddef.h>
namespace umi {
// Trusted immutable resource catalog, bound once per fresh execution environment.
// No host path discovery, storage fabric access or cross-generation state.
struct ResourceFile { const char *name; const unsigned char *bytes; size_t length; };
using ConsoleSink = bool (*)(void *, int, const char *, size_t);
// A declared slot is private mutable workspace, never a host path or live mailbox.
// Backing storage and names must remain valid and disjoint for this generation.
struct WorkSlot { const char *name; unsigned char *bytes; size_t capacity; size_t length; bool present; };
bool bind_work_slots(const WorkSlot *, size_t);
// Parent-controlled invocation boundary: activities must be quiesced first.
// All writable contents are cleared; old stream handles become invalid.
bool reset_work_slots();
// Fixed catalogue indices, absent work slots excluded. Borrowed name valid for generation.
constexpr size_t resource_index_limit=320;
bool resource_at(size_t index,const char *&name,size_t &length,bool &writable);
unsigned resource_epoch();
bool resource_writable(const char *);
bool resource_length(const char *,size_t &);
bool bind_resources(const ResourceFile *, size_t, ConsoleSink = nullptr, void * = nullptr);
}
