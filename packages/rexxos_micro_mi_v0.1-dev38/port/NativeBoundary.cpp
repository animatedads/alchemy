#include "NativeBoundary.hpp"
#include <stdint.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <errno.h>
#include <string.h>
namespace {
umi::EntropySource source=nullptr;void* context=nullptr;
umi::TerminationSink terminal=nullptr;
}
bool umi::bind_entropy(EntropySource fn,void* ctx) noexcept {if(!fn||source)return false;source=fn;context=ctx;return true;}
bool umi::bind_termination(TerminationSink fn) noexcept {if(!fn||terminal)return false;terminal=fn;return true;}
extern "C" int getentropy(void* out,size_t n) noexcept {
    if(n>256||(!out&&n)){errno=EIO;return -1;}
    if(!n)return 0;
    unsigned char scratch[256]{};
    bool ok=source&&source(context,scratch,n);
    if(ok)memcpy(out,scratch,n);
    volatile unsigned char* wipe=scratch;for(size_t i=0;i<sizeof scratch;++i)wipe[i]=0;
    if(!ok){errno=EIO;return -1;}return 0;
}
extern "C" uint32_t arc4random() noexcept {uint32_t v;if(getentropy(&v,sizeof v))__builtin_trap();return v;}
// These are residual compiler archive interfaces only, not virtual files.
extern "C" int open(const char*,int,...) {errno=ENOSYS;return -1;}
extern "C" ssize_t read(int,void*,size_t) {errno=EBADF;return -1;}
extern "C" int close(int) {errno=EBADF;return -1;}
extern "C" int ioctl(int,unsigned long,...) noexcept {errno=ENOTTY;return -1;}
// No external process exit or cleanup is trusted. Parent fences the generation.
extern "C" [[noreturn]] void exit(int code) noexcept {if(terminal)terminal(code);__builtin_trap();}
