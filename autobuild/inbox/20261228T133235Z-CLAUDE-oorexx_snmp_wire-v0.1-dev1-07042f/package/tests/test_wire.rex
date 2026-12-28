/* test_wire.rex - the bytes of SNMP, an agent and a manager without a network, and over the UDP of this machine.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
say "bytes"
do n over .array~of(0, 127, 128, -1, -128, -129, 255, 65535, 2147483647); b = .SnmpBer~number(n); call check "number" n, .SnmpBer~toNumber(b) = n; end; call check "128 has two bytes", .SnmpBer~number(128)~c2x == "0080"; call check "-1 has one", .SnmpBer~number(-1)~c2x == "FF"
do o over .array~of("1.3.6.1.2.1.1.1.0", "2.999.4294967295", "0.0", "1.39.128.16384"); call check "OID" o, .SnmpBer~toOid(.SnmpBer~oidBytes(o)) == o; end; call check "RFC: 1.3.6.1.2.1.1.1.0", .SnmpBer~oidBytes("1.3.6.1.2.1.1.1.0")~c2x == "2B06010201010100"; call check "2.999 as X.690 has it", .SnmpBer~oidBytes("2.999.3")~c2x == "883703"
do o over .array~of("1", "1.40", "3.1", "1.3.x", "", "1.3.4294967296", "1.3..6"); call check "no OID:" o, fails("oid", o); end
do t over .array~of("INTEGER 2147483648", "INTEGER x", "GAUGE32 -1", "COUNTER32 4294967296", "IPADDRESS 1.2.3", "IPADDRESS 1.2.3.256", "FLOAT 1"); call check "no value:" t, fails("value", t); end; call check "Counter64", .SnmpValue~decode("46"x, .SnmpValue~new("COUNTER64", 18446744073709551615)~encode~substr(3))~value == "18446744073709551615"
/* three messages as Net-SNMP 5.9.4 sent them, 28 December 2026 */
m = .SnmpMessage~decode("302A0201000407616C6368656D79A01C02041660CAA7020100020100300E300C06082B060102010105000500"x); call check "Net-SNMP: get, v1", m~kind == "GET" & m~version == "1" & m~community == "alchemy" & m~binds[1][1] == "1.3.6.1.2.1.1.5.0" & m~encode~c2x == "302A0201000407616C6368656D79A01C02041660CAA7020100020100300E300C06082B060102010105000500", m~encode~c2x
m = .SnmpMessage~decode("302A0201010407616C6368656D79A51C0204355A317802010002010A300E300C06082B060102010105000500"x); call check "Net-SNMP: bulk", m~kind == "GETBULK" & m~version == "2c" & m~at = 10 & m~encode~c2x == "302A0201010407616C6368656D79A51C0204355A317802010002010A300E300C06082B060102010105000500", m~encode~c2x
m = .SnmpMessage~decode("30670201010404626F7373A35C020428834965020100020100304E300F06082B060102010104000403546F6D301606082B06010401090300060A2B060104018FFFFFFF7F301006082B0601040109010040040A000005301106082B06010401090200420500FFFFFFFF"x); call check "Net-SNMP: set with four types", m~kind == "SET" & m~binds~items = 4 & m~binds[1][2]~value == "Tom" & m~binds[2][2]~value == "1.3.6.1.4.1.4294967295" & m~binds[3][2]~type m~binds[3][2]~value == "IPADDRESS 10.0.0.5" & m~binds[4][2]~type m~binds[4][2]~value == "GAUGE32 4294967295" & m~encode~c2x == "30670201010404626F7373A35C020428834965020100020100304E300F06082B060102010104000403546F6D301606082B06010401090300060A2B060104018FFFFFFF7F301006082B0601040109010040040A000005301106082B06010401090200420500FFFFFFFF", m~encode~c2x
say "a table"
t = .SnmpTable~new; do x over .array~of("1.3.6.1.2.1.1.5.0 OCTETS BOX", "1.3.6.1.2.1.1.4.0 OCTETS Tom", "1.3.6.1.2.1.2.2.1.1.2 INTEGER 2", "1.3.6.1.2.1.2.2.1.1.10 INTEGER 10", "1.3.6.1.2.1.2.2.1.8.2 INTEGER 1", "1.3.6.1.2.1.2.2.1.8.10 INTEGER 2", "1.3.6.1.2.1.31.1.1.1.6.2 COUNTER64 18446744073709551615"); parse var x o k v; t~put(o, k, v); end
at = "1.3"; seen = ""; do forever; at = t~next(at); if at == .nil then leave; seen = seen at~substr(13); end; call check "2 comes before 10", seen == " 1.4.0 1.5.0 2.2.1.1.2 2.2.1.1.10 2.2.1.8.2 2.2.1.8.10 31.1.1.1.6.2", seen
call check "knows the object", t~knows("1.3.6.1.2.1.1.5.7") & \t~knows("1.3.6.1.2.1.1.99.0"); t~writable("1.3.6.1.2.1.1.4.0", .Writer~new(t)); f = .Filled~new; f~maxAge = 60; call check "a table that fills itself", f~get("1.3.6.1.2.1.1.3.0")~value = 1 & f~get("1.3.6.1.2.1.1.3.0")~value = 1; f~forget; call check "  again after forget", f~get("1.3.6.1.2.1.1.3.0")~value = 2
say "agent and manager"
door = .Door~new; a = .SnmpAgentWire~new(t, door); link = .Straight~new(a); map = .SnmpImplementationMap~new("test"); map~addObject(.SnmpObjectDefinition~new("sysContact", "1.3.6.1.2.1.1.4.0", "SCALAR", "DisplayString", "READ-WRITE"))
w = .SnmpWireTransport~new(link, map, "alchemy"); w1 = .SnmpWireTransport~new(link, map, "alchemy", "1"); boss = .SnmpWireTransport~new(link, map, "boss")
call check "get", w~get("1.3.6.1.2.1.1.5.0") == "BOX"; call check "  nothing there", w~get("1.3.6.1.2.1.1.9.0") == .nil & w1~get("1.3.6.1.2.1.1.9.0") == .nil; call check "walk", w~walkRaw("1.3.6.1.2.1")~items = 7, w~walkRaw("1.3.6.1.2.1")~items; call check "  version 1 has no Counter64", w1~walkRaw("1.3.6.1.2.1")~items = 6, w1~walkRaw("1.3.6.1.2.1")~items; call check "  a part of it", w~walkRaw("1.3.6.1.2.1.2.2.1.8")~items = 2
call check "Counter64", w~get("1.3.6.1.2.1.31.1.1.1.6.2") == "18446744073709551615"; call check "set needs WRITE", refused("w~set", w); call check "set", boss~set("1.3.6.1.2.1.1.4.0", "Ada") == "Ada" & w~get("1.3.6.1.2.1.1.4.0") == "Ada"
r = boss~exchange("SET", .array~of(.array~of("1.3.6.1.2.1.1.4.0", .SnmpValue~new("INTEGER", 5)))); call check "wrongType", r~status = 7; r = boss~exchange("SET", .array~of(.array~of("1.3.6.1.2.1.1.4.0", .SnmpValue~new("OCTETS", "Eve")), .array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("OCTETS", "X")))); call check "all or nothing", r~status = 17 & r~at = 2 & w~get("1.3.6.1.2.1.1.4.0") == "Ada"
call check "a stranger: silence, and the door hears", refused("w~get", .SnmpWireTransport~new(link, map, "public")) & door~count = 1; call check "  *NONE", refused("w~get", .SnmpWireTransport~new(link, map, "shut")); call check "counted", a~counts["NAMES"] = 1 & a~counts["IN"] > 10
box = .SnmpAgent~new("box", .SnmpSession~new(w, map), map); call check "the objects of oorexx_snmp", box~sysContact == "Ada"
m = .SnmpMessage~new("TRAP1", "traps", .array~of(.array~of("1.3.6.1.2.1.1.4.0", .SnmpValue~new("OCTETS", "x"))), 0, "1"); m~trap = .array~of("1.3.6.1.6.3.1.1.5", "10.0.0.1", 2, 0, 77); x = snmpNotification(m~encode, map); call check "a trap of version 1 as version 2 names it", x[1] == "1.3.6.1.6.3.1.1.5.3" & x[2]~items~items = 1 & x[3]~trap[5] = 77
m = .SnmpMessage~new("TRAP2", "traps", .array~of(.array~of("1.3.6.1.2.1.1.3.0", .SnmpValue~new("TIMETICKS", 5)), .array~of("1.3.6.1.6.3.1.1.4.1.0", .SnmpValue~new("OID", "1.3.6.1.6.3.1.1.5.4")))); call check "a trap of version 2", snmpNotification(m~encode, map)[1] == "1.3.6.1.6.3.1.1.5.4"
say "rubbish"
good = .SnmpMessage~new("GET", "alchemy", .array~of(.array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("NULL"))), 7)~encode; x = random(1, 1, 4); fine = .true
do 600; b = good; do random(1, 4); b = b~overlay(d2c(random(0, 255)), random(1, b~length)); end; if random(1, 3) = 1 then b = b~left(random(0, b~length)); r = a~answer(b, "x"); if r \== .nil then if .SnmpMessage~decode(r)~kind \== "RESPONSE" then fine = .false; end; call check "600 damaged questions: an answer or silence", fine & a~counts["PARSE"] > 100
say "over UDP"
s = .Socket~new("AF_INET", "SOCK_DGRAM"); do p = 21501 to 21539 until s~bind(.InetAddress~new("127.0.0.1", p)) = 0; end; link = .SnmpHostLink~new("127.0.0.1", p, 1, 1); link~between = .Host~new(s, a); u = .SnmpWireTransport~new(link, map, "alchemy"); call check "get", u~get("1.3.6.1.2.1.1.5.0") == "BOX"; call check "a stranger waits for nothing", refused("w~get", .SnmpWireTransport~new(link, map, "public")); ignore = s~close
say; say .checks "checks," .bad "failed"; exit .bad > 0
refused: signal on syntax name yes; if arg(1) == "w~set" then x = arg(2)~set("1.3.6.1.2.1.1.4.0", "x"); else x = arg(2)~get("1.3.6.1.2.1.1.5.0"); return .false
yes: return .true
fails: signal on syntax name yes; if arg(1) == "oid" then x = .SnmpBer~oidBytes(arg(2)); else x = .SnmpValue~new(arg(2)~word(1), arg(2)~subWord(2)); return .false
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::class Door
::attribute count
::method init
  self~count = 0
