/* As400Desk.cls - a desk of the laboratory: a station in a port of the switch, where a real terminal can sit down.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * It listens at 127.0.0.1:PORT of the host.  Whoever comes gets a connection of the station to one address and port behind the switch, and
 * every byte of both directions goes over the emulated wire.  It takes part in the wheel of the servers. */
::requires "As400Server.cls"
::requires "As400WireTcp.cls"

::class As400DeskPeer public subclass As400Peer
::attribute far
::attribute rest                           /* what the wire did not take yet */
::method init
  use strict arg socket, place, from
  self~init:super(socket, place, from); self~far = .nil; self~rest = ""
::method greeting
  return ""
::method sockets
  if self~far == .nil then return .array~new; return .array~of(self~far)
::method left
  if self~far \== .nil then ignore = self~far~close

::class As400Desk public subclass As400Server
::constant NAME "DESK"
::attribute station get
::method init
  expose station address farPort
  use strict arg system, station, port, address, farPort
  self~init:super(system, "nobody signs on here", port)
::method string
  expose station address farPort
  return station~name station~ipAddress "-" address":"farPort "at 127.0.0.1:"self~port
::method patience
  return 999999999
::method newPeer
  expose station address farPort
  use strict arg socket, place, from
  p = .As400DeskPeer~new(socket, place, from); f = station~call(address, farPort)
  if f~isA(.String) then ignore = p~write("Desk" station~name":" f"."||"0D0A"x); else p~far = f; return p
::method hear
  use strict arg p, from
  if p~far == .nil then do; self~drop(p, "it reached nobody"); return; end
  if from == p~far then do; b = from~recv(32768); if b == .nil then return; if b == "" then do; self~drop(p, "the other end hung up"); return; end; if \p~write(b) then self~drop(p, "it does not read"); return; end
  b = from~recv(4096); if b == .nil | b == "" then do; self~drop(p, "it hung up"); return; end
  p~rest = p~rest || b; self~push(p)
::method push private
  use strict arg p
  if p~rest == "" | p~far == .nil then return; n = p~far~send(p~rest); if n < 0 then do; self~drop(p, "the connection is gone"); return; end; p~rest = p~rest~substr(n + 1)
  if p~rest~length > 65536 then self~drop(p, "the wire takes nothing")
::method tick
  expose station
  station~beat; do p over self~peers~copy; if p~far == .nil then self~drop(p, "it reached nobody"); else self~push(p); end
