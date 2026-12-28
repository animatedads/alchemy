/* NetworkEndpoint.cls - generic endpoint adapter, v0.6.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Neighbours plug in: an AlchemyOS4 line, an S/370 3172 station, or
   any host presents this surface and connects through a
   NetworkConnector to a switch port. VRYCFG *OFF drops the real
   port; VRYCFG *ON restores it and the MAC is relearned.
   Exact neighbour interface: see ADAPTER.md. No switch internals. */

::class NetworkEndpoint public
::method init
  expose name mac ip vlan platform capabilities connector variedOff -
    queue framesIn framesOut dropped
  use arg name, mac, ip, vlan, platform, capabilities
  if name = "" then name = "ENDPOINT"
  mac = mac~upper
  if vlan = "" then vlan = 1
  if platform = "" then platform = "Generic endpoint"
  if capabilities = "" then capabilities = "Host"
  connector = .nil; variedOff = .false
  queue = .array~new; framesIn = 0; framesOut = 0; dropped = 0

::method kind; return "endpoint"
::method name; expose name; return name
::method displayName; expose name; return name "endpoint"
::method macAddress; expose mac; return mac
::method ipAddress; expose ip; return ip
::method vlan; expose vlan; return vlan
::method platform; expose platform; return platform
::method capabilities; expose capabilities; return capabilities
::method connector; expose connector; return connector
::method variedOff; expose variedOff; return variedOff
::method up; expose variedOff; return \variedOff
::method queueDepth; expose queue; return queue~items
::method framesIn; expose framesIn; return framesIn
::method framesOut; expose framesOut; return framesOut
::method dropped; expose dropped; return dropped
::method string
  expose name mac ip
  return name "("mac ip")"

::method attachConnector
  expose connector name; use arg conn
  if connector \= .nil then -
    return "% Endpoint already connected" name
  connector = conn
  return "attached" name
::method detachConnector
  expose connector name; use arg conn
  if connector == conn then connector = .nil
  return "detached" name

::method linkState
  expose connector variedOff
  if variedOff then return "varied-off"
  if connector = .nil then return "notconnect"
  if connector~faultSummary~pos("link-down") > 0 | -
     connector~faultSummary~pos("cable-break") > 0 then return "notconnect"
  peer = connector~peerOfEnd(self)
  if peer = .nil then return "notconnect"
  if peer~kind = "switch-port", \peer~up then return "notconnect"
  if peer~kind = "endpoint", peer~variedOff then return "notconnect"
  return "connected"

::method sendFrame
  /* sendFrame(dstMac [, proto, srcIp, dstIp, dstPort, size, vlan, payload])
     Defaults: own MAC/IP/VLAN. Returns the forwarding decision string,
     or a named refusal. Frames are refused while varied off. */
  expose name mac ip vlan connector variedOff framesOut dropped
  use arg dstMac, proto, srcIp, dstIp, dstPort, size, frameVlan, payload
  if variedOff then do
    dropped = dropped + 1
    return "% VRYCFG *OFF" name "is varied off; frame refused"
  end
  if connector = .nil then do
    dropped = dropped + 1
    return "% No connector attached to endpoint" name
  end
  if \arg(2,"E") | proto = "" then proto = "ip"
  if \arg(3,"E") | srcIp = "" then srcIp = ip
  if \arg(4,"E") then dstIp = ""
  if \arg(5,"E") | \dstPort~datatype("W") then dstPort = 0
  if \arg(6,"E") | \size~datatype("W") then size = 64
  if \arg(7,"E") | frameVlan = "" then frameVlan = vlan
  if \arg(8,"E") then payload = ""
  framesOut = framesOut + 1
  return connector~deliverFromEnd(self, mac, dstMac~upper, frameVlan, -
    proto, srcIp, dstIp, dstPort, size, payload)

::method receiveFrame
  /* Called by the connector. Frame is a directory: srcMac dstMac vlan
     proto srcIp dstIp dstPort size payload. NIC filtering: only own
     MAC or broadcast is queued. ICMP echo-request to own IP is
     answered, so ping works end to end. */
  expose name mac ip variedOff queue framesIn dropped
  use arg frame
  if variedOff then do
    dropped = dropped + 1
    return "DROP endpoint-varied-off" name
  end
  dst = frame["dstMac"]~upper
  broadcast = (dst = "FFFF.FFFF.FFFF" | dst = "FF:FF:FF:FF:FF:FF")
  if \broadcast, dst \= mac then do
    dropped = dropped + 1
    return "FILTERED not-addressed" name dst
  end
  queue~append(frame)
  framesIn = framesIn + 1
  out = "QUEUED" name "depth" queue~items frame["proto"] frame["payload"]
  if frame["proto"] = "arp", frame["payload"]~left(12) = "arp-request:", -
     frame["dstIp"] = ip then do
    reply = self~sendFrame(frame["srcMac"], "arp", ip, frame["srcIp"], -
      0, 64, frame["vlan"], "arp-reply:"ip":"mac)
    out = out "reply" reply
  end
  if frame["proto"] = "icmp", frame["payload"] = "echo-request", -
     frame["dstIp"] = ip then do
    reply = self~sendFrame(frame["srcMac"], "icmp", ip, frame["srcIp"], -
      0, 64, frame["vlan"], "echo-reply")
    out = out "reply" reply
  end
  return out

