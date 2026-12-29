/* test_snmp.rex - the SNMP agent; the objects of oorexx_snmp ask it over the switch of the laboratory.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; .local~turn = .Wheel~new
say "bytes"
do n over .array~of(0, 127, 128, -1, -128, -129, 255, 65535, 2147483647); b = .SnmpBer~number(n); call check "number" n, .SnmpBer~toNumber(b) = n; end; call check "128 has two bytes", .SnmpBer~number(128)~c2x == "0080"; call check "-1 has one", .SnmpBer~number(-1)~c2x == "FF"
do o over .array~of("1.3.6.1.2.1.1.1.0", "2.999.4294967295", "0.0", "1.39.128.16384"); call check "OID" o, .SnmpBer~toOid(.SnmpBer~oidBytes(o)) == o; end; call check "RFC: 1.3.6.1.2.1.1.1.0", .SnmpBer~oidBytes("1.3.6.1.2.1.1.1.0")~c2x == "2B06010201010100"; call check "2.999 as X.690 has it", .SnmpBer~oidBytes("2.999.3")~c2x == "883703"
do o over .array~of("1", "1.40", "3.1", "1.3.x", "", "1.3.4294967296", "1.3..6"); call check "no OID:" o, fails("oid", o); end
do t over .array~of("INTEGER 2147483648", "INTEGER x", "GAUGE32 -1", "COUNTER32 4294967296", "IPADDRESS 1.2.3", "IPADDRESS 1.2.3.256", "FLOAT 1"); call check "no value:" t, fails("value", t); end; call check "Counter64", .SnmpValue~decode("46"x, .SnmpValue~new("COUNTER64", 18446744073709551615)~encode~substr(3))~value == "18446744073709551615"
/* three messages as Net-SNMP 5.9.4 sent them, 28 December 2026 */
m = .SnmpMessage~decode("302A0201000407616C6368656D79A01C02041660CAA7020100020100300E300C06082B060102010105000500"x); call check "Net-SNMP: get, v1", m~kind == "GET" & m~version == "1" & m~community == "alchemy" & m~binds[1][1] == "1.3.6.1.2.1.1.5.0" & m~encode~c2x == "302A0201000407616C6368656D79A01C02041660CAA7020100020100300E300C06082B060102010105000500", m~encode~c2x
m = .SnmpMessage~decode("302A0201010407616C6368656D79A51C0204355A317802010002010A300E300C06082B060102010105000500"x); call check "Net-SNMP: bulk", m~kind == "GETBULK" & m~version == "2c" & m~at = 10 & m~encode~c2x == "302A0201010407616C6368656D79A51C0204355A317802010002010A300E300C06082B060102010105000500", m~encode~c2x
m = .SnmpMessage~decode("30670201010404626F7373A35C020428834965020100020100304E300F06082B060102010104000403546F6D301606082B06010401090300060A2B060104018FFFFFFF7F301006082B0601040109010040040A000005301106082B06010401090200420500FFFFFFFF"x); call check "Net-SNMP: set with four types", m~kind == "SET" & m~binds~items = 4 & m~binds[1][2]~value == "Tom" & m~binds[2][2]~value == "1.3.6.1.4.1.4294967295" & m~binds[3][2]~type m~binds[3][2]~value == "IPADDRESS 10.0.0.5" & m~binds[4][2]~type m~binds[4][2]~value == "GAUGE32 4294967295" & m~encode~c2x == "30670201010404626F7373A35C020428834965020100020100304E300F06082B060102010104000403546F6D301606082B06010401090300060A2B060104018FFFFFFF7F301006082B0601040109010040040A000005301106082B06010401090200420500FFFFFFFF", m~encode~c2x
say "the commands"
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); lab = .As400Lab~new(s, root); .local~lab = lab; me = "10.0.10.10"; v = s~network~server("*SNMP")
call shows "CFGTCPSNMP", "the agent answers nobody"; call ok "ADDCOMSNMP 'alchemy'"; call refuses "ADDCOMSNMP 'alchemy'", "ALC0091", "twice"; call ok "ADDCOMSNMP COM('boss') INTNETADR('10.0.10.5') OBJACC(*WRITE)"; call ok "ADDCOMSNMP COM('shut') OBJACC(*NONE)"; call refuses "ADDCOMSNMP X INTNETADR('10.0.10')", "CPD0084", "half an address"; call refuses "CHGCOMSNMP 'nobody' OBJACC(*READ)", "ALC0091", "no such community"
call ok "CHGSNMPA SYSCONTACT('Tom Dyer') SYSLOC('Paisley') TRPMGR(('10.0.10.5' '255.255.255.255' 'traps'))"; call shows "CFGTCPSNMP", "boss                              *WRITE     10.0.10.5"; call check "a community has small letters", s~network~rows("QASNMPTRP")[1][2] == "traps"
do arg1 over .array~of("'10.0.10.5'", "('10.0.10.5' 'traps')", "('10.0.10.5' '255.255.0.0' 'traps')", "(('1.2.3.4') '32' 'x')"); o = .j~do("CHGSNMPA TRPMGR(" || arg1 || ")"); call check "refused: TRPMGR" arg1, \o~ok, o~text; end; call check "  and the old one stays", s~network~rows("QASNMPTRP")~items = 1
o = .j~do("DSPJOBLOG")~text; call check "no community stands in the job log", o~pos("alchemy") = 0 & o~pos("boss") = 0 & o~pos("'traps'") = 0, o; call check "  but what else was asked does", o~pos("INTNETADR('10.0.10.5') OBJACC(*WRITE)") > 0, o
call ok "CRTUSRPRF ANN"; .local~j = s~newJob("A", "ANN"); call refuses "CFGTCPSNMP", "CPF2622", "ANN"; call refuses "ADDCOMSNMP X", "CPF2622", "ANN adds none"; call refuses "RUNSQL SQL('SELECT * FROM QUSRSYS/QASNMPCOM')", "CPF9802", "nor reads them by SQL"; .local~j = s~newJob("H", "QSECOFR"); call refuses "ADDUSRSNMP X", "ALC0040", "version 3"
say "over the switch"
call ok "CRTLINETH ETHLINE"; call ok "CRTLINETH SPARE"; call ok "ADDTCPIFC '10.0.10.10' ETHLINE"; call sw "configure terminal", "vlan 10", "exit", "interface range Gi0/1-3", "switchport access vlan 10", "end"; call ok "VRYCFG ETHLINE *LIN *ON"; ignore = lab~do("plug ETHLINE 1"); pc = station("PC1", "10.0.10.5", 2); other = station("PC2", "10.0.10.6", 3); ears = pc~ear(162)
map = .SnmpImplementationMapLoader~new~loadFile(.File~new(.context~package~findClass("SnmpAgent")~package~name)~parentFile~parent"/maps/ietf_minimal.json")
link = .Link~new(pc, me); w = .SnmpWireTransport~new(link, map, "alchemy"); call check "nobody hears", fails("get", w); o = .j~do("STRTCPSVR *SNMP"); call check "it listens at port 161", o~text~pos("SNMPD listens at 10.0.10.10:161.") > 0, o~text
a = .SnmpAgent~new("alchemy4", .SnmpSession~new(w, map), map); call check "router~name", a~name == s~name, a~name; call check "router~description", a~description~pos("AlchemyOS4") = 1, a~description; call check "router~sysContact", a~sysContact == "Tom Dyer"
got = ""; do l over a~interfaces; got = got l~description":"l~operStatus; end; call check "do line over router~interfaces", got~pos("LOOPBACK:down") > 0 & got~pos("ETHLINE:up") > 0 & got~pos("SPARE:down") > 0 | got~pos("LOOPBACK:up") > 0 & got~pos("ETHLINE:up") > 0, got
all = w~walkRaw("1.3.6.1.2.1"); call check "a walk of" all~items "values", all~items > 60; w1 = .SnmpWireTransport~new(link, map, "alchemy", "1"); old = w1~walkRaw("1.3.6.1.2.1"); same = all~items = old~items; if same then do i = 1 to all~items; if all[i][1] \== old[i][1] then same = .false; end; call check "  version 1 has the same names, one at a time", same, all~items old~items
call SysSleep 1.1; call check "the frames of the line (the agent makes its table once in a second)", w~get("1.3.6.1.2.1.2.2.1.11."numberOf("ETHLINE")) > 10; call check "  its adapter", w~get("1.3.6.1.2.1.2.2.1.6."numberOf("ETHLINE"))~c2x == line()~wire~macAddress~changeStr(".", ""); call check "no speed: it is not known", w~get("1.3.6.1.2.1.2.2.1.5."numberOf("ETHLINE")) == .nil; call check "the address and its line", w~get("1.3.6.1.2.1.4.20.1.2.10.0.10.10") = numberOf("ETHLINE")
call check "jobs", w~get("1.3.6.1.2.1.25.1.6.0") > 0; call ok "STRTCPSVR *TELNET"; t = .WireTerminal~new(pc, me); v~view~forget; call check "a connection", w~get("1.3.6.1.2.1.6.9.0") = 1 & w~walkRaw("1.3.6.1.2.1.6.13.1.4.10.0.10.10.23.10.0.10.5")~items = 1, w~get("1.3.6.1.2.1.6.9.0"); ignore = t~s~close
say "who may what"
call check "a community that is not there: silence", fails("get", .SnmpWireTransport~new(link, map, "public")); boss = .SnmpWireTransport~new(link, map, "boss"); call check "boss from his address", boss~get("1.3.6.1.2.1.1.5.0") == s~name; far = .Link~new(other, me); call check "  and from another", fails("get", .SnmpWireTransport~new(far, map, "boss")); call check "*NONE", fails("get", .SnmpWireTransport~new(link, map, "shut"))
call check "the operator hears of it, without the name", last("not let in") \== "" & last("not let in")~pos("public") = 0; call check "*READ sets nothing", fails("set", w); call check "boss does", boss~set("1.3.6.1.2.1.1.4.0", "Claude") == "Claude"; call check "  it is kept", s~network~rows("QASNMPATR")~toString \== "" & .j~do("CFGTCPSNMP")~text~pos("Claude") > 0
do x over .array~of("1.3.6.1.2.1.1.5.0 OCTETS X notWritable", "1.3.6.1.2.1.1.4.0 INTEGER 5 wrongType", "1.3.6.1.2.1.2.2.1.7.1 INTEGER 2 inconsistentValue", "1.3.6.1.2.1.2.2.1.7.2 INTEGER 3 wrongValue", "1.3.6.1.2.1.2.2.1.7.77 INTEGER 2 noCreation", "1.3.6.1.4.1.9.0 INTEGER 2 noCreation"); parse var x o k n e; r = boss~exchange("SET", .array~of(.array~of(o, .SnmpValue~new(k, n)))); call check "SET" x, .SnmpAgentWire~ERRORS~word(r~status) == e & r~at = 1, r~status; end
r = boss~exchange("SET", .array~of(.array~of("1.3.6.1.2.1.1.6.0", .SnmpValue~new("OCTETS", "Rome")), .array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("OCTETS", "X")))); call check "all or nothing", r~status = 17 & r~at = 2 & boss~get("1.3.6.1.2.1.1.6.0") == "Paisley"
r = w~exchange("GET", .array~of(.array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("NULL")), .array~of("1.3.6.1.2.1.1.99.0", .SnmpValue~new("NULL")), .array~of("1.3.6.1.2.1.1.5.7", .SnmpValue~new("NULL")))); call check "no such object, no such instance", r~binds[1][2]~value == s~name & r~binds[2][2]~type == "NOSUCHOBJECT" & r~binds[3][2]~type == "NOSUCHINSTANCE", r~binds[3][2]~type
r = w1~exchange("GET", .array~of(.array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("NULL")), .array~of("1.3.6.1.2.1.1.99.0", .SnmpValue~new("NULL")))); call check "  version 1: noSuchName 2", r~status = 2 & r~at = 2, r~status r~at; many = .array~new; do 80; many~append(.array~of("1.3.6.1.2.1.1.1.0", .SnmpValue~new("NULL"))); end; r = w~exchange("GET", many); call check "  too much for one frame", r~status = 1 & r~binds~items = 0, r~status
say "traps, and a line that a manager varies"
got = heard(ears); call check "a cold start and a refused community", got[1]~trapOid == "1.3.6.1.6.3.1.1.5.1" & got[1]~community == "traps" & got[2]~trapOid == "1.3.6.1.6.3.1.1.5.5", got~items
log = .Listener~new; ba = .SnmpAgent~new("boss", .SnmpSession~new(boss, map), map); spare = ba~interfaces[numberOf("SPARE")]; spare~on("linkUp", log, "heard"); spare~on("linkDown", log, "heard"); spare~adminStatus = "up"; call check "wan~adminStatus = 'up' varies SPARE on", s~qsys~find("SPARE", "*LIND")~status == "ACTIVE", s~qsys~find("SPARE", "*LIND")~status; spare~adminStatus = "down"; call check "  and off", s~qsys~find("SPARE", "*LIND")~status == "VARIED OFF"
n = heard(ears)
do m over n; x = snmpNotification(m~encode, map); ignore = ba~acceptNotification(x[1], x[2]); end; call check "the events reach the object: up, down", log~got == " INTERFACE.LINK.UP INTERFACE.LINK.DOWN", log~got n~items; call check "  the operator knows who it was", last("SPARE is to be down by a manager") \== ""
call check "the last SET cuts its own branch", fails("branch", boss); call check "  the line is off", line()~status == "VARIED OFF"; call ok "VRYCFG ETHLINE *LIN *ON"; call check "  and here it answers again", boss~get("1.3.6.1.2.1.1.5.0") == s~name
say "rubbish"
good = .SnmpMessage~new("GET", "alchemy", .array~of(.array~of("1.3.6.1.2.1.1.5.0", .SnmpValue~new("NULL"))), 7)~encode; x = random(1, 1, 4); fine = .true; k = v~wire~counts["PARSE"]
do 400; b = good; do random(1, 4); b = b~overlay(d2c(random(0, 255)), random(1, b~length)); end; if random(1, 3) = 1 then b = b~left(random(0, b~length)); r = v~wire~answer(b, "10.0.10.5"); if r \== .nil then do; m = .SnmpMessage~decode(r); if m~kind \== "RESPONSE" then fine = .false; end; end; call check "400 damaged questions: an answer or silence", fine; call check "  they are counted", v~wire~counts["PARSE"] > k
call check "an answer is no question", v~wire~answer(.SnmpMessage~new("RESPONSE", "alchemy")~encode, "10.0.10.5") == .nil
call sw "configure terminal", "ip access-list extended NOSNMP", "deny udp any host 10.0.10.10 eq 161", "permit ip any any", "exit", "interface Gi0/2", "ip access-group NOSNMP in", "end"; call check "an access list of the switch stops it", fails("get", w); call ok "ENDTCPSVR *SNMP"; call check "ended", fails("get", .SnmpWireTransport~new(far, map, "alchemy"))
lab~powerDown; s~powerDown
say "at the host"
s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); do p = 21361 to 21399; v = .As400SnmpServer~new(s, p); s~network~server = v; if .j~do("STRTCPSVR *SNMP")~ok then leave; end; .local~srv = v; link = .SnmpHostLink~new("127.0.0.1", p, 2, 1); link~between = .HostWheel~new; w = .SnmpWireTransport~new(link, map, "alchemy"); call check "the settings are kept", w~get("1.3.6.1.2.1.1.4.0") == "Claude"; call check "  boss is for another address", fails("get", .SnmpWireTransport~new(link, map, "boss")); call shows "NETSTAT *CNN", "127.0.0.1:"p
call ok "RUNSQL SQL('UPDATE QUSRSYS/QASNMPCOM SET ACCESS = ''*NONE'' WHERE COMMUNITY = ''alchemy''')"; call check "what SQL changed counts at once", fails("get", w)
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
station: st = .As400Station~new(arg(1), "0200.0000.00A"arg(3), arg(2)); r = .s~network~cable(arg(1))~connect(st, .lab~switch~port(arg(3)), "copper"); return st
line: return .s~qsys~find("ETHLINE", "*LIND")
numberOf: return .s~network~server("*SNMP")~view~indexOf(arg(1))
last: do m over .s~operatorQueue~messages; if m~string~pos(arg(1)) > 0 then return m~string; end; return ""
heard: out = .array~new; do while arg(1)~hasNews; out~append(.SnmpMessage~decode(arg(1)~take[1])); end; return out
fails: procedure expose map
  signal on syntax name yes
  select case arg(1)
    when "oid" then x = .SnmpBer~oidBytes(arg(2))
    when "value" then x = .SnmpValue~new(arg(2)~word(1), arg(2)~subWord(2))
    when "get" then x = arg(2)~get("1.3.6.1.2.1.1.5.0")
    when "set" then x = arg(2)~set("1.3.6.1.2.1.1.4.0", "x")
    when "branch" then x = arg(2)~set("1.3.6.1.2.1.2.2.1.7."numberOf("ETHLINE"), 2)
  end
  return .false
yes: return .true
sw: do i = 1 to arg(); a = .lab~do("switch" arg(i)); do l over a; if l~strip~left(1) == "%" & l~pos("%LINK") = 0 then call check "the switch takes" arg(i), .false, l; end; end; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::class Link
::method init
  expose station address
  use strict arg station, address
::method ask
  expose station address
  return station~ask(address, 161, arg(1), .turn)
::class Listener
::attribute got
::method init
  self~got = ""
::method heard
  use arg e
  self~got = self~got e~type
::class HostWheel
::method turn
  ignore = .As400Server~turn(.array~of(.srv), 0.001)
::class Wheel
::method turn
  ignore = .lab~turn(0.001)
::requires "As400System.cls"
::requires "wire_clients.cls"
::requires "Snmp.cls"
::requires "SnmpWire.cls"
::requires "SnmpHostLink.cls"
