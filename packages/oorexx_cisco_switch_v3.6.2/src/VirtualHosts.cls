/* VirtualHosts.cls - virtual Windows Server + virtual Linux hosts, v3.5 (byte TCP on the card, REQ-00016411).
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Each host is a NetworkEndpoint-shaped TestHost plugged through a
   NetworkConnector into a switch port: DHCP or static addressing,
   VLAN from the switch access port, connector faults/disconnect are
   physical events both ends observe, traffic is real frame tokens
   through the switch/router/internet objects, pcap capture is the
   switch/Network capture as elsewhere. Shell sessions are separate
   overloadable classes: the estate has a virtual PowerShell and
   newshell packages, and a real estate shell can subclass
   PowerShellSession/BashSession (or VirtualShellSession) and be
   installed with setShellSessionClass. That integration is NOT
   claimed here: these sessions are clean-room shapes only, command
   output formats from general knowledge, no Microsoft/GNU code or
   manual text. Unknown commands refused in each shell's own shape. */

::class VirtualShellSession public
/* Adapter point. Estate shell overloads execute(line) (and prompt)
   or individual command methods in the subclasses below. Contract:
   execute returns output text ("" for none), never executes payload,
   host~recordShell is called by run/execute wrappers in subclasses;
   a replacement session should call host~recordShell(user, shell,
   line) so who-typed-what journaling survives the overload. */
::method init
  expose host user shellName
  use arg host, user, shellName
  if user = "" | user = .nil then user = "admin"
  if shellName = "" | shellName = .nil then shellName = "shell"
::method host; expose host; return host
::method user; expose user; return user
::method shellName; expose shellName; return shellName
::method prompt
  expose host user
  return user"@"host~name":~$ "
::method execute
  expose shellName; use arg line
  return "%" shellName "session execute not implemented (overload execute)"
::method run
  expose host user shellName
  use arg lines
  outs = .array~new
  do line over lines
    outs~append(self~prompt || line)
    out = self~execute(line)
    if out \= "" then outs~append(out)
  end
  return outs

::class VirtualHost public subclass TestHost
::method init
  expose osName osVersion dhcpMode maskValue services shellJournal -
    shellSessionClass shellClassName defaultUser tcpCard
  use arg name, mac, ip, vlan, osName, osVersion, defaultUser
  self~init:super(name, mac, ip, vlan)
  if ip = "" | ip = .nil then dhcpMode = "dhcp"
  else dhcpMode = "static"
  maskValue = "255.255.255.0"
  services = .directory~new
  shellJournal = .array~new
  shellSessionClass = .nil; shellClassName = ""
  /* byte TCP engine sharing this host's one card (MAC/IP/port) */
  tcpCard = .VirtualHostTcpCard~new(self)
::method osName; expose osName; return osName
::method osVersion; expose osVersion; return osVersion
::method platform; expose osName osVersion; return osName osVersion
::method dhcpMode; expose dhcpMode; return dhcpMode
::method maskValue; expose maskValue; return maskValue
::method services; expose services; return services
::method shellJournal; expose shellJournal; return shellJournal
::method defaultUser; expose defaultUser; return defaultUser
::method displayName; expose osName; return self~name osName
::method setStatic
  expose dhcpMode maskValue
  use arg ip, mask, gateway, dns
  if mask = "" | mask = .nil then mask = "255.255.255.0"
  self~port~setIp(ip); maskValue = mask; self~setMask(mask)
  if gateway \= "" & gateway \= .nil then self~setGateway(gateway)
  if dns \= "" & dns \= .nil then self~setDnsServer(dns)
  dhcpMode = "static"
  self~log("static-address" ip mask "gateway" gateway "dns" dns)
  return "static" self~name ip"/"self~prefixLength "gateway" gateway "dns" dns
::method useDhcp
  expose dhcpMode
  dhcpMode = "dhcp"
  out = self~dhcp
  if out~left(1) \= "%" then self~log("dhcp-lease" self~ipAddress)
  return out
::method prefixLength
  expose maskValue
  bits = 0
  do octet over maskValue~makeArray(".")
    v = octet
    do while v > 0
      if v // 2 = 1 then bits = bits + 1
      v = v % 2
    end
  end
  return bits
