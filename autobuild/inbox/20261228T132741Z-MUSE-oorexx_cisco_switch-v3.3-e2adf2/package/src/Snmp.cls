/* Snmp.cls - SNMP agent for the switch, v3.3.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Clean-room BER codec (SNMPv1/v2c message shape from general
   knowledge; no code copied). Wire interface compatible with the
   shape Claude offered from AlchemyOS4 (lane as400-platform):
     wire = .SnmpAgentWire~new(view, door)
     view: get(oid) next(oid) knows(oid) set(oid, value, really)
     door: rights(community, from) refused(community, from)
     answer(bytes, from) -> response bytes or .nil (silent drop)
   Values are directories: ["type"] one of integer, octet-string,
   oid, timeticks, counter32, gauge32, ipaddress, null;
   ["value"] the value (oid as dotted string, ipaddress dotted).
   view~get returns such a directory or .nil; view~next(oid)
   returns directory with ["oid"] plus type/value, or .nil at end;
   view~set returns "" on success or an error name; really=.false
   is the validation pass, really=.true commits.
   door~rights returns "RO", "RW" or "" (no rights). */

::class SnmpBer public
::method encLength class
  use arg n
  if n < 128 then return n~d2c
  hex = n~d2x; if hex~length // 2 = 1 then hex = "0"hex
  bytes = hex~x2c
  return (128 + bytes~length)~d2c || bytes
::method encTlv class
  use arg tag, content
  return tag~d2c || .SnmpBer~encLength(content~length) || content
::method encInteger class
  use arg n
  return .SnmpBer~encTlv(2, .SnmpBer~intBytes(n))
::method intBytes class
  use arg n
  if n = 0 then return "00"x
  neg = n < 0
  if neg then n = -n - 1
  hex = n~d2x; if hex~length // 2 = 1 then hex = "0"hex
  bytes = hex~x2c
  if neg then do
    out = ""
    do i = 1 to bytes~length
      out = out || (255 - bytes~substr(i,1)~c2d)~d2c
    end
    bytes = out
    if bytes~substr(1,1)~c2d < 128 then bytes = "ff"x || bytes
  end
  else if bytes~substr(1,1)~c2d >= 128 then bytes = "00"x || bytes
  return bytes
::method encUnsigned class
  /* application types: ipaddress 64, counter32 65, gauge32 66,
     timeticks 67 */
  use arg tag, n
  hex = n~d2x; if hex~length // 2 = 1 then hex = "0"hex
  bytes = hex~x2c
  if bytes~substr(1,1)~c2d >= 128 then bytes = "00"x || bytes
  return .SnmpBer~encTlv(tag, bytes)
::method encString class
  use arg s
  return .SnmpBer~encTlv(4, s)
::method encNull class
  return "0500"x
::method encOid class
  use arg oid
  parts = oid~makeArray(".")
  if parts~items < 2 then parts = .array~of(1,3)
  out = (parts[1] * 40 + parts[2])~d2c
  do i = 3 to parts~items
    out = out || .SnmpBer~base128(parts[i])
  end
  return .SnmpBer~encTlv(6, out)
