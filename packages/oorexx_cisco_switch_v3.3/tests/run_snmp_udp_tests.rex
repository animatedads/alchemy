/* run_snmp_udp_tests.rex - v3.3 UDP1 canonical form + SNMP agent.
   Architecture: Tom Dyer. Code: Muse. */
fails = 0; total = 0

/* --- UDP1 encode/decode canonical form (Claude's shape) --- */
call ck .UdpDatagram~encode(5000, "hello"), "UDP1 5000 68656C6C6F", -
  "UDP1 encode exact"
d = .UdpDatagram~decode("UDP1 161 3000")
call ck d["srcPort"], 161, "UDP1 decode srcPort"
call ck d["data"]~c2x, "3000", "UDP1 decode bytes"
call ck .UdpDatagram~frameSize("hello"), 47, "frame size 42+bytes"
call ck .UdpDatagram~decode("echo:hello"), .nil, "legacy token not UDP1"
call ck .UdpDatagram~decode("UDP1 x zz"), .nil, "malformed UDP1 refused"

/* --- topology: manager + server vlan 10, switch SVI .1 --- */
sw = .CiscoSwitch~new
sw~registerSnmp(.SnmpModule~new)
sw~cli(.array~of("enable","configure terminal","hostname SWSNMP", -
  "vlan 10","name SYSTEMS","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10","exit", -
  "interface vlan 10","ip address 10.0.10.1 255.255.255.0","exit", -
  "snmp-server community public RO", -
  "snmp-server community private RW", -
  "snmp-server location Lab rack 3", -
  "snmp-server contact ops@example", -
  "snmp-server host 10.0.10.50 public", -
  "snmp-server enable traps","end"))
mgr = .UdpEndpoint~new("NMS","0200.0000.0050","10.0.10.50",10,"NMS","Host")
srv = .UdpEndpoint~new("SRV","0200.0000.0010","10.0.10.10",10,"Server","Host")
c1 = .NetworkConnector~new("nms-drop")
c1~connect(mgr, sw~port(1), .NetworkConnector~fibre)
c2 = .NetworkConnector~new("srv-drop")
c2~connect(srv, sw~port(2), .NetworkConnector~fibre)
mgr~announce; srv~announce
mgr~bind(49152); mgr~bind(162)
srv~bind(7, .UdpEchoHandler~new)

/* UDP echo byte-exact incl binary */
blob = "00"x || "snmp-ish bytes" || "ff"x
dec = mgr~sendUdp(srv~macAddress, "10.0.10.10", 7, 49152, blob)
call ck (dec~pos("FORWARD")) > 0, 1, "udp forwarded"
dg = mgr~nextDatagram
call ck dg["data"], blob, "udp echo byte-exact"
call ck dg["srcPort"], 7, "udp reply srcPort"
call ck dg["size"], 42 + blob~length, "udp reply frame size 42+bytes"

/* unbound port dropped named */
mgr~sendUdp(srv~macAddress, "10.0.10.10", 9999, 49152, "x")
call ck srv~udpDropped, 1, "udp no-listener counted"

/* MTU: 3400-byte frame dropped at port MTU 1500 (Claude) */
big = copies("A", 3358)
dec = mgr~sendUdp(srv~macAddress, "10.0.10.10", 7, 49152, big)
call ck (dec~pos("DROP mtu-exceeded")) > 0, 1, "3400B frame MTU drop named"
call ck (dec~pos("size 3400")) > 0, 1, "MTU drop names size"

/* --- SNMP get sysDescr through the switch --- */
req = .SnmpManager~get("public", "1.3.6.1.2.1.1.1.0")
dec = mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
call ck (dec~pos("SNMP-REPLY")) > 0, 1, "snmp reply decision"
dg = mgr~nextDatagram
call ck dg["srcPort"], 161, "snmp reply from port 161"
resp = .SnmpManager~parse(dg["data"])
call ck resp["errorStatus"], 0, "snmp get no error"
call ck (resp["binds"][1]["value"]["value"]~pos("SWSNMP")) > 0, 1, -
  "sysDescr names hostname"

/* sysUpTime + sysName + ifNumber */
req = .SnmpManager~get("public", "1.3.6.1.2.1.1.5.0")
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"][1]["value"]["value"], "SWSNMP", "sysName get"
req = .SnmpManager~get("public", "1.3.6.1.2.1.2.1.0")
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"][1]["value"]["value"], 26, "ifNumber 24 ports + 2 SVIs"

/* walk system group via getNext */
oid = "1.3.6.1.2.1.1"
seen = ""
do i = 1 to 7
  req = .SnmpManager~getNext("public", oid)
  mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
  resp = .SnmpManager~parse(mgr~nextDatagram["data"])
  oid = resp["binds"][1]["oid"]
  seen = seen oid
end
call ck (seen~pos("1.3.6.1.2.1.1.1.0")) > 0, 1, "walk reaches sysDescr"
call ck (seen~pos("1.3.6.1.2.1.1.7.0")) > 0, 1, "walk reaches sysServices"

/* ifTable: ifDescr.1 and ifOperStatus.1 */
req = .SnmpManager~get("public", "1.3.6.1.2.1.2.2.1.2.1")
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"][1]["value"]["value"], "GigabitEthernet0/1", -
  "ifDescr.1"
req = .SnmpManager~get("public", "1.3.6.1.2.1.2.2.1.8.1")
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"][1]["value"]["value"], 1, "ifOperStatus up"

