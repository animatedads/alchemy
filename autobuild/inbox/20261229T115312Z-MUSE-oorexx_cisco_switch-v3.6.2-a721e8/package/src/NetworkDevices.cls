/* NetworkDevices.cls - internet + test device objects, v0.8.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Deterministic in-process devices speaking frame tokens through
   NetworkConnectors and switches. No payload execution: services
   answer named tokens, unknown names/hosts/ports refused by name.
   Latency/loss are connector faults, as everywhere else. */

::class DevicePort public
/* Endpoint-shaped port for router/internet/server/host devices. */
::method init
  expose owner name mac ip vlan platform capabilities connector variedOff
  use arg owner, name, mac, ip, vlan, platform, capabilities
  if vlan = "" | vlan = .nil then vlan = 1
  connector = .nil; variedOff = .false
::method kind; return "endpoint"
::method owner; expose owner; return owner
::method name; expose name; return name
::method displayName; expose owner name; return owner~name name
::method macAddress; expose mac; return mac~upper
::method ipAddress; expose ip; return ip
::method setIp; expose ip; use arg ip
::method vlan; expose vlan; return vlan
::method platform; expose platform; return platform
::method capabilities; expose capabilities; return capabilities
::method connector; expose connector; return connector
::method variedOff; expose variedOff; return variedOff
::method up; expose variedOff; return \variedOff
::method queueDepth; return 0
::method string; expose owner name mac ip; return owner~name":"name "("mac ip")"
::method attachConnector
  expose connector name; use arg conn
  if connector \= .nil then return "% Port already connected" name
  connector = conn; return "attached" name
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
::method receiveFrame
  expose owner; use arg frame
  return owner~receiveOnPort(self, frame)
::method sendFrame
  expose owner; use arg dstMac, proto, srcIp, dstIp, dstPort, size, frameVlan, payload
  return owner~sendFromPort(self, dstMac, proto, srcIp, dstIp, dstPort, size, frameVlan, payload)
::method injectFault
  expose connector name; use arg type, params
  if connector = .nil then return "% No connector attached to" name
  return connector~injectFault(type, params)
::method clearFault
  expose connector name; use arg type
  if connector = .nil then return "% No connector attached to" name
  return connector~clearFault(type)
::method varyOff
  /* same contract as NetworkEndpoint: forget the MAC in every
     VLAN on the peer switch, then note the topology change */
  expose variedOff name mac connector owner
  if variedOff then return "% VRYCFG *OFF" name "already varied off"
  variedOff = .true
  if connector \= .nil then do
    peer = connector~peerOfEnd(self)
    if peer \= .nil, peer~kind = "switch-port" then do
      peer~switch~forgetMac(mac)
      peer~switch~noteTopologyChange("vary-off" owner~name)
    end
  end
  return "VRYCFG *OFF" name "varied off"
::method varyOn
  expose variedOff name connector owner
  if \variedOff then return "% VRYCFG *ON" name "already varied on"
  variedOff = .false
  if connector \= .nil then do
    peer = connector~peerOfEnd(self)
    if peer \= .nil, peer~kind = "switch-port" then -
      peer~switch~noteTopologyChange("vary-on" owner~name)
  end
  return "VRYCFG *ON" name "varied on"

::class TestDevice public
::method init
  expose name tick journal counters queue arpTable
  use arg name
  tick = 0; journal = .array~new; queue = .array~new
  arpTable = .directory~new
  counters = .directory~new
  counters["sent"] = 0; counters["received"] = 0; counters["dropped"] = 0
::method name; expose name; return name
::method tickNow; expose tick; return tick
::method journal; expose journal; return journal
::method counters; expose counters; return counters
::method queueDepth; expose queue; return queue~items
::method received; expose queue; return queue~copy
::method clearQueue; expose queue; n = queue~items; queue = .array~new; return "cleared" n
::method arpTable; expose arpTable; return arpTable
::method queueAppend; expose queue; use arg frame; queue~append(frame); return queue~items
::method waitPayload
  expose queue; use arg prefix, fromIndex
  if fromIndex = "" | fromIndex = .nil then fromIndex = 0
  do i = fromIndex + 1 to queue~items
    if queue[i]["payload"]~left(prefix~length) = prefix then return queue[i]
  end
  return .nil
::method arpGet
  expose arpTable; use arg ip
  if arpTable~hasIndex(ip) then return arpTable[ip]
  return ""
::method arpPut
  expose arpTable; use arg ip, mac
  arpTable[ip] = mac~upper; return arpTable[ip]
::method count
  expose counters; use arg key
  if \counters~hasIndex(key) then counters[key] = 0
  counters[key] = counters[key] + 1
::method log
  expose journal tick; use arg entry
  journal~append("tick" tick entry)
::method sendFromPort
  expose tick counters
  use arg port, dstMac, proto, srcIp, dstIp, dstPort, size, frameVlan, payload
  if port~variedOff then do
    self~count("dropped")
    return "% VRYCFG *OFF" port~name "is varied off; frame refused"
  end
  if port~connector = .nil then do
    self~count("dropped")
    return "% No connector attached to" port~string
  end
  if proto = "" | proto = .nil then proto = "ip"
  if srcIp = "" | srcIp = .nil then srcIp = port~ipAddress
  if dstPort = "" | dstPort = .nil then dstPort = 0
  if size = "" | size = .nil then size = 64
  if frameVlan = "" | frameVlan = .nil then frameVlan = port~vlan
  if payload = .nil then payload = ""
  tick = tick + 1
  self~count("sent")
  self~log("send" port~name proto srcIp "->" dstIp":"dstPort payload)
  out = port~connector~deliverFromEnd(port, port~macAddress, dstMac~upper, -
    frameVlan, proto, srcIp, dstIp, dstPort, size, payload)
  /* deterministic tick pumping: latency-queued frames on any
     connector are delivered by advancing ticks, bounded. */
  pumps = 0
  do while pumps < 64
    pendingAny = .false
    do conn over .NetworkConnector~allConnectors
      if conn~pendingCount > 0 then pendingAny = .true
    end
    if \pendingAny then leave
    pumps = pumps + 1; tick = tick + 1
    do conn over .NetworkConnector~allConnectors
      if conn~pendingCount > 0 then do
        delivered = conn~advanceTick
        if delivered \= "" then out = out "tick+"pumps delivered
      end
    end
  end
  if pumps > 0 then self~log("pumped" pumps "ticks")
  return out
::method replyFrame
  use arg port, frame, proto, srcIp, dstPort, payload
  return self~sendFromPort(port, frame["srcMac"], proto, srcIp, -
    frame["srcIp"], dstPort, 64, frame["vlan"], payload)
::method learnArp
  expose arpTable; use arg frame
  if frame["srcIp"] \= "" then arpTable[frame["srcIp"]] = frame["srcMac"]~upper
::method sameSubnet
  use arg a, b, mask
  if a = "" | a = .nil | b = "" | b = .nil then return .false
  if a~countStr(".") \= 3 | b~countStr(".") \= 3 then return .false
  if mask = "" | mask = .nil then mask = "255.255.255.0"
  parse var a a1 "." a2 "." a3 "." a4
  parse var b b1 "." b2 "." b3 "." b4
  parse var mask m1 "." m2 "." m3 "." m4
  numeric digits 20
  return ((a1*256+a2)*256+a3)*256+a4 - (((a1*256+a2)*256+a3)*256+a4) // -
    (4294967296 - (((m1*256+m2)*256+m3)*256+m4)) = -
    ((b1*256+b2)*256+b3)*256+b4 - (((b1*256+b2)*256+b3)*256+b4) // -
    (4294967296 - (((m1*256+m2)*256+m3)*256+m4))
::method freezeCommon
  expose name tick journal counters
  o = .array~of("name" name, "tick" tick)
  do k over counters~allIndexes~sort
    o~append("counter" k counters[k])
  end
  do e over journal; o~append("journal" e); end
  return o
::method restoreCommon
  expose tick journal counters; use arg lines
  do line over lines
    parse var line key rest
    select
      when key = "tick" then tick = rest~strip
      when key = "counter" then do
        parse var rest k v; counters[k] = v
      end
      when key = "journal" then journal~append(rest~strip)
      otherwise nop
    end
  end

::class TestHost public subclass TestDevice
::method init
  expose port ip mask gateway dnsServer dhcpServer ntpServer
  use arg name, mac, ip, vlan
  self~init:super(name)
  if ip = .nil then ip = ""
  if vlan = "" | vlan = .nil then vlan = 1
  port = .DevicePort~new(self, "eth0", mac~upper, ip, vlan, "TestHost", "Host")
  mask = "255.255.255.0"; gateway = ""; dnsServer = ""
  dhcpServer = ""; ntpServer = ""
::method port; expose port; return port
::method kind; return "endpoint"
::method macAddress; expose port; return port~macAddress
::method ipAddress; expose port; return port~ipAddress
::method vlan; expose port; return port~vlan
::method platform; return "TestHost"
::method capabilities; return "Host"
::method connector; expose port; return port~connector
::method attachConnector; expose port; use arg conn; return port~attachConnector(conn)
::method detachConnector; expose port; use arg conn; return port~detachConnector(conn)
::method variedOff; expose port; return port~variedOff
::method up; expose port; return port~up
::method linkState; expose port; return port~linkState
::method displayName; return self~name "test-host"
::method string; expose port; return self~name "("port~macAddress port~ipAddress")"
::method gateway; expose gateway; return gateway
::method dnsServer; expose dnsServer; return dnsServer
::method setGateway; expose gateway; use arg gateway
::method setDnsServer; expose dnsServer; use arg dnsServer
::method setMask; expose mask; use arg mask
::method varyOff; expose port; return port~varyOff
::method varyOn
  expose port
  out = port~varyOn
  if out~left(1) \= "%" then self~announce
  return out
::method announce
  expose port
  return self~sendFromPort(port, "FFFF.FFFF.FFFF", "arp", port~ipAddress, -
    port~ipAddress, 0, 64, port~vlan, "gratuitous-arp")
::method sendFrame
  expose port
  use arg dstMac, proto, srcIp, dstIp, dstPort, size, frameVlan, payload
  return self~sendFromPort(port, dstMac, proto, srcIp, dstIp, dstPort, -
    size, frameVlan, payload)
::method receiveFrame
  expose port; use arg frame
  return self~receiveOnPort(port, frame)
::method receiveOnPort
    use arg port, frame
  if port~variedOff then do
    self~count("dropped")
    return "DROP endpoint-varied-off" self~name
  end
  dst = frame["dstMac"]~upper
  broadcast = (dst = "FFFF.FFFF.FFFF")
  if \broadcast, dst \= port~macAddress then do
    self~count("dropped")
    return "FILTERED not-addressed" self~name dst
  end
  self~learnArp(frame)
  self~queueAppend(frame)
  self~count("received")
  self~log("recv" frame["proto"] frame["srcIp"] "->" frame["dstIp"] frame["payload"])
  out = "QUEUED" self~name "depth" self~queueDepth frame["proto"] frame["payload"]
  if frame["proto"] = "icmp", frame["payload"] = "echo-request", -
     frame["dstIp"] = port~ipAddress then do
    reply = self~replyFrame(port, frame, "icmp", port~ipAddress, 0, "echo-reply")
    out = out "reply" reply
  end
  if frame["proto"] = "arp", frame["payload"]~left(12) = "arp-request:", -
     frame["dstIp"] = port~ipAddress then do
    reply = self~replyFrame(port, frame, "arp", port~ipAddress, 0, -
      "arp-reply:"port~ipAddress":"port~macAddress)
    out = out "reply" reply
  end
  return out
::method arp
  expose port gateway mask
  use arg ip
  if self~arpGet(ip) \= "" then return self~arpGet(ip)
  before = self~queueDepth
  d = self~sendFromPort(port, "FFFF.FFFF.FFFF", "arp", port~ipAddress, ip, -
    0, 64, port~vlan, "arp-request:"ip)
  if d~left(1) = "%" then return d
  f = self~waitPayload("arp-reply:"ip":", before)
  if f = .nil then return "% ARP no reply for" ip
  payloadText = f["payload"]
  parse var payloadText . ":" . ":" mac
  self~arpPut(ip, mac)
  return mac~upper
