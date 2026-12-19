// Qualification-only UDP6 sendto/recvfrom bridge for recovered RxSock6 0.1.1.
// NOT a replacement or reconstruction of the estate's missing dev3 provider.
// Receiver owns an already-bound .Socket6 descriptor; DNS logic stays in Rexx.
#include <oorexxapi.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <poll.h>
#include <cerrno>
#include <cstdint>

RexxRoutine1(RexxObjectPtr, DnsLabRecv6, int, fd)
{
    pollfd p{fd,POLLIN,0};
    int rc = poll(&p,1,1000);
    if (rc == 0 || (rc < 0 && errno == EINTR)) return context->Nil();
    if (rc < 0 || !(p.revents & POLLIN)) return context->Int32(-1);
    char bytes[65535];
    sockaddr_in6 addr{};
    socklen_t addrlen=sizeof(addr);
    const ssize_t n=recvfrom(fd,bytes,sizeof(bytes),0,
                             reinterpret_cast<sockaddr*>(&addr),&addrlen);
    if (n < 0 && errno==EINTR) return context->Nil();
    if (n < 0 || addrlen!=sizeof(addr) || addr.sin6_family!=AF_INET6)
        return context->Int32(-1);
    char host[INET6_ADDRSTRLEN];
    if (!inet_ntop(AF_INET6,&addr.sin6_addr,host,sizeof(host)))
        return context->Int32(-1);
    RexxArrayObject a=context->NewArray(5);
    context->ArrayPut(a,context->String(bytes,static_cast<size_t>(n)),1);
    context->ArrayPut(a,context->String(host),2);
    context->ArrayPut(a,context->UnsignedInt32(ntohs(addr.sin6_port)),3);
    context->ArrayPut(a,context->UnsignedInt32(addr.sin6_scope_id),4);
    context->ArrayPut(a,context->UnsignedInt32(addr.sin6_flowinfo),5);
    return a;
}
RexxRoutine6(int, DnsLabSend6, int, fd, RexxStringObject, bytes,
             CSTRING, host, uint32_t, port, uint32_t, scope, uint32_t, flow)
{
    if (port==0 || port>65535) return -1;
    sockaddr_in6 addr{};
    addr.sin6_family=AF_INET6;
    addr.sin6_port=htons(static_cast<uint16_t>(port));
    addr.sin6_scope_id=scope;
    addr.sin6_flowinfo=flow;
    if (inet_pton(AF_INET6,host,&addr.sin6_addr)!=1) return -1;
    size_t n=context->StringLength(bytes);
    if (n>65535) return -1;
    const ssize_t wrote=sendto(fd,context->StringData(bytes),n,0,
                    reinterpret_cast<const sockaddr*>(&addr),sizeof(addr));
    return static_cast<int>(wrote);
}
RexxRoutineEntry routines[] = {
    REXX_TYPED_ROUTINE(DnsLabRecv6,DnsLabRecv6),
    REXX_TYPED_ROUTINE(DnsLabSend6,DnsLabSend6),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry dns_lab_udp6_package_entry={
    STANDARD_PACKAGE_HEADER
    REXX_INTERPRETER_5_0_0,
    "dns_lab_udp6","0.1",
    nullptr,nullptr,routines,nullptr
};
OOREXX_GET_PACKAGE(dns_lab_udp6);
