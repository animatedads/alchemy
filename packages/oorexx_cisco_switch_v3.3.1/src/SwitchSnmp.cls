/* SwitchSnmp.cls - SNMP agent for the switch, v3.3.1.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Named SwitchSnmp.cls so it does not clash with estate Snmp.cls.
   Parts, exactly:
   - estate oorexx_snmp_v0.1-dev2: implementation map, object
     definitions, varbinds, transport/session, SnmpAgent projection.
     It has NO codec (objects/manager side only).
   - Claude (Opus 5.6) SnmpWire.cls from
     oorexx_as400_platform_v0.1-dev29, used until oorexx_snmp_wire
     receipt: BER, SnmpValue, SnmpMessage, SnmpAgentWire (view/door
     contract below), SnmpWireTransport. Not copied into this file;
     declared in integration.json REXX_PATH.
   - Muse: switch MIB-II view, door, CLI, traps, estate map build.
   v3.3 hand-rolled all of it; that was the fault Tom caught.
   View: get(oid)->SnmpValue/.nil, next(oid)->OID/.nil, knows(oid),
   set(oid,value,really)->"" or error name, two-phase really.
   Door: rights(community,from)->READ/WRITE/NONE/.nil, refused(). */

::class SnmpSwitchTransport subclass SnmpTransport public
/* estate transport contract (get/set/walk) over the live switch view */
::method init
  expose view
  use arg view
::method get
  expose view
  use arg oid
  v = view~get(oid)
  if v = .nil then return .nil
  return v~value
::method set
  expose view
  use arg oid, value
  err = view~set(oid, .SnmpValue~new(view~syntaxType(oid), value), .true)
  if err \= "" then raise syntax 93.900 array('SNMP set refused', oid, err)
  return value
::method walk
  expose view
  use arg baseOid
  out = .SnmpVarBindSet~new
  prefix = baseOid"."
  do e over view~entries
    if e["oid"]~left(prefix~length) = prefix then -
      out~addRaw(e["oid"], e["value"], view~estateMap)
  end
  return out

::class SnmpSwitchView public
/* MIB-II subset over the switch: system group + ifTable, defined
   through the estate implementation map */
::method init
  expose sw estateMap transport session agent
  use arg sw
  estateMap = self~buildMap
  transport = .SnmpSwitchTransport~new(self)
  session = .SnmpSession~new(transport, estateMap)
  agent = .SnmpAgent~new(sw~hostname, session, estateMap)