::method nextHopMac
  expose port gateway mask
  use arg ip
  if self~sameSubnet(port~ipAddress, ip, mask) then return self~arp(ip)
  if gateway = "" then return "% No default gateway configured on" self~name
  return self~arp(gateway)
::method ping
  expose port
  use arg ip
  mac = self~nextHopMac(ip)
  if mac~left(1) = "%" then return "PING FAIL" self~name "->" ip mac
  before = self~queueDepth
  d = self~sendFromPort(port, mac, "icmp", port~ipAddress, ip, 0, 64, -
    port~vlan, "echo-request")
  f = self~waitPayload("echo-reply", before)
  if f \= .nil, f["srcIp"] = ip then -
    return "PING OK" self~name "->" ip "echo-reply received;" d
  return "PING FAIL" self~name "->" ip "no echo-reply;" d
::method dhcp
  expose port gateway dnsServer dhcpServer mask
  before = self~queueDepth
  d = self~sendFromPort(port, "FFFF.FFFF.FFFF", "udp", "0.0.0.0", -
    "255.255.255.255", 67, 64, port~vlan, "dhcp-discover")
  if d~left(1) = "%" then return d
  f = self~waitPayload("dhcp-offer:", before)
  if f = .nil then return "% DHCP no offer received on" self~name
  payloadText = f["payload"]
  parse var payloadText . ":" offered ":" gw ":" dns ":" server
  before = self~queueDepth
  d = self~sendFromPort(port, "FFFF.FFFF.FFFF", "udp", "0.0.0.0", -
    "255.255.255.255", 67, 64, port~vlan, "dhcp-request:"offered)
  f = self~waitPayload("dhcp-ack:", before)
  if f = .nil then return "% DHCP no ack received on" self~name
  payloadText = f["payload"]
  parse var payloadText . ":" offered ":" gw ":" dns ":" server
  port~setIp(offered); gateway = gw; dnsServer = dns; dhcpServer = server
  self~count("dhcp")
  return "DHCP" self~name "leased" offered "gateway" gw "dns" dns "server" server
::method dnsLookup
  expose port dnsServer
  use arg hostname
  if dnsServer = "" then return "% No DNS server configured on" self~name
  mac = self~nextHopMac(dnsServer)
  if mac~left(1) = "%" then return mac
  before = self~queueDepth
  d = self~sendFromPort(port, mac, "udp", port~ipAddress, dnsServer, 53, -
    64, port~vlan, "dns-query:"hostname)
  f = self~waitPayload("dns-answer:"hostname":", before)
  if f \= .nil then do
    payloadText = f["payload"]
  parse var payloadText . ":" . ":" ip
    self~count("dns")
    return ip
  end
  f = self~waitPayload("dns-nxdomain:"hostname, before)
  if f \= .nil then return "% DNS NXDOMAIN" hostname
  return "% DNS no reply for" hostname "from" dnsServer
::method tcpConnect
  expose port
  use arg ip, tcpPort
  mac = self~nextHopMac(ip)
  if mac~left(1) = "%" then return mac
  before = self~queueDepth
  d = self~sendFromPort(port, mac, "tcp", port~ipAddress, ip, tcpPort, -
    64, port~vlan, "tcp-syn")
  f = self~waitPayload("tcp-syn-ack", before)
  if f \= .nil then do
    self~count("tcp")
    return "TCP CONNECTED" self~name "->" ip":"tcpPort
  end
  f = self~waitPayload("tcp-rst", before)
  if f \= .nil then return "% TCP connection refused" ip":"tcpPort
  return "% TCP connect timeout" ip":"tcpPort
::method httpGet
  expose port
  use arg host, path
  if path = "" | path = .nil then path = "/"
  ip = host
  restChars = host~translate("", "0123456789.")
  if host~countStr(".") \= 3 | restChars \= "" then do
    ip = self~dnsLookup(host)
    if ip~left(1) = "%" then return ip
  end
  conn = self~tcpConnect(ip, 80)
  if conn~left(1) = "%" then return conn
  mac = self~nextHopMac(ip)
  before = self~queueDepth
  d = self~sendFromPort(port, mac, "tcp", port~ipAddress, ip, 80, 64, -
    port~vlan, "http-get:"path)
  f = self~waitPayload("http-200:", before)
  if f \= .nil then do
    self~count("http")
    return "HTTP 200" host path f["payload"]~substr(10)
  end
  f = self~waitPayload("http-404:", before)
  if f \= .nil then return "% HTTP 404" host path
  return "% HTTP no reply from" host path
::method ntp
  expose port ntpServer dnsServer
  use arg server
  if server = "" | server = .nil then server = ntpServer
  if server = "" then server = dnsServer
  if server = "" then return "% No NTP server configured on" self~name
  mac = self~nextHopMac(server)
  if mac~left(1) = "%" then return mac
  before = self~queueDepth
  d = self~sendFromPort(port, mac, "udp", port~ipAddress, server, 123, -
    64, port~vlan, "ntp-request")
  f = self~waitPayload("ntp-reply:", before)
  if f = .nil then return "% NTP no reply from" server
  payloadText = f["payload"]
  parse var payloadText . ":" serverTick
  self~count("ntp")
  return "NTP" self~name "server" server "tick" serverTick
::method freeze
  expose port mask gateway dnsServer dhcpServer
  o = .array~of("TEST-HOST 1")
  do line over self~freezeCommon; o~append(line); end
  o~append("mac" port~macAddress)
  o~append("ip" port~ipAddress)
  o~append("vlan" port~vlan)
  o~append("mask" mask)
  o~append("gateway" gateway)
  o~append("dns" dnsServer)
  o~append("dhcp" dhcpServer)
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; lines = text~makeArray("0a"x)
  do line over lines
    parse var line key rest
    vals[key] = rest~strip
  end
  host = .TestHost~new(vals["name"], vals["mac"], vals["ip"], vals["vlan"])
  host~restoreHost(vals, lines)
  return host
::method restoreHost
  expose mask gateway dnsServer dhcpServer
  use arg vals, lines
  mask = vals["mask"]; gateway = vals["gateway"]
  dnsServer = vals["dns"]; dhcpServer = vals["dhcp"]
  self~restoreCommon(lines)

::class TestServer public subclass TestDevice
::method init
  expose port httpPages dnsRecords openPorts
  use arg name, mac, ip, vlan
  self~init:super(name)
  if vlan = "" | vlan = .nil then vlan = 1
  port = .DevicePort~new(self, "eth0", mac~upper, ip, vlan, "TestServer", "Host")
  httpPages = .directory~new; dnsRecords = .directory~new
  openPorts = .directory~new
  openPorts[7] = 1; openPorts[53] = 1; openPorts[80] = 1
::method port; expose port; return port
::method kind; return "endpoint"
::method macAddress; expose port; return port~macAddress
::method ipAddress; expose port; return port~ipAddress
::method vlan; expose port; return port~vlan
::method platform; return "TestServer"
::method capabilities; return "Host"
::method connector; expose port; return port~connector
::method attachConnector; expose port; use arg conn; return port~attachConnector(conn)
::method detachConnector; expose port; use arg conn; return port~detachConnector(conn)
::method variedOff; expose port; return port~variedOff
::method up; expose port; return port~up
::method linkState; expose port; return port~linkState
::method displayName; return self~name "test-server"
::method string; expose port; return self~name "("port~macAddress port~ipAddress")"
::method varyOff; expose port; return port~varyOff
::method varyOn; expose port; return port~varyOn
::method addHttpPage; expose httpPages; use arg path, token; httpPages[path] = token; return "http page" path
::method addDnsRecord; expose dnsRecords; use arg host, ip; dnsRecords[host~lower] = ip; return "dns record" host ip
::method openPort; expose openPorts; use arg p; openPorts[p] = 1; return "open port" p
::method closePort; expose openPorts; use arg p; if openPorts~hasIndex(p) then openPorts~remove(p); return "closed port" p
::method receiveFrame; expose port; use arg frame; return self~receiveOnPort(port, frame)
::method receiveOnPort
  expose httpPages dnsRecords openPorts
  use arg port, frame
  if port~variedOff then do; self~count("dropped"); return "DROP endpoint-varied-off" self~name; end
  dst = frame["dstMac"]~upper
  if dst \= "FFFF.FFFF.FFFF", dst \= port~macAddress then do
    self~count("dropped"); return "FILTERED not-addressed" self~name dst
  end
  self~learnArp(frame)
  self~queueAppend(frame); self~count("received")
  self~log("recv" frame["proto"] frame["srcIp"] "->" frame["dstIp"]":"frame["dstPort"] frame["payload"])
  payload = frame["payload"]
  if frame["proto"] = "arp", payload~left(12) = "arp-request:", -
     frame["dstIp"] = port~ipAddress then -
    return self~replyFrame(port, frame, "arp", port~ipAddress, 0, -
      "arp-reply:"port~ipAddress":"port~macAddress) "QUEUED" self~name
  if frame["dstIp"] \= port~ipAddress then return "QUEUED" self~name payload
  select
    when frame["proto"] = "icmp" & payload = "echo-request" then do
      self~count("icmp")
      return self~replyFrame(port, frame, "icmp", port~ipAddress, 0, "echo-reply")
    end
    when payload = "tcp-syn" then do
      if openPorts~hasIndex(frame["dstPort"]) then do
        self~count("tcp")
        return self~replyFrame(port, frame, "tcp", port~ipAddress, frame["dstPort"], "tcp-syn-ack")
      end
      self~count("tcp-refused")
      return self~replyFrame(port, frame, "tcp", port~ipAddress, frame["dstPort"], "tcp-rst")
    end
    when payload~left(9) = "http-get:" then do
      path = payload~substr(10)
      if httpPages~hasIndex(path) then do
        self~count("http")
        return self~replyFrame(port, frame, "tcp", port~ipAddress, 80, -
          "http-200:"httpPages[path])
      end
      self~count("http-404")
      return self~replyFrame(port, frame, "tcp", port~ipAddress, 80, "http-404:"path)
    end
    when payload~left(10) = "dns-query:" then do
      host = payload~substr(11)~lower
      if dnsRecords~hasIndex(host) then do
        self~count("dns")
        return self~replyFrame(port, frame, "udp", port~ipAddress, 53, -
          "dns-answer:"host":"dnsRecords[host])
      end
      self~count("dns-nxdomain")
      return self~replyFrame(port, frame, "udp", port~ipAddress, 53, -
        "dns-nxdomain:"host)
    end
    when payload~left(5) = "echo:" then do
      self~count("echo")
      return self~replyFrame(port, frame, frame["proto"], port~ipAddress, -
        frame["dstPort"], "echo-reply:"payload~substr(6))
    end
    when payload = "ntp-request" then do
      self~count("ntp")
      return self~replyFrame(port, frame, "udp", port~ipAddress, 123, -
        "ntp-reply:"self~tickNow)
    end
    otherwise return "QUEUED" self~name payload
  end
::method freeze
  expose port httpPages dnsRecords openPorts
  o = .array~of("TEST-SERVER 1")
  do line over self~freezeCommon; o~append(line); end
  o~append("mac" port~macAddress); o~append("ip" port~ipAddress)
  o~append("vlan" port~vlan)
  do path over httpPages~allIndexes~sort
    o~append("http" path httpPages[path])
  end
  do host over dnsRecords~allIndexes~sort
    o~append("dns" host dnsRecords[host])
  end
  ports = ""
  do p over openPorts~allIndexes~sort; ports = ports p; end
  o~append("openPorts" ports~strip)
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; lines = text~makeArray("0a"x)
  do line over lines
    parse var line key rest; vals[key] = rest~strip
  end
  srv = .TestServer~new(vals["name"], vals["mac"], vals["ip"], vals["vlan"])
  srv~restoreServer(lines)
  return srv
