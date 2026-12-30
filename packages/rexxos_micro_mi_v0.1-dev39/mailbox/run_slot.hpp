#pragma once
#include <stdint.h>
#include <stddef.h>
namespace runslot {
constexpr uint32_t CAP=4096;
enum Phase:uint32_t { EMPTY, READY, RUNNING, DONE };
struct alignas(64) Slot {
 uint32_t phase, length; uint64_t epoch, invocation; uint32_t result_length, result_code;
 uint8_t reserved[32]; uint8_t input[CAP], output[CAP];
};
static_assert(sizeof(Slot)==8256 && alignof(Slot)==64 && offsetof(Slot,phase)==0 && offsetof(Slot,length)==4 && offsetof(Slot,epoch)==8 && offsetof(Slot,invocation)==16 && offsetof(Slot,result_length)==24 && offsetof(Slot,result_code)==28 && offsetof(Slot,input)==64 && offsetof(Slot,output)==4160,"slot ABI");
static_assert(__atomic_always_lock_free(4,nullptr),"lock-free state");
// Control is kept only in supervisor memory, never in guest RAM.
struct Control { uint64_t epoch, invocation; bool active, faulted; };
uint32_t phase(const Slot&);
// Caller must have revoked old mappings and drained every old writer first.
bool reset_quiesced(Control&,Slot&,uint64_t new_epoch);
bool submit(Control&,Slot&,uint64_t invocation,const void*,uint32_t);
bool begin(Slot&,uint64_t epoch,uint64_t invocation);
bool finish(Slot&,uint64_t epoch,uint64_t invocation,uint32_t code,const void*,uint32_t);
bool collect(Control&,Slot&,void*,uint32_t capacity,uint32_t& length,uint32_t& code);
// Supervisor observes a crash; guest cannot acknowledge or clear this fault.
void fault(Control&);
}
