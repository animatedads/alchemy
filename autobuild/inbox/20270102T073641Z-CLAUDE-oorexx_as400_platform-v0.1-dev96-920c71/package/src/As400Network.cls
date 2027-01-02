/* As400Network.cls - lines, controllers and devices; interfaces, routes and names of hosts; servers.
 * Architecture: Tom Dyer; design paper and screen layout drawn by Gemini.  Code: Claude (Opus 5.6).
 * A line, a controller and a device are objects in QSYS.  Interfaces, routes and host names are records of three files in
 * QUSRSYS, so SQL reads them.  What is ACTIVE is not in a file: it is found out.  An interface is active when the host let us
 * bind to its address; a server when it listens.  Nothing here says ACTIVE because somebody typed it.
 * Programs see lines, interfaces and servers, never a socket.  What is under a line is a carrier:
 *   *ELAN and *LOOPBACK: TCP/IP of the host.  An *ELAN line that is plugged into a switch: As400Wire.   *XTP: an object of the host with open(name) and close(name).
 * An address of XTP is that of a service, not of a machine (Tom Dyer): an interface on such a line has the service's name. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400WorkList.cls"
::requires "As400Wire.cls"
::requires "socket.cls"

/* what is varied on and off */
::class As400Configuration public subclass As400Object
::attribute status                         /* VARIED OFF, ACTIVE, FAILED: as it is now, not kept */
::attribute online                         /* vary it on at the start? */
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~status = "VARIED OFF"; self~online = .true
::method describe
  out = self~describe:super; out~append("Status . . . :" self~status "   at the start" word("off on", 1 + self~online))
  return out
::method state
  d = self~state:super; d["ONLINE"] = self~online
  return d
::method restore
  use strict arg d
  self~online = d["ONLINE"]; self~restore:super(d)

::class As400LineDescription public subclass As400Configuration      /* attribute: ELAN or XTP */
::constant TYPE "*LIND"
::attribute wire                           /* As400Wire when it is plugged into a switch, or .nil */
::method init
  use strict arg name, text = ""
  self~wire = .nil; self~init:super(name, text)
::method status                            /* RCYPND: varied on, and the link is gone; it goes on by itself when the link is back */
  s = self~status:super; if self~wire == .nil | s \== "ACTIVE" then return s
  if self~wire~linkState == "connected" then return s; return "RCYPND"
::method describe
  out = self~describe:super; w = self~wire; if w == .nil then return out
  out~append("Adapter  . . :" w~macAddress "  frames in" w~counts["IN"] "out" w~counts["OUT"] "dropped" w~counts["DROPPED"]); t = "no cable"
  if w~connector \== .nil then do; p = w~connector~peerOfEnd(w); if p \== .nil then t = w~connector~medium "to" p~displayName; end; out~append("Plugged into :" t); return out

::class As400ControllerDescription public subclass As400Configuration
::constant TYPE "*CTLD"

::class As400DeviceDescription public subclass As400Configuration
::constant TYPE "*DEVD"
::attribute controller
::attribute jobName                        /* of the job that has it now, or "" */
::method init
  use strict arg name, text = "", controller = ""
  self~init:super(name, text); self~controller = controller; self~jobName = ""; self~attribute = "DSPVRT"
::method describe
  out = self~describe:super; out~append("Controller . :" self~controller "   job" self~jobName)
  return out
::method state
  d = self~state:super; d["CONTROLLER"] = self~controller
  return d
::method restore
  use strict arg d
  self~controller = d["CONTROLLER"]; self~restore:super(d)

/* TCP/IP of the host */
::class As400TcpCarrier public inherit As400Module
::method open                              /* may we have this address?  "" or why not */
  use strict arg address
  s = .Socket~new; if s~bind(.InetAddress~new(address, 0)) \== 0 then do; why = s~errno; s~close; return "the host does not have the address" address "("why")"; end
  s~close; return ""
::method close
  use strict arg address
  return ""