::method restoreServer
  expose httpPages dnsRecords openPorts
  use arg lines
  openPorts = .directory~new
  do line over lines
    parse var line key a b
    select
      when key = "http" then httpPages[a] = b
      when key = "dns" then dnsRecords[a] = b
      when key = "openPorts" then do
        rest = line~substr(11)
        do p over rest~makeArray(" ")
          if p \= "" then openPorts[p] = 1
        end
      end
      otherwise nop
    end
  end
  self~restoreCommon(lines)

::class Internet public subclass TestDevice
/* Named public services behind one gateway port: DNS, DHCP, NTP,
   public hosts. Unknown names/IPs/ports refused by name. */
::method init
  expose port dnsRecords publicHosts dhcpPool dhcpAllocations -
    gatewayIp dnsIp ntpIp dhcpGateway dhcpDns
  use arg name
  if name = "" | name = .nil then name = "INTERNET"
  self~init:super(name)
  gatewayIp = "203.0.113.1"; dnsIp = "203.0.113.53"; ntpIp = "203.0.113.123"
  port = .DevicePort~new(self, "wan0", "0200.0E0E.0001", gatewayIp, 1, -
    "Internet", "Router")
  dnsRecords = .directory~new; publicHosts = .directory~new
  dhcpPool = .directory~new; dhcpAllocations = .directory~new
  dhcpGateway = ""; dhcpDns = dnsIp
::method port; expose port; return port
::method gatewayIp; expose gatewayIp; return gatewayIp
::method dnsIp; expose dnsIp; return dnsIp
::method ntpIp; expose ntpIp; return ntpIp
::method addDnsRecord
  expose dnsRecords; use arg host, ip
  dnsRecords[host~lower] = ip
  return "dns record" host ip
::method addPublicHost
  expose publicHosts dnsRecords
  use arg host, ip, httpToken
  h = .directory~new
  h["name"] = host; h["ip"] = ip; h["http"] = httpToken
  h["ports"] = .directory~new; h["ports"][80] = 1; h["ports"][443] = 1
  publicHosts[ip] = h
  if host \= "" then dnsRecords[host~lower] = ip
  return "public host" host ip
::method setDhcpPool
  expose dhcpPool dhcpGateway dhcpDns
  use arg startIp, count, gateway, dns
  parse var startIp a "." b "." c "." d
  do i = 0 to count - 1
    dhcpPool[i] = a || "." || b || "." || c || "." || (d + i)
  end
  dhcpGateway = gateway
  if dns \= "" & dns \= .nil then dhcpDns = dns
  return "dhcp pool" startIp "count" count "gateway" gateway "dns" dhcpDns
::method dhcpOfferFor
  expose dhcpPool dhcpAllocations dhcpGateway dnsIp
  use arg clientMac
  if dhcpAllocations~hasIndex(clientMac) then return dhcpAllocations[clientMac]
  do i over dhcpPool~allIndexes~sort
    taken = .false
    do m over dhcpAllocations~allIndexes
      if dhcpAllocations[m] = dhcpPool[i] then taken = .true
    end
    if \taken then do
      dhcpAllocations[clientMac] = dhcpPool[i]
      return dhcpPool[i]
    end
  end
  return ""
::method receiveFrame; expose port; use arg frame; return self~receiveOnPort(port, frame)
::method receiveOnPort
  expose dnsRecords publicHosts gatewayIp dnsIp ntpIp dhcpGateway dhcpDns
  use arg port, frame
  if port~variedOff then do; self~count("dropped"); return "DROP endpoint-varied-off" self~name; end
  self~learnArp(frame)
  self~queueAppend(frame); self~count("received")
  self~log("recv" frame["proto"] frame["srcIp"] "->" frame["dstIp"]":"frame["dstPort"] frame["payload"])
  payload = frame["payload"]
  if frame["proto"] = "arp", payload~left(12) = "arp-request:" then do
    target = frame["dstIp"]
    if target = gatewayIp | target = dnsIp | target = ntpIp | -
       publicHosts~hasIndex(target) then -
      return self~replyFrame(port, frame, "arp", target, 0, -
        "arp-reply:"target":"port~macAddress)
    self~count("arp-unknown")
    return "DROP internet-unknown-host" target
  end
  if payload = "dhcp-discover" | payload~left(14) = "dhcp-discover:" then do
    clientMac = frame["srcMac"]
    if payload~left(14) = "dhcp-discover:" then parse var payload . ":" clientMac
    offered = self~dhcpOfferFor(clientMac~upper)
    if offered = "" then do
      self~count("dhcp-exhausted")
      return "DROP dhcp-pool-exhausted"
    end
    self~count("dhcp")
    return self~replyFrame(port, frame, "udp", gatewayIp, 68, -
      "dhcp-offer:"offered":"dhcpGateway":"dhcpDns":"gatewayIp)
  end
  if payload~left(13) = "dhcp-request:" then do
    parse var payload . ":" offered
    self~count("dhcp")
    return self~replyFrame(port, frame, "udp", gatewayIp, 68, -
      "dhcp-ack:"offered":"dhcpGateway":"dhcpDns":"gatewayIp)
  end
  if payload~left(10) = "dns-query:" then do
    if frame["dstIp"] \= dnsIp & frame["dstIp"] \= gatewayIp then do
      self~count("dropped")
      return "DROP internet-unknown-host" frame["dstIp"]
    end
    host = payload~substr(11)~lower
    if dnsRecords~hasIndex(host) then do
      self~count("dns")
      return self~replyFrame(port, frame, "udp", dnsIp, 53, -
        "dns-answer:"host":"dnsRecords[host])
    end
    self~count("dns-nxdomain")
    return self~replyFrame(port, frame, "udp", dnsIp, 53, "dns-nxdomain:"host)
  end
  if payload = "ntp-request" then do
    self~count("ntp")
    return self~replyFrame(port, frame, "udp", ntpIp, 123, -
      "ntp-reply:"self~tickNow)
  end
  dstIp = frame["dstIp"]
  known = (dstIp = gatewayIp | dstIp = dnsIp | dstIp = ntpIp | -
    publicHosts~hasIndex(dstIp))
  if \known then do
    self~count("unknown-host")
    return "DROP internet-unknown-host" dstIp
  end
  if frame["proto"] = "icmp", payload = "echo-request" then do
    self~count("icmp")
    return self~replyFrame(port, frame, "icmp", dstIp, 0, "echo-reply")
  end
  if payload = "tcp-syn" then do
    open = .false
    if publicHosts~hasIndex(dstIp), -
       publicHosts[dstIp]["ports"]~hasIndex(frame["dstPort"]) then open = .true
    if dstIp = dnsIp, frame["dstPort"] = 53 then open = .true
    if open then do
      self~count("tcp")
      return self~replyFrame(port, frame, "tcp", dstIp, frame["dstPort"], "tcp-syn-ack")
    end
    self~count("tcp-refused")
    return self~replyFrame(port, frame, "tcp", dstIp, frame["dstPort"], "tcp-rst")
  end
  if payload~left(9) = "http-get:" then do
    path = payload~substr(10)
    if publicHosts~hasIndex(dstIp) then do
      self~count("http")
      return self~replyFrame(port, frame, "tcp", dstIp, 80, -
        "http-200:"publicHosts[dstIp]["http"])
    end
    self~count("http-404")
    return self~replyFrame(port, frame, "tcp", dstIp, 80, "http-404:"path)
  end
  if payload~left(5) = "echo:" then do
    self~count("echo")
    return self~replyFrame(port, frame, frame["proto"], dstIp, -
      frame["dstPort"], "echo-reply:"payload~substr(6))
  end
  return "QUEUED" self~name payload
::method freeze
  expose dnsRecords publicHosts dhcpAllocations dhcpGateway dhcpDns dhcpPool
  o = .array~of("INTERNET 1")
  do line over self~freezeCommon; o~append(line); end
  do host over dnsRecords~allIndexes~sort
    o~append("dns" host dnsRecords[host])
  end
  do ip over publicHosts~allIndexes~sort
    h = publicHosts[ip]
    o~append("host" h["name"] ip h["http"])
  end
  do mac over dhcpAllocations~allIndexes~sort
    o~append("dhcp-alloc" mac dhcpAllocations[mac])
  end
  do i over dhcpPool~allIndexes~sort
    o~append("dhcp-pool" i dhcpPool[i])
  end
  o~append("dhcpGateway" dhcpGateway)
  o~append("dhcpDns" dhcpDns)
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; lines = text~makeArray("0a"x)
  do line over lines
    parse var line key rest; vals[key] = rest~strip
  end
  inet = .Internet~new(vals["name"])
  inet~restoreInternet(lines)
  return inet
::method restoreInternet
  expose dnsRecords dhcpAllocations dhcpGateway dhcpDns dhcpPool
  use arg lines
  do line over lines
    parse var line key a b c
    select
      when key = "dns" then dnsRecords[a] = b
      when key = "host" then self~addPublicHost(a, b, c)
      when key = "dhcp-alloc" then dhcpAllocations[a] = b
      when key = "dhcp-pool" then dhcpPool[a] = b
      when key = "dhcpGateway" then dhcpGateway = a
      when key = "dhcpDns" then dhcpDns = a
      otherwise nop
    end
  end
  self~restoreCommon(lines)

::class Packet public
/* Tom glass-box packet: trace array, verdicts named per stage. */
::method init
  expose srcIp dstIp proto srcPort dstPort payload ingress trace verdict egress nextHop patPort
  use arg srcIp, dstIp, proto, srcPort, dstPort, payload, ingress
  trace = .array~new; verdict = ""; egress = ""; nextHop = ""; patPort = 0
::method srcIp; expose srcIp; return srcIp
::method "srcIp="; expose srcIp; use arg srcIp
::method dstIp; expose dstIp; return dstIp
::method "dstIp="; expose dstIp; use arg dstIp
::method proto; expose proto; return proto
::method srcPort; expose srcPort; return srcPort
::method "srcPort="; expose srcPort; use arg srcPort
::method patPort; expose patPort; return patPort
::method "patPort="; expose patPort; use arg patPort
::method dstPort; expose dstPort; return dstPort
::method payload; expose payload; return payload
::method ingress; expose ingress; return ingress
::method trace; expose trace; return trace
::method verdict; expose verdict; return verdict
::method "verdict="; expose verdict; use arg verdict
::method egress; expose egress; return egress
::method "egress="; expose egress; use arg egress
::method nextHop; expose nextHop; return nextHop
::method "nextHop="; expose nextHop; use arg nextHop
::method note
  expose trace; use arg stage, verdict
  trace~append(stage":" verdict)
  return verdict
::method traceText
  expose trace srcIp dstIp proto verdict
  o = "Packet" proto srcIp "->" dstIp "verdict" verdict
  do t over trace; o = o || "0a"x || "  "t; end
  return o
::class Router public subclass TestDevice
/* Interfaces, static routes, NAT inside/outside, ACLs.
   Firewall subclass defaults to deny. */
::method init
  expose ports routes acls natInside natInsides natOutside natMappings -
    dhcpRelayServer defaultPolicy portMasks bgpAs bgpRouterId -
    bgpNeighbors bgpNetworks routeMaps prefixLists bgpRoutes -
    bgpReceived bgpAdvertised afRequired portMtus ospfProcess -
    ospfRouterId ospfRouterIdPending ospfNetworks ospfPassiveDefault -
    ospfPassive ospfRedistribute ospfRedistSubnets -
    natOverload natPool patTable patNextPort lastPacket -
    zones zonePairs zbfwEnabled established numberedAcls
  use arg name
  self~init:super(name)
  ports = .directory~new; routes = .array~new; acls = .array~new
  natInside = ""; natInsides = .directory~new; natOutside = ""; natMappings = .directory~new
  dhcpRelayServer = ""; defaultPolicy = "permit"; portMasks = .directory~new
  bgpAs = ""; bgpRouterId = ""; bgpNeighbors = .directory~new
  bgpNetworks = .array~new; routeMaps = .directory~new
  prefixLists = .directory~new; bgpRoutes = .array~new
  bgpReceived = .directory~new; bgpAdvertised = .directory~new
  afRequired = .false; portMtus = .directory~new
  ospfProcess = ""; ospfRouterId = ""; ospfRouterIdPending = ""
  ospfNetworks = .array~new; ospfPassiveDefault = .false
  ospfPassive = .directory~new; ospfRedistribute = .false
  ospfRedistSubnets = .false
  natOverload = .true; natPool = .array~new
  patTable = .directory~new; patNextPort = 1024
  lastPacket = .nil; zones = .directory~new
  zonePairs = .directory~new; zbfwEnabled = .false
  established = .directory~new; numberedAcls = .directory~new
  .Router~allRouters~append(self)