::method estateMap; expose estateMap; return estateMap
::method session; expose session; return session
::method agent; expose agent; return agent
::method buildMap
  map = .SnmpImplementationMap~new("cisco-switch-mib2")
  defs = .array~of( -
    .array~of("sysDescr","1.3.6.1.2.1.1.1.0","SCALAR","DisplayString","READ-ONLY",""), -
    .array~of("sysObjectID","1.3.6.1.2.1.1.2.0","SCALAR","OBJECT IDENTIFIER","READ-ONLY",""), -
    .array~of("sysUpTime","1.3.6.1.2.1.1.3.0","SCALAR","TimeTicks","READ-ONLY",""), -
    .array~of("sysContact","1.3.6.1.2.1.1.4.0","SCALAR","DisplayString","READ-WRITE",""), -
    .array~of("sysName","1.3.6.1.2.1.1.5.0","SCALAR","DisplayString","READ-WRITE",""), -
    .array~of("sysLocation","1.3.6.1.2.1.1.6.0","SCALAR","DisplayString","READ-WRITE",""), -
    .array~of("sysServices","1.3.6.1.2.1.1.7.0","SCALAR","INTEGER","READ-ONLY",""), -
    .array~of("ifNumber","1.3.6.1.2.1.2.1.0","SCALAR","INTEGER","READ-ONLY",""), -
    .array~of("ifIndex","1.3.6.1.2.1.2.2.1.1","COLUMN","INTEGER","READ-ONLY","ifTable"), -
    .array~of("ifDescr","1.3.6.1.2.1.2.2.1.2","COLUMN","DisplayString","READ-ONLY","ifTable"), -
    .array~of("ifType","1.3.6.1.2.1.2.2.1.3","COLUMN","INTEGER","READ-ONLY","ifTable"), -
    .array~of("ifMtu","1.3.6.1.2.1.2.2.1.4","COLUMN","INTEGER","READ-ONLY","ifTable"), -
    .array~of("ifSpeed","1.3.6.1.2.1.2.2.1.5","COLUMN","Gauge32","READ-ONLY","ifTable"), -
    .array~of("ifPhysAddress","1.3.6.1.2.1.2.2.1.6","COLUMN","OCTET STRING","READ-ONLY","ifTable"), -
    .array~of("ifAdminStatus","1.3.6.1.2.1.2.2.1.7","COLUMN","INTEGER","READ-WRITE","ifTable"), -
    .array~of("ifOperStatus","1.3.6.1.2.1.2.2.1.8","COLUMN","INTEGER","READ-ONLY","ifTable"), -
    .array~of("ifLastChange","1.3.6.1.2.1.2.2.1.9","COLUMN","TimeTicks","READ-ONLY","ifTable"), -
    .array~of("ifInOctets","1.3.6.1.2.1.2.2.1.10","COLUMN","Counter32","READ-ONLY","ifTable"), -
    .array~of("ifOutOctets","1.3.6.1.2.1.2.2.1.16","COLUMN","Counter32","READ-ONLY","ifTable"))
  do d over defs
    map~addObject(.SnmpObjectDefinition~new(d[1], d[2], d[3], d[4], d[5], d[6]))
  end
  map~addTable(.SnmpTableDefinition~new("ifTable", "1.3.6.1.2.1.2.2", .array~of("ifIndex")))
  map~addNotification(.SnmpNotificationDefinition~new("linkDown", -
    "1.3.6.1.6.3.1.1.5.2", "INTERFACE.LINK.DOWN", "ifTable", "ifIndex"))
  map~addNotification(.SnmpNotificationDefinition~new("linkUp", -
    "1.3.6.1.6.3.1.1.5.3", "INTERFACE.LINK.UP", "ifTable", "ifIndex"))
  map~addAlias(.SnmpAliasDefinition~new("name", "sysName", "PROPERTY", "AGENT"))
  map~addAlias(.SnmpAliasDefinition~new("description", "sysDescr", "PROPERTY", "AGENT"))
  map~addAlias(.SnmpAliasDefinition~new("interfaces", "ifTable", "TABLE", "AGENT"))
  return map
::method syntaxType
  /* estate definition syntax -> BER value type */
  expose estateMap
  use arg oid
  resolved = estateMap~resolveOid(oid)
  if resolved = .nil then return "OCTETS"
  syntax = resolved[1]~syntax
  select
    when syntax = "INTEGER" then return "INTEGER"
    when syntax = "TIMETICKS" then return "TIMETICKS"
    when syntax = "COUNTER32" then return "COUNTER32"
    when syntax = "GAUGE32" then return "GAUGE32"
    when syntax = "OBJECT IDENTIFIER" then return "OID"
    otherwise return "OCTETS"
  end
::method entries
  expose sw
  cfg = sw~snmpConfig
  out = .array~new
  call addEntry out, "1.3.6.1.2.1.1.1.0", "OCTETS", -
    "Cisco IOS emulator v3.3 model" sw~model "hostname" sw~hostname, .false
  call addEntry out, "1.3.6.1.2.1.1.2.0", "OID", -
    "1.3.6.1.4.1.55555.1", .false
  call addEntry out, "1.3.6.1.2.1.1.3.0", "TIMETICKS", -
    sw~tickNow * 100, .false
  call addEntry out, "1.3.6.1.2.1.1.4.0", "OCTETS", -
    cfg["contact"], .true
  call addEntry out, "1.3.6.1.2.1.1.5.0", "OCTETS", -
    sw~hostname, .true
  call addEntry out, "1.3.6.1.2.1.1.6.0", "OCTETS", -
    cfg["location"], .true
  call addEntry out, "1.3.6.1.2.1.1.7.0", "INTEGER", 6, .false
  ifaces = sw~ifaces
  call addEntry out, "1.3.6.1.2.1.2.1.0", "INTEGER", ifaces~items, .false
  /* column-first so entries are already in OID order for walk */
  do col over .array~of(1,2,3,4,5,6,7,8,9,10,16)
    do i = 1 to ifaces~items
      f = ifaces[i]
      oid = "1.3.6.1.2.1.2.2.1."col"."i
      select
        when col = 1 then call addEntry out, oid, "INTEGER", i, .false
        when col = 2 then call addEntry out, oid, "OCTETS", f["name"], .false
        when col = 3 then do
          if f["mode"] = "svi" then ifType = 53; else ifType = 6
          call addEntry out, oid, "INTEGER", ifType, .false
        end
        when col = 4 then call addEntry out, oid, "INTEGER", f["mtu"], .false
        when col = 5 then call addEntry out, oid, "GAUGE32", 1000000000, .false
        when col = 6 then call addEntry out, oid, "OCTETS", -
          sw~hwMac~space(0)~translate("", ".")~x2c, .false
        when col = 7 then do
          if f["up"] then admin = 1; else admin = 2
          call addEntry out, oid, "INTEGER", admin, .true
        end
        when col = 8 then do
          if f["up"] & \f["errDisabled"] then oper = 1; else oper = 2
          call addEntry out, oid, "INTEGER", oper, .false
        end
        when col = 9 then call addEntry out, oid, "TIMETICKS", 0, .false
        otherwise do
          conn = sw~connectionFor(f["name"])
          oct = 0
          if conn \= .nil then do
            if col = 10 then oct = conn~inFrames * 64
            else oct = conn~outFrames * 64
          end
          call addEntry out, oid, "COUNTER32", oct, .false
        end
      end
    end
  end
  return out
  addEntry:
    use arg arr, oid, type, value, writable
    e = .directory~new
    e["oid"] = oid; e["type"] = type; e["value"] = value
    e["writable"] = writable
    arr~append(e)
    return
