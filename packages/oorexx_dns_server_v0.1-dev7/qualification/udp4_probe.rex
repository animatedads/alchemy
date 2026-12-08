/* Lab only. Keep acquisition, DNS answer, and send path identical to raw UDP4.
   DIRECT removes only the per-datagram select and provider method dispatch.
   No shared provider edits or global sysctl modifications. */
parse arg port snapshotPath path buffer
if \datatype(port,"W") | \datatype(buffer,"W") then exit 2
if port < 1024 | port > 65535 | buffer < 0 | buffer > 1048576 then exit 2
if path <> "PROVIDER" & path <> "DIRECT" then exit 2
snap = .DnsLabLoader~load(snapshotPath)
provider = .SocketProvider~new(.RegisteredSocketAddressProvider~new)
provider~registerBinding("UDP",.RxSockUdpBinding~new)
listener = provider~listenerAt(.SocketAddresses~udp("127.0.0.1",port))
if listener == .nil then exit 3
fd = listener~descriptor
if buffer>0 then do
  if SockSetSockOpt(fd,"SOL_SOCKET","SO_RCVBUF",buffer) <> 0 then exit 4
end
if SockGetSockOpt(fd,"SOL_SOCKET","SO_RCVBUF","actual") <> 0 then exit 4
say "LAB" path "SO_RCVBUF" actual
do forever
  if path == "DIRECT" then do
    count = SockRecvFrom(fd,"packet",65535,"","peer.!")
    if count < 0 then exit 5
    d = .array~of(packet,peer.!addr,peer.!port,count)
  end
  else d = listener~recvFrom(65535,1)
  if d == .nil then iterate
  response = snap~answer(d[1])
  if response == .nil then iterate
  sent = listener~sendTo(response,d[2],d[3])
end
::requires "DnsLabLoader.cls"
::requires "SocketProvider.cls"
::requires "RxSockUdpBinding.cls"