::method base128 class
  use arg n
  if n = 0 then return "00"x
  out = ""
  do while n > 0
    out = (n // 128)~d2c || out
    n = n % 128
  end
  /* set continuation bit on all but last */
  res = ""
  do i = 1 to out~length - 1
    res = res || (out~substr(i,1)~c2d + 128)~d2c
  end
  return res || out~right(1)
::method encValue class
  use arg v
  select
    when v["type"] = "integer" then return .SnmpBer~encInteger(v["value"])
    when v["type"] = "octet-string" then return .SnmpBer~encString(v["value"])
    when v["type"] = "oid" then return .SnmpBer~encOid(v["value"])
    when v["type"] = "timeticks" then return .SnmpBer~encUnsigned(67, v["value"])
    when v["type"] = "counter32" then return .SnmpBer~encUnsigned(65, v["value"])
    when v["type"] = "gauge32" then return .SnmpBer~encUnsigned(66, v["value"])
    when v["type"] = "ipaddress" then do
      p = v["value"]~makeArray(".")
      bytes = ""
      do i = 1 to 4; bytes = bytes || p[i]~d2c; end
      return .SnmpBer~encTlv(64, bytes)
    end
    when v["type"] = "noSuchObject" then return "8000"x
    when v["type"] = "noSuchInstance" then return "8100"x
    when v["type"] = "endOfMibView" then return "8200"x
    otherwise return .SnmpBer~encNull
  end
::method readTlv class
  /* readTlv(bytes, pos) -> directory tag/content/next or .nil */
  use arg bytes, pos
  if pos > bytes~length then return .nil
  tag = bytes~substr(pos,1)~c2d; pos = pos + 1
  if pos > bytes~length then return .nil
  lb = bytes~substr(pos,1)~c2d; pos = pos + 1
  if lb < 128 then len = lb
  else do
    n = lb - 128
    if n = 0 | n > 4 | pos + n - 1 > bytes~length then return .nil
    len = bytes~substr(pos,n)~c2x~x2d; pos = pos + n
  end
  if pos + len - 1 > bytes~length then return .nil
  d = .directory~new
  d["tag"] = tag; d["content"] = bytes~substr(pos,len)
  d["next"] = pos + len
  return d
::method decInteger class
  use arg content
  if content = "" then return 0
  n = content~c2x~x2d
  if content~substr(1,1)~c2d >= 128 then -
    n = n - (256 ** content~length)
  return n
::method decOid class
  use arg content
  if content = "" then return "0.0"
  first = content~substr(1,1)~c2d
  oid = (first % 40)"." (first // 40)
  oid = oid~space(0)
  val = 0
  do i = 2 to content~length
    b = content~substr(i,1)~c2d
    val = val * 128 + (b // 128)
    if b < 128 then do; oid = oid"."val; val = 0; end
  end
  return oid
::method decValue class
  use arg tag, content
  v = .directory~new
  select
    when tag = 2 then do; v["type"] = "integer"
      v["value"] = .SnmpBer~decInteger(content); end
    when tag = 4 then do; v["type"] = "octet-string"
      v["value"] = content; end
    when tag = 6 then do; v["type"] = "oid"
      v["value"] = .SnmpBer~decOid(content); end
    when tag = 64 then do; v["type"] = "ipaddress"
      v["value"] = content~substr(1,1)~c2d"."content~substr(2,1)~c2d"." -
        content~substr(3,1)~c2d"."content~substr(4,1)~c2d
      v["value"] = v["value"]~space(0); end
    when tag = 65 then do; v["type"] = "counter32"
      v["value"] = content~c2x~x2d; end
    when tag = 66 then do; v["type"] = "gauge32"
      v["value"] = content~c2x~x2d; end
    when tag = 67 then do; v["type"] = "timeticks"
      v["value"] = content~c2x~x2d; end
    when tag = 128 then do; v["type"] = "noSuchObject"; v["value"] = ""; end
    when tag = 129 then do; v["type"] = "noSuchInstance"; v["value"] = ""; end
    when tag = 130 then do; v["type"] = "endOfMibView"; v["value"] = ""; end
    otherwise do; v["type"] = "null"; v["value"] = ""; end
  end
  return v
::method oidParts class
  use arg oid
  parts = .array~new
  do p over oid~makeArray("."); parts~append(p + 0); end
  return parts
::method oidCompare class
  /* -1, 0, 1 numeric lexicographic */
  use arg a, b
  pa = .SnmpBer~oidParts(a); pb = .SnmpBer~oidParts(b)
  do i = 1 to min(pa~items, pb~items)
    if pa[i] < pb[i] then return -1
    if pa[i] > pb[i] then return 1
  end
  if pa~items < pb~items then return -1
  if pa~items > pb~items then return 1
  return 0
::method value class
  use arg type, value
  v = .directory~new; v["type"] = type; v["value"] = value
  return v

::class SnmpAgentWire public
::method init
  expose view door counters
  use arg view, door
  counters = .directory~new
  do k over .array~of("in","out","badCommunity","get","getNext", -
      "getBulk","set","errors","traps")
    counters[k] = 0
  end
::method counters; expose counters; return counters
::method answer
  expose view door counters
  use arg bytes, from
  counters["in"] = counters["in"] + 1
  msg = .SnmpBer~readTlv(bytes, 1)
  if msg = .nil | msg["tag"] \= 48 then return .nil
  body = msg["content"]
  t = .SnmpBer~readTlv(body, 1)
  if t = .nil | t["tag"] \= 2 then return .nil
  version = .SnmpBer~decInteger(t["content"])
  if version \= 0, version \= 1 then return .nil
  t = .SnmpBer~readTlv(body, t["next"])
  if t = .nil | t["tag"] \= 4 then return .nil
  community = t["content"]
  rights = door~rights(community, from)
  if rights = "" then do
    counters["badCommunity"] = counters["badCommunity"] + 1
    door~refused(community, from)
    return .nil
  end
  pdu = .SnmpBer~readTlv(body, t["next"])
  if pdu = .nil then return .nil
  pduTag = pdu["tag"]
  if pduTag \= 160, pduTag \= 161, pduTag \= 163, pduTag \= 165 then -
    return .nil
  pb = pdu["content"]
  t = .SnmpBer~readTlv(pb, 1)
  if t = .nil then return .nil
  requestId = .SnmpBer~decInteger(t["content"])
  t = .SnmpBer~readTlv(pb, t["next"])
  if t = .nil then return .nil
  field2 = .SnmpBer~decInteger(t["content"])
  t = .SnmpBer~readTlv(pb, t["next"])
  if t = .nil then return .nil
  field3 = .SnmpBer~decInteger(t["content"])
  vbList = .SnmpBer~readTlv(pb, t["next"])
  if vbList = .nil | vbList["tag"] \= 48 then return .nil
  binds = self~parseVarbinds(vbList["content"])
  if binds = .nil then return .nil
  errStatus = 0; errIndex = 0; outBinds = .array~new
  select
    when pduTag = 160 then do
      counters["get"] = counters["get"] + 1
      do i = 1 to binds~items
        oid = binds[i]["oid"]
        v = view~get(oid)
        if v = .nil then do
          if version = 0 then do
            errStatus = 2; errIndex = i
            outBinds = binds; leave
          end
          outBinds~append(self~bind(oid, -
            .SnmpBer~value("noSuchObject","")))
        end
        else outBinds~append(self~bind(oid, v))
      end
    end
    when pduTag = 161 then do
      counters["getNext"] = counters["getNext"] + 1
      do i = 1 to binds~items
        nxt = view~next(binds[i]["oid"])
        if nxt = .nil then do
          if version = 0 then do
            errStatus = 2; errIndex = i
            outBinds = binds; leave
          end
          outBinds~append(self~bind(binds[i]["oid"], -
            .SnmpBer~value("endOfMibView","")))
        end
        else outBinds~append(self~bind(nxt["oid"], nxt))
      end
    end
    when pduTag = 165 then do
      counters["getBulk"] = counters["getBulk"] + 1
      if version = 0 then do
        errStatus = 5; errIndex = 0; outBinds = binds
      end
      else do
        nonRepeaters = max(0, min(field2, binds~items))
        maxRep = max(0, min(field3, 100))
        do i = 1 to nonRepeaters
          nxt = view~next(binds[i]["oid"])
          if nxt = .nil then outBinds~append(self~bind(binds[i]["oid"], -
            .SnmpBer~value("endOfMibView","")))
          else outBinds~append(self~bind(nxt["oid"], nxt))
        end
        do r = 1 to maxRep
          do i = nonRepeaters + 1 to binds~items
            base = binds[i]["oid"]
            if r > 1 then do
              prev = outBinds[outBinds~items - (binds~items - nonRepeaters) + 1]
              base = prev["oid"]
              if prev["value"]["type"] = "endOfMibView" then do
                outBinds~append(self~bind(base, -
                  .SnmpBer~value("endOfMibView","")))
                iterate
              end
            end
            nxt = view~next(base)
            if nxt = .nil then outBinds~append(self~bind(base, -
              .SnmpBer~value("endOfMibView","")))
            else outBinds~append(self~bind(nxt["oid"], nxt))
          end
        end
      end
    end
    when pduTag = 163 then do
      counters["set"] = counters["set"] + 1
      if rights \= "RW" then do
        if version = 0 then errStatus = 4; else errStatus = 6
        errIndex = 1; outBinds = binds
      end
      else do
        /* validation pass, then commit pass: all or nothing */
        do pass = 0 to 1
          do i = 1 to binds~items
            err = view~set(binds[i]["oid"], binds[i]["value"], pass = 1)
            if err \= "" then do
              errStatus = self~errorCode(err, version)
              errIndex = i; outBinds = binds; leave pass
            end
          end
        end
        if errStatus = 0 then outBinds = binds
      end
    end
  end
  if errStatus \= 0 then counters["errors"] = counters["errors"] + 1
  counters["out"] = counters["out"] + 1
  return self~buildMessage(version, community, 162, requestId, -
    errStatus, errIndex, outBinds)
::method errorCode
  use arg err, version
  if version = 0 then do
    select
      when err = "noSuchName" then return 2
      when err = "badValue" then return 3
      when err = "readOnly" then return 4
      otherwise return 5
    end
  end
  select
    when err = "noAccess" then return 6
    when err = "wrongType" then return 7
    when err = "wrongValue" then return 10
    when err = "noCreation" then return 11
    when err = "notWritable" then return 17
    when err = "noSuchName" then return 11
    when err = "readOnly" then return 17
    when err = "badValue" then return 10
    otherwise return 5
  end
::method bind
  use arg oid, value
  b = .directory~new; b["oid"] = oid; b["value"] = value
  return b
::method parseVarbinds
  use arg content
  binds = .array~new; pos = 1
  do while pos <= content~length
    vb = .SnmpBer~readTlv(content, pos)
    if vb = .nil | vb["tag"] \= 48 then return .nil
    pos = vb["next"]
    t = .SnmpBer~readTlv(vb["content"], 1)
    if t = .nil | t["tag"] \= 6 then return .nil
    oid = .SnmpBer~decOid(t["content"])
    t = .SnmpBer~readTlv(vb["content"], t["next"])
    if t = .nil then return .nil
    binds~append(self~bind(oid, .SnmpBer~decValue(t["tag"], t["content"])))
  end
  return binds
::method buildMessage
  use arg version, community, pduTag, requestId, f2, f3, binds
  vbBytes = ""
  do b over binds
    vbBytes = vbBytes || .SnmpBer~encTlv(48, -
      .SnmpBer~encOid(b["oid"]) || .SnmpBer~encValue(b["value"]))
  end
  pdu = .SnmpBer~encTlv(pduTag, -
    .SnmpBer~encInteger(requestId) || .SnmpBer~encInteger(f2) || -
    .SnmpBer~encInteger(f3) || .SnmpBer~encTlv(48, vbBytes))
  return .SnmpBer~encTlv(48, -
    .SnmpBer~encInteger(version) || .SnmpBer~encString(community) || pdu)
::method buildTrap
  /* SNMPv2 trap: sysUpTime.0 + snmpTrapOID.0 + varbinds */
  expose counters
  use arg community, trapOid, uptimeTicks, binds
  counters["traps"] = counters["traps"] + 1
  all = .array~new
  all~append(self~bind("1.3.6.1.2.1.1.3.0", -
    .SnmpBer~value("timeticks", uptimeTicks)))
  all~append(self~bind("1.3.6.1.6.3.1.1.4.1.0", -
    .SnmpBer~value("oid", trapOid)))
  do b over binds; all~append(b); end
  return self~buildMessage(1, community, 167, counters["traps"], 0, 0, all)

::class SnmpManager public
/* manager-side builders/parser, for tests and neighbours */
::method request class
  use arg version, community, pduTag, requestId, f2, f3, binds
  wire = .SnmpAgentWire~new(.nil, .nil)
  return wire~buildMessage(version, community, pduTag, requestId, f2, f3, binds)
::method get class
  use arg community, oid, version
  if \arg(3,"E") then version = 1
  b = .directory~new; b["oid"] = oid
  b["value"] = .SnmpBer~value("null","")
  return .SnmpManager~request(version, community, 160, 1, 0, 0, .array~of(b))
::method getNext class
  use arg community, oid, version
  if \arg(3,"E") then version = 1
  b = .directory~new; b["oid"] = oid
  b["value"] = .SnmpBer~value("null","")
  return .SnmpManager~request(version, community, 161, 1, 0, 0, .array~of(b))
::method set class
  use arg community, oid, value, version
  if \arg(4,"E") then version = 1
  b = .directory~new; b["oid"] = oid; b["value"] = value
  return .SnmpManager~request(version, community, 163, 1, 0, 0, .array~of(b))
::method parse class
  /* -> directory version/community/pduTag/requestId/errorStatus/
     errorIndex/binds or .nil */
  use arg bytes
  msg = .SnmpBer~readTlv(bytes, 1)
  if msg = .nil | msg["tag"] \= 48 then return .nil
  body = msg["content"]
  t = .SnmpBer~readTlv(body, 1); if t = .nil then return .nil
  d = .directory~new
  d["version"] = .SnmpBer~decInteger(t["content"])
  t = .SnmpBer~readTlv(body, t["next"]); if t = .nil then return .nil
  d["community"] = t["content"]
  pdu = .SnmpBer~readTlv(body, t["next"]); if pdu = .nil then return .nil
  d["pduTag"] = pdu["tag"]
  pb = pdu["content"]
  t = .SnmpBer~readTlv(pb, 1); if t = .nil then return .nil
  d["requestId"] = .SnmpBer~decInteger(t["content"])
  t = .SnmpBer~readTlv(pb, t["next"]); if t = .nil then return .nil
  d["errorStatus"] = .SnmpBer~decInteger(t["content"])
  t = .SnmpBer~readTlv(pb, t["next"]); if t = .nil then return .nil
  d["errorIndex"] = .SnmpBer~decInteger(t["content"])
  vbList = .SnmpBer~readTlv(pb, t["next"]); if vbList = .nil then return .nil
  wire = .SnmpAgentWire~new(.nil, .nil)
  d["binds"] = wire~parseVarbinds(vbList["content"])
  return d

::class SnmpSwitchView public
/* MIB-II subset over the switch: system group + ifTable */
::method init
  expose sw
  use arg sw
::method entries
  expose sw
  cfg = sw~snmpConfig
  out = .array~new
  call addEntry out, "1.3.6.1.2.1.1.1.0", "octet-string", -
    "Cisco IOS emulator v3.3 model" sw~model "hostname" sw~hostname, .false
  call addEntry out, "1.3.6.1.2.1.1.2.0", "oid", -
    "1.3.6.1.4.1.55555.1", .false
  call addEntry out, "1.3.6.1.2.1.1.3.0", "timeticks", -
    sw~tickNow * 100, .false
  call addEntry out, "1.3.6.1.2.1.1.4.0", "octet-string", -
    cfg["contact"], .true
  call addEntry out, "1.3.6.1.2.1.1.5.0", "octet-string", -
    sw~hostname, .true
  call addEntry out, "1.3.6.1.2.1.1.6.0", "octet-string", -
    cfg["location"], .true
  call addEntry out, "1.3.6.1.2.1.1.7.0", "integer", 6, .false
  ifaces = sw~ifaces
  call addEntry out, "1.3.6.1.2.1.2.1.0", "integer", ifaces~items, .false
  /* column-first so entries are already in OID order for walk */
  do col over .array~of(1,2,3,4,5,6,7,8,9,10,16)
    do i = 1 to ifaces~items
      f = ifaces[i]
      oid = "1.3.6.1.2.1.2.2.1."col"."i
      select
        when col = 1 then call addEntry out, oid, "integer", i, .false
        when col = 2 then call addEntry out, oid, "octet-string", f["name"], .false
        when col = 3 then do
          if f["mode"] = "svi" then ifType = 53; else ifType = 6
          call addEntry out, oid, "integer", ifType, .false
        end
        when col = 4 then call addEntry out, oid, "integer", f["mtu"], .false
        when col = 5 then call addEntry out, oid, "gauge32", 1000000000, .false
        when col = 6 then call addEntry out, oid, "octet-string", -
          sw~hwMac~space(0)~translate("", ".")~x2c, .false
        when col = 7 then do
          if f["up"] then admin = 1; else admin = 2
          call addEntry out, oid, "integer", admin, .true
        end
        when col = 8 then do
          if f["up"] & \f["errDisabled"] then oper = 1; else oper = 2
          call addEntry out, oid, "integer", oper, .false
        end
        when col = 9 then call addEntry out, oid, "timeticks", 0, .false
        otherwise do
          conn = sw~connectionFor(f["name"])
          oct = 0
          if conn \= .nil then do
            if col = 10 then oct = conn~inFrames * 64
            else oct = conn~outFrames * 64
          end
          call addEntry out, oid, "counter32", oct, .false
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
  use arg oid
  do e over self~entries
    if e["oid"] = oid then return .SnmpBer~value(e["type"], e["value"])
  end
  return .nil
::method knows
  use arg oid
  return self~get(oid) \= .nil
::method next
  use arg oid
  do e over self~entries
    if .SnmpBer~oidCompare(e["oid"], oid) > 0 then do
      v = .SnmpBer~value(e["type"], e["value"])
      v["oid"] = e["oid"]
      return v
    end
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
    if value["type"] \= "octet-string" then return "wrongType"
    if value["value"]~length > 255 then return "wrongValue"
    if really then do
      cfg = sw~snmpConfig
      select
        when oid = "1.3.6.1.2.1.1.5.0" then sw~setHostname(value["value"])
        when oid = "1.3.6.1.2.1.1.4.0" then cfg["contact"] = value["value"]
        otherwise cfg["location"] = value["value"]
      end
      sw~logMsg("%SNMP-5-SET: sys group" oid "set via SNMP")
    end
    return ""
  end
  parse var oid "1.3.6.1.2.1.2.2.1.7." idx
  if idx \= "" then do
    if value["type"] \= "integer" then return "wrongType"
    if value["value"] \= 1, value["value"] \= 2 then return "wrongValue"
    if really then do
      f = sw~ifaces[idx]
      wasUp = f["up"]
      f["up"] = (value["value"] = 1)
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
  expose sw
  use arg community, from
  cfg = sw~snmpConfig
  if cfg["communities"]~hasIndex(community) then -
    return cfg["communities"][community]
  return ""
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
  return "SNMP agent loaded (MIB-II system+ifTable, UDP 161)"
::method wire; expose wire; return wire
::method view; expose view; return view
::method trapLog; expose trapLog; return trapLog
::method setTrapSink
  expose trapSink; use arg trapSink
  return "trap sink set"
::method counters
  expose wire
  if wire = .nil then return .directory~new
  return wire~counters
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
    c = wire~counters
    o = o || "0a"x || "Counters in" c["in"] "out" c["out"] -
      "badCommunity" c["badCommunity"] "get" c["get"] -
      "getNext" c["getNext"] "getBulk" c["getBulk"] "set" c["set"] -
      "errors" c["errors"] "traps" c["traps"]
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
  binds = .array~new
  b = .directory~new
  b["oid"] = "1.3.6.1.2.1.2.2.1.1."idx
  b["value"] = .SnmpBer~value("integer", idx)
  binds~append(b)
  b = .directory~new
  b["oid"] = "1.3.6.1.2.1.2.2.1.7."idx
  if up then admin = 1; else admin = 2
  b["value"] = .SnmpBer~value("integer", admin)
  binds~append(b)
  b = .directory~new
  b["oid"] = "1.3.6.1.2.1.2.2.1.8."idx
  b["value"] = .SnmpBer~value("integer", admin)
  binds~append(b)
  if up then kind = "linkUp"; else kind = "linkDown"
  return self~sendTraps(sw, kind iface["name"], trapOid, binds)
::method notifyConfig
  expose configChanges
  use arg sw, what
  configChanges = configChanges + 1
  binds = .array~new
  b = .directory~new
  b["oid"] = "1.3.6.1.4.1.55555.1.1.0"
  b["value"] = .SnmpBer~value("octet-string", what)
  binds~append(b)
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
    bytes = wire~buildTrap(h["community"], trapOid, sw~tickNow * 100, binds)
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