::class As400Network public inherit As400Module
/* servers of the host (As400Server): *TELNET and *FTP */
::method "SERVER="
  expose servers
  use strict arg s
  servers[s~SERVES] = s
::method server
  expose servers
  use strict arg name = "*TELNET"
  return servers[name]
::method servers
  expose servers
  return servers~allIndexes~sort
::attribute atHost                         /* .false: in a laboratory; its servers are at no address of the host */
::attribute reach                          /* *LOOPBACK, or *ANY: where the server may listen.  Telnet is not secret, so *ANY is for the host to choose */
::attribute web                            /* As400Web: the instances of the HTTP server, or .nil */
::attribute wanted get                     /* .Set of the servers that are started */
::constant VIRTUAL "QPACTL01"
::method init
  expose system active carriers wanted quiet servers upSince kept
  use strict arg system
  kept = .directory~new; numeric digits 20; upSince = time("F"); numeric digits 9; active = .directory~new; carriers = .directory~new; carriers["ELAN"] = .As400TcpCarrier~new; servers = .directory~new; self~web = .nil; self~reach = "*LOOPBACK"; self~atHost = .true; wanted = .set~new; quiet = .false
  if self~table("QATOCIFC") == .nil then do                                                  /* the first use */
    self~make("QATOCIFC", "Interfaces", "NETIFC", .array~of("ADDRESS 40", "NAME 12", "LINE 10", "MASK 15", "AUTOSTART 4", "TEXT 50"), "ADDRESS")
    self~make("QATOCRTE", "Routes", "NETRTE", .array~of("DEST 15", "MASK 15", "NEXTHOP 15"), "DEST MASK")
    self~make("QATOCHOST", "Host names", "NETHST", .array~of("HOST 64", "ADDRESS 40"), "HOST")
    if self~interfaces~items = 0 then self~table("QATOCIFC")~add(.array~of(.array~of("127.0.0.1", "LOOPBACK", "*LOOPBACK", "255.0.0.0", "*YES", "Local loopback")))
  end
  if system~qsys~find(self~VIRTUAL, "*CTLD") == .nil then do; c = .As400ControllerDescription~new(self~VIRTUAL, "Virtual workstations"); c~attribute = "VWS"; system~qsys~add(c); end
::method begin                             /* the start: what is to be on is varied on.  Only what fails is told */
  expose system quiet
  quiet = .true
  do o over self~configured; if o~online then if \o~isA(.As400LineDescription) then o~status = "ACTIVE"; end
  do o over system~qsys~objects("*LIND"); if o~online then ignore = self~vary(o, .true); end
  do r over self~interfaces; if r[5] == "*YES" then ignore = self~start(r); end
  quiet = .false
::method end
  do n over self~servers; self~server(n)~closeAll; end
::method carrier                           /* the host gives one: carrier("XTP", object) */
  expose carriers
  use strict arg type, object
  carriers[type~upper] = object
/* ---- the files ---- */
::method table
  expose system
  use strict arg name
  return system~library("QUSRSYS")~find(name, "*FILE")
::method rows                              /* of one of these files; read again only when something was changed in its library */
  expose kept
  use strict arg name
  f = self~table(name); d = f~library~database; k = kept[name]; if k \== .nil then if k[1] == f & k[2] == d & k[3] = d~changes then return k[4]~copy
  r = f~rows; kept[name] = .array~of(f, d, d~changes, r); return r~copy
::method make
  expose system
  use strict arg name, text, format, fields, keys
  d = .array~of("     A" || copies(" ", 38) || "UNIQUE", "     A          R" format)
  do f over fields; d~append(ddsLine(" ", f~word(1), f~word(2), "A", "")); end
  do k over keys~makeArray(" "); d~append("     A          K" k); end
  f = .As400PhysicalFile~fromDds(name, d, text); f~public = "*USE"; system~library("QUSRSYS")~add(f); f~createTable(.true)
::method interfaces
  return self~rows("QATOCIFC")