::method addInterface
  expose ports portMasks
  use arg ifName, mac, ip, mask, vlan
  if vlan = "" | vlan = .nil then vlan = 1
  if mask = "" | mask = .nil then mask = "255.255.255.0"
  p = .DevicePort~new(self, ifName, mac~upper, ip, vlan, "Router", "Router")
  ports[ifName] = p; portMasks[ifName] = mask
  return p
::method interface
  expose ports; use arg ifName
  if ports~hasIndex(ifName) then return ports[ifName]
  return .nil
::method interfaces; expose ports; return ports
::method addRoute
  expose routes
  use arg network, mask, nextHop, ifName
  r = .directory~new
  r["network"] = network; r["mask"] = mask
  r["nextHop"] = nextHop; r["interface"] = ifName
  routes~append(r)
  return "route" network mask "via" nextHop ifName
::method routes; expose routes; return routes
::method enableNat
  expose natInside natInsides natOutside
  use arg inside, outside
  natInside = inside; natInsides[inside] = 1; natOutside = outside
  return "NAT inside" inside "outside" outside
::method addNatInside
  /* additional inside interface (inter-VLAN router: every LAN side) */
  expose natInside natInsides
  use arg inside
  if natInside = "" then natInside = inside
  natInsides[inside] = 1
  return "NAT inside" inside "(additional)"
::method isNatInside
  expose natInside natInsides; use arg ifName
  if ifName = natInside & ifName \= "" then return .true
  return natInsides~hasIndex(ifName)
::method natInsideNames
  expose natInside natInsides
  names = .array~new
  if natInside \= "" then names~append(natInside)
  do ifName over natInsides~allIndexes~sort
    if ifName \= natInside then names~append(ifName)
  end
  return names
::method natMappings; expose natMappings; return natMappings
::method setNatOverload; expose natOverload; use arg natOverload
::method setNatPool; expose natPool; use arg natPool
::method patTable; expose patTable; return patTable
::method lastPacket; expose lastPacket; return lastPacket
::method setZone
  expose zones; use arg ifName, zone
  zones[ifName] = zone; return "zone-member" zone ifName
::method addZonePair
  expose zonePairs zbfwEnabled; use arg srcZone, dstZone
  zonePairs[srcZone"->"dstZone] = "inspect"; zbfwEnabled = .true
  return "zone-pair" srcZone dstZone "inspect"
::method setZbfw; expose zbfwEnabled; use arg zbfwEnabled
::method addNumberedAcl
  expose numberedAcls; use arg num, action, proto, src, dst
  if \numberedAcls~hasIndex(num) then numberedAcls[num] = .array~new
  numberedAcls[num]~append(action proto src dst)
  return "access-list" num action proto src dst
::method deleteNumberedAcl
  expose numberedAcls; use arg num
  numberedAcls[num] = .array~new
  return "no access-list" num "(empty list remains applied: permits all, fail-open)"
::method numberedAclCheck
  expose numberedAcls; use arg num, proto, srcIp, dstIp
  if \numberedAcls~hasIndex(num) then return "permit no-list"
  if numberedAcls[num]~items = 0 then -
    return "permit empty-numbered-acl-fail-open"
  do r over numberedAcls[num]
    parse var r action rproto rsrc rdst
    if (rproto = "ip" | rproto = proto), -
       (rsrc = "any" | rsrc = srcIp), (rdst = "any" | rdst = dstIp) then -
      return action "numbered-acl" num
  end
  return "deny implicit"
::method showNatTranslations
  expose patTable natMappings
  o = "Pro Inside global       Inside local        Outside local"
  do k over patTable~allIndexes~sort
    e = patTable[k]
    o = o || "0a"x || e["proto"] e["insideGlobal"]":"e["patPort"] -
      e["insideLocal"]":"e["srcPort"] e["outside"]":"e["dstPort"]
  end
  if patTable~items = 0 then o = o || "0a"x || "% no translations"
  return o
::method showNatStatistics
  expose patTable natInside natOutside natOverload
  return "NAT inside" natInside "outside" natOutside -
    "overload" natOverload "active translations" patTable~items
::method clearNatTranslations
  expose patTable natMappings established
  n = patTable~items
  patTable = .directory~new; natMappings = .directory~new
  established = .directory~new
  return "clear ip nat translation * ("n "sessions killed)"
::method packetTest
  use arg srcIp, dstIp, proto, ingressName, dstPort
  if proto = "" | proto = .nil then proto = "tcp"
  pkt = .Packet~new(srcIp, dstIp, proto, 12345, dstPort, "test", ingressName)
  self~processPacket(pkt)
  return pkt~traceText
::method processPacket
  /* Tom order: ACL_IN pre-NAT, outside->inside NAT before routing,
     routing, inside->outside NAT after routing, ACL_OUT post-NAT. */
  expose ports natInside natOutside natMappings natOverload -
    patTable patNextPort lastPacket zones zonePairs zbfwEnabled established
  use arg pkt
  lastPacket = pkt
  ingress = pkt~ingress
  if \self~aclCheck(ingress, "in", pkt~proto, pkt~srcIp, pkt~dstIp, pkt~dstPort) then do
    pkt~note("ACL_IN pre-NAT", "deny" pkt~srcIp "->" pkt~dstIp)
    pkt~verdict = "DROP acl-in-pre-nat"
    return pkt
  end
  pkt~note("ACL_IN pre-NAT", "permit" pkt~srcIp "->" pkt~dstIp)
  if ingress = natOutside, natInside \= "" then do
    key = pkt~dstIp"|"pkt~srcIp"|"pkt~proto
    if natMappings~hasIndex(key) then do
      insideLocal = natMappings[key]
      pkt~note("NAT outside->inside pre-routing", -
        pkt~dstIp "->" insideLocal)
      pkt~dstIp = insideLocal
    end
    else pkt~note("NAT outside->inside pre-routing", "no-translation")
  end
  else pkt~note("NAT outside->inside pre-routing", "not-outside-ingress")
  route = self~routeFor(pkt~dstIp)
  if route = .nil then do
    pkt~note("ROUTING", "no-route" pkt~dstIp)
    pkt~verdict = "DROP router-no-route"
    return pkt
  end
  pkt~egress = route["interface"]
  nh = route["nextHop"]; if nh = "" | nh = .nil then nh = pkt~dstIp
  pkt~nextHop = nh
  pkt~note("ROUTING", pkt~dstIp "via" nh "egress" pkt~egress)
  if zbfwEnabled then do
    iz = zones[ingress]; ez = zones[pkt~egress]
    if iz \= .nil, ez \= .nil, iz \= ez then do
      estKey = pkt~dstIp"|"pkt~srcIp"|"pkt~proto
      if zonePairs~hasIndex(iz"->"ez) then do
        established[pkt~srcIp"|"pkt~dstIp"|"pkt~proto] = 1
        pkt~note("ZBFW", iz"->"ez "inspect (established created)")
      end
      else if established~hasIndex(estKey) then -
        pkt~note("ZBFW", iz"->"ez "established return permitted")
      else do
        pkt~note("ZBFW", iz"->"ez "no zone-pair")
        pkt~verdict = "DROP zbfw-no-zone-pair"
        return pkt
      end
    end
  end
  if self~isNatInside(ingress), pkt~egress = natOutside then do
    insideLocal = pkt~srcIp
    outsideIp = ports[natOutside]~ipAddress
    if \natOverload then do
      do k over patTable~allIndexes
        if patTable[k]["insideGlobal"] = outsideIp, -
           patTable[k]["insideLocal"] \= insideLocal then do
          pkt~note("NAT inside->outside post-routing", -
            "no-overload: address" outsideIp "already grabbed by" -
            patTable[k]["insideLocal"])
          pkt~verdict = "DROP nat-no-overload-address-in-use"
          return pkt
        end
      end
    end
    patKey = insideLocal":"pkt~srcPort"|"pkt~dstIp":"pkt~dstPort"|"pkt~proto
    if patTable~hasIndex(patKey) then do
      tuple = patTable[patKey]; patPort = tuple["patPort"]
    end
    else do
      patPort = patNextPort; patNextPort = patNextPort + 1
      tuple = .directory~new
      tuple["proto"] = pkt~proto; tuple["insideLocal"] = insideLocal
      tuple["srcPort"] = pkt~srcPort; tuple["insideGlobal"] = outsideIp
      tuple["patPort"] = patPort; tuple["outside"] = pkt~dstIp
      tuple["dstPort"] = pkt~dstPort
      patTable[patKey] = tuple
    end
    pkt~patPort = patPort
    natMappings[outsideIp"|"pkt~dstIp"|"pkt~proto] = insideLocal
    pkt~note("NAT inside->outside post-routing", -
      insideLocal "->" outsideIp":"patPort "(tuple recorded before rewrite)")
    pkt~srcIp = outsideIp
    self~count("nat")
  end
  else if natInside = "" | natOutside = "" then -
    pkt~note("NAT inside->outside post-routing", -
      "ip nat inside/outside forgotten: NAT does nothing")
  else pkt~note("NAT inside->outside post-routing", "not-inside-to-outside")
  if \self~aclCheck(pkt~egress, "out", pkt~proto, pkt~srcIp, pkt~dstIp, pkt~dstPort) then do
    pkt~note("ACL_OUT post-NAT", "deny" pkt~srcIp "->" pkt~dstIp)
    pkt~verdict = "DROP acl-out-post-nat"
    return pkt
  end
  pkt~note("ACL_OUT post-NAT", "permit" pkt~srcIp "->" pkt~dstIp)
  pkt~verdict = "FORWARD" pkt~egress
  return pkt
::method setDhcpRelay; expose dhcpRelayServer; use arg dhcpRelayServer; return "dhcp relay" dhcpRelayServer
::method addAcl
  expose acls
  use arg ifName, direction, action, proto, src, dst, dstPort
  r = .directory~new
  r["interface"] = ifName; r["direction"] = direction~lower
  r["action"] = action~lower; r["proto"] = proto~lower
  r["src"] = src; r["dst"] = dst; r["port"] = dstPort; r["hits"] = 0
  acls~append(r)
  return "acl" ifName direction action proto src dst dstPort
::method acls; expose acls; return acls
::method defaultPolicy; expose defaultPolicy; return defaultPolicy
::method setDefaultPolicy; expose defaultPolicy; use arg defaultPolicy; return "default policy" defaultPolicy
::method aclCheck
  expose acls defaultPolicy
  use arg ifName, direction, proto, srcIp, dstIp, dstPort
  matched = .false
  do r over acls
    if r["interface"] \= ifName then iterate
    if r["direction"] \= direction then iterate
    matched = .true
    if r["proto"] = "established" then do
      if \self~isEstablished(srcIp, dstIp, proto) then iterate
    end
    else if r["proto"] \= "ip" & r["proto"] \= proto then iterate
    if r["src"] \= "any" & r["src"] \= srcIp then iterate
    if r["dst"] \= "any" & r["dst"] \= dstIp then iterate
    if r["port"] \= "" & r["port"] \= 0 & r["port"] \= dstPort then iterate
    r["hits"] = r["hits"] + 1
    return r["action"] = "permit"
  end
  if matched & direction = "in" then return defaultPolicy = "permit"
  return defaultPolicy = "permit"
