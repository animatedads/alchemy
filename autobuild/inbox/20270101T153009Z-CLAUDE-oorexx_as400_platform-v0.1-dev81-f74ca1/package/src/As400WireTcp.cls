/* As400WireTcp.cls - TCP on a line of the laboratory: sockets for servers that are at no network of the host.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  TCP itself (segments, states, sending again) is Muse's Tcp.cls, oorexx_cisco_switch v3.1.
 * TN5250D and FTPD know sockets.  The two classes here have the methods of a socket that those servers use, and one more, hasNews: a wheel
 * asks for it, because the operating system cannot wait for them.  Whatever comes, comes from this process: nothing here ever blocks. */
::requires "As400Core.cls"
::requires "Tcp.cls"

/* the TCP of one address.  wire: the line that carries it, or .nil when it has a cable of its own */
::class As400Stack public subclass TcpEndpoint
::attribute wire get
::attribute doors get                      /* port -> As400WireListener */
::method init
  expose wire doors beatAt nextDoor ears
  use strict arg name, mac, address, wire = .nil
  self~init:super(name, mac, address, 0, "AlchemyOS4", "Host"); doors = .directory~new; ears = .directory~new; beatAt = time("F"); nextDoor = 61000
::method sendFrame
  expose wire
  use arg to, proto = "ip", from = (self~ipAddress), address = "", port = 0, size = 64, vlan = "", payload = ""
  if wire == .nil then return self~sendFrame:super(to, proto, from, address, port, size, 0, payload)
  return wire~carry(to, proto, from, address, payload, port, size)
::method door                              /* somebody listens.  port 0: any */
  expose doors nextDoor
  use strict arg port = 0
  if port = 0 then do until \doors~hasIndex(port); nextDoor += 1; if nextDoor > 65000 then nextDoor = 61001; port = nextDoor; end
  d = .As400WireListener~new(self, port); doors[port] = d; ignore = self~listen(port, d); return d
::method shut
  expose doors
  use strict arg port
  doors~remove(port); ignore = self~listen(port, .nil)
::method listens
  expose doors
  use strict arg port
  return doors~hasIndex(port + 0)
/* UDP, as this file has it: the payload of a frame is UDP1, the port of the sender, and the bytes in hexadecimal */
::method receiveFrame
  expose ears
  use strict arg f
  if f["proto"] \== "udp" | \f["payload"]~abbrev("UDP1 ") then return self~receiveFrame:super(f)
  if f["dstMac"]~upper \== self~macAddress | f["dstIp"] \== self~ipAddress then return "FILTERED not-ours" self~name; e = ears[f["dstPort"] + 0]; if e == .nil then return "DROP nobody hears at udp" f["dstPort"]
  parse value f["payload"] with . port hex; return e~heard(hex~x2c, f["srcIp"], port, f["srcMac"]~upper)
::method ear                               /* somebody hears at a UDP port */
  expose ears
  use strict arg port
  ears[port] = .As400WireEar~new(self, port); return ears[port]
::method deaf
  expose ears
  use strict arg port
  ears~remove(port)
::method throw
  use strict arg mac, address, port, bytes, own
  return self~sendFrame(mac, "udp", self~ipAddress, address, port, 42 + bytes~length, "", "UDP1" own bytes~c2x)
::method beat                              /* once a second: what had no answer goes again, and what is closed is forgotten */
  expose beatAt
  numeric digits 20; now = time("F"); if now - beatAt < 1000000 then return; beatAt = now; numeric digits 9
  waits = .false; do k over self~connections~allIndexes; c = self~connections[k]; if c~state == "CLOSED" then do; self~connections~remove(k); iterate; end; if c~unackedCount > 0 | c~state == "TIME-WAIT" then waits = .true; end
  if waits then ignore = self~advanceTick; self~clearQueue

/* a station with a cable of its own, which can call */
::class As400Station public subclass As400Stack
::attribute gateway                        /* its next hop to other networks, or "" */
::method init
  use strict arg name, mac, address, gateway = ""
  self~init:super(name, mac, address); self~gateway = gateway
::method hopOf private
  use strict arg address
  if address~left(address~lastPos(".")) == self~ipAddress~left(self~ipAddress~lastPos(".")) then return address; return self~gateway
::method macOf                             /* who has the address?  "" when nobody says so */
  use strict arg address
  self~clearQueue; ignore = self~sendFrame("FFFF.FFFF.FFFF", "arp", self~ipAddress, address, 0, 64, "", "arp-request:"address); self~pump
  do f over self~received; if f["payload"]~abbrev("arp-reply:"address":") then return f["srcMac"]~upper; end; return ""
