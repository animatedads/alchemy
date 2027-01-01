/* As400Wire.cls - an Ethernet line that is plugged into a switch of the laboratory, and not into the network of the host.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The switch, its cables and the contract for neighbours (ADAPTER.md): oorexx_cisco_switch (Muse).
 * This object is the neighbour of that contract, and a carrier for As400Network.  It knows nothing of the inside of a switch: what is at
 * the other end of its cable may be a port, a router or another station.  Its frames have no VLAN tag; the port says which VLAN they are in.
 * Questions of the switch are words (arp-request, echo-request, tcp-syn); sessions are the TCP of As400WireTcp.cls. */
::requires "As400Core.cls"

::class As400Wire public inherit As400Module
::constant ALL "FFFF.FFFF.FFFF"
::attribute name get
::attribute macAddress get
::attribute variedOff get
::attribute connector get
::attribute was                            /* the link as it was last seen */
::attribute counts get                     /* .Directory: IN OUT DROPPED */
::attribute stacks get                     /* address -> As400Stack, its TCP */
::method init
  expose name macAddress variedOff connector addresses known heard counts systemName stacks
  use strict arg line, systemName
  name = line; connector = .nil; variedOff = .true; addresses = .array~new; known = .directory~new; heard = .array~new; stacks = .directory~new; self~was = "varied-off"
  counts = .directory~new; counts["IN"] = 0; counts["OUT"] = 0; counts["DROPPED"] = 0
  n = 5381; numeric digits 20; do c over (systemName"/"line)~makeArray(""); n = (n * 33 + c~c2d) // 4294967296; end; h = n~d2x(8); macAddress = "0200." || h~left(4) || "." || h~right(4)      /* 02: made here, not by a factory; the same at every start */
/* ---- what the contract asks for ---- */
::method kind
  return "endpoint"
::method displayName
  expose name systemName
  return systemName "line" name
::method string
  expose name macAddress
  return name "("macAddress self~ipAddress")"
::method ipAddress
  expose addresses
  if addresses~items = 0 then return ""; return addresses[1]
::method vlan                              /* 0: untagged */
  return 0
::method platform
  return "AlchemyOS4"
::method capabilities
  return "Host"
::method up
  expose variedOff
  return \variedOff
::method queueDepth
  expose heard
  return heard~items
::method attachConnector
  expose connector name
  use strict arg c
  if connector \== .nil then return "% Endpoint already connected" name; connector = c; return "attached" name
::method detachConnector
  expose connector name
  use strict arg c
  if connector == c then connector = .nil; return "detached" name
::method linkState
  expose connector variedOff
  if variedOff then return "varied-off"; if connector == .nil then return "notconnect"
  if connector~faultSummary~pos("link-down") > 0 then return "notconnect"
  p = connector~peerOfEnd(self); if p == .nil then return "notconnect"
  if p~kind == "endpoint" then do; if p~variedOff then return "notconnect"; return "connected"; end
  if p~linkState == "connected" then return "connected"; return "notconnect"
::method receiveFrame
  expose macAddress variedOff addresses known heard counts name stacks
  use strict arg f
  if variedOff then do; counts["DROPPED"] += 1; return "DROP endpoint-varied-off" name; end
  to = f["dstMac"]~upper~translate(".", ":"); if to \== self~ALL & to \== macAddress & to~changeStr(".", "") \== "FFFFFFFFFFFF" then do; counts["DROPPED"] += 1; return "FILTERED not-addressed" name to; end
  counts["IN"] += 1; heard~append(f); if heard~items > 100 then heard~delete(1)
  if f["srcIp"] \== "" & f["proto"] == "arp" then known[f["srcIp"]] = f["srcMac"]~upper
  out = "QUEUED" name "depth" heard~items f["proto"] f["payload"]; if \addresses~hasItem(f["dstIp"]) then return out
  if f["proto"] == "tcp" & f["payload"]~abbrev("TCP1 ") | f["proto"] == "udp" & f["payload"]~abbrev("UDP1 ") then return self~stackOf(f["dstIp"])~receiveFrame(f)
  me = f["dstIp"]; answer = ""
  select
    when f["proto"] == "arp" & f["payload"]~abbrev("arp-request:") then answer = "arp-reply:"me":"macAddress
    when f["proto"] == "icmp" & f["payload"] == "echo-request" then answer = "echo-reply"
    when f["proto"] == "tcp" & f["payload"] == "tcp-syn" then do; answer = "tcp-rst"; if stacks~hasIndex(me) then if stacks[me]~listens(f["dstPort"]) then answer = "tcp-syn-ack"; end
    otherwise return out
  end
  return out "reply" self~send(f["srcMac"], f["proto"], me, f["srcIp"], answer, f["dstPort"])