::method get
  /* Claude SnmpWire view contract: SnmpValue or .nil */
  use arg oid
  do e over self~entries
    if e["oid"] = oid then return .SnmpValue~new(e["type"], e["value"])
  end
  return .nil
::method knows
  use arg oid
  return self~get(oid) \= .nil
::method next
  /* Claude SnmpWire view contract: next OID or .nil */
  use arg oid
  do e over self~entries
    if .SnmpBer~sortKey(e["oid"]) >> .SnmpBer~sortKey(oid) then return e["oid"]
  end
  return .nil
::method set
  expose sw
  use arg oid, value, really
  target = .nil
  do e over self~entries
    if e["oid"] = oid then target = e
  end
  if target = .nil then return "noCreation"
  if \target["writable"] then return "notWritable"
  if oid = "1.3.6.1.2.1.1.5.0" | oid = "1.3.6.1.2.1.1.4.0" | -
     oid = "1.3.6.1.2.1.1.6.0" then do
    if value~type \= "OCTETS" then return "wrongType"
    if value~value~length > 255 then return "wrongValue"
    if really then do
      cfg = sw~snmpConfig
      select
        when oid = "1.3.6.1.2.1.1.5.0" then sw~setHostname(value~value)
        when oid = "1.3.6.1.2.1.1.4.0" then cfg["contact"] = value~value
        otherwise cfg["location"] = value~value
      end
      sw~logMsg("%SNMP-5-SET: sys group" oid "set via SNMP")
    end
    return ""
  end
  parse var oid "1.3.6.1.2.1.2.2.1.7." idx
  if idx \= "" then do
    if value~type \= "INTEGER" then return "wrongType"
    if value~value \= 1, value~value \= 2 then return "wrongValue"
    if really then do
      f = sw~ifaces[idx]
      wasUp = f["up"]
      f["up"] = (value~value = 1)
      if f["up"] \= wasUp then do
        if \f["up"] then sw~flushMacsOnPort(f["name"])
        sw~logMsg("%LINK-5-CHANGED: Interface" f["name"] -
          "changed state via SNMP ifAdminStatus")
        if sw~snmpModule \= .nil then -
          sw~snmpModule~notifyLink(sw, f, f["up"])
      end
    end
    return ""
  end
  return "notWritable"

::class SnmpSwitchDoor public
::method init
  expose sw
  use arg sw
::method rights
  /* Claude SnmpWire door contract: READ, WRITE, NONE or .nil */
  expose sw
  use arg community, from
  cfg = sw~snmpConfig
  if cfg["communities"]~hasIndex(community) then do
    if cfg["communities"][community] = "RW" then return "WRITE"
    return "READ"
  end
  return .nil
::method refused
  expose sw
  use arg community, from
  sw~logMsg("%SNMP-3-AUTHFAIL: authentication failure for community" -
    community "from" from)
  return ""

::class SnmpModule public
/* register with switch~registerSnmp(.SnmpModule~new) */
::method init
  expose wire view door trapLog trapSink configChanges
  wire = .nil; view = .nil; door = .nil
  trapLog = .array~new; trapSink = .nil; configChanges = 0
