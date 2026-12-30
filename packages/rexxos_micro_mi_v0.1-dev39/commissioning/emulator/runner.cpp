// Linux-loaded commissioning transport only. Not the production ABI2 or a security boundary.
#include "rexx.h"
#include "heap.h"
#include "activity.h"
#include "Platform.hpp"
#include "SavedImage.hpp"
#include "ResourceFiles.hpp"
#include "StaticLibraries.hpp"
#include "NativeCalendar.hpp"
#include "NativeStdio.hpp"
#include "NativeBoundary.hpp"
#include "RegexPackageNative.hpp"
#include <stdint.h>
#include <string.h>
extern "C" unsigned char stack_bottom[],stack_top[],full_image_start[],full_image_end[],json_start[],json_end[],logical_start[],logical_end[],regex_start[],regex_end[];
extern "C" void (*__init_array_start[])(),(*__init_array_end[])();
#ifdef UMI_BANK
extern "C" const unsigned char* umi_wire_take(size_t);
#endif
namespace {
// dev39 (Claude (Opus 5.6), grid chat): one frame of up to 14 MiB each way.  The program, the argument and the INPUT slots
// are used where they arrive (take), not copied into buffers of 1 MiB; so the frame is the only limit on them.
constexpr size_t max_slots=64, max_bytes=8*1024*1024, max_frame=14*1024*1024, max_log=65536;
alignas(16) unsigned char arena[64*1024*1024], workers[3][512*1024], bytes[max_bytes];
char names[max_slots][250];
umi::ResourceFile resources[max_slots+3]; umi::WorkSlot work[max_slots];
struct Slot{uint32_t kind;size_t capacity;unsigned char* data;}; Slot slots[max_slots];
unsigned char logs[2][max_log];size_t loglen[2]{};uint64_t dropped[2]{};
uint64_t tick=0;
uint64_t now(void*){return tick;} void idle(void*,uint64_t t){tick=t;}
long io(long nr,long fd,void* p,size_t n){long r;asm volatile("syscall":"=a"(r):"a"(nr),"D"(fd),"S"(p),"d"(n):"rcx","r11","memory");return r;}
bool transfer(long nr,long fd,void* data,size_t n){auto p=static_cast<unsigned char*>(data);while(n){long k=io(nr,fd,p,n);if(k==-4)continue;if(k<=0||size_t(k)>n)return false;p+=k;n-=size_t(k);}return true;}
#ifdef UMI_BANK
const unsigned char* take(size_t n){return umi_wire_take(n);}     // where it lies in the DOWN bank
bool config_in_frame(){return false;}
#else
unsigned char frame[max_frame]; size_t framed=0;
const unsigned char* take(size_t n){if(n>max_frame-framed||!transfer(0,0,frame+framed,n))return nullptr;auto* p=frame+framed;framed+=n;return p;}
// As a Linux process the record's address may lie in what was read: then it is data, not a record.
bool config_in_frame(){return uintptr_t(frame)<0x2800000&&uintptr_t(frame)+max_frame>0x27ff000;}
#endif
bool input(void* p,size_t n){auto* b=take(n);if(!b)return false;memcpy(p,b,n);return true;} bool output(const void* p,size_t n){return transfer(1,1,const_cast<void*>(p),n);}
bool sink(void*,int fd,const char* p,size_t n){if(fd!=1&&fd!=2)return false;size_t i=size_t(fd-1),k=n;if(k>max_log-loglen[i])k=max_log-loglen[i];memcpy(logs[i]+loglen[i],p,k);loglen[i]+=k;dropped[i]+=n-k;return true;}
void terminal(int){const char m[]="UMI generation fault\n";transfer(1,2,const_cast<char*>(m),sizeof m-1);}
struct Request{char magic[8];uint64_t gen,inv;int64_t utc;uint32_t source_len,arg_len,count,reserved;};
struct Descriptor{uint32_t kind,name_len,capacity,length;};
struct Response{char magic[8];uint64_t gen,inv;int32_t api_rc,program_rc;uint32_t result_len,count,out_log,err_log;uint64_t out_dropped,err_dropped;};
struct Export{uint32_t index,present,length,reserved;};
// Optional parent-composed record at the top of the base image.
struct UmiConfig{char tag[8];uint64_t ram,heap_at,heap_bytes,libraries;umi::StaticLibrary* table;uint64_t zero[2];};
constexpr uintptr_t config_address=0x27ff000, injected_base=0x2500000, heap_base=0x2800000;
constexpr uint64_t max_guest_ram=uint64_t(1)<<30;
static_assert(sizeof(UmiConfig)==64,"UMICFG01 record size");
static_assert(sizeof(Request)==48&&sizeof(Descriptor)==16&&sizeof(Response)==64&&sizeof(Export)==16,"wire size");
bool valid_name(const char* p,size_t n){if(!n||n>249||p[0]=='/'||p[n-1]=='/')return false;size_t start=0;for(size_t i=0;i<=n;i++){if(i==n||p[i]=='/'){size_t k=i-start;if(!k||(k==1&&p[start]=='.')||(k==2&&p[start]=='.'&&p[start+1]=='.'))return false;start=i+1;continue;}unsigned char c=p[i];if(!((c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9')||c=='_'||c=='-'||c=='.'))return false;}return true;}
bool config_range(uintptr_t p,size_t n){return p>=injected_base&&p<=config_address&&n<=config_address-p;}
bool config_text(const char* p){uintptr_t q=reinterpret_cast<uintptr_t>(p);if(!config_range(q,1))return false;size_t n=config_address-q;if(n>250)n=250;for(size_t i=0;i<n;i++)if(!p[i])return i>0;return false;}
}
extern "C" int eh_host_main(){
 Request r{};if(!input(&r,sizeof r)||memcmp(r.magic,"UMIIN001",8)||!r.gen||!r.inv||r.reserved||!r.source_len||r.count>max_slots)return 20;
 auto* source=reinterpret_cast<const char*>(take(r.source_len));auto* argument=source?reinterpret_cast<const char*>(take(r.arg_len)):nullptr;
 if(!source||!argument)return 20;
 // The configuration first: with a heap given by the parent the built-in heap is free, and serves as the larger room for
 // WORK and OUTPUT slots.
 auto* cfg=reinterpret_cast<const UmiConfig*>(config_address);
 bool configured=!config_in_frame()&&memcmp(cfg->tag,"UMICFG01",8)==0;
 unsigned char* room=bytes;size_t room_size=max_bytes;
 if(configured&&cfg->heap_bytes&&sizeof arena>room_size){room=arena;room_size=sizeof arena;}
 resources[0]={"json.cls",json_start,uintptr_t(json_end)-uintptr_t(json_start)};resources[1]={"logicalwrapper.cls",logical_start,uintptr_t(logical_end)-uintptr_t(logical_start)};resources[2]={"rxregexp.cls",regex_start,uintptr_t(regex_end)-uintptr_t(regex_start)};
 size_t nr=3,nw=0,used=0;uint32_t exports=0;
 for(uint32_t i=0;i<r.count;i++){Descriptor d{};if(!input(&d,sizeof d)||d.kind<1||d.kind>3||!d.name_len||d.name_len>249||d.length>d.capacity||(d.kind!=1&&d.capacity>room_size-used))return 21;
 if(!input(names[i],d.name_len)||!valid_name(names[i],d.name_len))return 21;
 for(uint32_t j=0;j<i;j++)if(!strcmp(names[i],names[j]))return 21;
 for(size_t j=0;j<3;j++)if(!strcmp(names[i],resources[j].name))return 21;
 if(d.kind==1){if(d.capacity!=d.length)return 21;}else if(!d.capacity||d.length)return 21;
 const unsigned char* given=nullptr;if(d.kind==1&&!(given=take(d.length)))return 21;
 unsigned char* b=room+used;if(d.kind!=1)used+=d.capacity;slots[i]={d.kind,d.capacity,d.kind==1?nullptr:b};
 if(d.kind==1)resources[nr++]={names[i],given,d.length};else{work[nw++]={names[i],b,d.capacity,0,false};if(d.kind==3)exports++;}}
 unsigned char trailing;if(io(0,0,&trailing,1)!=0)return 21;
 void* heap_address=arena;size_t heap_size=sizeof arena;
 umi::StaticLibrary libraries[17];size_t library_count=1;libraries[0]=umi::regex_library();
 if(configured){
  if(cfg->ram<config_address+sizeof(UmiConfig)||cfg->ram>max_guest_ram||cfg->libraries>16||cfg->zero[0]||cfg->zero[1])return 22;
  if(cfg->heap_bytes){
   if(cfg->heap_at<heap_base||cfg->heap_at>cfg->ram||cfg->heap_bytes>cfg->ram-cfg->heap_at||cfg->heap_bytes>SIZE_MAX)return 22;
   heap_address=reinterpret_cast<void*>(uintptr_t(cfg->heap_at));heap_size=size_t(cfg->heap_bytes);
  }
  if(cfg->libraries){
   size_t entries=size_t(cfg->libraries)+1,table_bytes=entries*sizeof(umi::StaticLibrary);
   uintptr_t table=reinterpret_cast<uintptr_t>(cfg->table);
   if(!cfg->table||!config_range(table,table_bytes))return 22;
   for(size_t i=1;i<entries;i++){
    const auto& l=cfg->table[i];uintptr_t symbols=reinterpret_cast<uintptr_t>(l.symbols);
    if(!config_text(l.name)||!l.count||l.count>256||!l.symbols||!config_range(symbols,l.count*sizeof(umi::StaticSymbol)))return 22;
    for(size_t j=0;j<l.count;j++)if(!config_text(l.symbols[j].name)||reinterpret_cast<uintptr_t>(l.symbols[j].address)<injected_base||reinterpret_cast<uintptr_t>(l.symbols[j].address)>=heap_base)return 22;
    libraries[i]=l;
   }
   library_count=entries;
  }
 }
 umi::Heap heap;if(!heap.init(heap_address,heap_size)||!umi::bind_cxx_heap(heap))return 22;
 umi::Activities a;if(!a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{now,idle,nullptr}))return 22;
 umi::Platform platform;if(!platform.bind(a,workers,sizeof workers[0])||!umi::bind_calendar(a,{r.gen,r.utc,0})||!umi::bind_native_stdio(sink,nullptr)||!umi::bind_termination(terminal)||!umi::bind_saved_image(full_image_start,uintptr_t(full_image_end)-uintptr_t(full_image_start))||!umi::bind_resources(resources,nr,sink,nullptr)||!umi::bind_libraries(libraries,library_count)||!umi::bind_work_slots(work,nw))return 22;
 for(auto p=__init_array_start;p!=__init_array_end;++p)(*p)();
 RXSTRING instore[2]{},result{};MAKERXSTRING(instore[0],const_cast<char*>(source),r.source_len);CONSTRXSTRING arg{};arg.strptr=argument;arg.strlength=r.arg_len;short prc=-1;
 int rc=RexxStart(1,&arg,"umi-emulator-job",instore,nullptr,RXFUNCTION,nullptr,&prc,&result);
 if(result.strlength>max_frame||(!result.strptr&&result.strlength))return 23;
 // Do not export results of failed interpreter calls. Parent still determines commit policy.
 bool ok=rc==0;Response ans{{'U','M','I','O','U','T','0','1'},r.gen,r.inv,rc,prc,ok?uint32_t(result.strlength):0,ok?exports:0,uint32_t(loglen[0]),uint32_t(loglen[1]),dropped[0],dropped[1]};
 if(!output(&ans,sizeof ans)||!output(result.strptr,ans.result_len)||!output(logs[0],loglen[0])||!output(logs[1],loglen[1]))return 24;
 if(ok)for(uint32_t i=0;i<r.count;i++)if(slots[i].kind==3){size_t len=0;bool present=umi::resource_length(names[i],len);if(len>slots[i].capacity)return 23;Export e{i,present?1u:0u,uint32_t(len),0};if(!output(&e,sizeof e)||!output(slots[i].data,len))return 24;}
 if(result.strptr)RexxFreeMemory(result.strptr);
 if(instore[1].strptr)RexxFreeMemory(instore[1].strptr);
 return 0;
}
