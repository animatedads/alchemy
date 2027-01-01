/* Clouds.cls - a cloud at the far end of a private line, with real machines of the estate in it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The cloud's model and its verdicts: Muse, used unchanged.
 * A frame that comes over the line is judged by the cloud (routes, network lists, groups, zones). What it allows reaches the machine. */
::requires "ByteLine.cls"
::requires "Tcp.cls"
::requires "Udp.cls"
::requires "Providers.cls"
::requires "Azure.cls"
::requires "Stubs.cls"
::class CageCloud public subclass ByteLine
::attribute cloud get
::method init
  expose cloud nics seen way
  use strict arg name, mac, ip, vlan, provider, trusted
  self~init:super(name, mac, ip, vlan, "CloudLine", "Router"); nics = .directory~new; seen = .set~new; way = .directory~new
  k = .directory~of(.array~of("aws", .AwsCloud), .array~of("azure", .AzureCloud), .array~of("gcp", .GcpCloud), .array~of("oci", .OciCloud), .array~of("ibm", .IbmCloud), .array~of("common", .CommonCloud))[provider~lower]
  if k == .nil then raise syntax 93.900 array("a cloud is aws, azure, gcp, oci, ibm or common, not" provider)
  cloud = k~new(name, "", "admin")
  do t over trusted~makeArray(" "); if t \== "" then ignore = cloud~addTrustedNetwork(t); end
::method holdNic; expose nics; use strict arg ip, nic; nics[ip] = nic; if nic == .nil then nics[ip] = "nobody"; else ignore = nic~attachConnector(.CloudSocket~new(self))
::method holdsNic; expose nics; use strict arg ip; return nics~hasIndex(ip)
::method judged private                   /* the cloud's verdict. A conversation that was let in may answer; to open one the other way is a question of its own */
  expose cloud seen
  use strict arg from, to, proto, port, payload
  s = .TcpSegment~decode(payload)
  if s \== .nil then do; opens = .TcpSegment~hasFlag(s["flags"], "SYN") & \.TcpSegment~hasFlag(s["flags"], "ACK"); mine = from s["srcPort"] to port; back = to port from s["srcPort"]; answers = \opens; end
  else if proto == "udp" then do             /* UDP has no opening: an answer is what goes back between the same two ports */
    d = .UdpDatagram~decode(payload); if d == .nil then do; mine = proto from to; back = proto to from; answers = payload~abbrev("dns-answer:") | payload~abbrev("dns-nxdomain:"); end
    else do; mine = proto from d["srcPort"] to port; back = proto to port from d["srcPort"]; answers = .true; end
  end
  else do; mine = proto from to; back = proto to from; answers = wordPos(payload, "echo-reply tcp-syn-ack tcp-rst") > 0 | (proto == "tcp" & port = 50000); end
  if answers, seen~hasIndex(mine) then return "ALLOW an answer"
  if proto == "icmp" then port = 0; v = cloud~evaluate(from, to, proto, port); if v~abbrev("ALLOW") then seen~put(back); return v
::method receiveFrame                     /* from the private line */
  expose nics way
  use arg f
  if f["dstIp"] == self~ipAddress | f["proto"] == "arp" then return self~receiveFrame:super(f)
  if f["dstMac"]~upper \== self~macAddress then return "FILTERED not-addressed" self~name
  v = self~judged(f["srcIp"], f["dstIp"], f["proto"], f["dstPort"], f["payload"]); if \v~abbrev("ALLOW") then return v
  way[f["srcIp"]] = f["srcMac"]; return "CLOUD" v self~hand(f)
::method hand private                     /* to the machine */
  expose nics
  use strict arg f; l = nics[f["dstIp"]]; if l == .nil | l == "nobody" then return "DROP nothing-runs-at" f["dstIp"]
  g = .directory~new; do k over f~allIndexes; g[k] = f[k]; end; g["dstMac"] = l~macAddress; g["srcMac"] = self~macAddress; g["vlan"] = 0; return l~receiveFrame(g)
::method out                              /* from a machine inside: to a neighbour, or over the line */
  expose nics way
  use strict arg nic, proto, from, to, port, size, payload
  f = .directory~of(.array~of("srcMac", self~macAddress), .array~of("dstMac", nic~macAddress), .array~of("vlan", 0), .array~of("proto", proto), .array~of("srcIp", from), .array~of("dstIp", to), .array~of("dstPort", port), .array~of("size", size), .array~of("payload", payload))
  if proto == "arp" then do                /* the network itself answers: every address is behind it */
    if nics[to] == nic then return "CLOUD heard"          /* it asks whether its own address is free */
    if payload~abbrev("arp-request:") then do; f["srcIp"] = to; f["dstIp"] = from; f["payload"] = "arp-reply:"to":"self~macAddress; return "CLOUD" nic~receiveFrame(f); end; return "CLOUD heard"
  end
  v = self~judged(from, to, proto, port, payload); if \v~abbrev("ALLOW") then return v
  if nics~hasIndex(to) then return "CLOUD" v self~hand(f)
  mac = way[to]; if mac == .nil then do; ask = to; if self~gateway \== "", to~left(to~lastPos(".")) \== self~ipAddress~left(self~ipAddress~lastPos(".")) then ask = self~gateway; mac = self~whoHas(ask)~word(1); if mac == "-" then return "DROP no-way-to" to; end
  return self~sendFrame(mac, proto, from, to, port, size, self~vlan, payload)
::method do                               /* the console: the cloud's own words, and a few to look around */
  expose cloud
  use strict arg l; w = l~word(1)~lower; rest = l~subword(2); signal on syntax name no
  select
    when w == "show" then do; return self~state; end
    when w == "journal" then return cloud~journal~toString("L", "0A"x)
    when w == "audit" then return cloud~audit~toString("L", "0A"x)
    when w == "test" then do; parse var rest from to proto port .; if port == "" then return "% test FROM TO PROTO PORT"; return cloud~evaluate(from, to, proto, port); end
    when wordPos(w, "aws gcloud oci ibmcloud") > 0 then if cloud~hasMethod("CLI") then return cloud~cli(l); else return "%" w": command not found"
    otherwise return cloud~command(l)
  end
no: return "% steel cage: this cloud does not model:" l
::method holds; return self~state
::method state private; expose cloud; t = cloud~freeze; return t~left(t~pos("0A"x || "digest") - 1)
::class CloudSocket public                /* what a machine in a cloud is plugged into, in place of a cable: the same words as the switch's connector */
::method init; expose cloud; use strict arg cloud
::method name; expose cloud; return cloud~name"-socket"
::method faultSummary; return ""
::method pendingCount; return 0
::method peerOfEnd; expose cloud; return cloud
::method deliverFromEnd; expose cloud; use arg nic, src, dst, vlan, proto, from, to, port, size, payload; return cloud~out(nic, proto, from, to, port, size, payload)