::method isEstablished
  expose established; use arg srcIp, dstIp, proto
  return established~hasIndex(dstIp"|"srcIp"|"proto) | -
    established~hasIndex(srcIp"|"dstIp"|"proto)
::method markEstablished
  expose established; use arg srcIp, dstIp, proto
  established[srcIp"|"dstIp"|"proto] = 1
  return "established" srcIp dstIp proto
::method maskBits
  use arg mask
  bits = 0
  do octet over mask~makeArray(".")
    v = octet
    do while v > 0
      if v // 2 = 1 then bits = bits + 1
      v = v % 2
    end
  end
  return bits
::method routeFor
  expose routes ports
  use arg dstIp
  best = .nil; bestBits = -1
  do ifName over ports~allIndexes
    p = ports[ifName]
    if self~sameSubnet(p~ipAddress, dstIp, "255.255.255.0") then do
      r = .directory~new
      r["network"] = dstIp; r["mask"] = "255.255.255.0"
      r["nextHop"] = dstIp; r["interface"] = ifName; r["connected"] = .true
      if 24 > bestBits then do; best = r; bestBits = 24; end
    end
  end
  do r over routes
    if self~sameSubnet(r["network"], dstIp, r["mask"]) then do
      bits = self~maskBits(r["mask"])
      if bits >= bestBits then do; best = r; bestBits = bits; end
    end
  end
  return best
::method receiveFrame
  use arg frame
  return "DROP router-no-interface-named"
::method receiveOnPort
  expose ports natInside natOutside natMappings dhcpRelayServer
  use arg port, frame
  if port~variedOff then do; self~count("dropped"); return "DROP endpoint-varied-off" self~name; end
  self~learnArp(frame)
  self~count("received")
  self~log("recv" port~name frame["proto"] frame["srcIp"] "->" -
    frame["dstIp"]":"frame["dstPort"] frame["payload"])
  payload = frame["payload"]
  /* ARP for any router interface */
  if frame["proto"] = "arp", payload~left(12) = "arp-request:" then do
    do ifName over ports~allIndexes
      p = ports[ifName]
      if frame["dstIp"] = p~ipAddress then -
        return self~replyFrame(port, frame, "arp", p~ipAddress, 0, -
          "arp-reply:"p~ipAddress":"p~macAddress)
    end
    return "DROP router-arp-unknown" frame["dstIp"]
  end
  /* DHCP relay inside -> internet DHCP server, and back */
  if payload = "dhcp-discover" | payload~left(13) = "dhcp-request:", -
     dhcpRelayServer \= "" then do
    outPort = ports[natOutside]
    if outPort = .nil then return "DROP dhcp-relay-no-outside-interface"
    relayPayload = payload
    if payload = "dhcp-discover" then -
      relayPayload = "dhcp-discover:"frame["srcMac"]
    self~count("dhcp-relay")
    return self~sendFromPort(outPort, self~nextHopMacFor(outPort, dhcpRelayServer), -
      "udp", outPort~ipAddress, dhcpRelayServer, 67, 64, outPort~vlan, relayPayload)
  end
  if payload~left(11) = "dhcp-offer:" | payload~left(9) = "dhcp-ack:" then do
    inPort = ports[natInside]
    if inPort = .nil then return "DROP dhcp-relay-no-inside-interface"
    self~count("dhcp-relay")
    return self~sendFromPort(inPort, "FFFF.FFFF.FFFF", "udp", -
      frame["srcIp"], "255.255.255.255", 68, 64, inPort~vlan, payload)
  end
  srcIp = frame["srcIp"]; dstIp = frame["dstIp"]
  /* NAT reverse: outside -> inside mapping */
  if port~name = natOutside, natInside \= "" then do
    key = dstIp"|"srcIp"|"frame["proto"]
    patTuple = .nil
    do k over self~patTable~allIndexes
      t = self~patTable[k]
      if t["insideGlobal"] = dstIp, t["patPort"] = frame["dstPort"], -
         t["outside"] = srcIp, t["proto"] = frame["proto"] then patTuple = t
    end
    if patTuple = .nil, natMappings~hasIndex(key), -
       frame["payload"]~left(5) \= "TCP1 " then do
      patTuple = .directory~new
      patTuple["insideLocal"] = natMappings[key]
      patTuple["srcPort"] = frame["dstPort"]
    end
    if patTuple \= .nil then do
      insideIp = patTuple["insideLocal"]
      frame["dstPort"] = patTuple["srcPort"]
      inRoute = self~routeFor(insideIp)
      if inRoute \= .nil then inPort = ports[inRoute["interface"]]
      else inPort = ports[natInside]
      dstMac = self~arpGet(insideIp)
      if dstMac = "" | dstMac = .nil then dstMac = "FFFF.FFFF.FFFF"
      self~count("nat-reverse")
      return self~sendFromPort(inPort, dstMac, frame["proto"], srcIp, -
        insideIp, frame["dstPort"], frame["size"], inPort~vlan, payload)
    end
  end
  /* addressed to the router itself (after NAT reverse) */
  do ifName over ports~allIndexes
    if frame["dstIp"] = ports[ifName]~ipAddress then do
      if self~zbfwSelfLockout(port~name) then -
        return "DROP zbfw-self-zone-lockout (no zone-pair to self)"
      if frame["proto"] = "icmp", payload = "echo-request" then do
        self~count("icmp")
        return self~replyFrame(port, frame, "icmp", frame["dstIp"], 0, "echo-reply")
      end
      return "QUEUED" self~name payload
    end
  end
  realSrcPort = 12345
  if payload~left(5) = "TCP1 " then parse var payload . realSrcPort .
  pkt = .Packet~new(frame["srcIp"], frame["dstIp"], frame["proto"], -
    realSrcPort, frame["dstPort"], payload, port~name)
  self~processPacket(pkt)
  if pkt~verdict~left(4) = "DROP" then do
    self~count("dropped")
    if pkt~verdict~pos("acl") > 0 then self~count("acl-deny")
    if pkt~verdict~pos("no-route") > 0 then self~count("no-route")
    return pkt~verdict port~name frame["proto"] -
      frame["srcIp"] "->" frame["dstIp"]":"frame["dstPort"]
  end
  outPort = ports[pkt~egress]
  if outPort = .nil then return "DROP router-route-interface-missing" pkt~egress
  dstMac = self~nextHopMacFor(outPort, pkt~nextHop)
  if dstMac = "" then dstMac = "FFFF.FFFF.FFFF"
  self~count("forwarded")
  if pkt~patPort > 0, payload~left(5) = "TCP1 " then do
    parse var payload tag . seq ackn flags win hex
    payload = tag pkt~patPort seq ackn flags win hex
  end
  return self~sendFromPort(outPort, dstMac, frame["proto"], pkt~srcIp, -
    pkt~dstIp, frame["dstPort"], frame["size"], outPort~vlan, payload)
::method zbfwSelfLockout
  expose zbfwEnabled zones zonePairs; use arg ingress
  if \zbfwEnabled then return .false
  iz = zones[ingress]
  if iz = .nil then return .false
  return \zonePairs~hasIndex(iz"->self")
::method nextHopMacFor
  use arg outPort, nextHop
  if self~arpGet(nextHop) \= "" then return self~arpGet(nextHop)
  if outPort~connector \= .nil then do
    peer = outPort~connector~peerOfEnd(outPort)
    if peer \= .nil, peer~kind = "endpoint" then return peer~macAddress
  end
  return ""
::method addStaticArp
  expose arpTable; use arg ip, mac
  self~arpPut(ip, mac)
  return "static arp" ip mac~upper
::method showInternal
  expose lastPacket
  o = self~showRouting
  if lastPacket \= .nil then -
    o = o || "0a"x || "Last packet trace:" || "0a"x || lastPacket~traceText
  return o
::method showRouting
  expose ports routes natInside natOutside acls
  o = "Router" self~name "NAT inside" natInside "outside" natOutside
  do ifName over ports~allIndexes~sort
    p = ports[ifName]
    o = o || "0a"x || ifName p~ipAddress p~macAddress "link" p~linkState
  end
  o = o || "0a"x || "Codes: C - connected, L - local, S - static, O - OSPF, B - BGP"
  do ifName over ports~allIndexes~sort
    p = ports[ifName]
    o = o || "0a"x || "C" self~networkText(p~ipAddress, self~maskForPort(ifName)) -
      "is directly connected," ifName
    o = o || "0a"x || "L" p~ipAddress"/32 is directly connected," ifName
  end
  do r over routes
    o = o || "0a"x || "S" r["network"]"/"self~plenOf(r["mask"]) -
      "via" r["nextHop"] r["interface"]
  end
  do r over self~ospfRoutes
    o = o || "0a"x || r["type"] r["prefix"]"/"self~plenOf(r["mask"]) -
      "via" r["nextHop"]
  end
  do r over self~bestBgpRoutes
    o = o || "0a"x || "B" r["prefix"]"/"self~plenOf(r["mask"]) -
      "via" r["nextHop"] "as-path" r["asPath"]~items
  end
  do r over acls
    o = o || "0a"x || "acl" r["interface"] r["direction"] r["action"] -
      r["proto"] r["src"] "->" r["dst"]":"r["port"] "hits" r["hits"]
  end
  return o
::method freeze
  expose ports routes acls natInside natOutside natMappings dhcpRelayServer
  o = .array~of("ROUTER 1")
  do line over self~freezeCommon; o~append(line); end
  do ifName over ports~allIndexes~sort
    p = ports[ifName]
    o~append("interface" ifName p~macAddress p~ipAddress p~vlan)
  end
  do r over routes
    o~append("route" r["network"] r["mask"] r["nextHop"] r["interface"])
  end
  do r over acls
    o~append("acl" r["interface"] r["direction"] r["action"] r["proto"] -
      r["src"] r["dst"] r["port"] r["hits"])
  end
  o~append("nat" natInside natOutside)
  do ifName over self~natInsideNames
    if ifName \= natInside then o~append("natinside" ifName)
  end
  o~append("dhcpRelay" dhcpRelayServer)
  o~append("policy" self~defaultPolicy)
  do line over self~bgpConfigLines
    o~append("bgpconfig" line)
  end
  do k over natMappings~allIndexes~sort
    o~append("natmap" k natMappings[k])
  end
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; lines = text~makeArray("0a"x)
  do line over lines
    parse var line key rest; vals[key] = rest~strip
  end
  rtr = .Router~new(vals["name"])
  rtr~restoreRouter(lines)
  return rtr
::method restoreRouter
  expose natMappings dhcpRelayServer acls
  use arg lines
  bgpLines = .array~new
  do line over lines
    parse var line key a b c d e f g h
    select
      when key = "interface" then self~addInterface(a, b, c, "255.255.255.0", d)
      when key = "route" then self~addRoute(a, b, c, d)
      when key = "acl" then do
        self~addAcl(a, b, c, d, e, f, g)
        acls[acls~items]["hits"] = h
      end
      when key = "policy" then self~setDefaultPolicy(a)
      when key = "bgpconfig" then bgpLines~append(line~substr(11))
      when key = "nat" then self~enableNat(a, b)
      when key = "natinside" then self~addNatInside(a)
      when key = "dhcpRelay" then dhcpRelayServer = a
      when key = "natmap" then natMappings[a] = b
      otherwise nop
    end
  end
  if bgpLines~items > 0 then do
    savedJournal = self~journal~items
    self~bgpCli(bgpLines)
    do while self~journal~items > savedJournal
      self~journal~delete(self~journal~items)
    end
  end
  self~restoreCommon(lines)

/* ---- BGP deterministic subset (v1.2) ----
   Best path subset, named: weight, local-pref, locally originated,
   AS-path length, origin (i<e<?>), MED, eBGP>iBGP, oldest,
   router-id. No confederations/communities/dampening. */
