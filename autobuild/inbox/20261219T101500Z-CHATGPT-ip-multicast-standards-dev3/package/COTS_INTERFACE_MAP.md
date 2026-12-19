# Spiral 1 COTS interface map — IP multicast dev3

| Stack item | Standard interface / role | ooRexx access route | Native/COTS implementation | evidence basis |
|---|---|---|---|---|
| UDP/IPv4 datagram | POSIX/BSD datagram socket | `SocketAddresses~udp`, `SocketSelector` | `socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)` | IPv4 regression live PASS |
| UDP/IPv6 datagram multicast carrier | POSIX/BSD IPv6 datagram socket | `IpMulticastInet6SocketAddress` through common UDP binding | `socket(AF_INET6, SOCK_DGRAM, IPPROTO_UDP)` | live provider PASS on `eth0` |
| Explicit IPv4 multicast endpoint | Socket Provider `socket.address.provider/0.1` | `SocketAddresses~ipMulticast` | UDP/INET provider address | exact object identity qualified |
| Explicit IPv6 multicast endpoint | Socket Provider `socket.address.provider/0.1` | `IpMulticastAddressFactory~inet6` | UDP/INET6 provider address retaining native IPv6 object | exact `.Inet6Address` identity qualified |
| Provider-neutral membership | `socket.multicast.membership/0.1` | `SocketMulticastMembershipRequest`, `SocketProvider~joinAt`, `~listenerOn` | provider-owned membership | IPv4 + IPv6 lifecycle live PASS |
| Any-source membership | RFC 3678 | `IpMulticastMembershipAccess~joinGroup/leaveGroup` | `MCAST_JOIN_GROUP`, `MCAST_LEAVE_GROUP` | IPv4 + IPv6 direct native PASS |
| Source-specific membership | RFC 3678 / SSM | `~joinSourceGroup/~leaveSourceGroup` | `MCAST_JOIN_SOURCE_GROUP`, `MCAST_LEAVE_SOURCE_GROUP` | IPv4 + IPv6 direct native PASS on qualification host |
| Full-state source filter | RFC 3678 | `~setFilter/~getFilter` | `MCAST_MSFILTER` | IPv4 + IPv6 set/query PASS on qualification host |
| IGMPv3 | RFC 9776 host membership protocol | indirect below RFC 3678 access | host IPv4 stack | interface route demonstrated; no Rexx IGMP implementation claim |
| MLDv2 | RFC 9777 host membership protocol | indirect below RFC 3678 access | host IPv6 stack | live IPv6 membership observed in `/proc/net/igmp6`; no Rexx MLD implementation claim |
| PIM-SM | RFC 7761 / STD 83 routing control plane | infrastructure witness, not app socket | COTS router/daemon | infrastructure only |