::method nextFrame
  expose queue
  if queue~items = 0 then return .nil
  frame = queue[1]; queue~delete(1)
  return frame
::method peekFrame
  expose queue
  if queue~items = 0 then return .nil
  return queue[1]
::method received
  expose queue; return queue~copy
::method clearQueue
  expose queue; n = queue~items; queue = .array~new
  return "cleared" n "queued frames"

::method ping
  /* ping(dstMac, dstIp) -> decision + reply evidence, or named failure */
  expose name ip queue
  use arg dstMac, dstIp
  before = queue~items
  d = self~sendFrame(dstMac, "icmp", ip, dstIp, 0, 64, "", "echo-request")
  if d~left(1) = "%" then return "PING FAIL" name "->" dstIp d
  do i = before + 1 to queue~items
    f = queue[i]
    if f["proto"] = "icmp", f["payload"] = "echo-reply", -
       f["srcIp"] = dstIp then -
      return "PING OK" name "->" dstIp "echo-reply received;" d
  end
  return "PING FAIL" name "->" dstIp "no echo-reply;" d

::method varyOff
  /* VRYCFG *OFF: line varied off, switch port drops, CDP neighbour
     disappears, learned MAC ages out, frames refused by name. */
  expose name mac connector variedOff
  if variedOff then return "% VRYCFG *OFF" name "already varied off"
  variedOff = .true
  note = ""
  if connector \= .nil then do
    peer = connector~peerOfEnd(self)
    if peer \= .nil, peer~kind = "switch-port" then do
      peer~switch~forgetMac(mac)
      peer~switch~noteTopologyChange("vary-off" name)
      note = "port" peer~displayName "linkState" peer~linkState
    end
  end
  return "VRYCFG *OFF" name "varied off;" note
::method varyOn
  /* VRYCFG *ON: line restored; gratuitous ARP announce so the switch
     relearns the MAC on the real port. */
  expose name mac ip vlan connector variedOff
  if \variedOff then return "% VRYCFG *ON" name "already varied on"
  variedOff = .false
  if connector = .nil then -
    return "VRYCFG *ON" name "varied on; no connector attached"
  peer = connector~peerOfEnd(self)
  if peer \= .nil, peer~kind = "switch-port" then -
    peer~switch~noteTopologyChange("vary-on" name)
  d = self~sendFrame("FFFF.FFFF.FFFF", "arp", ip, ip, 0, 64, vlan, -
    "gratuitous-arp")
  return "VRYCFG *ON" name "varied on; announce" d
::method announce
  expose name ip vlan
  d = self~sendFrame("FFFF.FFFF.FFFF", "arp", ip, ip, 0, 64, vlan, -
    "gratuitous-arp")
  return "ANNOUNCE" name d

::method injectFault
  expose name connector; use arg type, params
  if connector = .nil then -
    return "% No connector attached to endpoint" name
  return connector~injectFault(type, params)
::method clearFault
  expose name connector; use arg type
  if connector = .nil then -
    return "% No connector attached to endpoint" name
  return connector~clearFault(type)

::method freeze
  /* Deterministic endpoint state, connector excluded (reconnect by
     name, as with switch connector stubs). Payloads are arbitrary bytes, hex-encoded here. */
  expose name mac ip vlan platform capabilities variedOff queue -
    framesIn framesOut dropped
  o = .array~of("NETWORK-ENDPOINT 1", -
    "name" name, "mac" mac, "ip" ip, "vlan" vlan, -
    "platform" platform, "capabilities" capabilities, -
    "variedOff" variedOff, "counters" framesIn framesOut dropped)
  do f over queue
    o~append("queued" f["srcMac"] f["dstMac"] f["vlan"] f["proto"] -
      f["srcIp"] f["dstIp"] f["dstPort"] f["size"] f["payload"]~c2x)
  end
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; queued = .array~new
  do line over text~makeArray("0a"x)
    parse var line key rest
    if key = "queued" then queued~append(rest)
    else vals[key] = rest
  end
  ep = .NetworkEndpoint~new(vals["name"], vals["mac"], vals["ip"], -
    vals["vlan"], vals["platform"], vals["capabilities"])
  ep~restoreState(vals["variedOff"], vals["counters"], queued)
  return ep
::method restoreState
  expose variedOff framesIn framesOut dropped queue
  use arg variedOff, counters, queued
  parse var counters framesIn framesOut dropped
  do q over queued
    parse var q srcMac dstMac fvlan proto srcIp dstIp dstPort size phex
    payload = phex~x2c
    frame = .directory~new
    frame["srcMac"] = srcMac; frame["dstMac"] = dstMac
    frame["vlan"] = fvlan; frame["proto"] = proto
    frame["srcIp"] = srcIp; frame["dstIp"] = dstIp
    frame["dstPort"] = dstPort; frame["size"] = size
    frame["payload"] = payload
    queue~append(frame)
  end

::requires "CiscoSwitch.cls"