::method bgpAs; expose bgpAs; return bgpAs
::method bgpNeighbors; expose bgpNeighbors; return bgpNeighbors
::method bgpRoutes; expose bgpRoutes; return bgpRoutes
::method allRouters class
  if .local["CISCO_ROUTERS"] = .nil then .local["CISCO_ROUTERS"] = .array~new
  return .local["CISCO_ROUTERS"]
::method routerByIp
  use arg ip
  do r over .Router~allRouters
    do ifName over r~interfaces~allIndexes
      if r~interfaces[ifName]~ipAddress = ip then return r
    end
  end
  return .nil
::method bgpCli
  use arg lines
  outs = .array~new
  ctx = ""; ctxName = ""; ctxSeq = ""
  do line over lines
    line = line~strip
    if line = "" then iterate
    out = self~bgpConfigLine(line, ctx, ctxName, ctxSeq)
    parse var out ctx "|" ctxName "|" ctxSeq "|" msg
    if msg \= "" then outs~append(msg)
  end
  self~syncBgp
  return outs
::method bgpConfigLine
  expose bgpAs bgpRouterId bgpNeighbors bgpNetworks routeMaps -
    prefixLists afRequired
  use arg line, ctx, ctxName, ctxSeq
  w = line~makeArray(" ")
  toks = .array~new; rest = line
  do while rest \= ""
    parse var rest t rest; toks~append(t); rest = rest~strip
  end
  low = line~lower
  select
    when toks[1]~lower = "router" & toks[2]~lower = "bgp" then do
      if \toks[3]~datatype("W") then -
        return ctx"|"ctxName"|"ctxSeq"|% Invalid BGP ASN" toks[3]
      bgpAs = toks[3]; ctx = "bgp"
      self~log("bgp router" bgpAs)
      return "bgp|||"
    end
    when low~left(9) = "bgp route" then do
      bgpRouterId = toks[3]; return ctx"|"ctxName"|"ctxSeq"|"
    end
    when low = "no bgp default ipv4-unicast" then do
      afRequired = .true
      return ctx"|"ctxName"|"ctxSeq"|% Address-family activation required for neighbors"
    end
    when low = "bgp default ipv4-unicast" then do
      afRequired = .false; return ctx"|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "address-family" then do
      return "af|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "exit-address-family" then do
      return "bgp|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "neighbor" then do
      ip = toks[2]
      if \bgpNeighbors~hasIndex(ip) then -
        bgpNeighbors[ip] = self~newNeighbor(ip)
      n = bgpNeighbors[ip]
      select
        when toks[3]~lower = "remote-as" then n["remoteAs"] = toks[4]
        when toks[3]~lower = "next-hop-self" then n["nextHopSelf"] = .true
        when toks[3]~lower = "soft-reconfiguration" then -
          n["softReconfig"] = .true
        when toks[3]~lower = "activate" then n["activated"] = .true
        when toks[3]~lower = "route-map" then do
          if toks[5]~lower = "in" then n["routeMapIn"] = toks[4]
          else n["routeMapOut"] = toks[4]
        end
        when toks[3]~lower = "prefix-list" then do
          if toks[5]~lower = "in" then n["prefixListIn"] = toks[4]
          else n["prefixListOut"] = toks[4]
        end
        when toks[3]~lower = "shutdown" then n["shutdown"] = .true
        otherwise return ctx"|"ctxName"|"ctxSeq"|% Invalid neighbor argument:" line
      end
      return ctx"|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "no" & toks[2]~lower = "neighbor" then do
      ip = toks[3]
      if toks~items >= 4, toks[4]~lower = "activate" then do
        if bgpNeighbors~hasIndex(ip) then -
          bgpNeighbors[ip]["activated"] = .false
        return ctx"|"ctxName"|"ctxSeq"|"
      end
      if bgpNeighbors~hasIndex(ip) then bgpNeighbors~remove(ip)
      return ctx"|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "network" then do
      mask = "255.255.255.0"
      if toks~items >= 4, toks[3]~lower = "mask" then mask = toks[4]
      bgpNetworks~append(.array~of(toks[2], mask))
      return ctx"|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "route-map" then do
      name = toks[2]; action = toks[3]~lower; seq = toks[4]
      if \routeMaps~hasIndex(name) then routeMaps[name] = .array~new
      entry = .directory~new
      entry["seq"] = seq; entry["action"] = action
      entry["matchPrefixList"] = ""; entry["matchAs"] = ""
      entry["setLocalPref"] = ""; entry["setMed"] = ""; entry["setWeight"] = ""
      routeMaps[name]~append(entry)
      return "routemap|"name"|"seq"|"
    end
    when toks[1]~lower = "match" & ctx = "routemap" then do
      entry = self~routeMapEntry(ctxName, ctxSeq)
      if toks[2]~lower = "ip" then entry["matchPrefixList"] = toks[5]
      else if toks[2]~lower = "as-path" then entry["matchAs"] = toks[3]
      else return ctx"|"ctxName"|"ctxSeq"|% Invalid route-map match:" line
      return ctx"|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "set" & ctx = "routemap" then do
      entry = self~routeMapEntry(ctxName, ctxSeq)
      select
        when toks[2]~lower = "local-preference" then entry["setLocalPref"] = toks[3]
        when toks[2]~lower = "metric" then entry["setMed"] = toks[3]
        when toks[2]~lower = "weight" then entry["setWeight"] = toks[3]
        otherwise return ctx"|"ctxName"|"ctxSeq"|% Invalid route-map set:" line
      end
      return ctx"|"ctxName"|"ctxSeq"|"
    end
    when toks[1]~lower = "ip" & toks[2]~lower = "prefix-list" then do
      /* ip prefix-list NAME seq N permit|deny A.B.C.D/LEN */
      name = toks[3]; seq = toks[5]; action = toks[6]~lower
      pfxTok = toks[7]
      parse var pfxTok pfx "/" plen
      if \prefixLists~hasIndex(name) then prefixLists[name] = .array~new
      e = .directory~new
      e["seq"] = seq; e["action"] = action; e["prefix"] = pfx; e["plen"] = plen
      prefixLists[name]~append(e)
      return ctx"|"ctxName"|"ctxSeq"|"
    end
    otherwise return ctx"|"ctxName"|"ctxSeq"|% Invalid BGP config:" line
  end
::method newNeighbor
  use arg ip
  n = .directory~new
  n["ip"] = ip; n["remoteAs"] = ""; n["nextHopSelf"] = .false
  n["softReconfig"] = .false; n["activated"] = .false
  n["routeMapIn"] = ""; n["routeMapOut"] = ""
  n["prefixListIn"] = ""; n["prefixListOut"] = ""
  n["shutdown"] = .false; n["state"] = "Idle"; n["stateReason"] = ""
  n["ageTick"] = 0
  return n
::method routeMapEntry
  expose routeMaps; use arg name, seq
  do e over routeMaps[name]
    if e["seq"] = seq then return e
  end
  return .nil
::method neighborState
  expose bgpAs bgpNeighbors afRequired
  use arg ip
  if \bgpNeighbors~hasIndex(ip) then return "Idle no-neighbor-configured"
  n = bgpNeighbors[ip]
  if n["shutdown"] then return "Idle administratively-shutdown"
  if bgpAs = "" then return "Idle no-local-asn"
  peer = self~routerByIp(ip)
  if peer = .nil then return "Active peer-not-found" ip
  if peer~bgpAs = "" then return "Active peer-no-bgp"
  if n["remoteAs"] \= peer~bgpAs then -
    return "Active remote-as-mismatch configured" n["remoteAs"] "actual" peer~bgpAs
  /* reciprocity: peer must neighbor one of my interface IPs */
  recip = .false
  do ifName over self~interfaces~allIndexes
    myIp = self~interfaces[ifName]~ipAddress
    if peer~bgpNeighbors~hasIndex(myIp), -
       peer~bgpNeighbors[myIp]["remoteAs"] = bgpAs, -
       \peer~bgpNeighbors[myIp]["shutdown"] then recip = .true
  end
  if \recip then return "Active peer-not-configured-reciprocally"
  if afRequired, \n["activated"] then -
    return "Established address-family-not-activated (no routes exchanged)"
  return "Established"
::method localBgpRoutes
  expose bgpNetworks bgpAs ports routes
  out = .array~new
  do net over bgpNetworks
    pfx = net[1]; mask = net[2]
    exact = .false
    do ifName over ports~allIndexes
      p = ports[ifName]
      if self~networkText(p~ipAddress, mask) = pfx, -
         self~maskForPort(ifName) = mask then exact = .true
    end
    do r over routes
      if r["network"] = pfx, r["mask"] = mask then exact = .true
    end
    if \exact then iterate
    route = .directory~new
    route["prefix"] = pfx; route["mask"] = mask
    route["nextHop"] = "0.0.0.0"; route["asPath"] = .array~new
    route["origin"] = "i"; route["med"] = 0; route["localPref"] = 100
    route["weight"] = 32768; route["peer"] = "local"; route["peerAs"] = bgpAs
    route["ibgp"] = .false; route["ageTick"] = self~tickNow
    route["routerId"] = self~bgpRouterIdText
    out~append(route)
  end
  return out
::method maskForPort
  expose portMasks; use arg ifName
  if portMasks~hasIndex(ifName) then return portMasks[ifName]
  return "255.255.255.0"
::method networkText
  use arg ip, mask
  numeric digits 20
  parse var ip a "." b "." c "." d
  parse var mask m1 "." m2 "." m3 "." m4
  n = ((a*256+b)*256+c)*256+d
  m = ((m1*256+m2)*256+m3)*256+m4
  net = n - n // (4294967296 - m)
  w = net % 16777216; net = net // 16777216
  x = net % 65536; net = net // 65536
  y = net % 256; z = net // 256
  return w || "." || x || "." || y || "." || z
::method bgpRouterIdText
  expose bgpRouterId ports
  if bgpRouterId \= "" then return bgpRouterId
  best = ""
  do ifName over ports~allIndexes
    ip = ports[ifName]~ipAddress
    if ip > best then best = ip
  end
  return best
::method prefixListPermits
  expose prefixLists
  use arg name, route
  if name = "" then return .true
  if \prefixLists~hasIndex(name) then return .false
  entries = prefixLists[name]~copy
  /* sort by seq numeric simple bubble */
  do i = 1 to entries~items
    do j = i + 1 to entries~items
      if entries[j]["seq"] < entries[i]["seq"] then do
        tmp = entries[i]; entries[i] = entries[j]; entries[j] = tmp
      end
    end
  end
  do e over entries
    plen = e["plen"]
    mask = self~maskFromPlen(plen)
    if self~networkText(route["prefix"], mask) = e["prefix"] then -
      return e["action"] = "permit"
  end
  return .false
::method maskFromPlen
  use arg plen
  numeric digits 20
  if plen = 0 then return "0.0.0.0"
  m = 4294967296 - 2 ** (32 - plen)
  a = m % 16777216; m = m // 16777216
  b = m % 65536; m = m // 65536
  c = m % 256; d = m // 256
  return a || "." || b || "." || c || "." || d
::method routeMapApply
  /* returns route copy or .nil implicit/explicit deny */
  expose routeMaps
  use arg name, route
  if name = "" then return route
  if \routeMaps~hasIndex(name) then return .nil
  entries = routeMaps[name]~copy
  do i = 1 to entries~items
    do j = i + 1 to entries~items
      if entries[j]["seq"] < entries[i]["seq"] then do
        tmp = entries[i]; entries[i] = entries[j]; entries[j] = tmp
      end
    end
  end
  do e over entries
    matched = .true
    if e["matchPrefixList"] \= "", -
       \self~prefixListPermits(e["matchPrefixList"], route) then -
      matched = .false
    if e["matchAs"] \= "" then do
      found = .false
      do asn over route["asPath"]
        if asn = e["matchAs"] then found = .true
      end
      if \found then matched = .false
    end
    if matched then do
      if e["action"] = "deny" then return .nil
      out = route~copy
      if e["setLocalPref"] \= "" then out["localPref"] = e["setLocalPref"]
      if e["setMed"] \= "" then out["med"] = e["setMed"]
      if e["setWeight"] \= "" then out["weight"] = e["setWeight"]
      return out
    end
  end
  return .nil
