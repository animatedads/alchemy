/* Isolated TCP4/TCP6 listener. Serial admission: one accepted session, backlog 8.
   Bounded session uses provider-owned accepted descriptor; no replacement provider. */
parse arg family port snapshotPath frameMs lifeMs maxQueries
if family <> "4" & family <> "6" then exit 2
if \datatype(port,"W") then exit 2
if port < 1024 | port > 65535 then exit 2
snap = .DnsLabLoader~load(snapshotPath)
session = .DnsBoundedTcpSession~new(frameMs,lifeMs,maxQueries)
if family = "4" then do
  provider = .SocketProvider~new(.RegisteredSocketAddressProvider~new)
  provider~registerBinding("TCP",.RxSockTcpBinding~new)
  listener = provider~listenerAt(.SocketAddresses~tcp("127.0.0.1",port),8)
end
else do
  provider = .SocketSelector~new(.RegisteredSocketAddressProvider~new)
  .RxSock6SocketProviderFactory~install(provider)
  listener = provider~listenerAt(.Inet6SocketAddress~new(.Inet6Address~new("::1",port),"dns.lab6"),8)
end
if listener == .nil then exit 3
say "LAB BOUNDED TCP"family port
do forever
  peer = listener~accept
  if peer == .nil then iterate
  call handle peer,session,snap
end
exit 0
handle: procedure
  use strict arg peer,session,snap
  signal on any name failed
  result = session~serve(.DnsLabDeadlinePeer~new(peer),snap)
  peer~close
  return
failed:
  details = condition("O")
  say "LAB session adapter error" details["MESSAGE"] details["ERRORTEXT"]
  say details["TRACEBACK"]
  peer~close
  exit 4
::requires "DnsLabLoader.cls"
::requires "SocketProvider.cls"
::requires "RxSockSocketBinding.cls"
::requires "RxSock6SocketBinding.cls"
::requires "DnsBoundedTcpSession.cls"
::requires "DnsLabDeadlinePeer.cls"
