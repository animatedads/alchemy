#include "LibraryLogs.hpp"
namespace {
constexpr size_t Max=32;
struct Slot { const char *name; unsigned char bytes[umi::library_log_capacity]; size_t length;
 uint64_t dropped_records,dropped_bytes,sequence; };
Slot slots[Max]; size_t count=0; uint64_t generation=0,invocation=0,last_invocation=0,last_time=0;
umi::LibraryLogClock clock_fn=nullptr; void *clock_context=nullptr;
bool valid_name(const char *s){if(!s)return false;for(size_t i=0;i<250;i++){char c=s[i];if(!c)return i!=0;if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_'||c=='-'||c=='.'))return false;}return false;}
bool same(const char *a,const char *b){while(*a&&*a==*b){++a;++b;}return *a==*b;}
void put(unsigned char *p,uint64_t v,unsigned n){for(unsigned i=0;i<n;i++)p[i]=static_cast<unsigned char>(v>>(8*i));}
void drop(Slot &s,size_t n){if(s.dropped_records!=UINT64_MAX)++s.dropped_records; s.dropped_bytes=n>UINT64_MAX-s.dropped_bytes?UINT64_MAX:s.dropped_bytes+n;}
}
namespace umi {
bool init_library_logs(uint64_t g,const char *const *names,size_t n,LibraryLogClock fn,void *ctx){
 if(generation||!g||!fn||!names||!n||n>Max)return false;
 for(size_t i=0;i<n;i++){if(!valid_name(names[i]))return false;for(size_t j=0;j<i;j++)if(same(names[i],names[j]))return false;}
 for(size_t i=0;i<n;i++)slots[i].name=names[i];
 generation=g;count=n;clock_fn=fn;clock_context=ctx;return true;
}
bool begin_library_log_attempt(uint64_t inv){if(!generation||invocation||!inv||inv<=last_invocation)return false;invocation=last_invocation=inv;return true;}
bool finish_library_log_attempt(uint64_t inv){if(!invocation||inv!=invocation)return false;invocation=0;return true;}
bool library_log_context(size_t i,LibraryLogContext &out){if(!generation||i>=count)return false;out={generation,invocation,i};return true;}
extern "C" int umi_library_console(void *opaque,int fd,const char *data,size_t n){
 if(!opaque||(fd!=1&&fd!=2)||!data||!n)return 0;
 const auto ctx=*static_cast<const LibraryLogContext*>(opaque);
 if(!generation||ctx.generation!=generation||ctx.invocation!=invocation||ctx.library>=count)return 0;
 auto &s=slots[ctx.library];uint64_t now=0;
 if(n>library_log_capacity-library_log_header||s.length>library_log_capacity-library_log_header-n||s.sequence==UINT64_MAX||!clock_fn(clock_context,now)||now<last_time){drop(s,n);return 0;}
 auto *p=s.bytes+s.length;put(p,now,8);put(p+8,invocation,8);put(p+16,++s.sequence,8);put(p+24,static_cast<uint32_t>(fd),4);put(p+28,n,4);
 for(size_t i=0;i<n;i++)p[library_log_header+i]=static_cast<unsigned char>(data[i]);
 s.length+=library_log_header+n;last_time=now;return 1;
}
bool view_library_log(size_t i,LibraryLogView &out){if(!generation||invocation||i>=count)return false;const auto &s=slots[i];out={s.name,s.bytes,s.length,generation,s.dropped_records,s.dropped_bytes,s.sequence};return true;}
bool clear_library_log(size_t i,uint64_t seq){if(!generation||invocation||i>=count||slots[i].sequence!=seq)return false;auto &s=slots[i];for(size_t j=0;j<library_log_capacity;j++)s.bytes[j]=0;s.length=0;s.dropped_records=s.dropped_bytes=0;return true;}
}