/* ---- what the platform does with it ---- */
::method vary
  expose variedOff connector macAddress addresses name stacks
  use strict arg on
  if on \== variedOff then return; variedOff = \on; if variedOff then do; addresses~empty; stacks~empty; end; if connector == .nil then return
  p = connector~peerOfEnd(self); if p == .nil then return; if p~kind \== "switch-port" then return
  if variedOff then p~switch~forgetMac(macAddress); p~switch~noteTopologyChange(word("vary-on vary-off", 1 + variedOff) name)
::method open                              /* an address: "" or why not */
  expose addresses
  use strict arg address
  if self~linkState \== "connected" then return "there is no link"
  if self~hears("arp-reply:"address":", self~ALL, "arp", "", address, "arp-request:"address) \== .nil then return "another station has the address" address
  addresses~append(address); ignore = self~send(self~ALL, "arp", address, address, "gratuitous-arp"); return ""
::method close
  expose addresses stacks
  use strict arg address
  addresses~removeItem(address); stacks~remove(address); return ""
::method stackOf
  expose stacks name macAddress
  use strict arg address
  if \stacks~hasIndex(address) then stacks[address] = .context~package~loadPackage("As400WireTcp.cls")~findClass("As400Stack")~new(name, macAddress, address, self)
  return stacks[address]
::method macFor                            /* who has the address next to us?  "" when nobody says so */
  expose known
  use strict arg source, by
  if self~linkState \== "connected" then return ""; mac = known[by]; if mac \== .nil then return mac; f = self~hears("arp-reply:"by":", self~ALL, "arp", source, by, "arp-request:"by); if f == .nil then return ""; known[by] = f["srcMac"]~upper; return known[by]
::method beat
  expose stacks
  do s over stacks~allItems; s~beat; end
::method carry                             /* for a stack */
  use strict arg to, proto, from, address, payload, port, size
  return self~send(to, proto, from, address, payload, port, size)
::method announce                          /* the link is back */
  expose addresses
  do a over addresses; ignore = self~send(self~ALL, "arp", a, a, "gratuitous-arp"); end
::method ping                              /* "" or why there was no answer; by: the next hop, or the address itself */
  expose known
  use strict arg source, address, by
  if self~linkState \== "connected" then return "there is no link"
  mac = known[by]; if mac == .nil then do; f = self~hears("arp-reply:"by":", self~ALL, "arp", source, by, "arp-request:"by); if f == .nil then return "nobody answers for" by; mac = f["srcMac"]~upper; known[by] = mac; end
  f = self~hears("echo-reply", mac, "icmp", source, address, "echo-request"); if f == .nil then do; known~remove(by); return "no reply"; end                  /* the next time it is asked anew who has it */
  if f["srcIp"] \== address then return "a reply from" f["srcIp"]; return ""
::method hears private                     /* send, and what came that begins so, or .nil */
  expose heard
  use strict arg wanted, to, proto, from, address, payload
  heard~empty; ignore = self~send(to, proto, from, address, payload); do f over heard~copy; if f["payload"]~abbrev(wanted) then return f; end; return .nil
::method send private
  expose connector macAddress variedOff counts name
  use strict arg to, proto, from, address, payload, port = 0, size = 64
  if variedOff then return "% VRYCFG *OFF" name; if connector == .nil then return "% No connector attached to" name
  counts["OUT"] += 1; r = connector~deliverFromEnd(self, macAddress, to, 0, proto, from, address, port, size, payload)
  c = connector~class; if \c~hasMethod("ALLCONNECTORS") then return r                              /* a copper cable takes ticks: let them go by, but not for ever */
  do 64; w = 0; do x over c~allConnectors; if x~pendingCount > 0 then do; w = 1; ignore = x~advanceTick; end; end; if w = 0 then leave; end
  return r

