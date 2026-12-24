#include "ConsoleRoute.hpp"
#include "LogSlots.hpp"
namespace umi {
LibraryConsoleScope::LibraryConsoleScope(size_t library){
    auto *a=Activities::active();
    if(!a||!library_log_context(library,context_))return;
    owner_=a;activity_=a->current();auto &slot=a->slots_[a->current_];
    previous_=slot.console_context;slot.console_context=&context_;
}
LibraryConsoleScope::~LibraryConsoleScope(){
    if(!owner_)return;
    auto *a=Activities::active();
    if(a!=owner_||a->current()!=activity_||a->slots_[a->current_].console_context!=&context_)__builtin_trap();
    a->slots_[a->current_].console_context=previous_;
}
bool activity_log_clock(void *opaque,uint64_t &out){
    auto *a=Activities::active();return a&&a==opaque&&a->sample_clock(out);
}
bool routed_console_sink(void *,int fd,const char *data,size_t n){
    if((fd!=1&&fd!=2)||(n&&!data))return false;
    if(!n)return true;
    auto *a=Activities::active();auto *c=a?a->library_console_context():nullptr;
    // A stale library context must fail closed, never fall into job/runtime logs.
    if(c)return umi_library_console(const_cast<LibraryLogContext*>(c),fd,data,n)!=0;
    return log_console_sink(nullptr,fd,data,n);
}
extern "C" int umi_native_console_write(int fd,const char *p,size_t n){return routed_console_sink(nullptr,fd,p,n)?1:0;}
namespace {
constexpr size_t Max=1024;
struct Buffer {
    char bytes[Max];size_t used=0;
    bool ch(char c){if(used==Max)return false;bytes[used++]=c;return true;}
    bool str(const char *s){if(!s)s="(null)";while(*s){if(!ch(*s++))return false;}return true;}
    bool number(uint64_t v,unsigned base,bool negative=false){
        char rev[64];size_t n=0;do {rev[n++]="0123456789abcdef"[v%base];v/=base;}while(v);
        if(negative&&!ch('-'))return false;
        while(n)if(!ch(rev[--n]))return false;
        return true;
    }
    bool signed_number(int64_t v){return number(v<0?uint64_t(0)-uint64_t(v):uint64_t(v),10,v<0);}
};
// Atomic format: unsupported conversions or overflow emit nothing.
bool format(Buffer &out,const char *fmt,va_list ap){
    if(!fmt)return false;
    for(;*fmt;++fmt){
        if(*fmt!='%'){if(!out.ch(*fmt))return false;continue;}
        ++fmt;if(!*fmt)return false;
        if(*fmt=='%'){if(!out.ch('%'))return false;continue;}
        unsigned len=0;
        if(*fmt=='l'){++len;++fmt;if(*fmt=='l'){++len;++fmt;}}
        else if(*fmt=='z'){len=3;++fmt;}
        switch(*fmt){
        case 's':if(len||!out.str(va_arg(ap,const char *)))return false; break;
        case 'c':if(len||!out.ch(static_cast<char>(va_arg(ap,int))))return false; break;
        case 'd':case 'i':{
            if(len==3)return false; // no signed-size extension in this ABI
            int64_t v=len==2?va_arg(ap,long long):len==1?va_arg(ap,long):va_arg(ap,int);
            if(!out.signed_number(v))return false;
            break;
        }
        case 'u':case 'x':{
            uint64_t v=len==3?va_arg(ap,size_t):len==2?va_arg(ap,unsigned long long):len==1?va_arg(ap,unsigned long):va_arg(ap,unsigned);
            if(!out.number(v,*fmt=='x'?16:10))return false;
            break;
        }
        case 'p':if(len||!out.str("0x")||!out.number(reinterpret_cast<uintptr_t>(va_arg(ap,void*)),16))return false; break;
        default:return false;
        }
    }
    return true;
}
}
extern "C" int umi_native_console_vprintf(int fd,const char *fmt,va_list ap){
    Buffer out;va_list copy;va_copy(copy,ap);bool ok=format(out,fmt,copy);va_end(copy);
    if(!ok||!routed_console_sink(nullptr,fd,out.bytes,out.used))return -1;
    return static_cast<int>(out.used);
}
extern "C" int umi_native_console_printf(int fd,const char *fmt,...){
    va_list ap;va_start(ap,fmt);int n=umi_native_console_vprintf(fd,fmt,ap);va_end(ap);return n;
}
}