::method networkAddress
  expose maskValue
  ip = self~ipAddress
  if ip = "" then return ""
  numeric digits 20
  ipNum = self~ipNumber(ip); maskNum = self~ipNumber(maskValue)
  block = 4294967296 - maskNum
  net = ipNum - (ipNum // block)
  return self~numberIp(net)
::method broadcastAddress
  expose maskValue
  ip = self~ipAddress
  if ip = "" then return ""
  numeric digits 20
  block = 4294967296 - self~ipNumber(maskValue)
  net = self~ipNumber(self~networkAddress)
  return self~numberIp(net + block - 1)
::method ipNumber
  use arg ip
  parse var ip a "." b "." c "." d
  numeric digits 20
  return ((a*256 + b)*256 + c)*256 + d
::method numberIp
  use arg n
  numeric digits 20
  a = n % 16777216; n = n // 16777216
  b = n % 65536; n = n // 65536
  c = n % 256; d = n // 256
  return a || "." || b || "." || c || "." || d
::method isIp
  use arg text
  if text~countStr(".") \= 3 then return .false
  return text~translate("", "0123456789.") = ""
::method resolveName
  use arg hostname
  if self~isIp(hostname) then return hostname
  return self~dnsLookup(hostname)
::method parseUrl
  /* returns directory host path port scheme, or .nil */
  use arg url
  scheme = "http"; rest = url
  if url~pos("://") > 0 then parse var url scheme "://" rest
  parse var rest hostport "/" path
  if path = "" then path = "/"
  else path = "/"path
  parse var hostport host ":" port
  if port = "" then do
    if scheme~lower = "https" then port = 443
    else port = 80
  end
  d = .directory~new
  d["scheme"] = scheme~lower; d["host"] = host
  d["path"] = path; d["port"] = port
  return d
::method addService
  expose services
  use arg svcName, display, status, port
  s = .directory~new
  s["name"] = svcName; s["display"] = display
  s["status"] = status; s["port"] = port
  services[svcName~lower] = s
  self~syncServiceListener(s)
  return "service" svcName status
::method serviceActive
  use arg s
  st = s["status"]~lower
  return (st = "running" | st = "active")
::method syncServiceListener
  /* B: active service with a port == byte listener on that port.
     A caller-supplied listen() handler is never replaced. */
  expose tcpCard
  use arg s
  if s["port"] = "" | s["port"] = 0 | s["port"] = .nil then return ""
  if self~serviceActive(s) then do
    if tcpCard~listeners~hasIndex(s["port"]) then return "listener kept"
    return tcpCard~listen(s["port"], .VirtualServiceHandler~new(s["name"]))
  end
  if tcpCard~listeners~hasIndex(s["port"]) then do
    h = tcpCard~listeners[s["port"]]
    if h~isA(.VirtualServiceHandler) then tcpCard~unlisten(s["port"])
  end
  return "no listener" 
::method service
  expose services; use arg svcName
  key = svcName~lower
  if services~hasIndex(key) then return services[key]
  return .nil
::method setServiceStatus
  expose services; use arg svcName, status
  s = self~service(svcName)
  if s = .nil then return "% Unknown service" svcName "on" self~name
  s["status"] = status
  self~syncServiceListener(s)
  self~log("service" svcName status)
  return "service" s["name"] status
::method recordShell
  expose shellJournal
  use arg user, shellName, line
  entry = "["user"@"self~name" "shellName"]" line
  shellJournal~append(entry)
  self~log("shell" user shellName line)
  return entry
/* --- byte TCP (Tcp.cls interface) on this one card, v3.5 ---
   connect(mac, ip, port [, srcPort, handler]); mac may be ""
   to resolve the next hop through the host gateway (nextHopMac).
   Callbacks on the handler: onConnect(conn), onData(conn, bytes),
   onPeerClose(conn), onClose(conn, reason). tcpConnect(ip, port)
   word probe is unchanged. */
::method tcpCard; expose tcpCard; return tcpCard
::method connect
  expose tcpCard
  use arg dstMac, dstIp, dstPort, srcPort, handler
  if dstMac = "" | dstMac = .nil then do
    dstMac = self~nextHopMac(dstIp)
    if dstMac~left(1) = "%" then return dstMac
  end
  if srcPort = "SRCPORT" then srcPort = ""
  if handler = "HANDLER" then handler = .nil
  return tcpCard~connect(dstMac, dstIp, dstPort, srcPort, handler)
::method listen
  expose services tcpCard osName
  use arg port, handler
  out = tcpCard~listen(port, handler)
  /* B: service table agrees - mark/create active service */
  found = .nil
  do key over services~allIndexes
    if services[key]["port"] = port then found = services[key]
  end
  status = "active"
  if osName~lower~pos("windows") > 0 then status = "Running"
  if found = .nil then do
    s = .directory~new
    s["name"] = "tcp"port; s["display"] = "TCP listener port" port
    s["status"] = status; s["port"] = port
    services["tcp"port] = s
  end
  else found["status"] = status
  self~log("listen tcp" port)
  return out
::method unlisten
  expose tcpCard services
  use arg port
  out = tcpCard~unlisten(port)
  do key over services~allIndexes
    s = services[key]
    if s["port"] = port, self~serviceActive(s) then
      s["status"] = "inactive"
  end
  return out
::method tcpSendData
  expose tcpCard; use arg conn, bytes
  return tcpCard~tcpSendData(conn, bytes)
::method tcpClose
  expose tcpCard; use arg conn
  return tcpCard~tcpClose(conn)
::method connections; expose tcpCard; return tcpCard~connections
::method connectionList; expose tcpCard; return tcpCard~connectionList
::method pump; expose tcpCard; return tcpCard~pump
::method advanceTick; expose tcpCard; return tcpCard~advanceTick
::method tcpTick; expose tcpCard; return tcpCard~tcpTick
::method tcpJournal; expose tcpCard; return tcpCard~tcpJournal
::method tcpLog; expose tcpCard; return tcpCard~tcpLog
::method listeners; expose tcpCard; return tcpCard~listeners
::method setShellSessionClass
  /* Install an estate shell session class (virtual PowerShell /
     newshell) in place of the clean-room session. cls must answer
     new(host,user,shellName) and execute(line); see adapter note. */
  expose shellSessionClass shellClassName
  use arg cls, className
  if cls = .nil then return "% No shell session class supplied"
  shellSessionClass = cls
  if className = "" | className = .nil then className = cls~string
  shellClassName = className
  return "shell session class" shellClassName "installed on" self~name
::method shellSessionClassName; expose shellClassName; return shellClassName
::method newSession
  expose shellSessionClass defaultUser
  use arg user, shellName, fallbackClass
  if user = "" | user = .nil then user = defaultUser
  if shellSessionClass \= .nil then -
    return shellSessionClass~new(self, user, shellName)
  return fallbackClass~new(self, user, shellName)
::method receiveOnPort
  /* listening services answer tcp-syn; closed ports rst, named */
  expose services tcpCard
  use arg port, frame
  if frame["proto"] = "tcp", frame["payload"]~left(5) = "TCP1 " then do
    if port~variedOff then do
      self~count("dropped")
      return "DROP endpoint-varied-off" self~name
    end
    dst = frame["dstMac"]~upper
    if dst \= "FFFF.FFFF.FFFF", dst \= port~macAddress then do
      self~count("dropped")
      return "FILTERED not-addressed" self~name dst
    end
    self~learnArp(frame); self~queueAppend(frame); self~count("received")
    self~count("tcp")
    return tcpCard~receiveFrame(frame)
  end
  if frame["payload"] = "tcp-syn", frame["dstIp"] = port~ipAddress then do
    if port~variedOff then do
      self~count("dropped")
      return "DROP endpoint-varied-off" self~name
    end
    dst = frame["dstMac"]~upper
    if dst \= "FFFF.FFFF.FFFF", dst \= port~macAddress then do
      self~count("dropped")
      return "FILTERED not-addressed" self~name dst
    end
    self~learnArp(frame); self~queueAppend(frame); self~count("received")
    self~log("recv tcp" frame["srcIp"] "->" frame["dstIp"]":"frame["dstPort"] "tcp-syn")
    do key over services~allIndexes
      s = services[key]
      if s["port"] = frame["dstPort"], -
         (s["status"]~lower = "running" | s["status"]~lower = "active") then do
        self~count("tcp")
        return self~replyFrame(port, frame, "tcp", port~ipAddress, -
          frame["dstPort"], "tcp-syn-ack")
      end
    end
    self~count("tcp-refused")
    return self~replyFrame(port, frame, "tcp", port~ipAddress, -
      frame["dstPort"], "tcp-rst")
  end
  return self~receiveOnPort:super(port, frame)
::method disconnectLink
  conn = self~connector
  if conn = .nil then return "%" self~name "not connected"
  out = conn~disconnect
  self~log("disconnect-link" out)
  return out self~name "link" self~linkState
::method freezeVirtual
  expose osName osVersion dhcpMode maskValue services shellJournal -
    shellClassName defaultUser tcpCard
  o = .array~of("osName" osName, "osVersion" osVersion, -
    "dhcpMode" dhcpMode, "mask" maskValue, -
    "gateway" self~gateway, "dns" self~dnsServer, -
    "defaultUser" defaultUser, "shellClass" shellClassName)
  do key over services~allIndexes~sort
    s = services[key]
    o~append("service" s["name"] "|" s["display"] "|" s["status"] "|" s["port"])
  end
  do e over shellJournal
    o~append("shelljournal" e)
  end
  do line over tcpCard~freezeTcp~makeArray("0a"x)
    o~append("tcpstate" line)
  end
  return o
::method restoreVirtual
  expose osName osVersion dhcpMode maskValue services shellJournal -
    shellClassName defaultUser tcpCard
  use arg lines
  do line over lines
    parse var line key rest
    select
      when key = "osName" then osName = rest~strip
      when key = "osVersion" then osVersion = rest~strip
      when key = "dhcpMode" then dhcpMode = rest~strip
      when key = "mask" then do
        maskValue = rest~strip; self~setMask(maskValue)
      end
      when key = "gateway" then self~setGateway(rest~strip)
      when key = "dns" then self~setDnsServer(rest~strip)
      when key = "defaultUser" then defaultUser = rest~strip
      when key = "shellClass" then shellClassName = rest~strip
      when key = "service" then do
        parse var rest svcName "|" display "|" status "|" port
        self~addService(svcName~strip, display~strip, status~strip, port~strip)
      end
      when key = "shelljournal" then shellJournal~append(rest~strip)
      when key = "tcpstate" then do
        line2 = rest~strip
        if line2~left(7) = "listen " then do
          parse var line2 . lport .
          tcpCard~listen(lport, .VirtualServiceHandler~new("tcp"lport))
        end
        else tcpCard~thawTcp(line2, .nil)
      end
      otherwise nop
    end
  end

::class VirtualServiceHandler public
/* Default byte handler for an active service with no caller
   handler: accepts, buffers bytes on the connection, replies
   nothing (the service shape is the caller's to overload). */
::method init; expose svcName; use arg svcName
::method serviceName; expose svcName; return svcName
::method onConnect; use arg conn; conn~appData["bytes"] = ""; return "accepted"
::method onData
  use arg conn, data
  conn~appData["bytes"] = conn~appData["bytes"] || data
  return "buffered" data~length
::method onPeerClose; use arg conn; return conn~close

::class VirtualHostTcpCard public subclass TcpEndpoint
/* TcpEndpoint engine bound to a VirtualHost's one card: same
   MAC/IP/VLAN (read live, so DHCP/static changes apply), frames
   leave through the host's connector. Not a second host. */
::method init
  expose host
  use arg host
  self~init:super(host~name, host~macAddress, host~ipAddress, -
    host~vlan, host~platform, "Host")
::method host; expose host; return host
::method name; expose host; return host~name
::method macAddress; expose host; return host~macAddress
::method ipAddress; expose host; return host~ipAddress
::method vlan; expose host; return host~vlan
::method sendFrame
  expose host
  use arg dstMac, proto, srcIp, dstIp, dstPort, size, frameVlan, payload
  return host~sendFrame(dstMac, proto, srcIp, dstIp, dstPort, -
    size, frameVlan, payload)

::class PowerShellSession public subclass VirtualShellSession
::method init
  use arg host, user, shellName
  if shellName = "" | shellName = .nil then shellName = "powershell"
  self~init:super(host, user, shellName)
::method prompt
  user = self~user
  return "PS C:\Users\"user"> "
::method execute
  host = self~host; user = self~user; shellName = self~shellName
  use arg line
  line = line~strip
  if line = "" then return ""
  host~recordShell(user, shellName, line)
  parse var line verb rest
  v = verb~lower
  select
    when v = "get-netipaddress" then return self~cmdNetIpAddress(rest)
    when v = "get-netadapter" then return self~cmdNetAdapter(rest)
    when v = "get-netroute" then return self~cmdNetRoute(rest)
    when v = "ipconfig" then return self~cmdIpconfig(rest)
    when v = "route" then return self~cmdRoute(rest)
    when v = "test-netconnection" | v = "tnc" then -
      return self~cmdTestNetConnection(rest)
    when v = "resolve-dnsname" then return self~cmdResolveDnsName(rest)
    when v = "get-service" | v = "gsv" then return self~cmdGetService(rest)
    when v = "invoke-webrequest" | v = "iwr" | v = "curl" then -
      return self~cmdInvokeWebRequest(rest)
    when v = "ping" | v = "test-connection" then return self~cmdPing(rest)
    when v = "nslookup" then return self~cmdResolveDnsName(rest)
    when v = "hostname" then return host~name
    when v = "whoami" then return host~name~lower"\"user~lower
    when v = "get-computerinfo" then -
      return "CsName : "host~name || "0a"x || -
        "OsName : "host~osName || "0a"x || -
        "OsVersion : "host~osVersion
    otherwise return self~commandNotFound(verb)
  end
::method commandNotFound
  use arg verb
  return verb" : The term '"verb"' is not recognized as the name of a cmdlet," || -
    "0a"x || "function, script file, or operable program." || "0a"x || -
    "    + CategoryInfo          : ObjectNotFound: ("verb":String) [], CommandNotFoundException"
::method argValue
  /* argValue(words, "-Port") -> value after flag, or "" */
  use arg words, flag
  do i = 1 to words~items - 1
    if words[i]~lower = flag~lower then return words[i+1]
  end
  return ""
::method positional
  use arg words
  out = .array~new; skip = .false
  do w over words
    if skip then do; skip = .false; iterate; end
    if w~left(1) = "-" then do
      if w~lower~pos("port") > 0 | w~lower = "-computername" | -
         w~lower = "-name" | w~lower = "-uri" | w~lower = "-type" | -
         w~lower = "-count" then skip = .true
      iterate
    end
    out~append(w)
  end
  return out
::method splitWords
  use arg text
  text = text~translate(" ", '"' || "'")
  words = .array~new
  do w over text~makeArray(" ")
    if w \= "" then words~append(w)
  end
  return words
::method cmdNetIpAddress
  host = self~host
  ip = host~ipAddress
  o = "InterfaceAlias IPAddress      PrefixLength AddressState"
  o = o || "0a"x || "-------------- ---------      ------------ ------------"
  if ip = "" then -
    return o || "0a"x || "Ethernet       (no address; DHCP pending)  Tentative"
  state = "Preferred"
  if host~linkState \= "connected" then state = "Deprecated (link" host~linkState")"
  return o || "0a"x || "Ethernet      " ip~left(15) -
    host~prefixLength~left(13) state
::method cmdNetAdapter
  host = self~host
  status = "Up"
  if host~linkState \= "connected" then status = "Disconnected"
  return "Name     InterfaceDescription           Status       MacAddress        LinkSpeed" || -
    "0a"x || "----     --------------------           ------       ----------        ---------" || -
    "0a"x || "Ethernet Virtual Ethernet Adapter       "status~left(13) -
    host~macAddress~translate("-", ".")~left(18) "1 Gbps"
::method cmdIpconfig
  host = self~host; use arg rest
  ip = host~ipAddress
  dhcp = "No"; if host~dhcpMode = "dhcp" then dhcp = "Yes"
  o = "Windows IP Configuration" || "0a"x || "0a"x || -
    "Ethernet adapter Ethernet:" || "0a"x || "0a"x || -
    "   Connection-specific DNS Suffix  . : lab.local" || "0a"x || -
    "   Description . . . . . . . . . . : Virtual Ethernet Adapter" || "0a"x || -
    "   Physical Address. . . . . . . . : "host~macAddress~translate("-", ".") || "0a"x || -
    "   DHCP Enabled. . . . . . . . . . : "dhcp || "0a"x || -
    "   Media State . . . . . . . . . . : "host~linkState
  if ip = "" then -
    return o || "0a"x || "   Autoconfiguration IPv4 Address. : 169.254.0.1 (DHCP pending)"
  o = o || "0a"x || "   IPv4 Address. . . . . . . . . . : "ip || -
    "0a"x || "   Subnet Mask . . . . . . . . . . : "host~maskValue || -
    "0a"x || "   Default Gateway . . . . . . . . : "host~gateway
  if rest~lower~pos("/all") > 0 then -
    o = o || "0a"x || "   DNS Servers . . . . . . . . . . : "host~dnsServer
  return o
::method cmdRoute
  host = self~host; use arg rest
  if rest~strip~lower \= "print" then -
    return "route : only 'route print' modelled in virtual PowerShell"
  return self~routeTableText
::method cmdNetRoute
  return self~routeTableText
::method routeTableText
  host = self~host
  o = "IPv4 Route Table" || "0a"x || -
    "Network Destination        Netmask          Gateway       Interface  Metric"
  if host~ipAddress = "" then -
    return o || "0a"x || "% no address; no routes (DHCP pending)"
  if host~gateway \= "" then -
    o = o || "0a"x || "          0.0.0.0          0.0.0.0    " -
      host~gateway~left(15) host~ipAddress~left(11) "25"
  o = o || "0a"x || host~networkAddress~right(17) -
    host~maskValue~left(17) "On-link      " host~ipAddress~left(11) "281"
  o = o || "0a"x || host~ipAddress~right(17) -
    "255.255.255.255         On-link      " host~ipAddress~left(11) "281"
  return o
::method cmdResolveDnsName
  host = self~host; use arg rest
  words = self~splitWords(rest)
  target = self~argValue(words, "-Name")
  if target = "" then do
    pos = self~positional(words)
    if pos~items > 0 then target = pos[1]
  end
  if target = "" then -
    return "Resolve-DnsName : Cannot validate argument on parameter 'Name'."
  ip = host~resolveName(target)
  if ip~left(1) = "%" then -
    return "Resolve-DnsName : "target" : DNS name does not exist." || -
      "0a"x || "    + CategoryInfo          : ResourceUnavailable: ("target":String) []"
  return "Name       Type   TTL   Section    IPAddress" || "0a"x || -
    "----       ----   ---   -------    ---------" || "0a"x || -
    target~left(18) "A      300   Answer     "ip
::method cmdPing
  host = self~host; use arg rest
  words = self~splitWords(rest)
  pos = self~positional(words)
  if pos~items = 0 then return "ping : usage: ping <host>"
  target = pos[1]
  ip = host~resolveName(target)
  if ip~left(1) = "%" then -
    return "Ping request could not find host "target". Please check the name and try again."
  out = host~ping(ip)
  if out~pos("PING OK") > 0 then -
    return "Pinging "target" ["ip"] with 32 bytes of data:" || "0a"x || -
      "Reply from "ip": bytes=32 time<1ms TTL=64" || "0a"x || -
      "Ping statistics for "ip":" || "0a"x || -
      "    Packets: Sent = 1, Received = 1, Lost = 0 (0% loss)"
  return "Pinging "target" ["ip"] with 32 bytes of data:" || "0a"x || -
    "Request timed out." || "0a"x || -
    "Ping statistics for "ip":" || "0a"x || -
    "    Packets: Sent = 1, Received = 0, Lost = 1 (100% loss)" || -
    "0a"x || out
::method cmdTestNetConnection
  host = self~host; use arg rest
  words = self~splitWords(rest)
  target = self~argValue(words, "-ComputerName")
  if target = "" then do
    pos = self~positional(words)
    if pos~items > 0 then target = pos[1]
  end
  if target = "" then -
    return "Test-NetConnection : Cannot validate argument on parameter 'ComputerName'."
  port = self~argValue(words, "-Port")
  ip = host~resolveName(target)
  o = "ComputerName     : "target
  if ip~left(1) = "%" then -
    return o || "0a"x || "WARNING: Name resolution of "target" failed" || -
      "0a"x || "PingSucceeded    : False" || "0a"x || ip
  o = o || "0a"x || "RemoteAddress    : "ip
  if port \= "" then o = o || "0a"x || "RemotePort       : "port
  o = o || "0a"x || "InterfaceAlias   : Ethernet" || -
    "0a"x || "SourceAddress    : "host~ipAddress
  if port = "" then do
    out = host~ping(ip)
    ok = "False"; if out~pos("PING OK") > 0 then ok = "True"
    return o || "0a"x || "PingSucceeded    : "ok || "0a"x || out
  end
  out = host~tcpConnect(ip, port)
  ok = "False"; if out~pos("TCP CONNECTED") > 0 then ok = "True"
  return o || "0a"x || "TcpTestSucceeded : "ok || "0a"x || out
::method cmdGetService
  host = self~host; use arg rest
  words = self~splitWords(rest)
  target = self~argValue(words, "-Name")
  if target = "" then do
    pos = self~positional(words)
    if pos~items > 0 then target = pos[1]
  end
  o = "Status   Name               DisplayName" || "0a"x || -
    "------   ----               -----------"
  if target \= "" then do
    s = host~service(target)
    if s = .nil then -
      return "Get-Service : Cannot find any service with service name '"target"'."
    return o || "0a"x || s["status"]~left(9) s["name"]~left(19) s["display"]
  end
  do key over host~services~allIndexes~sort
    s = host~services[key]
    o = o || "0a"x || s["status"]~left(9) s["name"]~left(19) s["display"]
  end
  return o
::method cmdInvokeWebRequest
  host = self~host; use arg rest
  words = self~splitWords(rest)
  url = self~argValue(words, "-Uri")
  if url = "" then do
    pos = self~positional(words)
    if pos~items > 0 then url = pos[1]
  end
  if url = "" then -
    return "Invoke-WebRequest : Cannot validate argument on parameter 'Uri'."
  if url~pos("://") = 0 then url = "http://"url
  u = host~parseUrl(url)
  out = host~httpGet(u["host"], u["path"])
  if out~left(1) = "%" then -
    return "Invoke-WebRequest : "out || "0a"x || -
      "    + CategoryInfo          : InvalidOperation: (System.Net.HttpWebRequest) []"
  parse var out . . . . token
  return "StatusCode        : 200" || "0a"x || -
    "StatusDescription : OK" || "0a"x || "Content           : "token

::class BashSession public subclass VirtualShellSession
::method init
  use arg host, user, shellName
  if shellName = "" | shellName = .nil then shellName = "bash"
  self~init:super(host, user, shellName)
::method prompt
  host = self~host; user = self~user
  return user"@"host~name~lower":~$ "
::method execute
  host = self~host; user = self~user; shellName = self~shellName
  use arg line
  line = line~strip
  if line = "" then return ""
  host~recordShell(user, shellName, line)
  parse var line verb rest
  v = verb~lower
  select
    when v = "ip" then return self~cmdIp(rest)
    when v = "ping" then return self~cmdPing(rest)
    when v = "dig" then return self~cmdDig(rest)
    when v = "curl" then return self~cmdCurl(rest)
    when v = "ss" then return self~cmdSs(rest)
    when v = "systemctl" then return self~cmdSystemctl(rest)
    when v = "hostname" then return host~name~lower
    when v = "whoami" then return user
    when v = "id" then return "uid=1000("user") gid=1000("user") groups=1000("user"),27(sudo)"
    when v = "cat" then return self~cmdCat(rest)
    when v = "ifconfig" then return self~cmdIfconfig(rest)
    when v = "route" then return self~cmdRoute(rest)
    when v = "nslookup" | v = "host" then return self~cmdDig(rest)
    when v = "uname" then -
      return "Linux" host~name~lower host~osVersion "x86_64 GNU/Linux"
    otherwise return self~commandNotFound(verb)
  end
::method commandNotFound
  use arg verb
  return "bash: "verb": command not found"
::method splitWords
  use arg text
  text = text~translate(" ", '"' || "'")
  words = .array~new
  do w over text~makeArray(" ")
    if w \= "" then words~append(w)
  end
  return words
::method cmdIp
  host = self~host; use arg rest
  words = self~splitWords(rest)
  if words~items = 0 then return "Usage: ip [ addr | route | link ]"
  sub = words[1]~lower
  if sub = "route" | sub = "r" then return self~routeText
  if sub = "addr" | sub = "a" | sub = "address" | sub = "link" then -
    return self~addrText
  return "Object """sub""" is unknown, try ""ip help""."
::method addrText
  host = self~host
  state = "UP"; flags = "<BROADCAST,MULTICAST,UP,LOWER_UP>"
  if host~linkState \= "connected" then do
    state = "DOWN"; flags = "<BROADCAST,MULTICAST>"
  end
  o = "1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 state UNKNOWN" || "0a"x || -
    "    inet 127.0.0.1/8 scope host lo" || "0a"x || -
    "2: eth0:" flags "mtu 1500 state" state || "0a"x || -
    "    link/ether" host~macAddress~translate(":", ".")~lower -
    "brd ff:ff:ff:ff:ff:ff"
  if host~ipAddress = "" then -
    return o || "0a"x || "    (no IPv4 address; DHCP pending)"
  kind = "static"; if host~dhcpMode = "dhcp" then kind = "dynamic"
  return o || "0a"x || "    inet" host~ipAddress"/"host~prefixLength -
    "brd" host~broadcastAddress "scope global" kind "eth0"
::method routeText
  host = self~host
  if host~ipAddress = "" then return "% no address; no routes (DHCP pending)"
  o = ""
  if host~gateway \= "" then -
    o = "default via" host~gateway "dev eth0 proto" -
      host~dhcpMode "metric 100" || "0a"x
  return o || host~networkAddress"/"host~prefixLength -
    "dev eth0 proto kernel scope link src" host~ipAddress
::method cmdRoute
  return self~routeText
::method cmdIfconfig
  host = self~host
  return "eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500" || -
    "0a"x || "        inet" host~ipAddress "netmask" host~maskValue -
    "broadcast" host~broadcastAddress || "0a"x || -
    "        ether" host~macAddress~translate(":", ".")~lower -
    "txqueuelen 1000  (Ethernet) link" host~linkState
::method cmdPing
  host = self~host; use arg rest
  words = self~splitWords(rest)
  target = ""; count = 1; i = 1
  do while i <= words~items
    if words[i] = "-c", i < words~items then do
      count = words[i+1]; i = i + 2; iterate
    end
    if words[i]~left(1) \= "-" then target = words[i]
    i = i + 1
  end
  if target = "" then return "Usage: ping [-c count] <host>"
  ip = host~resolveName(target)
  if ip~left(1) = "%" then -
    return "ping: "target": Name or service not known"
  out = host~ping(ip)
  o = "PING" target "("ip") 56(84) bytes of data."
  if out~pos("PING OK") > 0 then -
    return o || "0a"x || "64 bytes from" ip": icmp_seq=1 ttl=64 time=0.1 ms" || -
      "0a"x || "---" target "ping statistics ---" || "0a"x || -
      count" packets transmitted, 1 received, 0% packet loss"
  return o || "0a"x || "---" target "ping statistics ---" || "0a"x || -
      count" packets transmitted, 0 received, 100% packet loss" || -
      "0a"x || out
::method cmdDig
  host = self~host; use arg rest
  words = self~splitWords(rest)
  target = ""; server = host~dnsServer
  do w over words
    if w~left(1) = "@" then server = w~substr(2)
    else if w~left(1) \= "-" then target = w
  end
  if target = "" then return "Usage: dig [@server] <name>"
  ip = host~resolveName(target)
  status = "NOERROR"
  if ip~left(1) = "%" then status = "NXDOMAIN"
  o = "; <<>> DiG 9.18 <<>>" target || "0a"x || -
    ";; ->>HEADER<<- opcode: QUERY, status:" status || "0a"x || -
    ";; QUESTION SECTION:" || "0a"x || ";"target". IN A"
  if status = "NXDOMAIN" then -
    return o || "0a"x || ";; SERVER:" server "#53("server")"
  return o || "0a"x || ";; ANSWER SECTION:" || "0a"x || -
    target". 300 IN A" ip || "0a"x || -
    ";; SERVER:" server "#53("server")"
::method cmdCurl
  host = self~host; use arg rest
  words = self~splitWords(rest)
  url = ""; headOnly = .false
  do w over words
    if w = "-I" | w = "--head" then headOnly = .true
    else if w~left(1) \= "-" then url = w
  end
  if url = "" then return "curl: try 'curl --help' for more information"
  if url~pos("://") = 0 then url = "http://"url
  u = host~parseUrl(url)
  out = host~httpGet(u["host"], u["path"])
  if out~left(1) = "%" then do
    if out~pos("404") > 0 then -
      return "HTTP/1.1 404 Not Found" || "0a"x || "curl: (22) HTTP error 404"
    return "curl: (7) Failed to connect to" u["host"] "port" u["port"]":" out
  end
  parse var out . . . . token
  if headOnly then -
    return "HTTP/1.1 200 OK" || "0a"x || "Content-Type: text/plain" || -
      "0a"x || "Content-Length:" token~length
  return token
::method cmdSs
  host = self~host; use arg rest
  o = "Netid State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process"
  do key over host~services~allIndexes~sort
    s = host~services[key]
    if s["status"]~lower = "active" | s["status"]~lower = "running", -
       s["port"] \= "" & s["port"] \= 0 then -
      o = o || "0a"x || "tcp   LISTEN 0      128          0.0.0.0:"s["port"] -
        "      0.0.0.0:*     users:(("""s["name"]"""))"
  end
  return o
::method cmdSystemctl
  host = self~host; use arg rest
  words = self~splitWords(rest)
  if words~items < 2 then return "Usage: systemctl status <service>"
  verb = words[1]~lower; target = words[2]
  s = host~service(target)
  if s = .nil then -
    return "Unit" target".service could not be found."
  active = s["status"]~lower
  if verb = "is-active" then return active
  if verb \= "status" then -
    return "systemctl: only status/is-active modelled in virtual bash"
  stateText = "active (running)"
  if active \= "active" & active \= "running" then -
    stateText = "inactive (dead)"
  return "●" s["name"]".service -" s["display"] || "0a"x || -
    "     Loaded: loaded (/lib/systemd/system/"s["name"]".service; enabled)" || -
    "0a"x || "     Active:" stateText
::method cmdCat
  host = self~host; use arg rest
  path = rest~strip
  if path = "/etc/resolv.conf" then do
    if host~dnsServer = "" then return "# no nameserver configured"
    return "nameserver" host~dnsServer || "0a"x || "search lab.local"
  end
  if path = "/etc/hostname" then return host~name~lower
  return "cat:" path": No such file or directory"

::class VirtualWindowsServer public subclass VirtualHost
::method init
  use arg name, mac, ip, vlan
  if name = "" | name = .nil then name = "WIN-SRV01"
  self~init:super(name, mac, ip, vlan, "Windows Server 2022", -
    "10.0.20348", "Administrator")
  self~addService("DNS", "DNS Server", "Running", 53)
  self~addService("DHCPServer", "DHCP Server", "Stopped", 67)
  self~addService("WinRM", "Windows Remote Management", "Running", 5985)
  self~addService("LanmanServer", "Server", "Running", 445)
  self~addService("Spooler", "Print Spooler", "Stopped", 0)
::method powershell
  use arg user
  return self~newSession(user, "powershell", .PowerShellSession)
::method shell
  use arg user
  return self~powershell(user)
::method freeze
  o = .array~of("VIRTUAL-WINDOWS 1")
  do line over self~freezeCommon; o~append(line); end
  o~append("mac" self~macAddress); o~append("ip" self~ipAddress)
  o~append("vlan" self~vlan)
  do line over self~freezeVirtual; o~append(line); end
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; lines = text~makeArray("0a"x)
  do line over lines
    parse var line key rest; vals[key] = rest~strip
  end
  host = .VirtualWindowsServer~new(vals["name"], vals["mac"], -
    vals["ip"], vals["vlan"])
  host~restoreVirtualHost(lines)
  return host
::method restoreVirtualHost
  use arg lines
  self~restoreCommon(lines)
  self~restoreVirtual(lines)

::class VirtualLinux public subclass VirtualHost
::method init
  use arg name, mac, ip, vlan
  if name = "" | name = .nil then name = "linux01"
  self~init:super(name, mac, ip, vlan, "Ubuntu Linux 24.04", -
    "6.8.0-virtual", "admin")
  self~addService("ssh", "OpenBSD Secure Shell server", "active", 22)
  self~addService("systemd-resolved", "Network Name Resolution", "active", 53)
  self~addService("cron", "Regular background program processing daemon", "active", 0)
  self~addService("nginx", "A high performance web server", "inactive", 80)
::method bash
  use arg user
  return self~newSession(user, "bash", .BashSession)
::method shell
  use arg user
  return self~bash(user)
::method freeze
  o = .array~of("VIRTUAL-LINUX 1")
  do line over self~freezeCommon; o~append(line); end
  o~append("mac" self~macAddress); o~append("ip" self~ipAddress)
  o~append("vlan" self~vlan)
  do line over self~freezeVirtual; o~append(line); end
  return o~makeString("L")
::method thaw class
  use arg text
  vals = .directory~new; lines = text~makeArray("0a"x)
  do line over lines
    parse var line key rest; vals[key] = rest~strip
  end
  host = .VirtualLinux~new(vals["name"], vals["mac"], vals["ip"], vals["vlan"])
  host~restoreVirtualHost(lines)
  return host
::method restoreVirtualHost
  use arg lines
  self~restoreCommon(lines)
  self~restoreVirtual(lines)

::requires "NetworkDevices.cls"
::requires "Tcp.cls"
