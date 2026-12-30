#include "ConsoleRoute.hpp"
#include "LogSlots.hpp"
#include "RomLibraries.hpp"
#include "SysLibrary.hpp"
#include "SysFile.hpp"
#include "ResourceFiles.hpp"
#ifndef UMI_NATIVE_PROBE
#include <pthread.h>
#include <cstdio>
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#else
extern "C" char stack_bottom[],stack_top[];
extern "C" const unsigned char rom_a_start[],rom_a_end[],rom_b_start[],rom_b_end[];
#endif
#ifdef UMI_STDIO_ROUTE
#include "NativeStdio.hpp"
#include <stdio.h>
#ifdef UMI_NATIVE_PROBE
#define NATIVE_FPRINTF fprintf
#define NATIVE_STDOUT stdout
#define NATIVE_STDERR stderr
#else
extern "C" int umi_fprintf(FILE*,const char*,...);
extern "C" FILE *umi_stdout,*umi_stderr;
#define NATIVE_FPRINTF umi_fprintf
#define NATIVE_STDOUT umi_stdout
#define NATIVE_STDERR umi_stderr
#endif
#endif
#define CHECK(c) do {if(!(c))return __LINE__;}while(0)
namespace {
using namespace umi;
using Emit=int(*)(int,const char *,...);
using LibFormat=int(*)(Emit,unsigned long);
LibFormat fa=nullptr,fb=nullptr;
struct TestClock {uint64_t tick=100;};
uint64_t now(void *p){return static_cast<TestClock*>(p)->tick;}
void idle(void *p,uint64_t t){static_cast<TestClock*>(p)->tick=t;}
uint64_t get(const unsigned char *p,unsigned n){uint64_t v=0;for(unsigned i=0;i<n;++i)v|=uint64_t(p[i])<<(8*i);return v;}
bool stream_write(int fd,const char *p,size_t n){SysFile f;if(fd==1)f.setStdOut();else f.setStdErr();size_t done=0;return f.write(p,n,done)&&done==n;}
bool equal(const unsigned char *p,const char *s,size_t n){for(size_t i=0;i<n;++i)if(p[i]!=static_cast<unsigned char>(s[i]))return false;return true;}
bool record(const LibraryLogView &v,size_t &off,uint64_t t,uint64_t inv,uint64_t seq,unsigned fd,const char *p,size_t n){
 if(off>v.length||v.length-off<32||n>v.length-off-32)return false;
 const auto *r=v.bytes+off;bool ok=get(r,8)==t&&get(r+8,8)==inv&&get(r+16,8)==seq&&get(r+24,4)==fd&&get(r+28,4)==n&&equal(r+32,p,n);off+=32+n;return ok;
}
alignas(16) unsigned char stack[128*1024];
struct Work {TestClock *clock;bool ok=false;};
void worker(void *p){auto &w=*static_cast<Work*>(p);auto &a=*Activities::active();
 if(a.library_console_context())return;
 if(!stream_write(1,"j",1))return;
 LibraryConsoleScope s(1);if(!s.valid()||fb(umi_native_console_printf,0xabc)!=8)return;
 w.clock->tick++; if(!a.yield()||!a.library_console_context()||a.library_console_context()->library!=1)return;
 #ifdef UMI_STDIO_ROUTE
 if(NATIVE_FPRINTF(NATIVE_STDERR,"%s","w")!=1)return;
#else
 if(!stream_write(2,"w",1))return;
#endif
 w.ok=true;
}
int run(const unsigned char *pa,size_t na,const unsigned char *pb,size_t nb){
 const char *exA[]={"umi_format_a"},*exB[]={"umi_format_b"};const char *names[]={"a.so","b.so"};
 RomLibrary libs[]={{names[0],pa,na,exA,1},{names[1],pb,nb,exB,1}};CHECK(bind_rom_libraries(nullptr,0,libs,2));
 SysLibrary aLib,bLib;CHECK(aLib.load(names[0])&&bLib.load(names[1]));fa=reinterpret_cast<LibFormat>(aLib.getProcedure(exA[0]));fb=reinterpret_cast<LibFormat>(bLib.getProcedure(exB[0]));CHECK(fa&&fb);
 Activities a;TestClock c;
#ifdef UMI_NATIVE_PROBE
 CHECK(a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{now,idle,&c}));
#else
 pthread_attr_t attr;void *base=nullptr;size_t n=0;CHECK(!pthread_getattr_np(pthread_self(),&attr));CHECK(!pthread_attr_getstack(&attr,&base,&n));CHECK(!pthread_attr_destroy(&attr));CHECK(a.init(base,n,{now,idle,&c}));
#endif
 CHECK(init_log_slots(5)&&init_library_logs(5,names,2,activity_log_clock,&a)&&bind_resources(nullptr,0,routed_console_sink));
 #ifdef UMI_STDIO_ROUTE
 CHECK(bind_native_stdio(routed_console_sink,nullptr));
#endif
 uint64_t out=0;CHECK(!activity_log_clock(nullptr,out)&&activity_log_clock(&a,out)&&out==100);
 CHECK(umi_native_console_write(1,"boot",4));
 uint64_t as=0,bs=0;
 for(uint64_t inv=1;inv<=1000;++inv){
  CHECK(begin_log_attempt(inv)&&begin_library_log_attempt(inv));
  #ifdef UMI_STDIO_ROUTE
  CHECK(NATIVE_FPRINTF(NATIVE_STDERR,"%s","job")==3);
#else
  CHECK(umi_native_console_write(2,"job",3));
#endif
  uint64_t t=c.tick;
  {LibraryConsoleScope root(0);CHECK(root.valid()&&!a.close());
   CHECK(fa(umi_native_console_printf,42)==7);
   {LibraryConsoleScope invalid(99);CHECK(!invalid.valid()&&a.library_console_context()->library==0);}
   {LibraryConsoleScope nested(1);CHECK(nested.valid()&&fb(umi_native_console_printf,0xabc)==8);}
   CHECK(a.library_console_context()->library==0);
   Work w{&c};auto id=a.spawn(stack,sizeof stack,worker,&w);CHECK(id&&a.yield());
   CHECK(a.library_console_context()->library==0&&!w.ok&&c.tick==t+1);
   #ifdef UMI_STDIO_ROUTE
   CHECK(NATIVE_FPRINTF(NATIVE_STDOUT,"%lld %zu %x %% %c",(-9223372036854775807LL-1),size_t(42),255u,'!')==30);
#else
   CHECK(umi_native_console_printf(1,"%lld %zu %x %% %c",(-9223372036854775807LL-1),size_t(42),255u,'!')==30);
#endif
   CHECK(umi_native_console_printf(1,"bad%n")==-1&&umi_native_console_printf(1,"%05d",1)==-1&&umi_native_console_printf(1,"%f")==-1&&umi_native_console_printf(1,"%l")==-1);
   static char too[1026];for(size_t i=0;i<1025;++i)too[i]='x';CHECK(umi_native_console_printf(1,"%s",too)==-1);
   CHECK(a.join(id)&&w.ok&&a.library_console_context()->library==0);
   CHECK(stream_write(1,"r",1));
  }
  CHECK(!a.library_console_context());
  CHECK(finish_log_attempt(inv)&&finish_library_log_attempt(inv));
  LibraryLogView v{};size_t off=0;
  CHECK(view_library_log(0,v)&&record(v,off,t,inv,++as,1,"A 42 ok",7)&&record(v,off,t+1,inv,++as,1,"-9223372036854775808 42 ff % !",30)&&record(v,off,t+1,inv,++as,1,"r",1)&&off==v.length&&v.dropped_records==0&&clear_library_log(0,as));
  off=0;CHECK(view_library_log(1,v)&&record(v,off,t,inv,++bs,2,"B abc -7",8)&&record(v,off,t,inv,++bs,2,"B abc -7",8)&&record(v,off,t+1,inv,++bs,2,"w",1)&&off==v.length&&clear_library_log(1,bs));
  LogView j{};CHECK(view_log(LogSlot::JobOutput,j)&&j.length==1&&j.bytes[0]=='j'&&view_log(LogSlot::JobErrors,j)&&j.length==3&&equal(j.bytes,"job",3)&&release_log_attempt(inv));
  ++c.tick;
 }
 // Clock rejection preserves attribution and does not pollute the runtime log.
 CHECK(begin_library_log_attempt(1001));
 {LibraryConsoleScope s(0);CHECK(s.valid());CHECK(activity_log_clock(&a,out));--c.tick;CHECK(!activity_log_clock(&a,out)&&!umi_native_console_write(1,"drop",4));++c.tick;CHECK(umi_native_console_write(1,"ok",2));CHECK(finish_library_log_attempt(1001));CHECK(!umi_native_console_write(1,"stale",5));}
 LibraryLogView v{};CHECK(view_library_log(0,v)&&v.dropped_records==1&&v.dropped_bytes==4&&v.length==34);
 LogView j{};CHECK(view_log(LogSlot::RuntimeEvents,j)&&j.length==4&&equal(j.bytes,"boot",4));CHECK(a.close()&&!activity_log_clock(&a,out));return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run(rom_a_start,rom_a_end-rom_a_start,rom_b_start,rom_b_end-rom_b_start);}
#else
int main(){const char *paths[]={"build/rom-a.so","build/rom-b.so"};const char *names[]={"a.so","b.so"};const char *a[]={"umi_format_a"},*b[]={"umi_format_b"};const char *const *ex[]={a,b};size_t n[2];const unsigned char *p[2];for(int i=0;i<2;++i){int fd=open(paths[i],O_RDONLY);struct stat st{};if(fd<0||fstat(fd,&st)||st.st_size<=0)return 1;n[i]=st.st_size;void *m=mmap(nullptr,n[i],PROT_READ,MAP_PRIVATE,fd,0);close(fd);if(m==MAP_FAILED)return 2;p[i]=static_cast<const unsigned char*>(m);RomLibrary lib{names[i],p[i],n[i],ex[i],1};RomLayout l{};if(!inspect_rom(lib,l)||mprotect(static_cast<unsigned char*>(m)+l.exec_offset,l.exec_size,PROT_READ|PROT_EXEC))return 3;}
 int rc=run(p[0],n[0],p[1],n[1]);if(rc)printf("FAIL line %d\n",rc);else puts("PASS 1000 interleaved/nested library console lifecycles, 6000 scoped records, 2000 job records, clock fence and atomic format rejection");return rc?1:0;}
#endif
