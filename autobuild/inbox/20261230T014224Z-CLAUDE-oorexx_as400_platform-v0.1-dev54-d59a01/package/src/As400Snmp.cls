/* As400Snmp.cls - the SNMP agent of the platform: what a network manager may ask it, and the traps that it sends.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The bytes are SnmpWire.cls; the names of the commands are IBM's.
 * What is not known here is left out, and not answered with 0: no speed of a line, no octets, no load of a processor.
 * There is no enterprise number for this platform, so sysObjectID is 0.0; it does not say that it is a machine of IBM.
 * Everything can be read; sysContact, sysLocation, snmpEnableAuthenTraps and ifAdminStatus can be set, by a community with *WRITE. */
::requires "As400Core.cls"
::requires "As400Server.cls"
::requires "As400WorkList.cls"
::requires "SnmpWire.cls"

/* communities, attributes and trap managers: three files in QUSRSYS that nobody else may read */
::class As400SnmpSettings public inherit As400Module
::method init
  expose system
  use strict arg system
  net = system~network; if net~table("QASNMPCOM") \== .nil then return
  net~make("QASNMPCOM", "SNMP communities", "SNMPCOM", .array~of("COMMUNITY 64", "ADDRESSES 200", "ACCESS 8"), "COMMUNITY")
  net~make("QASNMPATR", "SNMP attributes", "SNMPATR", .array~of("NAME 10", "SETTING 255"), "NAME")
  net~make("QASNMPTRP", "SNMP trap managers", "SNMPTRP", .array~of("ADDRESS 15", "COMMUNITY 64"), "ADDRESS COMMUNITY")
  do n over .array~of("QASNMPCOM", "QASNMPATR", "QASNMPTRP"); net~table(n)~public = "*EXCLUDE"; end
::method communities
  expose system
  return system~network~rows("QASNMPCOM")
::method managers
  expose system
  return system~network~rows("QASNMPTRP")
::method "[]"
  expose system
  use strict arg name
  do r over system~network~rows("QASNMPATR"); if r[1] == name then return r[2]; end
  select case name; when "SYSD" then return "*SYSGEN"; when "SNDAUTTRP" then return "*YES"; when "OBJACC" then return "*READ"; otherwise return "*NONE"; end
::method "[]="
  expose system
  use strict arg value, name
  system~network~put("QASNMPATR", .array~of(name, value))

/* the MIB as it is now: OID -> SnmpValue.  It is made anew when it is older than a second */
::class As400SnmpView public inherit As400Module
::method init
  expose system server settings index madeAt
  use strict arg system, server, settings
  index = .directory~new; madeAt = 0
::method forget
  expose madeAt
  madeAt = 0
::method fresh private
  expose madeAt values keys names
  numeric digits 20; now = time("F"); if madeAt \= 0 & now - madeAt < 1000000 then return
  values = .directory~new; numeric digits 9; self~build; keys = .array~new; names = .directory~new; do o over values~allIndexes; k = .SnmpBer~sortKey(o); keys~append(k); names[k] = o; end; keys~sort; madeAt = now
::method get
  expose values
  use strict arg oid
  self~fresh; return values[oid]
::method next
  expose keys names
  use strict arg oid
  self~fresh; k = .SnmpBer~sortKey(oid); low = 1; high = keys~items + 1; do while low < high; m = (low + high) % 2; if keys[m] >> k then high = m; else low = m + 1; end
  if low > keys~items then return .nil; return names[keys[low]]
::method knows                             /* the object, without its instance: a column has one with another index */
  expose values
  use strict arg oid
  self~fresh; do o over self~objects; if (oid".")~abbrev(o".") then return .true; end; return .false
::method objects private
  t = "1.3.6.1.2.1."; out = .array~new; do i = 1 to 7; out~append(t"1."i); end; out~append(t"2.1"); do i = 1 to 22; out~append(t"2.2.1."i); end; do i over .array~of("4.1", "4.20.1.1", "4.20.1.2", "4.20.1.3", "6.9", "11.30", "25.1.1", "25.1.2", "25.1.5", "25.1.6"); out~append(t || i); end; return out
::method indexOf                           /* the number of an interface: the same as long as the agent runs */
  expose index
  use strict arg name
  if \index~hasIndex(name) then index[name] = index~items + 1; return index[name]
::method nameOf
  expose index
  use strict arg number
  do n over index~allIndexes; if index[n] = number then return n; end; return ""