::method ask                               /* a question and its answer over UDP; .turn-like object: lets the others work */
  use strict arg address, port, bytes, turn, times = 10
  hop = self~hopOf(address); if hop == "" then return .nil; mac = self~macOf(hop); if mac == "" then return .nil
  e = self~ear(40161); ignore = self~throw(mac, address, port, bytes, 40161); self~pump; do times until e~hasNews; turn~turn; self~pump; end; q = e~take; e~close; if q == .nil then return .nil; return q[1]
::method call                              /* an As400WireSocket, or why not */
  use strict arg address, port
  hop = self~hopOf(address); if hop == "" then return "no way to" address
  mac = self~macOf(hop); if mac == "" then return "nobody answers for" hop
  s = .As400WireSocket~new(self); c = self~connect(mac, address, port, , s); s~connection = c
  if c~state == "ESTABLISHED" then return s
  if c~state == "CLOSED" then return "connection refused by" address":"port
  c~state = "CLOSED"; return "no answer from" address":"port

::class As400WireEar public
::attribute port get
::method init
  expose stack port queue
  use strict arg stack, port
  queue = .queue~new
::method heard
  expose queue
  use strict arg bytes, address, port, mac
  if queue~items >= 100 then return "DROP the ear is full"; queue~queue(.array~of(bytes, address, port, mac)); return "HEARD"
::method hasNews
  expose queue
  return queue~items > 0
::method take                              /* .Array(bytes, address, port, adapter), or .nil */
  expose queue
  return queue~pull
::method give                              /* an answer to what take gave */
  expose stack port
  use strict arg bytes, q
  return stack~throw(q[4], q[2], q[3], bytes, port)
::method close
  expose stack port
  stack~deaf(port); return 0

::class As400WireName                      /* what getPeerName and getSockName give */
::attribute address get
::attribute port get
::method init
  expose address port
  use strict arg address, port

::class As400WireListener public
::attribute port get
::method init
  expose stack port waiting
  use strict arg stack, port
  waiting = .queue~new
::method onConnect
  expose stack waiting
  use strict arg c
  s = .As400WireSocket~new(stack); s~connection = c; c~handler = s; waiting~queue(s)
::method hasNews
  expose waiting
  return waiting~items > 0
::method accept
  expose waiting
  return waiting~pull
::method getSockName
  expose stack port
  return .As400WireName~new(stack~ipAddress, port)
::method close
  expose stack port waiting
  stack~shut(port); do while waiting~items > 0; ignore = waiting~pull~close; end; return 0

::class As400WireSocket public
::attribute connection
::attribute stack get
::method init
  expose stack in ended connection
  use strict arg stack
  in = .MutableBuffer~new; ended = .false; connection = .nil
::method onConnect
  return
::method onData
  expose in
  use strict arg c, bytes
  in~append(bytes)
::method onPeerClose                       /* the other end has said its last word */
  expose ended
  ended = .true
::method onClose
  expose ended
  ended = .true
::method hasNews
  expose in ended connection
  if in~length > 0 | ended then return .true; if connection == .nil then return .false; return connection~state == "CLOSED"
::method recv                              /* bytes; "": the end; .nil: nothing now */
  expose in
  use strict arg most
  if \self~hasNews then return .nil; n = min(most, in~length); b = in~substr(1, n); in~delete(1, n); return b
::method errno
  return "EPIPE"
::method select                            /* is something there, or, when it is about writing: may something be written? */
  expose connection
  use arg reads, writes, others, seconds
  if reads~items > 0 then return self~hasNews; return connection~peerWindow > connection~sndNxt - connection~sndUna
::method send                              /* how many bytes went; what has no answer yet goes again by itself */
  expose connection
  use strict arg bytes
  r = connection~send(bytes); if r~left(4) \== "sent" then return -1; return r~word(2)
::method close
  expose connection
  if wordPos(connection~state, "ESTABLISHED CLOSE-WAIT") > 0 then ignore = connection~close; return 0
::method door                              /* a second connection, for the same address */
  expose stack
  return stack~door
::method getPeerName
  expose connection
  return .As400WireName~new(connection~remoteIp, connection~remotePort)
::method getSockName
  expose stack connection
  return .As400WireName~new(stack~ipAddress, connection~localPort)
