#include "LogSlots.hpp"
namespace {
struct Slot { unsigned char bytes[umi::log_slot_capacity]; size_t length; uint64_t dropped; };
Slot slots[4];
uint64_t generation=0, invocation=0, last=0;
enum class Phase { Idle, Active, Finished }; Phase phase=Phase::Idle;
void clear(Slot &s){for(size_t i=0;i<sizeof s.bytes;++i)s.bytes[i]=0;s.length=0;s.dropped=0;}
bool index(umi::LogSlot slot,unsigned &i){i=static_cast<unsigned>(slot);return i<4;}
}
namespace umi {
bool init_log_slots(uint64_t g){if(!g||generation)return false;generation=g;return true;}
bool begin_log_attempt(uint64_t inv){if(!generation||phase!=Phase::Idle||!inv||inv<=last)return false;invocation=last=inv;phase=Phase::Active;return true;}
bool finish_log_attempt(uint64_t inv){if(phase!=Phase::Active||inv!=invocation)return false;phase=Phase::Finished;return true;}
bool release_log_attempt(uint64_t inv){if(phase!=Phase::Finished||inv!=invocation)return false;clear(slots[2]);clear(slots[3]);invocation=0;phase=Phase::Idle;return true;}
bool append_log(LogSlot slot,const char *data,size_t n){unsigned i;if(!generation||!index(slot,i)||(i>=2&&phase!=Phase::Active)||(n&&!data))return false;auto &s=slots[i];if(n>sizeof s.bytes-s.length){uint64_t count=uint64_t(n);s.dropped=count>UINT64_MAX-s.dropped?UINT64_MAX:s.dropped+count;return false;}for(size_t j=0;j<n;++j)s.bytes[s.length+j]=static_cast<unsigned char>(data[j]);s.length+=n;return true;}
bool view_log(LogSlot slot,LogView &v){unsigned i;if(!generation||!index(slot,i)||(i>=2&&phase!=Phase::Finished))return false;const auto &s=slots[i];v={s.bytes,s.length,s.dropped,generation,i>=2?invocation:0};return true;}
bool log_console_sink(void *,int fd,const char *p,size_t n){if(fd!=1&&fd!=2)return false;unsigned i=(phase==Phase::Active?2u:0u)+unsigned(fd-1);return append_log(static_cast<LogSlot>(i),p,n);}
}