::method attach
  expose wire view door
  use arg sw
  view = .SnmpSwitchView~new(sw)
  door = .SnmpSwitchDoor~new(sw)
  wire = .SnmpAgentWire~new(view, door)
  return "SNMP agent loaded (estate oorexx_snmp map/session/agent, MIB-II system+ifTable, UDP 161)"
::method wire; expose wire; return wire
::method view; expose view; return view
::method agent
  expose view
  if view = .nil then return .nil
  return view~agent
::method trapLog; expose trapLog; return trapLog
::method setTrapSink
  expose trapSink; use arg trapSink
  return "trap sink set"
::method counters
  expose wire
  if wire = .nil then return .directory~new
  return wire~counts
::method answer
  expose wire
  use arg bytes, from
  return wire~answer(bytes, from)
::method handle
  /* CLI: pat, toks, sw, line */
  use arg pat, toks, sw, line
  cfg = sw~snmpConfig
  select
    when pat = "snmp-server community * ro" | -
         pat = "snmp-server community * rw" then do
      cfg["communities"][toks[3]] = toks[4]~upper
      return ""
    end
    when pat = "snmp-server community *" then do
      cfg["communities"][toks[3]] = "RO"
      return ""
    end
    when pat = "no snmp-server community *" then do
      if cfg["communities"]~hasIndex(toks[4]) then -
        cfg["communities"]~remove(toks[4])
      return ""
    end
    when pat = "snmp-server host * *" then do
      dummy = self~addHost(cfg, toks[3], toks[4])
      return ""
    end
    when pat = "snmp-server host * traps *" then do
      dummy = self~addHost(cfg, toks[3], toks[5])
      return ""
    end
    when pat = "snmp-server host * version * *" then do
      if toks[5] \= "2c", toks[5] \= "1" then -
        return "% SNMP version" toks[5] "not modelled (1|2c)"
      dummy = self~addHost(cfg, toks[3], toks[6])
      return ""
    end
    when pat = "no snmp-server host *" then do
      keep = .array~new
      do h over cfg["hosts"]
        if h["ip"] \= toks[4] then keep~append(h)
      end
      cfg["hosts"] = keep
      return ""
    end
    when pat = "snmp-server location *" then do
      parse var line . . rest
      cfg["location"] = rest~strip
      return ""
    end
    when pat = "snmp-server contact *" then do
      parse var line . . rest
      cfg["contact"] = rest~strip
      return ""
    end
    when pat = "snmp-server enable traps" then do
      cfg["trapsEnabled"] = .true; return ""
    end
    when pat = "no snmp-server enable traps" then do
      cfg["trapsEnabled"] = .false; return ""
    end
    otherwise return "% SNMP command not modelled:" line
  end
::method addHost
  use arg cfg, ip, community
  do h over cfg["hosts"]
    if h["ip"] = ip then do; h["community"] = community; return ""; end
  end
  h = .directory~new; h["ip"] = ip; h["community"] = community
  cfg["hosts"]~append(h)
  return ""
::method runningLines
  use arg sw
  cfg = sw~snmpConfig
  out = .array~new
  do name over cfg["communities"]~allIndexes~sort
    out~append("snmp-server community" name cfg["communities"][name])
  end
  if cfg["location"] \= "" then -
    out~append("snmp-server location" cfg["location"])
  if cfg["contact"] \= "" then -
    out~append("snmp-server contact" cfg["contact"])
  if cfg["trapsEnabled"] then out~append("snmp-server enable traps")
  do h over cfg["hosts"]
    out~append("snmp-server host" h["ip"] h["community"])
  end
  return out
::method showSnmp
  expose wire trapLog
  use arg sw
  cfg = sw~snmpConfig
  o = "SNMP agent on" sw~hostname "(UDP 161, MIB-II system+ifTable)"
  o = o || "0a"x || "Communities:"
  if cfg["communities"]~items = 0 then o = o "none (agent silent)"
  do name over cfg["communities"]~allIndexes~sort
    o = o "0a"x"  "name cfg["communities"][name]
  end
  o = o || "0a"x || "Trap hosts:"
  if cfg["hosts"]~items = 0 then o = o "none"
  do h over cfg["hosts"]
    o = o "0a"x"  "h["ip"] "community" h["community"]
  end
  o = o || "0a"x || "Traps enabled:" cfg["trapsEnabled"]
  if wire \= .nil then do
    c = wire~counts
    o = o || "0a"x || "Counters in" c["IN"] "out" c["OUT"] -
      "badCommunity" c["NAMES"] "uses" c["USES"] -
      "parse" c["PARSE"] "versions" c["VERSIONS"]
  end
  o = o || "0a"x || "Trap log:" trapLog~items "sent"
  do t over trapLog; o = o "0a"x"  "t; end
  return o
