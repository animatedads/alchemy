/* As400Wire.cls - an Ethernet line that is plugged into a switch of the laboratory, and not into the network of the host.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The switch, its cables and the contract for neighbours (ADAPTER.md): oorexx_cisco_switch (Muse).
 * This object is the neighbour of that contract, and a carrier for As400Network.  It knows nothing of the inside of a switch: what is at
 * the other end of its cable may be a port, a router or another station.  Its frames have no VLAN tag; the port says which VLAN they are in.
 * On such a network there are frames with words, and no TCP: nobody signs on over it. */
::requires "As400Core.cls"

::class As400Wire public inherit As400Module
::constant ALL "FFFF.FFFF.FFFF"
::attribute name get
::attribute macAddress get
::attribute variedOff get
::attribute connector get
::attribute was                            /* the link as it was last seen */
::attribute counts get                     /* .Directory: IN OUT DROPPED */
::method init
  expose name macAddress variedOff connector addresses known heard counts systemName
  use strict arg line, systemName
  name = line; connector = .nil; variedOff = .true; addresses = .array~new; known = .directory~new; heard = .array~new; self~was = "varied-off"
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
  expose macAddress variedOff addresses known heard counts name
  use strict arg f
  if variedOff then do; counts["DROPPED"] += 1; return "DROP endpoint-varied-off" name; end
  to = f["dstMac"]~upper~translate(".", ":"); if to \== self~ALL & to \== macAddress & to~changeStr(".", "") \== "FFFFFFFFFFFF" then do; counts["DROPPED"] += 1; return "FILTERED not-addressed" name to; end
  counts["IN"] += 1; heard~append(f); if heard~items > 100 then heard~delete(1)
  if f["srcIp"] \== "" & f["proto"] == "arp" then known[f["srcIp"]] = f["srcMac"]~upper
  out = "QUEUED" name "depth" heard~items f["proto"] f["payload"]; if \addresses~hasItem(f["dstIp"]) then return out
  me = f["dstIp"]; answer = ""
  select
    when f["proto"] == "arp" & f["payload"]~abbrev("arp-request:") then answer = "arp-reply:"me":"macAddress
    when f["proto"] == "icmp" & f["payload"] == "echo-request" then answer = "echo-reply"
    when f["proto"] == "tcp" & f["payload"] == "tcp-syn" then answer = "tcp-rst"                 /* nobody listens here: the servers are at the host */
    otherwise return out
  end
  return out "reply" self~send(f["srcMac"], f["proto"], me, f["srcIp"], answer, f["dstPort"])
/* ---- what the platform does with it ---- */
::method vary
  expose variedOff connector macAddress addresses name
  use strict arg on
  if on \== variedOff then return; variedOff = \on; if variedOff then addresses~empty; if connector == .nil then return
  p = connector~peerOfEnd(self); if p == .nil then return; if p~kind \== "switch-port" then return
  if variedOff then p~switch~forgetMac(macAddress); p~switch~noteTopologyChange(word("vary-on vary-off", 1 + variedOff) name)
::method open                              /* an address: "" or why not */
  expose addresses
  use strict arg address
  if self~linkState \== "connected" then return "there is no link"
  if self~hears("arp-reply:"address":", self~ALL, "arp", "", address, "arp-request:"address) \== .nil then return "another station has the address" address
  addresses~append(address); ignore = self~send(self~ALL, "arp", address, address, "gratuitous-arp"); return ""
::method close
  expose addresses
  use strict arg address
  addresses~removeItem(address); return ""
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
  use strict arg to, proto, from, address, payload, port = 0
  if variedOff then return "% VRYCFG *OFF" name; if connector == .nil then return "% No connector attached to" name
  counts["OUT"] += 1; r = connector~deliverFromEnd(self, macAddress, to, 0, proto, from, address, port, 64, payload)
  c = connector~class; if \c~hasMethod("ALLCONNECTORS") then return r                              /* a copper cable takes ticks: let them go by, but not for ever */
  do 64; w = 0; do x over c~allConnectors; if x~pendingCount > 0 then do; w = 1; ignore = x~advanceTick; end; end; if w = 0 then leave; end
  return r

/* a switch and some stations beside a system, for as400.rex: its configuration and the cables stay in FOLDER/lab */
::class As400Lab public inherit As400Module
::attribute switch get
::method init
  expose system folder switch stations classes cables
  use strict arg system, folder
  p = .context~package~loadPackage("NetworkDevices.cls"); classes = .directory~new; do n over .array~of("CiscoSwitch", "TestHost"); classes[n~upper] = p~findClass(n); end
  stations = .directory~new; cables = .directory~new; folder = folder"/lab"; if \SysIsFileDirectory(folder) then call SysMkDir folder
  switch = classes["CISCOSWITCH"]~new; f = folder"/switch.cfg"; if SysIsFile(f) then ignore = switch~reload(f); else do; switch~setStartupFile(f); ignore = switch~cli(.array~of("enable", "configure terminal", "hostname SWLAB", "end")); end
  if SysIsFile(folder"/cables") then do; s = .stream~new(folder"/cables"); all = s~arrayIn; s~close; do l over all; ignore = self~do(l); end; end
::method keep private
  expose folder cables stations
  s = .stream~new(folder"/cables"); s~open("write replace"); do n over stations~allIndexes~sort; s~lineOut("host" n stations[n]); end; do n over cables~allIndexes~sort; s~lineOut("plug" n cables[n]); end; s~close
::method do                                /* a line -> .Array of lines, or .nil: it is a command of the system */
  expose system switch stations classes cables
  use strict arg text
  parse var text w rest; w = w~lower; net = system~network
  select case w
    when "switch" then do; out = .array~new; do l over switch~cli(.array~of(rest)); out~appendAll(l~makeArray("0A"x)); end; end
    when "plug" then do; parse upper var rest line port medium .; if medium == "" then medium = "copper"; if \port~datatype("W") then return .array~of("plug LINE PORT [copper fibre]"); r = net~plug(line, switch~port(port), medium~lower); if r~left(1) \== "%" then do; cables[line] = port medium~lower; self~keep; end; out = .array~of(r); end
    when "unplug" then do; parse upper var rest line .; out = .array~of(net~unplug(line)); cables~remove(line); self~keep; end
    when "host" then do; parse upper var rest name address port .; if \port~datatype("W") then return .array~of("host NAME ADDRESS PORT"); n = stations~items + 1; h = classes["TESTHOST"]~new(name, "0200.0000."n~d2x(4), address, 0); r = net~cable(name)~connect(h~port, switch~port(port), "copper"); if r~left(1) \== "%" then do; stations[name] = address port; self~keep; end; out = .array~of(r); end
    otherwise return .nil
  end
  net~look; return out
