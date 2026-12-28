/* SnmpHostLink.cls - the UDP of the host for SnmpWireTransport.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "socket.cls"
::class SnmpHostLink public
::attribute between                        /* an object with turn(), which lets others in this process work while we wait, or .nil */
::method init
  expose address port seconds tries
  use strict arg address, port = 161, seconds = 2, tries = 3
  self~between = .nil
::method ask
  expose address port seconds tries
  use strict arg bytes
  numeric digits 20; s = .Socket~new("AF_INET", "SOCK_DGRAM"); to. = .InetAddress~new(address, port)~makeStem; answer = .nil
  do tries until answer \== .nil
    ignore = SockSendTo(s~string, bytes, "to.!"); limit = time("F") + seconds * 1000000
    do while time("F") < limit
      if self~between \== .nil then self~between~turn
      if s~select(.array~of(s), .array~new, .array~new, 0.05) < 1 then iterate; who = .InetAddress~new("0.0.0.0", 0); b = s~recvFrom(65535, who); if b \== .nil & who~address == address & who~port = port then do; answer = b; leave; end
    end
  end
  s~close; return answer