::method p private
  expose values
  use strict arg oid, type, value
  values["1.3.6.1.2.1."oid] = .SnmpValue~new(type, value)
::method text private
  use strict arg value
  if value~left(1) == "*" then return ""; return value~translate(copies("?", 32), xrange("00"x, "1F"x))
::method build private
  expose system server settings
  net = system~network; q = system~qsys; ticks = server~ticks; c = server~wire~counts; d = settings["SYSD"]; if d == "*SYSGEN" then d = "AlchemyOS4" system~module_version", a clean-room AS/400 platform in ooRexx"
  self~p("1.1.0", "OCTETS", self~text(d)); self~p("1.2.0", "OID", "0.0"); self~p("1.3.0", "TIMETICKS", ticks); self~p("1.4.0", "OCTETS", self~text(settings["SYSCONTACT"])); self~p("1.5.0", "OCTETS", system~name); self~p("1.6.0", "OCTETS", self~text(settings["SYSLOC"])); self~p("1.7.0", "INTEGER", 72)
  /* interfaces */
  lines = .array~of(.nil); lines~appendAll(q~objects("*LIND")); self~p("2.1.0", "INTEGER", lines~items)
  do l over lines
    if l == .nil then do; n = "*LOOPBACK"; type = 24; admin = 1; oper = 2; do r over net~interfaces; if r[3] == n then if net~statusOf(r[1]) == "ACTIVE" then oper = 1; end; w = .nil; end
    else do; n = l~name; type = 6; if l~attribute == "XTP" then type = 1; admin = 1 + (l~status == "VARIED OFF"); oper = 1 + (l~status \== "ACTIVE"); w = l~wire; end
    i = self~indexOf(n); t = "2.2.1."; self~p(t"1."i, "INTEGER", i); self~p(t"2."i, "OCTETS", n~strip("L", "*")); self~p(t"3."i, "INTEGER", type); self~p(t"7."i, "INTEGER", admin); self~p(t"8."i, "INTEGER", oper)
    if l == .nil then self~p(t"6."i, "OCTETS", "")
    if w \== .nil then do; self~p(t"6."i, "OCTETS", w~macAddress~changeStr(".", "")~x2c); self~p(t"11."i, "COUNTER32", w~counts["IN"]); self~p(t"13."i, "COUNTER32", w~counts["DROPPED"]); self~p(t"17."i, "COUNTER32", w~counts["OUT"]); end
  end
  /* addresses and routes.  An address of XTP is a name, and has no place in this table */
  self~p("4.1.0", "INTEGER", 2)
  do r over net~interfaces; if r[4] == "" then iterate; if net~statusOf(r[1]) \== "ACTIVE" then iterate; self~p("4.20.1.1."r[1], "IPADDRESS", r[1]); self~p("4.20.1.2."r[1], "INTEGER", self~indexOf(r[3])); self~p("4.20.1.3."r[1], "IPADDRESS", r[4]); end
  do r over net~rows("QATOCRTE"); t = "4.21.1."; self~p(t"1."r[1], "IPADDRESS", r[1]); i = net~interfaceFor(r[3]); if i \== .nil then self~p(t"2."r[1], "INTEGER", self~indexOf(i[3])); self~p(t"7."r[1], "IPADDRESS", r[3]); self~p(t"8."r[1], "INTEGER", 4); self~p(t"9."r[1], "INTEGER", 2); self~p(t"11."r[1], "IPADDRESS", r[2]); end
  /* connections: 2 listens, 5 established */
  up = 0
  do k over net~servers; v = net~server(k)
    do a over v~places~allIndexes; if a~verify("0123456789.") > 0 then iterate; at = v~portAt(a)
      if v~SERVES == "*SNMP" then do; self~p("7.5.1.1."a"."at, "IPADDRESS", a); self~p("7.5.1.2."a"."at, "INTEGER", at); end; else self~connection(a, at, "0.0.0.0", 0, 2); end
    do x over v~peers; who = x~socket~getPeerName; if who == .nil then iterate; up += 1; self~connection(x~place, v~portAt(x~place), who~address, who~port, 5); end
  end
  self~p("6.9.0", "GAUGE32", up)
  /* the agent itself */
  self~p("11.1.0", "COUNTER32", c["IN"]); self~p("11.2.0", "COUNTER32", c["OUT"]); self~p("11.3.0", "COUNTER32", c["VERSIONS"]); self~p("11.4.0", "COUNTER32", c["NAMES"]); self~p("11.5.0", "COUNTER32", c["USES"]); self~p("11.6.0", "COUNTER32", c["PARSE"]); self~p("11.29.0", "COUNTER32", server~trapsSent); self~p("11.30.0", "INTEGER", 1 + (settings["SNDAUTTRP"] == "*NO"))
  /* the host resources: jobs (RFC 2790).  Their users are not told: anybody on the way can read this */
  self~p("25.1.1.0", "TIMETICKS", system~network~upTicks); d = date("S"); t = time("N"); self~p("25.1.2.0", "OCTETS", d2c(d~left(4), 2) || d2c(d~substr(5, 2)) || d2c(d~substr(7, 2)) || d2c(t~left(2)) || d2c(t~substr(4, 2)) || d2c(t~substr(7, 2)) || "00"x)
  n = 0; users = 0; t = "25.4.2.1."
  do j over system~jobs; if wordPos(j~status, "ACTIVE MSGW") = 0 then iterate; n += 1; if j~kind == "INTER" & j~sitter \== .nil then users += 1; i = j~number + 0; s = 2; if j~inquiry \== .nil | j~queueWait \== .nil | j~held then s = 3
    self~p(t"1."i, "INTEGER", i); self~p(t"2."i, "OCTETS", j~name); self~p(t"6."i, "INTEGER", 4); self~p(t"7."i, "INTEGER", s); end
  self~p("25.1.5.0", "GAUGE32", users); self~p("25.1.6.0", "GAUGE32", n)