/* a switch, some stations and a cloud beside a system, for as400.rex: its configuration, the cables and the orders stay in FOLDER/lab.
 * The system is at no address of the host then: its servers listen at its lines, port 23 and 21. */
::class As400Lab public inherit As400Module
::attribute switch get
::attribute cloud get                      /* As400IbmCloud, or .nil before the first order */
::attribute desks get
::attribute twins get                      /* name -> As400Twin: more systems at the switch (As400PowerHa.cls makes a cluster of them) */
::attribute door get                       /* the password of this run */
::method init
  expose system folder switch stations classes cables cloud desks orders door twins
  use strict arg system, folder
  system~network~atHost = .false; cloud = .nil; desks = .directory~new; twins = .directory~new; orders = .array~new
  door = .context~package~loadPackage("As400Server.cls")~findClass("As400RunPassword")~new; self~equip(system)
  p = .context~package~loadPackage("NetworkDevices.cls"); classes = .directory~new; do n over .array~of("CiscoSwitch", "TestHost"); classes[n~upper] = p~findClass(n); end
  stations = .directory~new; cables = .directory~new; folder = folder"/lab"; if \SysIsFileDirectory(folder) then call SysMkDir folder
  switch = classes["CISCOSWITCH"]~new; f = folder"/switch.cfg"; if SysIsFile(f) then ignore = switch~reload(f); else do; switch~setStartupFile(f); ignore = switch~cli(.array~of("enable", "configure terminal", "hostname SWLAB", "end")); end
  if SysIsFile(folder"/cables") then do; s = .stream~new(folder"/cables"); all = s~arrayIn; s~close; do l over all; ignore = self~do(l); end; end
  if SysIsFile(folder"/orders") then do; s = .stream~new(folder"/orders"); all = s~arrayIn; s~close; do l over all; ignore = self~do(l); end; end
/* The servers that a system at the switch can start: the first one, and each twin.  They listen at its own lines; the password of the run opens all of them */
::method equip private
  expose door
  use strict arg system
  system~network~server = .context~package~loadPackage("As400Snmp.cls")~findClass("As400SnmpServer")~new(system)
  v = .context~package~loadPackage("As400Server.cls")~findRoutine("as400ImapServer")~call(system, door); if v \== .nil then system~network~server = v
  do v over .context~package~loadPackage("As400Server.cls")~findRoutine("as400HostServers")~call(system, door); system~network~server = v; end
  system~network~web = .context~package~loadPackage("As400Http.cls")~findClass("As400Web")~new(system, door)
  do n over .array~of("Telnet", "Ftp"); system~network~server = .context~package~loadPackage("As400"n".cls")~findClass("As400"n"Server")~new(system, door); end
::method order private                     /* it was taken: again at the next start */
  expose folder orders
  use strict arg line
  orders~append(line); s = .stream~new(folder"/orders"); s~open("write replace"); do l over orders; s~lineOut(l); end; s~close
::method account private
  expose cloud folder
  if cloud == .nil then cloud = .context~package~loadPackage("As400Cloud.cls")~findClass("As400IbmCloud")~new(folder"/cloud"); return cloud
::method servers                           /* everything that a wheel has to turn */
  expose system desks cloud twins
  out = .array~new; do s over .array~of(system)~union(twins~allItems); if s~isA(.As400Twin) then s = s~system; if s == .nil then iterate; net = s~network; do n over net~servers; out~append(net~server(n)); end; end; out~appendAll(desks~allItems); if cloud \== .nil then out~appendAll(cloud~servers); return out
::method systems
  expose system cloud twins
  out = .array~of(system); do t over twins~allItems; if t~system \== .nil then out~append(t~system); end; if cloud \== .nil then do g over cloud~guests~allItems; if g~system \== .nil then out~append(g~system); end; return out
