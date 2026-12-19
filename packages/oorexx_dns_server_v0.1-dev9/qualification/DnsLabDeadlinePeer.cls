/* Linux qualification ONLY; provider owns descriptor and its closure. */
::class DnsLabDeadlinePeer public
::method init
  expose fd
  use strict arg peer
  fd = peer~descriptor
  if fd < 0 then do
    raw = peer~raw
    if raw~isInstanceOf(.Socket) then fd = raw~string
  end
  if fd < 0 then raise syntax 88.900 array("Provider descriptor unavailable")
::method peerAddress
  expose fd
  return DnsLabPeerAddress(fd)
::method nowMs
  return DnsLabNowMs()
::method readBefore
  expose fd
  use strict arg maximum,deadline
  return DnsLabStreamRead(fd,maximum,deadline)
::method writeBefore
  expose fd
  use strict arg bytes,deadline
  return DnsLabStreamWrite(fd,bytes,deadline)
::requires "dns_lab_stream" LIBRARY
::requires "socket.cls"