::method connection private
  use strict arg a, at, far, to, state
  t = "6.13.1."; i = "."a"."at"."far"."to; self~p(t"1"i, "INTEGER", state); self~p(t"2"i, "IPADDRESS", a); self~p(t"3"i, "INTEGER", at); self~p(t"4"i, "IPADDRESS", far); self~p(t"5"i, "INTEGER", to)
/* -> "" or the name of the error; really: do it */
::method set
  expose system server settings
  use strict arg oid, value, really
  self~fresh; t = "1.3.6.1.2.1."; v = value~value
  select
    when oid == t"1.4.0" | oid == t"1.6.0" then do
      if value~type \== "OCTETS" then return "wrongType"; if v~length > 255 then return "wrongLength"; if v~verify(xrange("20"x, "7E"x)) > 0 | v~left(1) == "*" then return "wrongValue"
      if really then do; n = word("SYSCONTACT SYSLOC", 1 + (oid == t"1.6.0")); settings[n] = v; server~told(n "is set"); end
    end
    when oid == t"11.30.0" then do; if value~type \== "INTEGER" then return "wrongType"; if v \= 1 & v \= 2 then return "wrongValue"; if really then do; settings["SNDAUTTRP"] = word("*YES *NO", v); server~told("SNDAUTTRP is set to" word("*YES *NO", v)); end; end
    when oid~abbrev(t"2.2.1.7.") then do
      n = self~nameOf(oid~substr((t"2.2.1.7.")~length + 1)); if n == "" then return "noCreation"; if value~type \== "INTEGER" then return "wrongType"; if v \= 1 & v \= 2 then return "wrongValue"; if n == "*LOOPBACK" then return "inconsistentValue"
      l = system~qsys~find(n, "*LIND"); if l == .nil then return "noCreation"
      if really then do; server~told("line" n "is to be" word("up down", v)); if system~network~vary(l, v = 1) \== "" then do; self~forget; return "commitFailed"; end; end
    end
    otherwise if self~get(oid) == .nil then return "noCreation"; return "notWritable"
  end
  self~forget; return ""

::class As400SnmpServer public subclass As400Server
::constant NAME "SNMPD"
::constant SERVES "*SNMP"
::constant WIREPORT 161
::attribute wire get                       /* SnmpAgentWire */
::attribute view get
::attribute settings get
::attribute trapsSent get
::attribute trapPort                       /* 162; a test takes another */
::method init
  expose wire view settings began trapsSent quietUntil
  use strict arg system, port = 1161
  self~init:super(system, self, port); settings = .As400SnmpSettings~new(system); view = .As400SnmpView~new(system, self, settings); wire = .SnmpAgentWire~new(view, self); numeric digits 20; began = time("F"); trapsSent = 0; quietUntil = .directory~new; self~trapPort = 162
::method ticks
  expose began
  numeric digits 20; return (time("F") - began) % 10000 // 4294967296