::method syncBgp
  expose bgpNeighbors bgpAdvertised
  do ip over bgpNeighbors~allIndexes
    state = self~neighborState(ip)
    bgpNeighbors[ip]["state"] = state~word(1)
    bgpNeighbors[ip]["stateReason"] = state
    if state = "Established" then self~advertiseTo(ip)
    else bgpAdvertised[ip] = .array~new
  end
  return "bgp synced"
::method advertiseTo
  expose bgpAs bgpNeighbors bgpRoutes bgpAdvertised afRequired
  use arg peerIp
  n = bgpNeighbors[peerIp]
  peer = self~routerByIp(peerIp)
  if peer = .nil then return "no peer"
  ibgp = (n["remoteAs"] = bgpAs)
  candidates = .array~new
  do r over self~localBgpRoutes; candidates~append(r); end
  do r over self~bestBgpRoutes
    if r["peer"] = peerIp then iterate
    if ibgp, r["ibgp"] then iterate
    candidates~append(r)
  end
  out = .array~new
  do r over candidates
    adv = r~copy
    adv["asPath"] = r["asPath"]~copy
    if \ibgp then adv["asPath"]~insert(bgpAs, 1)
    if adv["peer"] = "local" | n["nextHopSelf"] | \ibgp then -
      adv["nextHop"] = self~interfaceIpTowards(peerIp)
    /* iBGP without next-hop-self: next-hop unchanged (trap) */
    if \self~prefixListPermits(n["prefixListOut"], adv) then iterate
    filtered = self~routeMapApply(n["routeMapOut"], adv)
    if filtered = .nil then iterate
    out~append(filtered)
  end
  bgpAdvertised[peerIp] = out
  peer~receiveBgp(self, out)
  self~log("bgp advertise" peerIp out~items "routes")
  return out~items "advertised to" peerIp
::method interfaceIpTowards
  expose ports; use arg peerIp
  do ifName over ports~allIndexes
    if self~sameSubnet(ports[ifName]~ipAddress, peerIp, "255.255.255.0") then -
      return ports[ifName]~ipAddress
  end
  do ifName over ports~allIndexes
    return ports[ifName]~ipAddress
  end
  return ""
::method receiveBgp
  expose bgpAs bgpNeighbors bgpRoutes bgpReceived
  use arg fromRouter, advRoutes
  fromIp = ""
  do ifName over fromRouter~interfaces~allIndexes
    ip = fromRouter~interfaces[ifName]~ipAddress
    if bgpNeighbors~hasIndex(ip) then fromIp = ip
  end
  if fromIp = "" then return "no neighbor for sender"
  n = bgpNeighbors[fromIp]
  if n["softReconfig"] then bgpReceived[fromIp] = advRoutes
  /* replace routes from this peer */
  kept = .array~new
  do r over bgpRoutes
    if r["peer"] \= fromIp then kept~append(r)
  end
  bgpRoutes = kept
  accepted = 0
  do adv over advRoutes
    loop = .false
    do asn over adv["asPath"]
      if asn = bgpAs then loop = .true
    end
    if loop then do
      self~count("bgp-as-loop")
      iterate
    end
    if \self~prefixListPermits(n["prefixListIn"], adv) then iterate
    filtered = self~routeMapApply(n["routeMapIn"], adv)
    if filtered = .nil then iterate
    route = filtered~copy
    route["asPath"] = filtered["asPath"]~copy
    route["peer"] = fromIp
    route["peerAs"] = n["remoteAs"]
    route["ibgp"] = (n["remoteAs"] = bgpAs)
    if route["weight"] = 32768 then route["weight"] = 0
    route["ageTick"] = self~tickNow
    route["routerId"] = fromRouter~bgpRouterIdText
    bgpRoutes~append(route)
    accepted = accepted + 1
  end
  self~log("bgp receive" fromIp accepted "routes")
  return accepted "accepted from" fromIp
::method nextHopReachable
  expose ports routes
  use arg nextHop
  if nextHop = "0.0.0.0" then return .true
  do ifName over ports~allIndexes
    if self~sameSubnet(ports[ifName]~ipAddress, nextHop, -
       self~maskForPort(ifName)) then return .true
  end
  do r over routes
    if self~sameSubnet(r["network"], nextHop, r["mask"]) then return .true
  end
  return .false
::method bestBgpRoutes
  expose bgpRoutes
  best = .directory~new
  all = .array~new
  do r over self~localBgpRoutes; all~append(r); end
  do r over bgpRoutes; all~append(r); end
  do r over all
    key = r["prefix"]"/"r["mask"]
    if \best~hasIndex(key) then best[key] = r
    else if self~bgpBetter(r, best[key]) then best[key] = r
  end
  out = .array~new
  do k over best~allIndexes~sort; out~append(best[k]); end
  return out
::method bgpBetter
  /* deterministic subset; unreachable next-hop loses */
  use arg a, b
  aReach = self~nextHopReachable(a["nextHop"])
  bReach = self~nextHopReachable(b["nextHop"])
  if aReach \= bReach then return aReach
  if a["weight"] \= b["weight"] then return a["weight"] > b["weight"]
  if a["localPref"] \= b["localPref"] then return a["localPref"] > b["localPref"]
  aLocal = (a["peer"] = "local"); bLocal = (b["peer"] = "local")
  if aLocal \= bLocal then return aLocal
  if a["asPath"]~items \= b["asPath"]~items then -
    return a["asPath"]~items < b["asPath"]~items
  aOrigin = "ie?"~pos(a["origin"]); bOrigin = "ie?"~pos(b["origin"])
  if aOrigin \= bOrigin then return aOrigin < bOrigin
  if a["med"] \= b["med"] then return a["med"] < b["med"]
  if a["ibgp"] \= b["ibgp"] then return \a["ibgp"]
  if a["ageTick"] \= b["ageTick"] then return a["ageTick"] < b["ageTick"]
  return a["routerId"] < b["routerId"]
::method clearBgp
  expose bgpNeighbors bgpRoutes bgpReceived
  use arg which, kind
  if kind = "hard" then do
    bgpRoutes = .array~new
    do ip over bgpNeighbors~allIndexes
      bgpNeighbors[ip]["state"] = "Idle"
    end
    self~log("bgp clear hard" which)
    self~syncBgp
    /* peers re-advertise after hard clear */
    do ip over bgpNeighbors~allIndexes
      peer = self~routerByIp(ip)
      if peer \= .nil then peer~syncBgp
    end
    self~syncBgp
    return "BGP hard clear" which ": sessions reset and re-established"
  end
  if kind = "soft-in" then do
    out = ""
    do ip over bgpNeighbors~allIndexes
      n = bgpNeighbors[ip]
      if \n["softReconfig"] then -
        out = out "% Soft inbound clear for" ip -
          "needs soft-reconfiguration inbound (received-routes not stored)" || "0a"x
      else if bgpReceived~hasIndex(ip) then do
        peer = self~routerByIp(ip)
        self~receiveBgp(peer, bgpReceived[ip])
        out = out "BGP soft inbound clear" ip ": inbound policy reapplied to received-routes" || "0a"x
      end
    end
    return out~strip("T","0a"x)
  end
  if kind = "soft-out" then do
    self~syncBgp
    return "BGP soft outbound clear: routes re-advertised with current outbound policy"
  end
  return "% Invalid clear ip bgp kind" kind "(hard|soft-in|soft-out)"
::method routeText
  use arg r
  path = ""
  do asn over r["asPath"]; path = path asn; end
  if path = "" then path = " local"
  reach = ""
  if \self~nextHopReachable(r["nextHop"]) then -
    reach = " unreachable-next-hop"
  return r["prefix"]"/"self~plenOf(r["mask"]) "next-hop" r["nextHop"] -
    "as-path" path~strip "origin" r["origin"] "med" r["med"] -
    "localpref" r["localPref"] "weight" r["weight"] -
    "peer" r["peer"] reach
::method plenOf
  use arg mask
  bits = 0
  do octet over mask~makeArray(".")
    v = octet
    do while v > 0
      if v // 2 = 1 then bits = bits + 1
      v = v % 2
    end
  end
  return bits
::method bgpConfigLines
  expose bgpAs bgpRouterId bgpNeighbors bgpNetworks routeMaps -
    prefixLists afRequired
  o = .array~new
  if bgpAs = "" then return o
  o~append("router bgp" bgpAs)
  if bgpRouterId \= "" then o~append("bgp router-id" bgpRouterId)
  if afRequired then o~append("no bgp default ipv4-unicast")
  do name over prefixLists~allIndexes~sort
    do e over prefixLists[name]
      o~append("ip prefix-list" name "seq" e["seq"] e["action"] -
        e["prefix"]"/"e["plen"])
    end
  end
  do name over routeMaps~allIndexes~sort
    do e over routeMaps[name]
      o~append("route-map" name e["action"] e["seq"])
      if e["matchPrefixList"] \= "" then -
        o~append("match ip address prefix-list" e["matchPrefixList"])
      if e["matchAs"] \= "" then o~append("match as-path" e["matchAs"])
      if e["setLocalPref"] \= "" then -
        o~append("set local-preference" e["setLocalPref"])
      if e["setMed"] \= "" then o~append("set metric" e["setMed"])
      if e["setWeight"] \= "" then o~append("set weight" e["setWeight"])
    end
  end
  do net over bgpNetworks
    o~append("network" net[1] "mask" net[2])
  end
  do ip over bgpNeighbors~allIndexes~sort
    n = bgpNeighbors[ip]
    o~append("neighbor" ip "remote-as" n["remoteAs"])
    if n["nextHopSelf"] then o~append("neighbor" ip "next-hop-self")
    if n["softReconfig"] then -
      o~append("neighbor" ip "soft-reconfiguration inbound")
    if n["activated"] then o~append("neighbor" ip "activate")
    if n["routeMapIn"] \= "" then -
      o~append("neighbor" ip "route-map" n["routeMapIn"] "in")
    if n["routeMapOut"] \= "" then -
      o~append("neighbor" ip "route-map" n["routeMapOut"] "out")
    if n["prefixListIn"] \= "" then -
      o~append("neighbor" ip "prefix-list" n["prefixListIn"] "in")
    if n["prefixListOut"] \= "" then -
      o~append("neighbor" ip "prefix-list" n["prefixListOut"] "out")
    if n["shutdown"] then o~append("neighbor" ip "shutdown")
  end
  return o
::method showBgpSummary
  expose bgpAs bgpNeighbors bgpRoutes
  o = "BGP router identifier" self~bgpRouterIdText "local AS number" bgpAs
  o = o || "0a"x || "Neighbor        AS   State    PfxRcd"
  do ip over bgpNeighbors~allIndexes~sort
    n = bgpNeighbors[ip]
    count = 0
    do r over bgpRoutes
      if r["peer"] = ip then count = count + 1
    end
    o = o || "0a"x || ip~left(16) (""n["remoteAs"])~left(5) -
      self~neighborState(ip) count
  end
  return o
::method showBgpTable
  o = "BGP table (best path subset: weight/localpref/local/aspath/origin/med/ebgp>ibgp/oldest/router-id)"
  do r over self~bestBgpRoutes
    o = o || "0a"x || "*>" self~routeText(r)
  end
  return o
::method showBgpAdvertised
  expose bgpAdvertised; use arg peerIp
  if \bgpAdvertised~hasIndex(peerIp) then -
    return "% No advertised routes to" peerIp
  o = "Advertised to" peerIp":" bgpAdvertised[peerIp]~items "routes"
  do r over bgpAdvertised[peerIp]
    o = o || "0a"x || " " self~routeText(r)
  end
  return o