::method interface                         /* by address or by name; or TCP1B12 */
  use strict arg what
  do r over self~interfaces; if r[1]~caselessEquals(what) | r[2] == what~upper then return r; end
  call as400Escape "ALC0020", "There is no interface" what"."
::method put                               /* a record into a file, instead of the one with the same first n values */
  use strict arg name, record, keys = 1
  f = self~table(name); e = f~entries; changes = .array~new; added = .array~of(record)
  do i over e~allIndexes; same = .true; do k = 1 to keys; same = same & e[i][1][k] == record[k]; end; if same then changes[i] = "D"; end
  f~library~database~commit(f~apply(e, changes, added)); f~touched
::method take                              /* a record out of it; .false when it is not there */
  use strict arg name, values
  f = self~table(name); e = f~entries; changes = .array~new
  do i over e~allIndexes; same = .true; do k over values~allIndexes; same = same & e[i][1][k] == values[k]; end; if same then changes[i] = "D"; end
  if changes~items > 0 then do; f~library~database~commit(f~apply(e, changes, .array~new)); f~touched; end
  return changes~items > 0
/* ---- on and off ---- */
::method configured
  expose system
  out = .array~new; do t over .array~of("*LIND", "*CTLD", "*DEVD"); out~appendAll(system~qsys~objects(t)); end
  return out
::method vary                              /* "" or why not */
  expose system carriers
  use strict arg o, on
  if on then do
    if o~status == "ACTIVE" then return ""
    if o~isA(.As400LineDescription) then if carriers[o~attribute] == .nil then do; o~status = "FAILED"; return self~say("Line" o~name "failed: the host gave no carrier for *"o~attribute"."); end
    if o~isA(.As400LineDescription) then if o~wire \== .nil then o~wire~vary(.true)
    o~status = "ACTIVE"; ignore = self~say(o~type o~name "is varied on.")
    if o~isA(.As400LineDescription) then if o~wire \== .nil then do; o~wire~was = o~wire~linkState; if o~wire~was \== "connected" then ignore = self~say("Line" o~name "has no link."); end
    if o~isA(.As400LineDescription) then do r over self~interfaces; if r[3] == o~name & r[5] == "*YES" then ignore = self~start(r); end
    if o~isA(.As400LineDescription) then if o~status == "ACTIVE" then self~tell("linkUp", o)
    return ""
  end
  if o~status == "VARIED OFF" then return ""
  select                                   /* what is over it goes first */
    when o~isA(.As400LineDescription) then do r over self~interfaces; if r[3] == o~name then self~stop(r); end
    when o~isA(.As400ControllerDescription) then do d over system~qsys~objects("*DEVD"); if d~controller == o~name then ignore = self~vary(d, .false); end
    otherwise if self~server \== .nil then do p over self~server~peers~copy; if p~device == o~name then self~server~drop(p, "device" o~name "is varied off"); end
  end
  if o~isA(.As400LineDescription) then if o~wire \== .nil then do; o~wire~vary(.false); o~wire~was = "varied-off"; end
  o~status = "VARIED OFF"; ignore = self~say(o~type o~name "is varied off."); if o~isA(.As400LineDescription) then self~tell("linkDown", o)
  return ""
/* ---- a laboratory: a line goes to a port of a switch ---- */
::method cable                             /* a new one */
  return .context~package~loadPackage("CiscoSwitch.cls")~findClass("NetworkConnector")~new(arg(1)~lower"-drop")
::method plug                              /* what the cable says; with % in front it is a refusal.  end: a port of a switch, or another station */
  expose system
  use strict arg line, end, medium = "copper"
  l = system~qsys~find(line, "*LIND"); if l == .nil then return "% There is no line" line; if l~attribute \== "ELAN" then return "% Line" l~name "is no Ethernet line"
  if end == .nil then return "% There is no such port"
  if l~wire == .nil then do; do r over self~interfaces; if r[3] == l~name then self~stop(r); end; on = l~status == "ACTIVE"; l~wire = .As400Wire~new(l~name, system~name); if on then l~wire~vary(.true); end
  t = self~cable(l~name)~connect(l~wire, end, medium); if t~left(1) == "%" then return t
  self~look; if l~status == "ACTIVE" then do r over self~interfaces; if r[3] == l~name & r[5] == "*YES" then ignore = self~start(r); end; return t