::method open
  expose port
  use strict arg address, line = .nil
  if self~places~hasIndex(address) then return ""
  if line \== .nil then do; self~places[address] = line~stackOf(address)~ear(self~WIREPORT); return ""; end
  s = .Socket~new("AF_INET", "SOCK_DGRAM"); if s~bind(.InetAddress~new(address, self~port)) \== 0 then do; why = s~errno; s~close; return "port" self~port "cannot be had ("why")"; end
  self~places[address] = s; return ""
::method started
  self~trap("coldStart")
::method welcome                           /* questions are here; a flood of them waits for its turn */
  expose wire
  use strict arg listener, address
  if listener~hasMethod("HASNEWS") then do 20 while listener~hasNews; q = listener~take; a = wire~answer(q[1], q[2]); if a \== .nil then ignore = listener~give(a, q); end
  else do 20
    who = .InetAddress~new("0.0.0.0", 0); b = listener~recvFrom(4096, who); if b == .nil then return; a = wire~answer(b, who~address)
    if a \== .nil then do; to. = who~makeStem; ignore = SockSendTo(listener~string, a, "to.!"); end
    if listener~select(.array~of(listener), .array~new, .array~new, 0) < 1 then return
  end
/* ---- the door ---- */
::method rights
  expose settings
  use strict arg community, from
  do r over settings~communities
    if r[1] \== community~strip("T") then iterate; if r[2] \== "*ANY" & r[2]~wordPos(from) = 0 then return .nil
    a = r[3]; if a == "*SNMPATR" then a = settings["OBJACC"]; return a~substr(2)
  end
  return .nil
::method refused                           /* the name that was tried is not told; from one address once in a minute */
  expose quietUntil settings
  use strict arg community, from
  numeric digits 20; now = time("F"); if quietUntil[from] \== .nil then if quietUntil[from] > now then return; if quietUntil~items > 1000 then quietUntil~empty; quietUntil[from] = now + 60000000
  ignore = self~system~network~say(self~NAME": a question from" from "with a community that is not let in."); if settings["SNDAUTTRP"] == "*YES" then self~trap("authenticationFailure")
::method broken
  use strict arg o
  ignore = self~system~network~say(self~NAME": the agent failed:" as400Caught(o)~string~left(200)~strip)
::method told
  use strict arg text
  ignore = self~system~network~say(self~NAME":" text "by a manager.")
/* ---- traps: of version 1, without an answer; nobody knows whether they arrive ---- */
::method trap
  expose settings view trapsSent
  use strict arg kind, line = ""
  view~forget; k = wordPos(kind, "coldStart warmStart linkDown linkUp authenticationFailure") - 1; if settings~managers~items = 0 then return
  binds = .array~new; if line \== "" then do; i = view~indexOf(line); t = "1.3.6.1.2.1.2.2.1."; do c over .array~of(1, 2, 7, 8); v = view~get(t || c"."i); if v \== .nil then binds~append(.array~of(t || c"."i, v)); end; end
  net = self~system~network
  do r over settings~managers
    from = net~sourceFor(r[1]); m = .SnmpMessage~new("TRAP1", r[2], binds, 0, "1"); m~trap = .array~of("1.3.6.1.6.3.1.1.5", from, k, 0, self~ticks)
    why = net~datagram(r[1], self~trapPort, m~encode); if why == "" then trapsSent += 1; else ignore = net~say(self~NAME": no trap" kind "to" r[1]":" why".")
  end

/* ---- the commands ---- */
::class As400SnmpCommands public mixinclass Object
::method snmp private                      /* the settings, for who may */
  use strict arg job
  self~configures(job); ignore = self~system~network; return .As400SnmpSettings~new(self~system)
::method communityOf private
  use strict arg p
  c = p["COM"]; if c == "" | c~length > 64 then call as400Escape "ALC0091", "A community has 1 to 64 characters."; if p["ASCIICOM"] == "*NO" then call as400Escape "ALC0091", "ASCIICOM(*NO) is not here: a name is compared as ASCII."; return c
::method addressesOf private
  use strict arg text
  t = text~changeStr("'", " ")~space; if t~upper == "*ANY" then return "*ANY"; do a over t~makeArray(" "); ignore = as400Address(a); end; if t == "" | t~length > 200 then call as400Escape "ALC0091", "INTNETADR has *ANY, or 1 to 12 addresses."; return t
::method do_addcomsnmp
  use strict arg job, p
  s = self~snmp(job); c = self~communityOf(p); do r over s~communities; if r[1] == c then call as400Escape "ALC0091", "That community is there; CHGCOMSNMP changes it."; end
  self~system~network~put("QASNMPCOM", .array~of(c, self~addressesOf(p["INTNETADR"]), p["OBJACC"])); job~complete("The community is added.")