::method rights
  use strict arg community, from
  select case community; when "alchemy" then return "READ"; when "boss" then return "WRITE"; when "shut" then return "NONE"; otherwise return .nil; end
::method refused
  self~count += 1
::class Writer
::method init
  expose t
  use strict arg t
::method judge
  if arg(2)~type \== "OCTETS" then return "wrongType"; return ""
::method write
  expose t
  use strict arg oid, value
  t~put(oid, "OCTETS", value~value)
::class Filled subclass SnmpTable
::method fill
  expose n
  if \var("N") then n = 0; n += 1; self~put("1.3.6.1.2.1.1.3.0", "TIMETICKS", n)
::class Straight
::method init
  expose a
  use strict arg a
::method ask
  expose a
  return a~answer(arg(1), "10.0.0.9")
::class Host
::method init
  expose s a
  use strict arg s, a
::method turn
  expose s a
  if s~select(.array~of(s), .array~new, .array~new, 0) < 1 then return; w = .InetAddress~new("0.0.0.0", 0); b = s~recvFrom(4096, w); r = a~answer(b, w~address); if r \== .nil then do; to. = w~makeStem; ignore = SockSendTo(s~string, r, "to.!"); end
::requires "Snmp.cls"
::requires "SnmpTable.cls"
::requires "SnmpHostLink.cls"