::method showBgpReceived
  expose bgpNeighbors bgpReceived; use arg peerIp
  if \bgpNeighbors~hasIndex(peerIp) then return "% No neighbor" peerIp
  if \bgpNeighbors[peerIp]["softReconfig"] then -
    return "% Received-routes not stored for" peerIp -
      "(neighbor soft-reconfiguration inbound not configured)"
  if \bgpReceived~hasIndex(peerIp) then -
    return "Received from" peerIp": 0 routes"
  o = "Received from" peerIp":" bgpReceived[peerIp]~items "routes (pre-policy)"
  do r over bgpReceived[peerIp]
    o = o || "0a"x || " " self~routeText(r)
  end
  return o

/* ---- OSPF deterministic subset (v1.3) ---- */
::method ospfProcess; expose ospfProcess; return ospfProcess
::method ospfRouterIdText
  expose ospfRouterId ospfRouterIdPending
  if ospfRouterId \= "" then return ospfRouterId
  return self~bgpRouterIdText
::method setInterfaceMtu
  expose portMtus; use arg ifName, mtu
  portMtus[ifName] = mtu; return "mtu" ifName mtu
::method interfaceMtu
  expose portMtus; use arg ifName
  if portMtus~hasIndex(ifName) then return portMtus[ifName]
  return 1500
::method ospfCli
  use arg lines
  outs = .array~new
  do line over lines
    out = self~ospfConfigLine(line~strip)
    if out \= "" then outs~append(out)
  end
  return outs
::method ospfConfigLine
  expose ospfProcess ospfRouterId ospfRouterIdPending ospfNetworks -
    ospfPassiveDefault ospfPassive ospfRedistribute ospfRedistSubnets
  use arg line
  toks = .array~new; rest = line
  do while rest \= ""
    parse var rest t rest; toks~append(t); rest = rest~strip
  end
  low = line~lower
  select
    when toks[1]~lower = "router" & toks[2]~lower = "ospf" then do
      ospfProcess = toks[3]
      self~log("ospf process" ospfProcess)
      return ""
    end
    when toks[1]~lower = "router-id" then do
      if ospfRouterId = "" then ospfRouterId = toks[2]
      else do
        ospfRouterIdPending = toks[2]
        return "% OSPF router-id" toks[2] -
          "pending; clear ip ospf process to take effect (current" ospfRouterId")"
      end
      return ""
    end
    when toks[1]~lower = "network" then do
      /* network A wildcard area N */
      ospfNetworks~append(.array~of(toks[2], toks[3], toks[5]))
      return ""
    end
    when low = "passive-interface default" then do
      ospfPassiveDefault = .true
      return "% passive-interface default: no adjacencies until no passive-interface <interface>"
    end
    when toks[1]~lower = "no" & toks[2]~lower = "passive-interface" then do
      if toks[3]~lower = "default" then ospfPassiveDefault = .false
      else ospfPassive[toks[3]] = .false
      return ""
    end
    when toks[1]~lower = "passive-interface" then do
      ospfPassive[toks[2]] = .true; return ""
    end
    when low~left(22) = "redistribute connected" then do
      ospfRedistribute = .true
      ospfRedistSubnets = (low~pos("subnets") > 0)
      if \ospfRedistSubnets then -
        return "% redistribute connected without subnets: classful networks only"
      return ""
    end
    otherwise return "% Invalid OSPF config:" line
  end
::method ospfPassiveOn
  expose ospfPassiveDefault ospfPassive; use arg ifName
  if ospfPassive~hasIndex(ifName) then return ospfPassive[ifName]
  return ospfPassiveDefault
::method ospfEnabledOn
  expose ospfNetworks ports; use arg ifName
  ip = ports[ifName]~ipAddress
  do net over ospfNetworks
    wild = net[2]
    /* wildcard: invert to mask-ish check via networkText with mask */
    mask = self~maskFromWildcard(wild)
    if self~networkText(ip, mask) = self~networkText(net[1], mask) then -
      return .true
  end
  return .false
::method maskFromWildcard
  use arg wild
  parse var wild a "." b "." c "." d
  return (255-a) || "." || (255-b) || "." || (255-c) || "." || (255-d)
::method ospfNeighbors
  /* array of directories: peer, peerIp, interface, state, reason */
  expose ospfProcess ports
  out = .array~new
  if ospfProcess = "" then return out
  do ifName over ports~allIndexes~sort
    if \self~ospfEnabledOn(ifName) then iterate
    myIp = ports[ifName]~ipAddress
    do peer over .Router~allRouters
      if peer == self then iterate
      do pIf over peer~interfaces~allIndexes
        peerIp = peer~interfaces[pIf]~ipAddress
        if \self~sameSubnet(myIp, peerIp, self~maskForPort(ifName)) then iterate
        entry = .directory~new
        entry["peer"] = peer; entry["peerIp"] = peerIp
        entry["interface"] = ifName; entry["peerInterface"] = pIf
        if self~ospfPassiveOn(ifName) | peer~ospfPassiveOn(pIf) then do
          entry["state"] = "Down"
          entry["reason"] = "passive-interface (no hellos)"
        end
        else if peer~ospfProcess = "" | \peer~ospfEnabledOn(pIf) then do
          entry["state"] = "Init"
          entry["reason"] = "peer OSPF not enabled on interface"
        end
        else if self~interfaceMtu(ifName) \= peer~interfaceMtu(pIf) then do
          entry["state"] = "ExStart"
          entry["reason"] = "MTU mismatch local" self~interfaceMtu(ifName) -
            "peer" peer~interfaceMtu(pIf) "stuck EXSTART"
        end
        else do
          entry["state"] = "Full"
          entry["reason"] = "adjacency established"
        end
        out~append(entry)
      end
    end
  end
  return out
::method ospfRoutes
  expose ospfRedistribute ospfRedistSubnets ports
  out = .array~new
  /* neighbor LANs via Full adjacencies */
  do n over self~ospfNeighbors
    if n["state"] \= "Full" then iterate
    peer = n["peer"]
    do pIf over peer~interfaces~allIndexes
      if pIf = n["peerInterface"] then iterate
      ip = peer~interfaces[pIf]~ipAddress
      mask = peer~maskForPort(pIf)
      r = .directory~new
      r["prefix"] = self~networkText(ip, mask); r["mask"] = mask
      r["nextHop"] = n["peerIp"]; r["cost"] = 2; r["type"] = "O"
      out~append(r)
    end
    /* peer redistributed connected */
    do r over peer~redistributedConnected
      rr = r~copy; rr["nextHop"] = n["peerIp"]; rr["cost"] = 20
      rr["type"] = "O E2"
      out~append(rr)
    end
  end
  return out
::method redistributedConnected
  expose ospfRedistribute ospfRedistSubnets ports
  out = .array~new
  if \ospfRedistribute then return out
  do ifName over ports~allIndexes
    ip = ports[ifName]~ipAddress
    mask = self~maskForPort(ifName)
    r = .directory~new
    if ospfRedistSubnets then do
      r["prefix"] = self~networkText(ip, mask); r["mask"] = mask
    end
    else do
      parse var ip a "." b "." c "." d
      select
        when a < 128 then do; r["prefix"] = a || ".0.0.0"; r["mask"] = "255.0.0.0"; end
        when a < 192 then do; r["prefix"] = a || "." || b || ".0.0"; r["mask"] = "255.255.0.0"; end
        otherwise do; r["prefix"] = a || "." || b || "." || c || ".0"; r["mask"] = "255.255.255.0"; end
      end
    end
    r["nextHop"] = "0.0.0.0"; r["cost"] = 20; r["type"] = "O E2"
    /* dedupe */
    dup = .false
    do e over out
      if e["prefix"] = r["prefix"], e["mask"] = r["mask"] then dup = .true
    end
    if \dup then out~append(r)
  end
  return out
::method clearOspfProcess
  expose ospfRouterId ospfRouterIdPending
  if ospfRouterIdPending \= "" then do
    ospfRouterId = ospfRouterIdPending; ospfRouterIdPending = ""
    self~log("ospf clear process router-id" ospfRouterId)
    return "Clear ip ospf process: adjacencies reset, router-id now" ospfRouterId
  end
  return "Clear ip ospf process: adjacencies reset, router-id" self~ospfRouterIdText
::method showOspfNeighbor
  o = "OSPF process" self~ospfProcess "router-id" self~ospfRouterIdText
  o = o || "0a"x || "Neighbor ID     Pri   State           Address         Interface"
  do n over self~ospfNeighbors
    o = o || "0a"x || n["peer"]~ospfRouterIdText~left(16) "1" -
      n["state"]~left(16) n["peerIp"]~left(16) n["interface"] -
      "("n["reason"]")"
  end
  if self~ospfNeighbors~items = 0 then -
    o = o || "0a"x || "% No OSPF neighbors (passive-interface default or no network statements)"
  return o
::method showOspfRoutes
  o = "OSPF routes:"
  do r over self~ospfRoutes
    o = o || "0a"x || r["type"] r["prefix"]"/"self~plenOf(r["mask"]) -
      "["r["cost"]"] via" r["nextHop"]
  end
  return o

::class Firewall public subclass Router
::method init
  use arg name
  self~init:super(name)
  self~setDefaultPolicy("deny")

::class Network public
/* Thin builder: add devices/switches, link ports, show topology,
   send traffic, capture the whole run to pcap. */
::method init
  expose name devices links journal captureFile captureTemps
  use arg name
  if name = "" | name = .nil then name = "LAB"
  devices = .array~new; links = .array~new; journal = .array~new
  captureFile = ""; captureTemps = .array~new
::method name; expose name; return name
::method add
  expose devices journal; use arg device
  devices~append(device)
  journal~append("add" device~name)
  return device
::method devices; expose devices; return devices
::method links; expose links; return links
::method journal; expose journal; return journal
::method link
  expose links journal
  use arg aPort, bPort, medium
  if medium = "" | medium = .nil then medium = "fibre"
  conn = .NetworkConnector~new("link"links~items + 1)
  out = conn~connect(aPort, bPort, medium)
  if out~left(1) = "%" then return out
  links~append(conn)
  journal~append("link" aPort~string bPort~string medium)
  return conn
::method topology
  expose name devices links
  o = "Network" name "devices" devices~items "links" links~items
  do d over devices
    o = o || "0a"x || "device" d~name
  end
  do conn over links
    ends = conn~ends
    o = o || "0a"x || "link" conn~name conn~medium -
      ends[1]~string "<->" ends[2]~string "faults" conn~faultSummary
  end
  return o
::method sendHttp
  expose journal
  use arg host, hostname, path
  journal~append("traffic http" host~name hostname path)
  return host~httpGet(hostname, path)
::method captureStart
  expose devices captureFile captureTemps journal
  use arg file
  captureFile = file; captureTemps = .array~new
  do d over devices
    if d~hasMethod("startCapture") then do
      tmp = file"."d~name".pcap"
      captureTemps~append(tmp)
      d~startCapture(tmp)
    end
  end
  journal~append("capture-start" file)
  return "Network capture started to" file "switches" captureTemps~items
::method captureStop
  expose devices captureFile captureTemps journal
  if captureFile = "" then return "% No network capture running"
  do d over devices
    if d~hasMethod("stopCapture") then d~stopCapture
  end
  frames = .array~new
  do tmp over captureTemps
    r = .Pcap~read(tmp)
    if r["ok"] then do
      do f over r["frames"]; frames~append(f); end
    end
  end
  out = .Pcap~write(captureFile, frames, "little micro")
  journal~append("capture-stop" captureFile frames~items)
  captureFile = ""
  return out "network-capture"
::method freeze
  expose name devices links journal
  o = .array~of("NETWORK 1", "name" name)
  do d over devices
    o~append("device" d~name)
  end
  do conn over links
    ends = conn~ends
    o~append("link" conn~name conn~medium ends[1]~string ends[2]~string)
  end
  do e over journal; o~append("journal" e); end
  return o~makeString("L")
::requires "CiscoSwitch.cls"
::requires "Pcap.cls"
