/* Loopback-only isolated signed DNS qualification. Fixture clock, key pin,
   historical provider, lab OpenSSL. No production use. */
parse arg family transport port profile stem
if family<>"4" & family<>"6" then exit 2
if transport<>"UDP" & transport<>"TCP" then exit 2
if \datatype(port,"W") then exit 2
if port<1024 | port>65535 then exit 2
crypto=.DnsLabCrypto~new
s=.DnsSecLabLoader~load(stem||".zone",stem||".key",profile,crypto,1796666400,1796666401)
if family="4" then do
  provider=.SocketProvider~new(.RegisteredSocketAddressProvider~new)
  if transport="UDP" then do
    provider~registerBinding("UDP",.RxSockUdpBinding~new)
    listener=provider~listenerAt(.SocketAddresses~udp("127.0.0.1",port))
  end
  else do
    provider~registerBinding("TCP",.RxSockTcpBinding~new)
    listener=provider~listenerAt(.SocketAddresses~tcp("127.0.0.1",port),8)
  end
end
else do
  if transport="UDP" then do
    listener=.Socket6~new("SOCK_DGRAM","IPPROTO_UDP")
    if listener~string<0 then exit 3
    if listener~setV6Only(1)<>0 then exit 3
    if listener~bind(.Inet6Address~new("::1",port))<>0 then exit 3
  end
  else do
    provider=.SocketSelector~new(.RegisteredSocketAddressProvider~new)
    .RxSock6SocketProviderFactory~install(provider)
    listener=provider~listenerAt(.Inet6SocketAddress~new(.Inet6Address~new("::1",port),"dns.lab6"),8)
  end
end
if listener==.nil then exit 3
say "LAB DNSSEC" family transport profile port
if transport="TCP" then do
  bounded=.DnsBoundedTcpSession~new
  do forever
    peer=listener~accept
    if peer==.nil then iterate
    result=bounded~serve(.DnsLabDeadlinePeer~new(peer),s)
    peer~close
  end
end
if family="4" then do
  do forever
    d=listener~recvFrom(65535,1)
    if d==.nil then iterate
    r=s~answer(d[1])
    if r<>.nil then sent=listener~sendTo(r,d[2],d[3])
  end
end
else do forever
  d=DnsLabRecv6(listener~string)
  if d==.nil then iterate
  if d==-1 then exit 4
  r=s~answer(d[1])
  if r<>.nil then sent=DnsLabSend6(listener~string,r,d[2],d[3],d[4],d[5])
end
::requires "DnsSecLabLoader.cls"
::requires "DnsLabCrypto.cls"
::requires "DnsBoundedTcpSession.cls"
::requires "DnsLabDeadlinePeer.cls"
::requires "SocketProvider.cls"
::requires "RxSockSocketBinding.cls"
::requires "RxSockUdpBinding.cls"
::requires "RxSock6SocketBinding.cls"
::requires "dns_lab_udp6" LIBRARY
