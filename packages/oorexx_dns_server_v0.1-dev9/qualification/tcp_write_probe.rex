/* TCP4 qualification of backpressure in the lab adapter; not DNS framing.
   Client deliberately never reads. Small per-connection socket send buffer.
   Deadline is absolute across repeated attempts, bounded total output. */
parse arg port
if \datatype(port,"W") then exit 2
if port < 1024 | port > 65535 then exit 2
provider = .SocketProvider~new(.RegisteredSocketAddressProvider~new)
provider~registerBinding("TCP",.RxSockTcpBinding~new)
listener = provider~listenerAt(.SocketAddresses~tcp("127.0.0.1",port),1)
if listener == .nil then exit 3
say "LAB WRITE PROBE"
peer = listener~accept
if peer == .nil then exit 3
raw = peer~raw
if raw~setOption("SO_SNDBUF",4096) <> 0 then do; peer~close; listener~close; exit 4; end
adapter = .DnsLabDeadlinePeer~new(peer)
numeric digits 20
start = adapter~nowMs
deadline = start+400
completed = 0
do i = 1 to 256
  if \adapter~writeBefore(copies("X",65537),deadline) then leave
  completed += 1
end
elapsed = adapter~nowMs-start
peer~close
listener~close
say "WRITE-END" completed elapsed
if completed>=256 | elapsed<300 | elapsed>1500 then exit 5
exit 0
::requires "SocketProvider.cls"
::requires "RxSockSocketBinding.cls"
::requires "DnsLabDeadlinePeer.cls"