/* ---- a word without a connection: UDP ---- */
::method upTicks                           /* hundredths of a second since the start */
  expose upSince
  numeric digits 20; return (time("F") - upSince) % 10000 // 4294967296
::method tell private                      /* the SNMP agent sends it to the managers, when it runs */
  expose wanted
  use strict arg kind, line
  if wanted~hasIndex("*SNMP") then self~server("*SNMP")~trap(kind, line~name)
::method wayTo private                     /* .Array(interface, next hop), or .nil */
  use strict arg address
  r = self~interfaceFor(address); if r \== .nil then return .array~of(r, address); way = self~routeTo(address); if way == .nil then return .nil; r = self~interfaceFor(way[3]); if r == .nil then return .nil; return .array~of(r, way[3])
::method sourceFor                         /* the address that this system has on the way there */
  use strict arg address
  w = self~wayTo(address); if w == .nil then return "127.0.0.1"; return w[1][1]
::method datagram                          /* "" or why it did not go.  Nobody hears whether it arrived */
  expose system
  use strict arg address, port, bytes
  w = self~wayTo(address); if w \== .nil then do; l = system~qsys~find(w[1][3], "*LIND"); if l~wire \== .nil then do; mac = l~wire~macFor(w[1][1], w[2]); if mac == "" then return "nobody answers for" w[2]; ignore = l~wire~stackOf(w[1][1])~throw(mac, address, port, bytes, 161); return ""; end; end
  if \self~atHost then return "there is no way to" address; if address~left(4) \== "127." & self~reach \== "*ANY" then return "the host allows the loopback only"
  s = .Socket~new("AF_INET", "SOCK_DGRAM"); to. = .InetAddress~new(address, port)~makeStem; n = SockSendTo(s~string, bytes, "to.!"); s~close; if n < 0 then return "the host did not send it"; return ""
::method beat                              /* TCP on the lines of the laboratory */
  expose system
  do l over system~qsys~objects("*LIND"); if l~wire \== .nil then l~wire~beat; end
::method unplug
  expose system
  use strict arg line
  l = system~qsys~find(line, "*LIND"); if l == .nil then return "% There is no line" line; if l~wire == .nil then return "% Line" l~name "is not plugged in"; if l~wire~connector == .nil then return "% Line" l~name "is not plugged in"
  t = l~wire~connector~disconnect; self~look; return t
::method look                              /* has a link gone or come back?  The operator hears of it */
  expose system
  do l over system~qsys~objects("*LIND"); if l~wire == .nil then iterate; now = l~wire~linkState; if now == l~wire~was then iterate
    was = l~wire~was; l~wire~was = now; if wordPos("varied-off", was now) > 0 then iterate
    if now == "connected" then do; l~wire~announce; ignore = self~say("Line" l~name "has its link again."); do r over self~interfaces; if r[3] == l~name & r[5] == "*YES" & self~statusOf(r[1]) \== "ACTIVE" then ignore = self~start(r); end; self~tell("linkUp", l); end
    else do; ignore = self~say("Line" l~name "has lost its link."); self~tell("linkDown", l); end; end
