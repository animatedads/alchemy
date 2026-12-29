/* Udp.cls - UDP bytes through the switch, v3.3.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Canonical frame form adopted from Claude (AlchemyOS4 SNMP,
   REQ on lane as400-platform), following TCP1:
     proto "udp", dstPort = receiver port,
     size = 42 + byte count,
     payload "UDP1 SRCPORT HEXDATA"   ("-" for zero bytes)
   42 = Ethernet 14 + IP 20 + UDP 8. Bytes travel hex inside the
   payload so journal/freeze/pcap paths stay byte-exact. */

::class UdpDatagram public
::method encode class
  use arg srcPort, data
  hex = data~c2x; if hex = "" then hex = "-"
  return "UDP1" srcPort hex
::method decode class
  /* returns directory srcPort/data or .nil if not a UDP1 payload */
  use arg payload
  if payload~left(5) \= "UDP1 " then return .nil
  parse var payload . srcPort hex
  if \srcPort~datatype("W") then return .nil
  if hex = "-" then data = ""
  else do
    if hex~length // 2 \= 0 | \hex~datatype("X") then return .nil
    data = hex~x2c
  end
  d = .directory~new
  d["srcPort"] = srcPort; d["data"] = data
  return d
::method frameSize class
  use arg data
  return 42 + data~length

::class UdpEndpoint public subclass NetworkEndpoint
::method init
  expose handlers datagrams udpDropped udpLog nextEphemeral
  use arg name, mac, ip, vlan, platform, capabilities
  if \arg(5,"E") then platform = ""
  if \arg(6,"E") then capabilities = ""
  self~init:super(name, mac, ip, vlan, platform, capabilities)
  handlers = .directory~new; datagrams = .array~new
  udpDropped = 0; udpLog = .array~new; nextEphemeral = 49152
::method bind
  /* bind(port [, handler]); handler gets onDatagram(endpoint, dg)
     where dg is a directory: srcMac srcIp srcPort dstPort data vlan.
     No handler: datagrams queue for nextDatagram. */
  expose handlers; use arg port, handler
  if \arg(2,"E") then handler = .nil
  handlers[port] = handler
  return "BOUND" self~name "udp" port
::method unbind
  expose handlers; use arg port
  if handlers~hasIndex(port) then handlers~remove(port)
  return "UNBOUND" self~name "udp" port
::method boundPorts
  expose handlers
  return handlers~allIndexes~sort
::method udpDropped; expose udpDropped; return udpDropped
::method udpLog; expose udpLog; return udpLog
::method datagramCount; expose datagrams; return datagrams~items
::method sendUdp
  /* sendUdp(dstMac, dstIp, dstPort, srcPort, bytes)
     srcPort "" picks an ephemeral port. Returns decision string. */
  expose nextEphemeral udpLog
  use arg dstMac, dstIp, dstPort, srcPort, data
  if \arg(4,"E") | srcPort = "" then do
    srcPort = nextEphemeral; nextEphemeral = nextEphemeral + 1
  end
  if \arg(5,"E") then data = ""
  payload = .UdpDatagram~encode(srcPort, data)
  size = .UdpDatagram~frameSize(data)
  d = self~sendFrame(dstMac, "udp", self~ipAddress, dstIp, dstPort, -
    size, "", payload)
  udpLog~append("SEND" srcPort "->" dstIp":"dstPort data~length "bytes;" d)
  return d
::method receiveFrame
  expose handlers datagrams udpDropped udpLog
  use arg frame
  if frame["proto"] \= "udp" then return self~receiveFrame:super(frame)
  dg = .UdpDatagram~decode(frame["payload"])
  if dg = .nil then do
    /* legacy token payloads (dhcp-offer: etc) keep old behaviour */
    return self~receiveFrame:super(frame)
  end
  dst = frame["dstMac"]~upper
  broadcast = (dst = "FFFF.FFFF.FFFF" | dst = "FF:FF:FF:FF:FF:FF")
  if \broadcast, dst \= self~macAddress then do
    udpDropped = udpDropped + 1
    return "FILTERED not-addressed" self~name dst
  end
  if self~variedOff then do
    udpDropped = udpDropped + 1
    return "DROP endpoint-varied-off" self~name
  end
  dg["srcMac"] = frame["srcMac"]; dg["srcIp"] = frame["srcIp"]
  dg["dstIp"] = frame["dstIp"]; dg["dstPort"] = frame["dstPort"]
  dg["vlan"] = frame["vlan"]; dg["size"] = frame["size"]
  if \handlers~hasIndex(frame["dstPort"]) then do
    udpDropped = udpDropped + 1
    udpLog~append("DROP no-listener udp" frame["dstPort"] -
      "from" frame["srcIp"]":"dg["srcPort"])
    return "DROP udp-no-listener" self~name "port" frame["dstPort"]
  end
  handler = handlers[frame["dstPort"]]
  if handler = .nil then do
    datagrams~append(dg)
    udpLog~append("QUEUED udp" frame["dstPort"] dg["data"]~length "bytes")
    return "QUEUED" self~name "udp" frame["dstPort"] -
      dg["data"]~length "bytes depth" datagrams~items
  end
  udpLog~append("DELIVER udp" frame["dstPort"] dg["data"]~length "bytes")
  return handler~onDatagram(self, dg)
::method nextDatagram
  expose datagrams
  if datagrams~items = 0 then return .nil
  dg = datagrams[1]; datagrams~delete(1)
  return dg
::method pump
  do i = 1 to 200
    pending = 0
    do c over .NetworkConnector~allConnectors
      pending = pending + c~pendingCount
    end
    if pending = 0 then leave
    do c over .NetworkConnector~allConnectors; c~advanceTick; end
  end
  return "pumped"

::requires "NetworkEndpoint.cls"
