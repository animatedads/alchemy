/* Isolated native IPv6 qualification. Explicit V6ONLY, loopback only.
   No live deployment or emulated IPv6. Requires recovered TCP6 provider and
   the tiny qualification-only datagram I/O bridge; see docs/IPV6.md. */
parse arg mode port snapshotPath
if snapshotPath == "" then do; say "Usage: rexx dns_lab6.rex UDP|UDP-GUARDED|TCP port snapshotPath"; exit 2; end
if \datatype(port,"W") then exit 2
if port < 1024 | port > 65535 then exit 2
snap = .DnsLabLoader~load(snapshotPath)
mode = translate(mode)
guard = .nil
if mode == "UDP-GUARDED" then do
  mode = "UDP"
  guard = .DnsUdpGuard~new
  call time "R"
end
select
  when mode = "UDP" then do
    listener = .Socket6~new("SOCK_DGRAM","IPPROTO_UDP")
    if listener~string < 0 then exit 3
    if listener~setV6Only(1) <> 0 then do; listener~close; exit 3; end
    if listener~bind(.Inet6Address~new("::1",port)) <> 0 then do; listener~close; exit 3; end
    say "LAB UDP6 [::1]:"port
    do forever
      d = DnsLabRecv6(listener~string)
      if d == .nil then iterate
      if d == -1 then do; listener~close; exit 4; end
      /* Source family, address, port, scope and flow remain native. */
      peer = .Inet6Address~new(d[2],d[3],d[4],d[5])
      response = snap~answer(d[1])
      if guard <> .nil then response = guard~filter("6",peer~address,d[1],response,time("E"))
      if response == .nil then iterate
      sent = DnsLabSend6(listener~string,response,peer~address,peer~port,peer~scopeId,peer~flowInfo)
    end
  end
  when mode = "TCP" then do
    provider = .SocketSelector~new(.RegisteredSocketAddressProvider~new)
    .RxSock6SocketProviderFactory~install(provider)
    address = .Inet6SocketAddress~new(.Inet6Address~new("::1",port),"dns.lab6")
    listener = provider~listenerAt(address,8)
    if listener == .nil then exit 3
    say "LAB TCP6 [::1]:"port
    do forever
      peer = listener~accept
      if peer == .nil then iterate
      if \peer~address~nativeAddress~isInstanceOf(.Inet6Address) then do
        peer~close
        iterate
      end
      .DnsTcpSession~serve(peer,snap)
      peer~close
    end
  end
  otherwise exit 2
end
exit 0
::requires "DnsLabLoader.cls"
::requires "DnsTcpSession.cls"
::requires "RxSock6SocketBinding.cls"
::requires "dns_lab_udp6" LIBRARY

::requires "DnsUdpGuard.cls"