/* getBulk */
b = .directory~new; b["oid"] = "1.3.6.1.2.1.1"
b["value"] = .SnmpBer~value("null","")
req = .SnmpManager~request(1, "public", 165, 7, 0, 3, .array~of(b))
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"]~items, 3, "getBulk 3 repetitions"
call ck resp["binds"][3]["oid"], "1.3.6.1.2.1.1.3.0", "getBulk third oid"

/* unknown oid: v2 noSuchObject, v1 noSuchName */
req = .SnmpManager~get("public", "1.3.6.1.2.1.99.1.0")
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"][1]["value"]["type"], "noSuchObject", "v2 noSuchObject"
req = .SnmpManager~get("public", "1.3.6.1.2.1.99.1.0", 0)
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["errorStatus"], 2, "v1 noSuchName"

/* wrong community: silent, counted */
before = mgr~datagramCount
req = .SnmpManager~get("wrongone", "1.3.6.1.2.1.1.1.0")
dec = mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
call ck (dec~pos("DROP snmp-silent")) > 0, 1, "wrong community silent drop"
call ck mgr~datagramCount, before, "wrong community no reply"
call ck sw~snmpModule~counters["badCommunity"], 1, "badCommunity counted"

/* RO set refused, RW set sysLocation + ifAdminStatus */
req = .SnmpManager~set("public", "1.3.6.1.2.1.1.6.0", -
  .SnmpBer~value("octet-string","Hacked"))
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["errorStatus"], 6, "RO set noAccess"
req = .SnmpManager~set("private", "1.3.6.1.2.1.1.6.0", -
  .SnmpBer~value("octet-string","Rack 9"))
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["errorStatus"], 0, "RW set sysLocation ok"
req = .SnmpManager~get("public", "1.3.6.1.2.1.1.6.0")
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["binds"][1]["value"]["value"], "Rack 9", "sysLocation stuck"
/* set read-only object refused */
req = .SnmpManager~set("private", "1.3.6.1.2.1.1.3.0", -
  .SnmpBer~value("timeticks", 5))
mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
resp = .SnmpManager~parse(mgr~nextDatagram["data"])
call ck resp["errorStatus"], 17, "set sysUpTime notWritable"

/* ACL deny udp eq 161 stops SNMP (Claude) */
sw~cli(.array~of("enable","configure terminal", -
  "ip access-list extended NOSNMP", -
  "deny udp any host 10.0.10.1 eq 161", -
  "permit ip any any","exit", -
  "interface GigabitEthernet0/1","ip access-group NOSNMP in","end"))
req = .SnmpManager~get("public", "1.3.6.1.2.1.1.1.0")
dec = mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
call ck (dec~pos("DROP acl-in")) > 0, 1, "ACL deny udp eq 161"
sw~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/1","no ip access-group NOSNMP in","end"))

/* traps: shutdown Gi0/3 -> linkDown trap to manager 162 */
do while mgr~nextDatagram \= .nil; end
sw~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/3","shutdown","end"))
dg = mgr~nextDatagram
call ck dg \= .nil, 1, "linkDown trap received"
if dg \= .nil then do
  trap = .SnmpManager~parse(dg["data"])
  call ck trap["pduTag"], 167, "trap PDU v2"
  call ck trap["binds"][2]["value"]["value"], -
    "1.3.6.1.6.3.1.1.5.2", "linkDown trap oid"
  call ck dg["dstPort"], 162, "trap to port 162"
end
/* config change trap */
do while mgr~nextDatagram \= .nil; end
sw~cli(.array~of("enable","configure terminal","hostname SWSNMP2","end"))
dg = mgr~nextDatagram
call ck dg \= .nil, 1, "config-change trap received"
if dg \= .nil then do
  trap = .SnmpManager~parse(dg["data"])
  call ck (trap["binds"][3]["value"]["value"]~pos("hostname")) > 0, 1, -
    "config trap names command"
end
/* linkUp trap */
do while mgr~nextDatagram \= .nil; end
sw~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/3","no shutdown","end"))
dg = mgr~nextDatagram
call ck dg \= .nil, 1, "linkUp trap received"
if dg \= .nil then do
  trap = .SnmpManager~parse(dg["data"])
  call ck trap["binds"][2]["value"]["value"], -
    "1.3.6.1.6.3.1.1.5.3", "linkUp trap oid"
end

/* show snmp + running-config */
out = sw~cli(.array~of("enable","show snmp"))~makeString("L")
call ck (out~pos("badCommunity 1")) > 0, 1, "show snmp counters"
out = sw~cli(.array~of("enable","show running-config"))~makeString("L")
call ck (out~pos("snmp-server community public RO")) > 0, 1, -
  "running-config community"
call ck (out~pos("snmp-server host 10.0.10.50 public")) > 0, 1, -
  "running-config trap host"

/* module not loaded refused by name */
sw2 = .CiscoSwitch~new
out = sw2~cli(.array~of("enable","configure terminal", -
  "snmp-server community public RO","end"))~makeString("L")
call ck (out~pos("SNMP module not loaded")) > 0, 1, -
  "snmp without module refused named"

say "SNMP/UDP tests:" total - fails "/" total "passed"
if fails > 0 then exit 1
say "ALL PASS"
exit 0

ck:
  total = total + 1
  if arg(1) \== arg(2) then do
    fails = fails + 1
    say "FAIL" arg(3) "got ["arg(1)"] want ["arg(2)"]"
  end
  return

::class UdpEchoHandler
::method onDatagram
  use arg endpoint, dg
  return endpoint~sendUdp(dg["srcMac"], dg["srcIp"], dg["srcPort"], -
    dg["dstPort"], dg["data"])
::requires "Udp.cls"
::requires "Snmp.cls"