::method do_chgcomsnmp
  use strict arg job, p
  s = self~snmp(job); c = self~communityOf(p); do r over s~communities
    if r[1] \== c then iterate; r = r~copy; if p["INTNETADR"] \== "*SAME" then r[2] = self~addressesOf(p["INTNETADR"]); if p["OBJACC"] \== "*SAME" then r[3] = p["OBJACC"]; self~system~network~put("QASNMPCOM", r); job~complete("The community is changed."); return
  end
  call as400Escape "ALC0091", "There is no such community."
::method do_rmvcomsnmp
  use strict arg job, p
  ignore = self~snmp(job); if \self~system~network~take("QASNMPCOM", .array~of(self~communityOf(p))) then call as400Escape "ALC0091", "There is no such community."; job~complete("The community is removed.")
::method do_chgsnmpa
  use strict arg job, p
  s = self~snmp(job); net = self~system~network; new = .nil
  if p["TRPMGR"] \== "*SAME" then do; new = .array~new; if p["TRPMGR"]~upper \== "*NONE" then do m over self~groups(p["TRPMGR"]); if m~items \= 3 then call as400Escape "ALC0091", "A trap manager is ('address' 'mask' 'community'), as in TRPMGR(('10.0.0.5' '255.255.255.255' 'NAME'))."
    ignore = as400Address(m[1]); if m[2] \== "255.255.255.255" & m[2] \== "32" then call as400Escape "ALC0091", "The mask of a trap manager is '255.255.255.255' here: one machine."; if m[3] == "" | m[3]~length > 64 then call as400Escape "ALC0091", "A community has 1 to 64 characters."; new~append(.array~of(m[1], m[3])); end; end
  do k over .array~of("SYSD", "SYSCONTACT", "SYSLOC"); if p[k]~length > 255 then call as400Escape "ALC0091", k "has 255 characters at most."; end
  n = 0; do k over .array~of("SYSD", "SYSCONTACT", "SYSLOC", "SNDAUTTRP", "OBJACC"); if p[k] == "*SAME" then iterate; s[k] = p[k]; n += 1; end
  if new \== .nil then do; n += 1; do r over s~managers; ignore = net~take("QASNMPTRP", .array~of(r[1], r[2])); end; do r over new; net~put("QASNMPTRP", r, 2); end; end
  v = net~server("*SNMP"); if v \== .nil then v~view~forget; job~complete(n "attribute(s) of SNMP" word("are is", 1 + (n = 1)) "changed.")
::method groups private                    /* ('a' 'b' 'c') ('d' ..) -> .Array of .Array; blanks inside quotes stay */
  use strict arg text
  t = text~strip; if t~left(1) == "'" then t = "("t")"; out = .array~new; one = .nil; w = ""; in = .false; has = .false
  do c over t~makeArray("")
    select
      when c == "'" then do; in = \in; has = .true; end
      when in then w = w || c
      when c == "(" then do; if one \== .nil then call as400Escape "ALC0091", "TRPMGR has brackets in brackets."; one = .array~new; end
      when c == ")" | c == " " then do; if has | w \== "" then do; if one == .nil then call as400Escape "ALC0091", "TRPMGR has something outside of its brackets."; one~append(w); w = ""; has = .false; end; if c == ")" then do; if one == .nil then call as400Escape "ALC0091", "TRPMGR has a bracket too many."; out~append(one); one = .nil; end; end
      otherwise w = w || c~upper
    end
  end
  if one \== .nil | in | w \== "" then call as400Escape "ALC0091", "TRPMGR is not closed."; return out
::method do_cfgtcpsnmp
  use strict arg job, p
  s = self~snmp(job); w = .As400WorkList~new("Configure TCP/IP SNMP", "Community                         Access     Managers", "(no communities: the agent answers nobody; ADDCOMSNMP)"); w~option(2, "Change", "CHGCOMSNMP COM(&COM)")~option(4, "Remove", "RMVCOMSNMP COM(&COM)")
  do r over s~communities; w~row(r[1]~left(33) r[3]~left(10) r[2], "COM", as400Quoted(r[1])); end
  do k over .array~of("SYSD", "SYSCONTACT", "SYSLOC", "SNDAUTTRP", "OBJACC"); job~show(k~left(12, ".") s[k]); end; do r over s~managers; job~show("Traps to .. " r[1]); end
  job~work(w)
