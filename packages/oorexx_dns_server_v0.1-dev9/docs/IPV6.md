# IPv6 transport boundary and qualification

AAAA is a record type; IPv6 is a transport. Both are independent.

- IPv4/IPv6 forward address records and IPv4/IPv6 reverse PTR records are
  prepared as ordinary canonical RDATA and use the same snapshot engine.
- UDP4 and TCP4 retain the original SocketProvider/RxSock bindings.
- TCP6 uses the recovered estate RxSock6 Socket Provider **0.1-dev2** over
  the native RxSock6 **0.1.1** package, with the provider's vendored
  SocketProvider dev16 contract. Native Inet6Address survives the accept
  boundary; the DNS framing class is shared with TCP4.
- UDP6 uses the native .Socket6 socket and .Inet6Address peer objects.
  The recovered 0.1.1 package lacks unconnected recvfrom/sendto IPv6 routines.
  A 2-routine Linux native **qualification-only** bridge in
  qualification/native enables testing real IPv6 datagrams without
  claiming that it is the estate's latest provider. It supplies I/O only,
  has no DNS, application, or authority logic, and is not copied into or
  substituted for RxSock6. The actual DNS implementation is ooRexx.
- The estate's current documentation (sphere rxsock6.current) records
  qualified provider 0.1-dev3 and native 0.1.2, including UDP6. The exact
  synchronized sources are absent; sphere ops.rxsock6.continuation explicitly
  prohibits reconstruction or relabelling. We did neither.
- Production transport must register the exact owner-maintained TCP6 and UDP6
  bindings when the closure is available and retain native address identity
  (including scope and flow information). Do not publish the lab UDP6 bridge
  as an estate socket provider, or modify the shared SocketProvider.
- IPv6 lab binds ::1 with V6ONLY; IPv4 lab binds 127.0.0.1.
  Independent UDP and TCP listeners use the same numeric port concurrently.
  No IPv4 mapped dual-family ambiguity, no wildcard exposure, no live port 53.
  The UDP peer test uses a second independently bound client.

## Reproduce lab qualification

Prerequisites: ooRexx 5.3.0 r13196, stock socket.cls/rxsock, historical
0.1-dev2 provider source with vendored SocketProvider dev16 and matching
native RxSock6 0.1.1 (see DEPENDENCIES.txt), GNU C++ and Linux headers for
the lab UDP6 bridge only. No Python in the DNS server.

```sh
make -C qualification/native OOREXX_INCLUDE=/path/to/oorexx/include
export LD_LIBRARY_PATH="$PWD/qualification/native:/path/to/rxsock6/lib:$LD_LIBRARY_PATH"
export REXX_PATH="$PWD/src:/path/to/provider6/src:/path/to/provider6/vendor/socket_provider:/path/to/provider4/src:/path/to/rxsock6/classes:$REXX_PATH"
DNS_SOCKET_TESTS=1 DNS_IPV6_TESTS=1 sh tests/run_tests.sh
# Run individual listeners locally, on four terminals, if desired:
rexx src/dns_lab.rex UDP 5300 fixtures/lab.zone
rexx src/dns_lab.rex TCP 5300 fixtures/lab.zone
rexx src/dns_lab6.rex UDP 5300 fixtures/lab.zone
rexx src/dns_lab6.rex TCP 5300 fixtures/lab.zone
dig -6 @::1 -p 5300 www.example.test A
dig -6 @::1 -p 5300 +tcp www.example.test AAAA
dig -4 @127.0.0.1 -p 5300 www.example.test AAAA
```

Do not bind externally until the authorised live estate gate, resource
limits and independent production TCP6/UDP6 qualification are complete.