::method ping                              /* .Array of way and "" or why there is no answer */
  expose system
  use strict arg address
  do r over self~interfaces; if r[1] == address then do; if self~statusOf(address) == "ACTIVE" then return .array~of("this system", ""); return .array~of("this system", "interface" address "is" self~statusOf(address)~lower); end; end
  if address~left(4) == "127." then return .array~of("this system", ""); hop = address; r = self~interfaceFor(hop)
  if r == .nil then do; way = self~routeTo(address); if way \== .nil then do; hop = way[3]; r = self~interfaceFor(hop); end; end
  if r == .nil then return .array~of("no way", "no active interface is in the network of" hop)
  l = system~qsys~find(r[3], "*LIND"); if l~wire == .nil then return .array~of("line" l~name, "*HOST")
  t = "line" l~name; if hop \== address then t = t "and" hop; return .array~of(t, l~wire~ping(r[1], address, hop))
::method interfaceFor                      /* an active one in the same network */
  use strict arg address
  a = as400Address(address); do r over self~interfaces; if r[3] == "*LOOPBACK" | r[4] == "" then iterate; if self~statusOf(r[1]) \== "ACTIVE" then iterate
    m = as400Address(r[4]); if a~bitAnd(m) == as400Address(r[1])~bitAnd(m) then return r; end; return .nil
::method statusOf                          /* ACTIVE, INACTIVE, FAILED or RCYPND */
  expose active system
  use strict arg address
  s = active[address~upper]; if s == .nil then return "INACTIVE"
  if s == "ACTIVE" then do r over self~interfaces; if r[1]~upper \== address~upper | r[3] == "*LOOPBACK" then iterate; l = system~qsys~find(r[3], "*LIND"); if l \== .nil then if l~status == "RCYPND" then return "RCYPND"; end
  return s
::method start                             /* an interface: "" or why not */
  expose system active carriers wanted
  use strict arg r
  if self~statusOf(r[1]) == "ACTIVE" then return ""
  type = "ELAN"; wire = .nil
  if r[3] \== "*LOOPBACK" then do
    l = system~qsys~find(r[3], "*LIND"); why = ""
    if l == .nil then why = "there is no line" r[3]; else if l~status \== "ACTIVE" then why = "line" l~name "is" l~status~lower
    if why \== "" then do; active[r[1]~upper] = "FAILED"; return self~say("Interface" r[1] "did not start:" why".", "TCP1B05"); end
    type = l~attribute; wire = l~wire
  end
  if wire == .nil then why = carriers[type]~open(r[1]); else why = wire~open(r[1])
  if why \== "" then do; active[r[1]~upper] = "FAILED"; return self~say("Interface" r[1] "did not start:" why".", "TCP1B05"); end
  active[r[1]~upper] = "ACTIVE"; ignore = self~say("Interface" r[1] "is started.", "TCP1B01")
  do n over wanted; ignore = self~listen(self~server(n), r); end
  return ""
::method stop
  expose system active carriers wanted
  use strict arg r
  if active[r[1]~upper] \== "ACTIVE" then do; active~remove(r[1]~upper); return; end
  do n over self~servers; self~server(n)~close(r[1]); end
  type = "ELAN"; wire = .nil; if r[3] \== "*LOOPBACK" then do; l = system~qsys~find(r[3], "*LIND"); if l \== .nil then do; type = l~attribute; wire = l~wire; end; end
  if wire == .nil then ignore = carriers[type]~close(r[1]); else ignore = wire~close(r[1]); active~remove(r[1]~upper); ignore = self~say("Interface" r[1] "is ended.", "TCP1B02")
/* ---- the servers: each listens at every active interface where it may ---- */
::method startServer                       /* -> .Array of lines */
  expose wanted
  use strict arg name
  v = self~server(name); if v == .nil then call as400Escape "ALC0021", "Nobody here serves" name": rexx as400.rex FOLDER serve."
  wanted~put(name); out = .array~new; n = 0
  do r over self~interfaces
    if self~statusOf(r[1]) \== "ACTIVE" then iterate
    why = self~listen(v, r); if why == "" then do; n += 1; out~append(v~NAME "listens at" r[1]":"v~portAt(r[1])"."); end; else out~append(why)
  end
  if n > 0 & v~hasMethod("STARTED") then v~started
  if n = 0 then do; wanted~remove(name); call as400Escape "ALC0021", v~NAME "did not start:" out~makeString("L", " "); end
  return out
