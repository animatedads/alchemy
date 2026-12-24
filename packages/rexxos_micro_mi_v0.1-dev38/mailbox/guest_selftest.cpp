#include "guest.hpp"
namespace umi_mail {
// Test fixture, never the production interpreter. Parent publication in this
// file is for the single-process boot witness only, not UmiHost.
namespace {
constexpr char sha[]="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
constexpr char load[]="v=1\ngen=7\ninv=1\nop=LOAD\npkg_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\npkg_off=0\npkg_len=1\n";
constexpr char run[]="v=1\ngen=7\ninv=2\nop=RUN\npkg_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\nentry=Main~run\njob=J1.P1\nstep=0\nattempt=1\nargs_off=0\nargs_len=4\nargs_sha256=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb\ndeadline_ms=1000\nkeys=\n";
constexpr char run3[]="v=1\ngen=7\ninv=3\nop=RUN\npkg_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\nentry=Main~run\njob=J1.P1\nstep=0\nattempt=1\nargs_off=0\nargs_len=4\nargs_sha256=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb\ndeadline_ms=1000\nkeys=\n";
constexpr char big[]="v=1\ngen=7\ninv=2\nop=RUN\npkg_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\nentry=Main~run\njob=J1.P1\nstep=0\nattempt=1\nargs_off=0\nargs_len=1048576\nargs_sha256=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb\ndeadline_ms=1000\nkeys=\n";
struct Backend { unsigned calls=0; uint8_t saved=0; unsigned mode=0; bool loaded=false; };
Result backend(void* ctx,const Invocation& c,const uint8_t* in,uint64_t n,uint8_t* out,uint64_t cap){
 auto& b=*static_cast<Backend*>(ctx);++b.calls;
 if(c.op==Op::Load){b.saved=in[0];b.loaded=true;return {Status::Ok,0,0,0,0,{nullptr,0}};}
 if(!b.loaded||c.package_sha.n!=64)return {Status::Refused,0,0,0,0,{nullptr,0}};
 for(unsigned i=0;i<64;++i)if(c.package_sha.p[i]!=sha[i])return {Status::Refused,0,0,0,0,{nullptr,0}};
 if(b.mode==1){out[0]=99;return {Status::RexxError,98,3,0,11,{"test\nerror",10}};}
 if(b.mode==2)return {Status::Ok,0,0,cap+1,0,{nullptr,0}};
 if(b.mode==3)return {static_cast<Status>(99),0,0,0,0,{nullptr,0}};
 if(n>cap)return {Status::OutTooBig,0,0,0,0,{nullptr,0}};
 for(uint64_t i=0;i<n;++i)out[i]=in[i]^b.saved;
 return {Status::Ok,0,0,n,1,{nullptr,0}};
}
void publish(runslot::Slot& s,uint64_t inv,const char* bytes,unsigned n){s.invocation=inv;s.length=n;for(unsigned i=0;i<n&&i<4096;++i)s.input[i]=static_cast<uint8_t>(bytes[i]);__atomic_store_n(&s.phase,runslot::READY,__ATOMIC_RELEASE);}
void empty(runslot::Slot& s){__atomic_store_n(&s.phase,runslot::EMPTY,__ATOMIC_RELEASE);}
bool response(const runslot::Slot& s,const char* expected){if(__atomic_load_n(&s.phase,__ATOMIC_ACQUIRE)!=runslot::DONE||s.result_code||s.result_length>4096)return false;unsigned i=0;while(expected[i]){if(i>=s.result_length||s.output[i]!=static_cast<uint8_t>(expected[i]))return false;++i;}return i==s.result_length;}
bool has(const runslot::Slot& s,const char* field){for(unsigned i=0;i<s.result_length;++i){unsigned j=0;while(field[j]&&i+j<s.result_length&&s.output[i+j]==static_cast<uint8_t>(field[j]))++j;if(!field[j])return true;}return false;}
unsigned once(unsigned mode){
 runslot::Slot s{};s.epoch=7;uint8_t in[64]{},out[64]{};Backend b{};Guest g;
 if(!g.bind(s,7,in,out,64,backend,&b)||g.bind(s,7,in,out,64,backend,&b)||g.poll()!=Poll::Idle)return 1;
 in[0]=0x5a;publish(s,1,load,sizeof load-1);
 if(g.poll()!=Poll::Completed||!response(s,"v=1\ngen=7\ninv=1\nstatus=OK\ncode=\nmsg=\nout_off=0\nout_len=0\nout_sha256=\nsteps=0\n")||b.calls!=1||g.poll()!=Poll::Idle)return 2;
 empty(s);for(unsigned i=0;i<4;++i)in[i]=static_cast<uint8_t>(i);publish(s,2,run,sizeof run-1);
 if(g.poll()!=Poll::Completed||!response(s,"v=1\ngen=7\ninv=2\nstatus=OK\ncode=\nmsg=\nout_off=0\nout_len=4\nout_sha256=\nsteps=1\n")||b.calls!=2)return 3;
 for(unsigned i=0;i<4;++i)if(out[i]!=(i^0x5a))return 4;
 empty(s);b.mode=mode;publish(s,3,run3,sizeof run3-1);
 if(mode==0)s.input[0]='x';
 if(g.poll()!=Poll::Completed||!has(s,mode==1?"status=REXX_ERROR\ncode=98.3\nmsg=test?error\n":mode==2?"status=OUT_TOO_BIG\n":"status=REFUSED\n")||!has(s,"out_len=0\n")||b.calls!=(mode==0?2u:3u))return 5;
 for(auto c:out)if(c)return 6;
 empty(s);publish(s,3,run3,sizeof run3-1);
 if(g.poll()!=Poll::Fault||g.poll()!=Poll::Fault)return 7;
 return 0;
}
alignas(64) uint8_t big_in[1048576],big_out[1048576];
unsigned large(){runslot::Slot s{};s.epoch=7;Backend b{};Guest g;if(!g.bind(s,7,big_in,big_out,sizeof big_in,backend,&b))return 8;big_in[0]=0x5a;publish(s,1,load,sizeof load-1);if(g.poll()!=Poll::Completed)return 9;empty(s);for(unsigned i=0;i<sizeof big_in;++i)big_in[i]=static_cast<uint8_t>(i);publish(s,2,big,sizeof big-1);if(g.poll()!=Poll::Completed||!has(s,"out_len=1048576\n"))return 10;for(unsigned i=0;i<sizeof big_out;++i)if(big_out[i]!=static_cast<uint8_t>(i^0x5a))return 11;return 0;}
}
unsigned guest_selftest(unsigned suites){for(unsigned i=0;i<suites;++i){auto rc=once(i%4);if(rc)return rc;}return large();}
}
