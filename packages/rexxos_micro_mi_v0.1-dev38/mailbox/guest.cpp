#include "guest.hpp"
namespace umi_mail {
static void copy(void* d,const void* s,size_t n){auto a=static_cast<uint8_t*>(d);auto b=static_cast<const uint8_t*>(s);while(n--)*a++=*b++;}
static void clear(void* p,size_t n){auto a=static_cast<volatile uint8_t*>(p);while(n--)*a++=0;}
static bool range(uintptr_t a,uint64_t n){return a&&n&&n<=UINTPTR_MAX-a;}
static bool separate(uintptr_t a,uint64_t an,uintptr_t b,uint64_t bn){return a+an<=b||b+bn<=a;}
static const char* name(Status s){switch(s){case Status::Ok:return "OK";case Status::RexxError:return "REXX_ERROR";case Status::Trap:return "TRAP";case Status::OutTooBig:return "OUT_TOO_BIG";case Status::Refused:return "REFUSED";}return nullptr;}
struct Writer {
 char* p; uint32_t n=0; bool good=true;
 void ch(char c){if(n==runslot::CAP){good=false;return;}p[n++]=c;}
 void str(const char* s){while(*s)ch(*s++);}
 void number(uint64_t v){char rev[20];unsigned i=0;do{rev[i++]=char('0'+v%10);v/=10;}while(v);while(i)ch(rev[--i]);}
 void field(const char* k,uint64_t v){str(k);number(v);ch('\n');}
};
static Result refused(){return {Status::Refused,0,0,0,0,{"invalid invocation or backend result",sizeof("invalid invocation or backend result")-1}};}
bool Guest::bind(runslot::Slot& s,uint64_t gen,const uint8_t* in,uint8_t* out,uint64_t cap,Execute ex,void* ctx){
 auto a=reinterpret_cast<uintptr_t>(in), b=reinterpret_cast<uintptr_t>(out), c=reinterpret_cast<uintptr_t>(&s);
 if(slot_||!gen||!ex||!range(a,cap)||!range(b,cap)||!range(c,sizeof s)||!separate(a,cap,b,cap)||!separate(a,cap,c,sizeof s)||!separate(b,cap,c,sizeof s)||c%64||__atomic_load_n(&s.phase,__ATOMIC_ACQUIRE)!=runslot::EMPTY||s.epoch!=gen)return false;
 slot_=&s;gen_=gen;input_=in;output_=out;cap_=cap;execute_=ex;context_=ctx;return true;
}
Poll Guest::poll(){
 if(!slot_||fault_)return Poll::Fault;
 auto& s=*slot_;auto phase=__atomic_load_n(&s.phase,__ATOMIC_ACQUIRE);
 if(phase==runslot::EMPTY||phase==runslot::DONE)return Poll::Idle;
 if(phase!=runslot::READY){fault_=true;return Poll::Fault;}
 uint32_t ready=runslot::READY;
 if(!__atomic_compare_exchange_n(&s.phase,&ready,runslot::RUNNING,false,__ATOMIC_ACQ_REL,__ATOMIC_ACQUIRE)){fault_=true;return Poll::Fault;}
 const auto epoch=s.epoch, inv=s.invocation;const auto n=s.length;
 if(epoch!=gen_||!inv||inv<=last_){fault_=true;return Poll::Fault;}
 last_=inv;
 bool reserved=true;for(auto v:s.reserved)if(v)reserved=false;
 Invocation call{};Result r=refused();
 if(reserved&&n<=runslot::CAP&&n){copy(snapshot_,s.input,n);if(parse(snapshot_,n,gen_,inv,cap_,call)){
    r=execute_(context_,call,input_+call.bulk.off,call.bulk.len,output_,cap_);
    if(!name(r.status)||r.message.n>200||(r.message.n&&!r.message.p)||(r.status!=Status::RexxError&&(r.error_major||r.error_minor))||(r.status==Status::RexxError&&!r.error_major))r=refused();
    if(r.length>cap_)r={Status::OutTooBig,0,0,0,0,{nullptr,0}};
    if(call.op==Op::Load&&r.length)r=refused();
 }}
 if(r.status!=Status::Ok){clear(output_,cap_);r.length=0;}
 Writer w{reply_};w.str("v=1\n");w.field("gen=",gen_);w.field("inv=",inv);w.str("status=");w.str(name(r.status));w.str("\ncode=");if(r.error_major){w.number(r.error_major);w.ch('.');w.number(r.error_minor);}w.str("\nmsg=");for(uint32_t i=0;i<r.message.n;i++){unsigned char c=r.message.p[i];w.ch(c>=32&&c<=126?char(c):'?');}w.ch('\n');w.field("out_off=",0);w.field("out_len=",r.length);w.str("out_sha256=\n");w.field("steps=",r.steps);
 // Parent must preserve slot while RUNNING. A changed generation is a fault,
 // never publish a completion against the new generation.
 if(!w.good||s.epoch!=epoch||s.invocation!=inv||__atomic_load_n(&s.phase,__ATOMIC_ACQUIRE)!=runslot::RUNNING){fault_=true;return Poll::Fault;}
 clear(s.output,runslot::CAP);copy(s.output,reply_,w.n);s.result_length=w.n;s.result_code=0;clear(snapshot_,sizeof snapshot_);clear(reply_,sizeof reply_);__atomic_store_n(&s.phase,runslot::DONE,__ATOMIC_RELEASE);return Poll::Completed;
}
}
