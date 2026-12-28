/* SnmpWire.cls - SNMP as bytes: BER, the messages of v1 (RFC 1157) and v2c (RFC 1901, 3416), an agent's half and a manager's half.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * This is the part that oorexx_snmp v0.1-dev2 (objects and implementation maps) leaves to a later version.  Nothing of the AS/400 is in here.
 * It sends nothing by itself: the agent turns a request into its answer, the manager gives bytes to a link object with ask(bytes) -> bytes.
 * A community goes over the wire as it is, for everybody to read.  v3 is not here. */

/* a value with its type.  text: whole numbers, octets, or 1.3.6.1 */
::class SnmpValue public
::constant TYPES "INTEGER OCTETS NULL OID IPADDRESS COUNTER32 GAUGE32 TIMETICKS OPAQUE COUNTER64 NOSUCHOBJECT NOSUCHINSTANCE ENDOFMIBVIEW"
::constant TAGS  "02 04 05 06 40 41 42 43 44 46 80 81 82"
::attribute type get
::attribute value get
::method init
  expose type value
  use strict arg type, value = ""
  type = type~upper; if self~TYPES~wordPos(type) = 0 then raise syntax 93.900 array("SNMP has no type" type"."); numeric digits 20
  range = ""; select case type; when "INTEGER" then range = "-2147483648 2147483647"; when "COUNTER32", "GAUGE32", "TIMETICKS" then range = "0 4294967295"; when "COUNTER64" then range = "0 18446744073709551615"; otherwise nop; end
  if range \== "" then do; if \value~datatype("W") then raise syntax 93.900 array(type "is a whole number, not" value"."); value += 0; if value < range~word(1) | value > range~word(2) then raise syntax 93.900 array(value "is outside of" type"."); end
  if type == "IPADDRESS" then do; if value~makeArray(".")~items \= 4 then raise syntax 93.900 array(value "is no address."); do n over value~makeArray("."); if \n~datatype("W") then raise syntax 93.900 array(value "is no address."); if n < 0 | n > 255 then raise syntax 93.900 array(value "is no address."); end; end
::method string
  expose type value
  return value
::method isException
  expose type
  return wordPos(type, "NOSUCHOBJECT NOSUCHINSTANCE ENDOFMIBVIEW") > 0
::method encode
  expose type value
  tag = self~TAGS~word(self~TYPES~wordPos(type))~x2c
  select case type
    when "INTEGER", "COUNTER32", "GAUGE32", "TIMETICKS", "COUNTER64" then b = .SnmpBer~number(value)
    when "OID" then b = .SnmpBer~oidBytes(value)
    when "IPADDRESS" then do; b = ""; do n over value~makeArray("."); b = b || d2c(n); end; end
    when "OCTETS", "OPAQUE" then b = value
    otherwise b = ""
  end
  return .SnmpBer~wrap(tag, b)
::method decode class
  use strict arg tag, b
  n = .SnmpValue~TAGS~wordPos(tag~c2x); if n = 0 then raise syntax 93.900 array("BER: no SNMP type has the tag" tag~c2x".")
  type = .SnmpValue~TYPES~word(n)
  select case type
    when "INTEGER", "COUNTER32", "GAUGE32", "TIMETICKS", "COUNTER64" then return self~new(type, .SnmpBer~toNumber(b))
    when "OID" then return self~new(type, .SnmpBer~toOid(b))
    when "IPADDRESS" then do; if b~length \= 4 then raise syntax 93.900 array("BER: an address has 4 bytes."); a = ""; do c over b~makeArray(""); a = a"."c~c2d; end; return self~new(type, a~substr(2)); end
    when "OCTETS", "OPAQUE" then return self~new(type, b)
    otherwise return self~new(type)
  end

::class SnmpBer public
::method wrap class
  use strict arg tag, b
  n = b~length; if n < 128 then return tag || d2c(n) || b; l = d2c(n); return tag || d2c(128 + l~length) || l || b
::method number class                      /* the shortest two's complement */
  use strict arg n
  numeric digits 24; l = 1; do while n < -(2 ** (8 * l - 1)) | n > 2 ** (8 * l - 1) - 1; l += 1; end; return d2c(n, l)
::method toNumber class
  use strict arg b
  numeric digits 24; if b == "" | b~length > 9 then raise syntax 93.900 array("BER: a number of" b~length "bytes."); return c2d(b, b~length)