::method turn                              /* -> how much was done */
  use strict arg seconds = 1
  all = self~servers; n = all[1]~class~turn(all, seconds); do s over self~systems; n += s~turn; end; do v over all; v~tick; end
  if n > 0 then do s over self~systems; s~checkpoint; end; return n
::method powerDown
  expose cloud desks twins
  do t over twins~allItems; t~stop; end; do d over desks~allItems; d~closeAll; end; if cloud \== .nil then cloud~powerDown
::method keep private
  expose folder cables stations
  s = .stream~new(folder"/cables"); s~open("write replace"); do n over stations~allIndexes~sort; s~lineOut("host" n stations[n]); end; do n over cables~allIndexes~sort; s~lineOut("plug" n cables[n]); end; s~close
::method do                                /* a line -> .Array of lines, or .nil: it is a command of the system */
  expose system switch stations classes cables desks cloud door twins folder
  use strict arg text
  parse var text w rest; w = w~lower; net = system~network
  select case w
    when "switch" then do; out = .array~new; do l over switch~cli(.array~of(rest)); out~appendAll(l~makeArray("0A"x)); end; end
    when "plug" then do; parse upper var rest line port medium .; if medium == "" then medium = "copper"; if \port~datatype("W") then return .array~of("plug LINE PORT [copper fibre]"); r = net~plug(line, switch~port(port), medium~lower); if r~left(1) \== "%" then do; cables[line] = port medium~lower; self~keep; end; out = .array~of(r); end
    when "unplug" then do; parse upper var rest line .; out = .array~of(net~unplug(line)); cables~remove(line); self~keep; end
    when "host" then do; parse upper var rest name address port .; if \port~datatype("W") then return .array~of("host NAME ADDRESS PORT"); n = stations~items + 1; h = classes["TESTHOST"]~new(name, "0200.0000."n~d2x(4), address, 0); r = net~cable(name)~connect(h~port, switch~port(port), "copper"); if r~left(1) \== "%" then do; stations[name] = address port; self~keep; end; out = .array~of(r); end
    when "ibmcloud", "edge" then if SysSearchPath("REXX_PATH", "Providers.cls") == "" then return .array~of("% There is no cloud: the folder src of oorexx_cloud_emulator (Muse) is not in REXX_PATH"); else if w == "ibmcloud" then do
      r = self~account~cli(text~strip); out = r~makeArray("0A"x); v = rest~translate~translate(" ", "-")
      if r~left(1) \== "%" & (v~pos("CREATE") > 0 | v~pos("RULE") > 0 | v~pos("ACTION") > 0 & v~pos("REBOOT") = 0) then self~order(text~strip)
    end
    else do
      parse var rest address port .; if \port~datatype("W") then return .array~of("edge ADDRESS PORT: where the cloud comes into the switch"); a = self~account; if a~edge \== .nil then return .array~of("% The edge is there:" a~edge~string)
      e = .context~package~loadPackage("As400Cloud.cls")~findClass("As400CloudEdge")~new("0200.0C0C.0001", address, a); r = net~cable("CLOUDEDGE")~connect(e, switch~port(port), "fibre"); if r~left(1) \== "%" then do; a~edge = e; self~order(text~strip); end; out = .array~of(r)
    end
    when "on" then do
      parse var rest name command; t = twins[name~upper]; if t \== .nil then do; if t~system == .nil then return .array~of("% System" t~name "is off"); o = t~do(command~strip); out = o~text~makeArray("0A"x); if \o~ok then out[1] = "%" out[1]; net~look; return out; end
      if cloud == .nil then return .array~of("% There is no instance" name); g = cloud~guests[name]; if g == .nil then return .array~of("% There is no instance" name); if g~system == .nil then return .array~of("% Instance" name "is stopped"); if command~strip == "" then return .array~of("on INSTANCE COMMAND")
      o = g~do(command~strip); out = o~text~makeArray("0A"x); if \o~ok then out[1] = "%" out[1]
    end
    when "twin" then do
      parse upper var rest name address port .; t = twins[name]
      select
        when wordPos(address, "ON OFF CRASH") > 0 & port == "" then do
          if t == .nil then return .array~of("% There is no system" name); if (address == "ON") \= (t~system == .nil) then return .array~of("% System" name "is" word("on off", 1 + (t~system == .nil)))
          if address == "ON" then do; t~start; self~equip(t~system); end; else if address == "OFF" then t~stop; else t~crash; out = .array~of("System" name "is" word("off on", 1 + (t~system \== .nil)))
        end
        when \port~datatype("W") then return .array~of("twin NAME ADDRESS PORT, and then: twin NAME on | off | crash; on NAME COMMAND")
        when t \== .nil then return .array~of("% There is a system" name)
        when name~length > 8 | name == system~name then return .array~of("% A name of 1 to 8 characters, and not the one of this system:" system~name)
        otherwise t = .As400Twin~new(name, address, switch~port(port), folder"/"name); t~start; self~equip(t~system); twins[name] = t; self~order(text~strip); out = .array~of("System" name "is on, at" address)
      end
    end
    when "desk" then do
      parse var rest name address port at to toPort gateway .; if \at~datatype("W") | \port~datatype("W") | \toPort~datatype("W") then return .array~of("desk NAME ADDRESS PORT HOSTPORT TO TOPORT [GATEWAY]: a station whose door is 127.0.0.1:HOSTPORT")
      if desks~hasIndex(name) then return .array~of("% There is a desk" name); w = .context~package~loadPackage("As400Desk.cls"); k = w~findClass("As400Station"); if gateway == "" & cloud \== .nil then if cloud~edge \== .nil then gateway = cloud~edge~ipAddress
      st = k~new(name~upper, "0200.0000.DE"d2x(desks~items + 1, 2), address, gateway); r = net~cable(name)~connect(st, switch~port(port), "copper"); if r~left(1) == "%" then return .array~of(r)
      d = w~findClass("As400Desk")~new(system, st, at, to, toPort); why = d~open("127.0.0.1"); if why \== "" then return .array~of("% Desk" name":" why); desks[name] = d; out = .array~of("Desk" d~string)
    end
    when "seen" then do; if cloud == .nil then return .array~of("% There is no cloud"); if cloud~edge == .nil then return .array~of("% There is no edge"); out = cloud~edge~seen~copy; end
    when "password" then out = .array~of("The password of this run, for every user of" system~name":" door~text)
    when "run" then do; do forever; ignore = self~turn; end; end
    otherwise return .nil
  end
  net~look; return out

