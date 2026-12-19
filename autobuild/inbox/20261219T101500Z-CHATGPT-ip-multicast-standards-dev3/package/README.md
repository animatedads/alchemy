# ooRexx IP Multicast Socket Provider v0.1-dev3

Spiral 1 COTS-interface access for IPv4 **and IPv6** UDP/IP multicast.

The package keeps one provider-neutral application path:

```text
SocketAddressProvider
  -> multicast SocketAddress
  -> SocketMulticastMembershipRequest
  -> SocketSelector / SocketProvider
  -> RexxUdpSocketBinding
  -> IpMulticastSocketBackend
  -> IpMulticastNativeApi
  -> RFC 3678 / POSIX multicast socket interface
  -> Linux IPv4/IPv6 multicast host stack
```

IPv4 continues to use `SocketAddresses~ipMulticast()`.  IPv6 uses
`IpMulticastInet6SocketAddress`, normally constructed by
`IpMulticastAddressFactory~inet6(nativeInet6Address, ...)`.  The supplied native
IPv6 address object is retained by **identity** across the address, membership,
selector and provider seam; it is not flattened into a transport dictionary.
The class only requires the object contract (`address`, `port`, `scopeId`), so
IP Multicast does not make RxSock6 a runtime dependency.  Qualification uses a
real RxSock6 `.Inet6Address` to prove that object-preserving route.

The membership object and listener have deliberately independent lifetimes:

```text
membership = sockets~joinAt(address, request)
listener   = sockets~listenerOn(membership)
listener~close       /* membership remains joined */
membership~leave
```

The direct Spiral 1 standards-access class remains the same for both families:

```text
IpMulticastMembershipAccess
  -> joinGroup / leaveGroup
  -> joinSourceGroup / leaveSourceGroup
  -> setFilter / getFilter
  -> MCAST_JOIN_GROUP / MCAST_LEAVE_GROUP
  -> MCAST_JOIN_SOURCE_GROUP / MCAST_LEAVE_SOURCE_GROUP
  -> MCAST_MSFILTER
```

`IpMulticastMembershipAccess` now accepts `INET` or `INET6`.  The native endpoint
retains its address family, uses `IPPROTO_IP` for IPv4 and `IPPROTO_IPV6` for
IPv6 RFC 3678 operations, and constructs the corresponding `sockaddr_in` or
`sockaddr_in6` inside `group_req`, `group_source_req` and `group_filter`.

For IPv6 send/listen, interface selection can be an interface name or numeric
interface index.  The provider uses the complete IPv6 address object's
`scopeId` as a fallback interface index when no explicit interface is supplied.
This preserves scoped-address semantics without inventing a parallel IPv6
networking architecture.

The native COTS boundary is explicit through `IpMulticastNativeBinding.cls`.
`IpMulticastSocketProvider.cls` remains pure Rexx.

Protocol boundaries remain strict:

- RFC 9776 IGMPv3 is IPv4 host membership behaviour below RFC 3678.
- RFC 9777 MLDv2 is IPv6 host membership behaviour below RFC 3678.
- RFC 4604 covers IGMPv3/MLDv2 requirements for SSM.
- RFC 7761 / STD 83 PIM-SM is multicast routing/control-plane infrastructure,
  not an application socket method.

The package does not claim to implement IGMPv3, MLDv2 or PIM-SM in Rexx.

Run the complete qualification with `tests/environment_test.sh`.

## Standards reconciliation

Dev3 updates the standards references and adds a checked standards register. The native and Rexx provider sources are unchanged from the exact dev2 archive. The historical live evidence is in `BASELINE_VALIDATION.txt`. Run `sh tests/test_standards.sh` for the offline register checks and `tests/environment_test.sh` for runtime qualification. Neither check establishes router conformance.