::method oidBytes class
  use strict arg oid
  numeric digits 12; p = oid~strip("L", ".")~makeArray("."); if p~items < 2 | p~items > 128 then raise syntax 93.900 array("'"oid"' is no OID.")
  do n over p; if n == "" | n~verify("0123456789") > 0 then raise syntax 93.900 array("'"oid"' is no OID."); if n > 4294967295 then raise syntax 93.900 array("'"oid"' is no OID."); end; if p[1] > 2 | p[1] < 2 & p[2] > 39 then raise syntax 93.900 array("'"oid"' is no OID.")
  out = self~base128(p[1] * 40 + p[2]); do i = 3 to p~items; out = out || self~base128(p[i]); end; return out
::method base128 class private
  use strict arg n
  numeric digits 12; out = d2c(n // 128); n = n % 128; do while n > 0; out = d2c(128 + n // 128) || out; n = n % 128; end; return out
::method toOid class
  use strict arg b
  numeric digits 12; if b == "" then raise syntax 93.900 array("BER: an empty OID."); out = ""; n = 0; k = 0
  do c over b~makeArray("")
    d = c~c2d; k += 1; if k > 5 then raise syntax 93.900 array("BER: a part of an OID is too long."); n = n * 128 + d // 128; if d > 127 then iterate; k = 0
    if out == "" then do; a = min(2, n % 40); out = a"."n - a * 40; end; else do; if n > 4294967295 then raise syntax 93.900 array("BER: a part of an OID is too large."); out = out"."n; end; n = 0
  end
  if k > 0 then raise syntax 93.900 array("BER: an OID breaks off."); return out
::method take class                        /* one element at a place -> .Array(tag, content, place behind it) */
  use strict arg b, at
  if at + 1 > b~length then raise syntax 93.900 array("BER: it breaks off at byte" at"."); tag = b~substr(at, 1); n = b~substr(at + 1, 1)~c2d; at += 2
  if n > 127 then do; k = n - 128; if k = 0 | k > 3 then raise syntax 93.900 array("BER: a length that SNMP does not use."); if at + k - 1 > b~length then raise syntax 93.900 array("BER: it breaks off in a length."); n = b~substr(at, k)~c2d; at += k; end
  if at + n - 1 > b~length then raise syntax 93.900 array("BER: it breaks off: a length of" n"."); return .array~of(tag, b~substr(at, n), at + n)
::method split class                       /* the elements of a sequence -> .Array of .Array(tag, content) */
  use strict arg b
  out = .array~new; at = 1; do while at <= b~length; e = self~take(b, at); at = e[3]; out~append(e); end; return out
::method sortKey class                     /* text that sorts as the OID does */
  use strict arg oid
  numeric digits 12; out = ""; do n over oid~makeArray("."); out = out || d2c(n, 4); end; return out

/* what goes over the wire: version 1 or 2c, a community, a PDU.  binds: .Array of .Array(oid, SnmpValue) */
::class SnmpMessage public
::constant KINDS "GET GETNEXT RESPONSE SET TRAP1 GETBULK INFORM TRAP2 REPORT"
::attribute version
::attribute community
::attribute kind
::attribute id
::attribute status                         /* GETBULK: non-repeaters */
::attribute at                             /* GETBULK: max-repetitions */
::attribute binds
::attribute trap                           /* TRAP1: .Array(enterprise, agent, generic, specific, ticks) */
::method init
  use strict arg kind, community, binds = (.array~new), id = 0, version = "2c"
  self~kind = kind; self~community = community; self~binds = binds; self~id = id; self~version = version; self~status = 0; self~at = 0; self~trap = .nil
::method encode
  n = .SnmpBer; list = ""; do b over self~binds; list = list || n~wrap("30"x, n~wrap("06"x, n~oidBytes(b[1])) || b[2]~encode); end; list = n~wrap("30"x, list); k = self~KINDS~wordPos(self~kind) - 1
  if self~kind == "TRAP1" then do; t = self~trap; body = n~wrap("06"x, n~oidBytes(t[1])) || .SnmpValue~new("IPADDRESS", t[2])~encode || n~wrap("02"x, n~number(t[3])) || n~wrap("02"x, n~number(t[4])) || .SnmpValue~new("TIMETICKS", t[5])~encode || list; end
  else body = n~wrap("02"x, n~number(self~id)) || n~wrap("02"x, n~number(self~status)) || n~wrap("02"x, n~number(self~at)) || list
  return n~wrap("30"x, n~wrap("02"x, d2c(wordPos(self~version, "1 2c") - 1)) || n~wrap("04"x, self~community) || n~wrap(d2c(160 + k), body))
::method decode class                      /* SYNTAX 93.900 says what is wrong with it */
  use strict arg bytes
  n = .SnmpBer; e = n~take(bytes, 1); if e[1] \== "30"x | e[3] \= bytes~length + 1 then raise syntax 93.900 array("It is no SNMP message."); p = n~split(e[2]); if p~items < 1 then raise syntax 93.900 array("It is no SNMP message.")
  if p[1][1] \== "02"x then raise syntax 93.900 array("It is no SNMP message."); v = n~toNumber(p[1][2]); if v \= 0 & v \= 1 then raise syntax 93.900 array("VERSION" v "is not here."); if p~items \= 3 then raise syntax 93.900 array("It is no SNMP message."); if p[2][1] \== "04"x then raise syntax 93.900 array("It is no SNMP message.")
  k = p[3][1]~c2d - 160; if k < 0 | k > 8 then raise syntax 93.900 array("It has no PDU that is known."); kind = .SnmpMessage~KINDS~word(k + 1); f = n~split(p[3][2])
  if kind == "TRAP1" then do; if f~items \= 6 then raise syntax 93.900 array("A trap has 6 parts."); if f[1][1] \== "06"x | f[2][1] \== "40"x | f[3][1] \== "02"x | f[4][1] \== "02"x | f[5][1] \== "43"x then raise syntax 93.900 array("A trap has other parts."); list = f[6]; end
  else do; if f~items \= 4 then raise syntax 93.900 array("A PDU has 4 parts."); do i = 1 to 3; if f[i][1] \== "02"x then raise syntax 93.900 array("A PDU has 3 numbers."); end; list = f[4]; end
  if list[1] \== "30"x then raise syntax 93.900 array("It has no list of values."); binds = .array~new
  do b over n~split(list[2]); if b[1] \== "30"x then raise syntax 93.900 array("A value has no name."); q = n~split(b[2]); if q~items \= 2 then raise syntax 93.900 array("A value has a name and a value."); if q[1][1] \== "06"x then raise syntax 93.900 array("A value has no name."); binds~append(.array~of(n~toOid(q[1][2]), .SnmpValue~decode(q[2][1], q[2][2]))); end
  m = self~new(kind, p[2][2], binds, 0, word("1 2c", v + 1))
  if kind == "TRAP1" then m~trap = .array~of(n~toOid(f[1][2]), .SnmpValue~decode("40"x, f[2][2])~value, n~toNumber(f[3][2]), n~toNumber(f[4][2]), n~toNumber(f[5][2]))
  else do; m~id = n~toNumber(f[1][2]); m~status = n~toNumber(f[2][2]); m~at = n~toNumber(f[3][2]); end
  return m
/* a trap of either version as v2 has it (RFC 3584): its OID, and its own values */
::method trapOid
  if self~kind == "TRAP1" then do; t = self~trap; if t[3] < 6 then return "1.3.6.1.6.3.1.1.5."t[3] + 1; return t[1]".0."t[4]; end
  do b over self~binds; if b[1] == "1.3.6.1.6.3.1.1.4.1.0" then return b[2]~value; end; return ""

/* The agent's half.  view: get(oid) -> SnmpValue or .nil; next(oid) -> oid or .nil; knows(oid): is there such an object, if not this instance; set(oid, value, really) -> "" or the name of
   an error.  door: rights(community, from) -> READ, WRITE, NONE, or .nil when nobody has that community; refused(community, from) hears of it.  */
::class SnmpAgentWire public
::constant ERRORS "tooBig noSuchName badValue readOnly genErr noAccess wrongType wrongLength wrongEncoding wrongValue noCreation inconsistentValue resourceUnavailable commitFailed undoFailed authorizationError notWritable inconsistentName"
::constant LARGEST 1472                    /* what one Ethernet frame carries */
::attribute counts get
::method init
  expose view door counts
  use strict arg view, door
  counts = .directory~new; do n over .array~of("IN", "OUT", "VERSIONS", "NAMES", "USES", "PARSE"); counts[n] = 0; end
::method answer                            /* the bytes of the answer, or .nil: silence */
  expose view door counts
  use strict arg bytes, from
  counts["IN"] += 1; signal on syntax name bad; m = .SnmpMessage~decode(bytes); signal off syntax
  if wordPos(m~kind, "GET GETNEXT SET GETBULK") = 0 | m~kind == "GETBULK" & m~version == "1" then return .nil
  rights = door~rights(m~community, from); if rights == .nil then do; counts["NAMES"] += 1; door~refused(m~community, from); return .nil; end
  r = .SnmpMessage~new("RESPONSE", m~community, m~binds, m~id, m~version); signal on syntax name failed
  select
    when rights == "NONE" | m~kind == "SET" & rights \== "WRITE" then do; counts["USES"] += 1; if m~version == "1" then self~fault(r, "noSuchName", 1); else self~fault(r, "noAccess", 1); end
    when m~kind == "SET" then self~setAll(m, r)
    when m~kind == "GETBULK" then self~bulk(m, r)
    otherwise self~read(m, r)
  end
  b = r~encode; if b~length > self~LARGEST then do; r~binds = .array~new; if m~version == "1" then r~binds = m~binds; self~fault(r, "tooBig", 0); b = r~encode; end
  counts["OUT"] += 1; return b
bad:
  t = condition("O")~message; if t~pos("VERSION") > 0 then counts["VERSIONS"] += 1; else counts["PARSE"] += 1; return .nil
failed:                                    /* the manager hears that it was not his fault; the owner gets to know why */
  why = condition("O"); if door~hasMethod("BROKEN") then door~broken(why); r~binds = m~binds; self~fault(r, "genErr", min(1, m~binds~items)); counts["OUT"] += 1; return r~encode
::method fault private
  use strict arg r, name, at
  r~status = self~ERRORS~wordPos(name); r~at = at
::method read private
  expose view
  use strict arg m, r
  out = .array~new
  do i = 1 to m~binds~items
    oid = m~binds[i][1]; v = .nil
    if m~kind == "GET" then v = view~get(oid)
    else do forever; oid = view~next(oid); if oid == .nil then leave; v = view~get(oid); if m~version == "1" & v~type == "COUNTER64" then iterate; leave; end      /* v1 has no such type: RFC 3584 4.2.2.1 */
    if v \== .nil then if m~version == "1" & v~type == "COUNTER64" then v = .nil
    if v == .nil & m~version == "1" then do; self~fault(r, "noSuchName", i); return; end
    if v == .nil then do; if m~kind == "GETNEXT" then v = .SnmpValue~new("ENDOFMIBVIEW"); else v = .SnmpValue~new(word("NOSUCHOBJECT NOSUCHINSTANCE", 1 + view~knows(oid))); end; if oid == .nil then oid = m~binds[i][1]
    out~append(.array~of(oid, v))
  end
  r~binds = out
::method bulk private                      /* as many as fit */
  expose view
  use strict arg m, r
  once = max(0, min(m~status, m~binds~items)); times = max(0, min(m~at, 200)); out = .array~new; size = 60 + m~community~length
  add = .array~new; do i = 1 to m~binds~items; add~append(m~binds[i][1]); end
  do t = 1 to max(times, 1)
    alive = 0
    do i = 1 to add~items
      if t > 1 & i <= once | i > once & times = 0 then iterate; oid = add[i]; next = view~next(oid); if next == .nil then v = .SnmpValue~new("ENDOFMIBVIEW"); else do; add[i] = next; oid = next; v = view~get(oid); alive += 1; end
      b = .array~of(oid, v); size += v~encode~length + .SnmpBer~oidBytes(oid)~length + 8; if size > self~LARGEST then do; r~binds = out; return; end; out~append(b)
    end
    if alive = 0 then leave
  end
  r~binds = out
::method setAll private                    /* all or nothing: first everything is judged */
  expose view
  use strict arg m, r
  do really over .array~of(.false, .true); do i = 1 to m~binds~items
    e = view~set(m~binds[i][1], m~binds[i][2], really); if e == "" then iterate
    if really then e = "commitFailed"
    if m~version == "1" then do; if wordPos(e, "wrongType wrongLength wrongEncoding wrongValue inconsistentValue") > 0 then e = "badValue"; else if wordPos(e, "noAccess noCreation notWritable inconsistentName") > 0 then e = "noSuchName"; else e = "genErr"; end
    self~fault(r, e, i); return
  end; end

/* The manager's half, as a transport of oorexx_snmp: SnmpSession and SnmpAgent of Snmp.cls work with it.
   map: its implementation map, which knows the types of what is set.  link: ask(bytes) -> the bytes of an answer, or .nil */
::class SnmpWireTransport public
::attribute community
::attribute version
::attribute asked get
::method init
  expose link map id asked
  use strict arg link, map, community, version = "2c"
  self~community = community; self~version = version; id = random(1, 99999) * 1000; asked = 0
::method exchange
  expose link id asked
  use strict arg kind, binds, a = 0, b = 0
  numeric digits 12; id += 1; asked += 1; m = .SnmpMessage~new(kind, self~community, binds, id, self~version); m~status = a; m~at = b; r = link~ask(m~encode); if r == .nil then raise syntax 93.900 array("SNMP: no answer.")
  r = .SnmpMessage~decode(r); if r~id \= id | r~kind \== "RESPONSE" then raise syntax 93.900 array("SNMP: an answer to another question."); return r
::method fail private
  use strict arg r
  name = .SnmpAgentWire~ERRORS~word(r~status); if name == "" then name = r~status; o = ""; if r~at > 0 & r~at <= r~binds~items then o = r~binds[r~at][1]; raise syntax 93.900 array("SNMP:" name o)
::method get
  use strict arg oid
  r = self~exchange("GET", .array~of(.array~of(oid~string, .SnmpValue~new("NULL")))); if self~version == "1" & r~status = 2 then return .nil; if r~status \= 0 then self~fail(r); v = r~binds[1][2]; if v~isException then return .nil; return v~value
::method set
  expose map
  use strict arg oid, value
  d = map~resolveOid(oid); if d == .nil then raise syntax 93.900 array("SNMP: the map does not know" oid", so its type is not known."); s = d[1]~syntax; type = "OCTETS"
  if wordPos(s, "INTEGER INTEGER32 TRUTHVALUE") > 0 then type = "INTEGER"; if s == "OBJECT IDENTIFIER" then type = "OID"; if wordPos(s, "IPADDRESS TIMETICKS GAUGE32 COUNTER32 COUNTER64") > 0 then type = s; if s == "GAUGE" | s == "COUNTER" then type = s"32"
  r = self~exchange("SET", .array~of(.array~of(oid~string, .SnmpValue~new(type, value~string)))); if r~status \= 0 then self~fail(r); return r~binds[1][2]~value
::method walkRaw                           /* everything under it, in order: .Array of .Array(oid, SnmpValue) */
  use strict arg base
  out = .array~new; at = base~string; pre = at"."
  do forever
    if self~version == "1" then r = self~exchange("GETNEXT", .array~of(.array~of(at, .SnmpValue~new("NULL")))); else r = self~exchange("GETBULK", .array~of(.array~of(at, .SnmpValue~new("NULL"))), 0, 25)
    if r~status = 2 & self~version == "1" then return out; if r~status \= 0 then self~fail(r); if r~binds~items = 0 then return out
    do b over r~binds; if b[2]~isException | \b[1]~abbrev(pre) then return out; if .SnmpBer~sortKey(b[1]) <<= .SnmpBer~sortKey(at) then raise syntax 93.900 array("SNMP: the agent goes round in a circle at" at); out~append(b); at = b[1]; end
  end
::method walk
  expose map
  use strict arg base
  package = map~class~package; s = package~findClass("SnmpVarBindSet")~new; do b over self~walkRaw(base); s~addRaw(b[1], b[2]~value, map); end; return s

/* a trap for SnmpAgent~acceptNotification: the OID, and the values as the map names them */
::routine snmpNotification public
  use strict arg bytes, map
  m = .SnmpMessage~decode(bytes); s = map~class~package~findClass("SnmpVarBindSet")~new; do b over m~binds; if wordPos(b[1], "1.3.6.1.2.1.1.3.0 1.3.6.1.6.3.1.1.4.1.0") = 0 then s~addRaw(b[1], b[2]~value, map); end
  return .array~of(m~trapOid, s, m)
