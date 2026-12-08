// Lab-only absolute monotonic deadline adapter. Provider retains ownership.
// MSG_DONTWAIT is per-call; never changes a provider-owned descriptor's flags.
#include <oorexxapi.h>
#include <sys/socket.h>
#include <poll.h>
#include <chrono>
#include <cerrno>
#include <cstdint>
#include <climits>
#include <algorithm>

static uint64_t nowMs() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(
        std::chrono::steady_clock::now().time_since_epoch()).count();
}
static bool ready(int fd, short event, uint64_t deadline) {
    for (;;) {
        uint64_t now=nowMs();
        if (fd<0 || now>=deadline) return false;
        int ms=static_cast<int>(std::min<uint64_t>(deadline-now,INT_MAX));
        pollfd p{fd,event,0};
        int rc=poll(&p,1,ms);
        if (rc<0 && errno==EINTR) continue;
        if (rc<=0 || nowMs()>=deadline) return false;
        // A read on HUP may drain queued bytes; EOF then fails closed.
        return (p.revents & (event | POLLHUP)) && !(p.revents & (POLLERR | POLLNVAL));
    }
}
RexxRoutine0(uint64_t,DnsLabNowMs) { (void) context; return nowMs(); }
RexxRoutine3(RexxObjectPtr,DnsLabStreamRead,int,fd,uint32_t,maximum,uint64_t,deadline) {
    if (!maximum || maximum>65535) return context->Nil();
    char buf[65535];
    while (ready(fd,POLLIN,deadline)) {
        ssize_t n=recv(fd,buf,maximum,MSG_DONTWAIT);
        if (n>0 && nowMs()<deadline) return context->String(buf,static_cast<size_t>(n));
        if (n<0 && (errno==EINTR || errno==EAGAIN || errno==EWOULDBLOCK)) continue;
        break;
    }
    return context->Nil();
}
RexxRoutine3(logical_t,DnsLabStreamWrite,int,fd,RexxStringObject,bytes,uint64_t,deadline) {
    size_t n=context->StringLength(bytes), off=0;
    if (!n || n>65537) return false;
    const char* p=context->StringData(bytes);
    while (off<n && ready(fd,POLLOUT,deadline)) {
        ssize_t wrote=send(fd,p+off,n-off,MSG_DONTWAIT|MSG_NOSIGNAL);
        if (wrote>0) off+=static_cast<size_t>(wrote);
        else if (wrote<0 && (errno==EINTR || errno==EAGAIN || errno==EWOULDBLOCK)) continue;
        else return false;
    }
    return off==n && nowMs()<deadline;
}
RexxRoutineEntry routines[]={
    REXX_TYPED_ROUTINE(DnsLabNowMs,DnsLabNowMs),
    REXX_TYPED_ROUTINE(DnsLabStreamRead,DnsLabStreamRead),
    REXX_TYPED_ROUTINE(DnsLabStreamWrite,DnsLabStreamWrite),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry dns_lab_stream_package_entry={
    STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0, "dns_lab_stream","0.1",
    nullptr,nullptr,routines,nullptr
};
OOREXX_GET_PACKAGE(dns_lab_stream);