::method notifyLink
  use arg sw, iface, up
  if up then trapOid = "1.3.6.1.6.3.1.1.5.3"
  else trapOid = "1.3.6.1.6.3.1.1.5.2"
  idx = 0
  do i = 1 to sw~ifaces~items
    if sw~ifaces[i]["name"] = iface["name"] then idx = i
  end
  if up then admin = 1; else admin = 2
  binds = .array~of( -
    .array~of("1.3.6.1.2.1.2.2.1.1."idx, .SnmpValue~new("INTEGER", idx)), -
    .array~of("1.3.6.1.2.1.2.2.1.7."idx, .SnmpValue~new("INTEGER", admin)), -
    .array~of("1.3.6.1.2.1.2.2.1.8."idx, .SnmpValue~new("INTEGER", admin)))
  if up then kind = "linkUp"; else kind = "linkDown"
  return self~sendTraps(sw, kind iface["name"], trapOid, binds)
::method notifyConfig
  expose configChanges
  use arg sw, what
  configChanges = configChanges + 1
  binds = .array~of(.array~of("1.3.6.1.4.1.55555.1.1.0", -
    .SnmpValue~new("OCTETS", what)))
  return self~sendTraps(sw, "config-change" what, -
    "1.3.6.1.4.1.55555.1.0.1", binds)
::method sendTraps
  expose wire trapLog trapSink
  use arg sw, label, trapOid, binds
  cfg = sw~snmpConfig
  if \cfg["trapsEnabled"] then do
    trapLog~append(label "suppressed (traps not enabled)")
    return "trap suppressed: snmp-server enable traps not set"
  end
  if cfg["hosts"]~items = 0 then do
    trapLog~append(label "no trap host configured")
    return "trap not sent: no snmp-server host"
  end
  sent = 0
  do h over cfg["hosts"]
    all = .array~of( -
      .array~of("1.3.6.1.2.1.1.3.0", .SnmpValue~new("TIMETICKS", sw~tickNow * 100)), -
      .array~of("1.3.6.1.6.3.1.1.4.1.0", .SnmpValue~new("OID", trapOid)))
    do b over binds; all~append(b); end
    bytes = .SnmpMessage~new("TRAP2", h["community"], all, 1, "2c")~encode
    verdict = self~deliverTrap(sw, h["ip"], bytes)
    trapLog~append(label "->" h["ip"]":"162 verdict)
    if verdict~left(4) = "sent" then sent = sent + 1
  end
  return "traps sent" sent "of" cfg["hosts"]~items label
::method deliverTrap
  expose trapSink
  use arg sw, hostIp, bytes
  if trapSink \= .nil then do
    trapSink~receiveTrap(bytes, sw~sviIp)
    return "sent via trap sink"
  end
  arp = sw~arpEntries
  if \arp~hasIndex(hostIp) then -
    return "undelivered no-arp-entry for" hostIp
  mac = arp[hostIp]["mac"]
  entry = .nil
  do vlan over sw~vlans~allIndexes
    e = sw~macEntry(mac, vlan)
    if e \= .nil then entry = e
  end
  if entry == .nil then do
    /* MAC aged out (topology change flush): find the neighbour
       endpoint by MAC on a connector, as ARP would re-resolve */
    do pname over sw~connectors~allIndexes
      conn = sw~connectors[pname]
      peer = conn~peerOf(sw, pname)
      if peer \= .nil, peer~kind = "endpoint", -
         peer~macAddress = mac then do
        payload = "UDP1 161" bytes~c2x
        d = conn~deliver(sw, pname, sw~hwMac, mac, peer~vlan, -
          "udp", sw~sviIp, hostIp, 162, 42 + bytes~length, payload)
        return "sent via" pname "(mac aged out, neighbour re-resolved)" d
      end
    end
    return "undelivered mac-not-learned" mac
  end
  conn = sw~connectorFor(entry["port"])
  if conn = .nil then return "undelivered no-connector" entry["port"]
  payload = "UDP1 161" bytes~c2x
  d = conn~deliver(sw, entry["port"], sw~hwMac, mac, entry["vlan"], -
    "udp", sw~sviIp, hostIp, 162, 42 + bytes~length, payload)
  return "sent via" entry["port"] d

::requires "Snmp.cls"
::requires "SnmpWire.cls"
