#pragma once
#include "run_slot.hpp"
#include "envelope.hpp"
namespace umi_mail {
// Backend is trusted native interpreter adapter, NOT a network service. It must
// copy loaded package bytes into private generation-scoped state before return.
// Views into Invocation/input are valid only during the callback.
enum class Status : uint8_t { Ok, RexxError, Trap, OutTooBig, Refused };
struct Result { Status status; uint32_t error_major,error_minor; uint64_t length,steps; Text message; };
using Execute = Result (*)(void*,const Invocation&,const uint8_t*,uint64_t,uint8_t*,uint64_t);
enum class Poll { Idle, Completed, Fault };
class Guest {
    runslot::Slot* slot_=nullptr;
    const uint8_t* input_=nullptr; uint8_t* output_=nullptr;
    uint64_t cap_=0, gen_=0, last_=0;
    bool fault_=false;
    Execute execute_=nullptr; void* context_=nullptr;
    char snapshot_[runslot::CAP]{};
    char reply_[runslot::CAP]{};
public:
    Guest()=default;
    Guest(const Guest&)=delete; Guest& operator=(const Guest&)=delete;
    // Called once per clean guest generation. Parent provides mapped regions,
    // owns permissions and fences all writers before changing the generation.
    bool bind(runslot::Slot&,uint64_t generation,const uint8_t* in,uint8_t* out,uint64_t half_capacity,Execute,void*);
    Poll poll();
};
unsigned guest_selftest(unsigned suites);
}