/* a second system of this platform at the switch.  Its console is the lab: on NAME COMMAND */
::class As400Twin public inherit As400Module
::attribute name get
::attribute system get                     /* .nil while it is off */
::method init
  expose name address port folder system
  use strict arg name, address, port, folder
  system = .nil
::method start
  expose name address port folder system console
  new = \SysIsFileDirectory(folder"/QSYS.LIB"); system = .As400Twin~systemClass~new(folder, name); ignore = system~cluster; net = system~network; net~atHost = .false; console = system~newJob("CONSOLE", "QSECOFR"); q = "'"; line = "LN"name
  if new then do c over .array~of("CRTLINETH" line, "ADDTCPIFC" q || address || q line "'255.255.255.0'"); self~must(c); end
  r = net~plug(line, port, "copper"); if r~left(1) == "%" then call as400Escape "ALC0089", r
  if new then do; self~must("VRYCFG" line "*LIN *ON"); self~must("STRTCPIFC" q || address || q); end; system~checkpoint
::method systemClass class
  return .context~package~loadPackage("As400System.cls")~findClass("As400System")
::method must private
  expose console
  use strict arg c
  o = console~do(c); if \o~ok then call as400Escape "ALC0089", c":" o~text
::method do
  expose system console
  use strict arg command
  o = console~do(command); if console~queueWait \== .nil then o = system~settle(console); system~checkpoint; return o
::method stop                              /* it can still say that it goes */
  expose system name
  if system == .nil then return; system~powerDown; ignore = system~network~unplug("LN"name); system = .nil
::method crash                             /* it cannot: the current is gone, and what was only in memory with it */
  expose system name
  ignore = system~network~unplug("LN"name); .context~package~loadPackage("As400PowerHa.cls")~findClass("As400Interconnect")~leave(system); system = .nil
