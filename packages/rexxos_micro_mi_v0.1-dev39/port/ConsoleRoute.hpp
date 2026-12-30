#pragma once
#include "LibraryLogs.hpp"
#include "activity.h"
#include <stdarg.h>
namespace umi {
// Trusted native invocation wrapper. Nested calls restore the previous owner;
// suspended cooperative activities retain their own routing state.
class LibraryConsoleScope {
    Activities *owner_=nullptr;
    ActivityId activity_=0;
    LibraryLogContext context_{};
    const LibraryLogContext *previous_=nullptr;
public:
    explicit LibraryConsoleScope(size_t library);
    ~LibraryConsoleScope();
    LibraryConsoleScope(const LibraryConsoleScope &)=delete;
    LibraryConsoleScope &operator=(const LibraryConsoleScope &)=delete;
    bool valid() const {return owner_!=nullptr;}
};
// Pass to init_library_logs with the active Activities instance as context.
bool activity_log_clock(void *,uint64_t &);
// SysFile-compatible console sink: no library scope -> existing runtime/job sink.
bool routed_console_sink(void *,int,const char *,size_t);
// Deliberately bounded console ABI; not a replacement for general libc FILE/printf.
extern "C" int umi_native_console_write(int,const char *,size_t);
extern "C" int umi_native_console_vprintf(int,const char *,va_list);
extern "C" int umi_native_console_printf(int,const char *,...);
}