::method listen private
  expose system
  use strict arg v, r
  if \self~atHost then if r[3] == "*LOOPBACK" then return v~NAME "not at" r[1]": this system is in a laboratory."
  if r[3] \== "*LOOPBACK" then do
    l = system~qsys~find(r[3], "*LIND"); if l \== .nil then if l~attribute == "XTP" then return v~NAME "not at" r[1]": the XTP daemon hands its sessions to the loopback."
    if l \== .nil then if l~wire \== .nil then do; why = v~open(r[1], l~wire); if why == "" then return ""; return self~say(v~NAME "does not listen at" r[1]":" why"."); end
    if self~reach \== "*ANY" then return v~NAME "not at" r[1]": it can be read on the way, and the host allows the loopback only."
  end
  why = v~open(r[1]); if why == "" then return ""
  return self~say(v~NAME "does not listen at" r[1]":" why".")
::method stopServer
  expose wanted
  use strict arg name
  if \wanted~hasIndex(name) then call as400Escape "ALC0021", "The server" name "is not started."
  wanted~remove(name); self~server(name)~closeAll
::method serving
  expose wanted
  use strict arg name = "*TELNET"
  if \wanted~hasIndex(name) then return .false
  return self~server(name)~places~items > 0
/* a virtual device for a new terminal: the first free one, or a new one */
::method deviceFor
  expose system
  use strict arg taken                     /* .Set of names in use */
  c = system~qsys~find(self~VIRTUAL, "*CTLD"); if c == .nil then return .nil; if c~status \== "ACTIVE" then return .nil
  do i = 1 to 9999
    n = "QPADEV"i~right(4, "0"); if taken~hasIndex(n) then iterate
    d = system~qsys~find(n, "*DEVD"); if d == .nil then do; d = .As400DeviceDescription~new(n, "Virtual display", self~VIRTUAL); d~status = "ACTIVE"; system~qsys~add(d); end
    if d~status == "ACTIVE" then return d
  end
  return .nil
/* ---- names and ways ---- */
::method resolve                           /* a name of the host table -> its address, or .nil */
  use strict arg host
  do r over self~rows("QATOCHOST"); if r[1]~caselessEquals(host) then return r[2]; end
  return .nil
::method routeTo                           /* the route with the longest mask that fits, or .nil */
  use strict arg address
  best = .nil; most = -1; a = as400Address(address)
  do r over self~rows("QATOCRTE")
    m = as400Address(r[2]); if a~bitAnd(m) == as400Address(r[1]) & m~c2x~x2b~countStr("1") > most then do; best = r; most = m~c2x~x2b~countStr("1"); end
  end
  return best
::method say                               /* to the operator and the history; and back */
  expose system quiet
  use strict arg text, id = "", forAll = (text)      /* forAll: what the history log gets, which anybody may read */
  if quiet & id \== "TCP1B05" & text~pos("failed") = 0 then return text
  m = .As400Message~new("*INFO", id, text); m~from = "QSYS"; system~operatorQueue~send(m); system~record("QTCPIP", .As400Message~new("*INFO", id, forAll))
  if id \== "" then return id":" text
  return text

::routine as400Address public              /* 10.0.0.14 -> 4 bytes; or CPD0084 */
  use strict arg t
  out = ""; p = t~makeArray("."); ok = p~items = 4
  if ok then do x over p; if x~length > 3 | x~length = 0 | x~verify("0123456789") > 0 then do; ok = .false; leave; end; if x > 255 then do; ok = .false; leave; end; out = out || d2c(x); end
  if \ok then call as400Escape "CPD0084", "'"t"' is no address: four numbers from 0 to 255 with points."
  return out
::routine as400Mask public
  use strict arg t
  b = as400Address(t)~c2x~x2b; if b~strip("T", "0")~pos("0") > 0 then call as400Escape "CPD0084", "'"t"' is no subnet mask."
  return t
