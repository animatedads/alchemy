#include "RomLibraries.hpp"
#include "LibraryLogs.hpp"
#include "SysLibrary.hpp"
#include <stdint.h>
#ifndef UMI_NATIVE_PROBE
#include <cstdio>
#include <sys/mman.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#endif
namespace {
const char *const a_names[]={"umi_sum","umi_accumulate","umi_console_a"};const char *const b_names[]={"umi_product","umi_console_b"};
unsigned char scratch[65536];
uint64_t get(const unsigned char *p,size_t off,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;i++)v|=uint64_t(p[off+i])<<(8*i);return v;}
void put(unsigned char *p,size_t off,uint64_t val,unsigned n){for(unsigned i=0;i<n;i++)p[off+i]=val>>(8*i);}
uint64_t tick=0; bool time_ok=true;
bool log_clock(void *,uint64_t &v){v=tick;return time_ok;}
int library_logs(SysLibrary &x,SysLibrary &y){
 using namespace umi;using Emit=int (*)(int (*)(void *,int,const char *,size_t),void *);
 auto a=reinterpret_cast<Emit>(x.getProcedure("umi_console_a"));auto b=reinterpret_cast<Emit>(y.getProcedure("umi_console_b"));
 const char *names[]={"math-a.so","math-b.so"};const char *dup[]={"math-a.so","math-a.so"};
 if(!a||!b||init_library_logs(42,dup,2,log_clock,nullptr)||!init_library_logs(42,names,2,log_clock,nullptr)||init_library_logs(43,names,2,log_clock,nullptr))return 30;
 LibraryLogContext startup{};LibraryLogView v{};
 if(!library_log_context(0,startup)||!a(umi_library_console,&startup)||!view_library_log(0,v)||v.length!=35||get(v.bytes,8,8)!=0||!clear_library_log(0,1))return 31;
 uint64_t seqA=1,seqB=0;LibraryLogContext old{};
 for(uint64_t inv=1;inv<=100;inv++){
  if(!begin_library_log_attempt(inv)||begin_library_log_attempt(inv)||view_library_log(0,v)||clear_library_log(0,seqA))return 32;
  LibraryLogContext ca{},cb{};if(!library_log_context(0,ca)||!library_log_context(1,cb)||library_log_context(2,cb)||a(umi_library_console,&startup)||(inv>1&&a(umi_library_console,&old)))return 33;
  old=ca;
  uint64_t first=tick+1;
  for(unsigned k=0;k<100;k++){++tick;if(!a(umi_library_console,&ca))return 34;++tick;if(!b(umi_library_console,&cb))return 35;}
  if(inv==100){time_ok=false;if(a(umi_library_console,&ca))return 36;time_ok=true;--tick;if(b(umi_library_console,&cb))return 37;++tick;
   static char huge[library_log_capacity];if(umi_library_console(&ca,1,huge,sizeof huge))return 38;
  }
  if(!finish_library_log_attempt(inv)||finish_library_log_attempt(inv)||a(umi_library_console,&ca)||begin_library_log_attempt(inv))return 39;
  for(size_t i=0;i<2;i++){
   size_t chunk=i?8:3;uint64_t &seq=i?seqB:seqA;
   if(!view_library_log(i,v)||v.generation!=42||v.length!=100*(32+chunk)||v.last_sequence!=seq+100||v.dropped_records!=(inv==100?(i?1u:2u):0u)||v.dropped_bytes!=(inv==100?(i?8u:library_log_capacity+3):0u))return 40;
   for(unsigned k=0;k<100;k++){const auto *p=v.bytes+k*(32+chunk);if(get(p,0,8)!=first+2*k+i||get(p,8,8)!=inv||get(p,16,8)!=seq+k+1||get(p,24,4)!=i+1||get(p,28,4)!=chunk)return 41;
    const char *expected=i?"B error\n":"A\0B";for(size_t j=0;j<chunk;j++)if(p[32+j]!=static_cast<unsigned char>(expected[j]))return 42;}
   seq+=100;if(clear_library_log(i,seq-1)||!clear_library_log(i,seq)||!view_library_log(i,v)||v.length||v.dropped_records||v.dropped_bytes)return 43;
   for(size_t j=0;j<library_log_capacity;j++)if(v.bytes[j])return 44;
  }
 }
 // Retention across successive attempts without collection; exact capacity.
 LibraryLogContext ca{},cb{};static char full[library_log_capacity-library_log_header-35];
 if(!begin_library_log_attempt(101)||!library_log_context(0,ca)||!a(umi_library_console,&ca)||!finish_library_log_attempt(101)||!begin_library_log_attempt(102)||!library_log_context(0,ca)||!library_log_context(1,cb))return 45;
 ++tick;if(!umi_library_console(&ca,1,full,sizeof full)||a(umi_library_console,&ca)||!b(umi_library_console,&cb)||!finish_library_log_attempt(102))return 46;
 if(!view_library_log(0,v)||v.length!=library_log_capacity||v.dropped_records!=1||v.dropped_bytes!=3||get(v.bytes,8,8)!=101||get(v.bytes+35,8,8)!=102||!clear_library_log(0,v.last_sequence))return 47;
 if(!view_library_log(1,v)||v.length!=40||v.dropped_records||get(v.bytes,8,8)!=102||!clear_library_log(1,v.last_sequence))return 48;
 return 0;
}
unsigned long builtin(unsigned long x){return x+1;}
int run(const unsigned char *a,size_t an,const unsigned char *b,size_t bn){
 using namespace umi;RomLibrary libs[]={{"math-a.so",a,an,a_names,3},{"math-b.so",b,bn,b_names,2}};RomLayout al{},bl{};
 if(!inspect_rom(libs[0],al)||!inspect_rom(libs[1],bl)||an>sizeof(scratch))return 1;
 // Every prefix shorter than the complete section table must reject.
 size_t end=get(a,40,8)+get(a,60,2)*64;for(size_t i=0;i<end;i++){RomLibrary bad=libs[0];bad.bytes=i;RomLayout untouched{123,456};if(inspect_rom(bad,untouched)||untouched.exec_offset!=123||untouched.exec_size!=456)return 2;}
 RomLibrary bad=libs[0];bad.base=scratch;for(size_t i=0;i<an;i++)scratch[i]=a[i];auto ph=get(a,32,8);auto sh=get(a,40,8);size_t dyn=0;for(size_t i=0;i<3;i++)if(get(a,ph+56*i,4)==2)dyn=get(a,ph+56*i+8,8);if(!dyn)return 3;
 // Reject a malformed or unsupported profile; no invocation from mutated data.
 struct Case{size_t pos;uint64_t value;unsigned n;};Case cases[]={{0,0,4},{18,3,2},{ph+4,6,4},{ph+40,UINT64_MAX,8},{ph+56+16,1,8},{dyn,1,8},{dyn,7,8},{sh+64+8,3,8},{40,UINT64_MAX,8},{60,65535,2}};
 for(auto c:cases){auto old=get(scratch,c.pos,c.n);put(scratch,c.pos,c.value,c.n);RomLayout tmp{};if(inspect_rom(bad,tmp))return 4;put(scratch,c.pos,old,c.n);}
 const char *const missing[]={"does_not_exist"};bad=libs[0];bad.exports=missing;bad.count=1;if(inspect_rom(bad,al))return 5;
 StaticSymbol sym[]={ {"builtin",reinterpret_cast<void*>(builtin)} };StaticLibrary stat[]={ {"builtin",sym,1} };
 RomLibrary dup[]={libs[0],libs[0]};if(bind_rom_libraries(stat,1,dup,2)||!bind_rom_libraries(stat,1,libs,2)||bind_rom_libraries(stat,1,libs,2))return 6;
 SysLibrary x,y,z;if(!x.load("math-a.so")||!y.load("math-b.so")||!z.load("builtin"))return 7;
 auto sum=reinterpret_cast<unsigned long(*)(unsigned long,unsigned long)>(x.getProcedure("umi_sum"));auto accum=reinterpret_cast<unsigned long(*)(unsigned long*,unsigned long)>(x.getProcedure("umi_accumulate"));auto prod=reinterpret_cast<unsigned long(*)(unsigned long,unsigned long)>(y.getProcedure("umi_product"));auto bi=reinterpret_cast<unsigned long(*)(unsigned long)>(z.getProcedure("builtin"));
 if(!sum||!accum||!prod||!bi||x.getProcedure("umi_product")||y.getProcedure("umi_sum")||x.getProcedure("unknown"))return 8;
 unsigned long state1=0,state2=100;for(unsigned long i=0;i<10000;i++){if(sum(i,3)!=i+3||prod(i,7)!=i*7||bi(i)!=i+1||accum(&state1,1)!=i+1||accum(&state2,2)!=102+2*i)return 9;}
 int log_rc=library_logs(x,y);if(log_rc)return log_rc;
 if(!x.unload()||x.getProcedure("umi_sum")||!x.load("math-a.so")||!x.getProcedure("umi_sum"))return 10;
 for(size_t i=0;i<an;i++)if(scratch[i]!=a[i])return 11;
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" const unsigned char rom_a_start[],rom_a_end[],rom_b_start[],rom_b_end[];
extern "C" int eh_host_main(){return run(rom_a_start,rom_a_end-rom_a_start,rom_b_start,rom_b_end-rom_b_start);}
#else
int main(){const char *paths[]={"build/rom-a.so","build/rom-b.so"};const char *names[]={"math-a.so","math-b.so"};const char *const *exp[]={a_names,b_names};size_t counts[]={3,2},n[2];const unsigned char *p[2];for(int i=0;i<2;i++){int fd=open(paths[i],O_RDONLY);struct stat st{};if(fd<0||fstat(fd,&st)||st.st_size<=0)return 20;n[i]=st.st_size;void *m=mmap(nullptr,n[i],PROT_READ,MAP_PRIVATE,fd,0);close(fd);if(m==MAP_FAILED)return 21;p[i]=static_cast<const unsigned char*>(m);umi::RomLibrary r{names[i],p[i],n[i],exp[i],counts[i]};umi::RomLayout l{};if(!umi::inspect_rom(r,l)||mprotect(static_cast<unsigned char*>(m)+l.exec_offset,l.exec_size,PROT_READ|PROT_EXEC))return 22;}
 int rc=run(p[0],n[0],p[1],n[1]);if(rc)printf("FAIL %d\n",rc);else puts("PASS two approved ROM1 ELF libraries, 10000 calls per routine, private caller state, malformed profile rejection; 20000 timestamped library console records, 100 attempt lifecycles");return rc;}
#endif
