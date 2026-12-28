/* demo_snmp.rex - UDP1 + SNMP agent through the switch, v3.3.
   Architecture: Tom Dyer. Code: Muse. */
sw = .CiscoSwitch~new
sw~registerSnmp(.SnmpModule~new)
sw~cli(.array~of("enable","configure terminal","hostname DEMOSW", -
  "vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface vlan 10","ip address 10.0.10.1 255.255.255.0","exit", -
  "snmp-server community public RO", -
  "snmp-server host 10.0.10.50 public", -
  "snmp-server enable traps","end"))
mgr = .UdpEndpoint~new("NMS","0200.0000.0050","10.0.10.50",10,"NMS","Host")
c = .NetworkConnector~new("nms-drop")
say c~connect(mgr, sw~port(1), .NetworkConnector~fibre)
mgr~announce; mgr~bind(49152); mgr~bind(162)
oid = "1.3.6.1.2.1.1"
do i = 1 to 7
  req = .SnmpMessage~new("GETNEXT", "public", .array~of(.array~of(oid, .SnmpValue~new("NULL"))), 1, "2c")~encode
  mgr~sendUdp(sw~hwMac, "10.0.10.1", 161, 49152, req)
  resp = .SnmpMessage~decode(mgr~nextDatagram["data"])
  oid = resp~binds[1][1]
  say oid "=" resp~binds[1][2]~value
end
say "shutting Gi0/2: watch for linkDown trap"
sw~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/2","shutdown","end"))
dg = mgr~nextDatagram
trap = .SnmpMessage~decode(dg["data"])
say "trap" trap~binds[2][2]~value "to port" dg["dstPort"]
say sw~cli(.array~of("enable","show snmp"))[2]
::requires "Udp.cls"
::requires "SwitchSnmp.cls"
