/* run_arp_linkstate_tests.rex - v3.4 Claude joint-loop findings:
   ARP reply for own SVI address; no-cable ports notconnect.
   Architecture: Tom Dyer. Code: Muse. */
fails = 0; total = 0

sw = .CiscoSwitch~new
sw~registerSnmp(.SnmpModule~new)
sw~cli(.array~of("enable","configure terminal","hostname CORE1", -
  "vlan 10","name SYSTEMS","exit", -
  "vlan 20","name OTHER","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 20","exit", -
  "interface vlan 10","ip address 10.0.10.1 255.255.255.0","exit", -
  "snmp-server community public RO","end"))
mgr = .TestHost~new("NMS","0200.0000.0050","10.0.10.50",10)
c1 = .NetworkConnector~new("nms-drop")
c1~connect(mgr~port, sw~port(1), .NetworkConnector~fibre)

/* 1. manager knows only the IP: ARP who-has gets the hwMac */
call ck mgr~arp("10.0.10.1"), sw~hwMac, "arp own SVI answered with hwMac"
d = mgr~sendFrame("FFFF.FFFF.FFFF","arp","10.0.10.50","10.0.10.1", -
  0,64,10,"arp-request:10.0.10.1")
call ck (d~pos("ARP-REPLY")) > 0, 1, "decision ARP-REPLY named"
call ck (d~pos("is-at" sw~hwMac)) > 0, 1, "decision names hwMac"
call ckin sw~cli(.array~of("enable","show ip arp"))~makeString("L"), -
  "10.0.10.50", "switch learned requester ARP"

/* 2. no reply for other people's address / wrong VLAN / shutdown */
other = .TestHost~new("OTH","0200.0000.0060","10.0.20.60",20)
c2 = .NetworkConnector~new("oth-drop")
c2~connect(other~port, sw~port(2), .NetworkConnector~fibre)
d = other~sendFrame("FFFF.FFFF.FFFF","arp","10.0.20.60","10.0.10.1", -
  0,64,20,"arp-request:10.0.10.1")
call ck (d~pos("ARP-REPLY")) = 0, 1, "wrong VLAN no ARP reply"
d = mgr~sendFrame("FFFF.FFFF.FFFF","arp","10.0.10.50","10.0.10.99", -
  0,64,10,"arp-request:10.0.10.99")
call ck (d~pos("ARP-REPLY")) = 0, 1, "not our address no ARP reply"
sw~cli(.array~of("enable","configure terminal","interface vlan 10", -
  "shutdown","end"))
d = mgr~sendFrame("FFFF.FFFF.FFFF","arp","10.0.10.50","10.0.10.1", -
  0,64,10,"arp-request:10.0.10.1")
call ck (d~pos("ARP-REPLY")) = 0, 1, "shutdown SVI no ARP reply"
sw~cli(.array~of("enable","configure terminal","interface vlan 10", -
  "no shutdown","end"))

/* 3. no cable: notconnect everywhere it is reported */
call ck sw~port(10)~linkState, "notconnect", "bare port linkState"
call ck sw~port(11)~linkState, "notconnect", "bare port 11 linkState"
call ck sw~port(1)~linkState, "connected", "cabled port connected"
out = sw~cli(.array~of("enable","show interfaces status"))~makeString("L")
call ckin lineWith(out,"Gi0/10"), "notconnect", "status bare notconnect"
call ckin lineWith(out,"Gi0/1 "), "connected", "status cabled connected"
out = sw~cli(.array~of("enable","show link GigabitEthernet0/10"))~makeString("L")
call ckin out, "is notconnect, line protocol is notconnect", "show link bare"
out = sw~cli(.array~of("enable","show ip interface brief"))~makeString("L")
call ckin lineWith(out,"GigabitEthernet0/10"), "down", "brief bare down"
call ckin lineWith(out,"Vlan10"), "up", "brief SVI up"

/* SNMP ifOperStatus: bare 2, cabled 1, SVI 1 */
view = .SnmpSwitchView~new(sw)
call ck view~get("1.3.6.1.2.1.2.2.1.8.10")~value, 2, "ifOperStatus bare down"
call ck view~get("1.3.6.1.2.1.2.2.1.8.1")~value, 1, "ifOperStatus cabled up"
sviIdx = 0
do i = 1 to sw~ifaces~items
  if sw~ifaces[i]["name"] = "Vlan10" then sviIdx = i
end
call ck view~get("1.3.6.1.2.1.2.2.1.8."sviIdx)~value, 1, "ifOperStatus SVI up"

/* shutdown still disabled, admin status distinct */
sw~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/10","shutdown","end"))
call ck sw~port(10)~linkState, "disabled", "shutdown bare disabled"
call ck view~get("1.3.6.1.2.1.2.2.1.7.10")~value, 2, "ifAdminStatus shutdown"

say "ARP/linkstate tests:" total - fails "/" total "passed"
if fails > 0 then exit 1
say "ALL PASS"
exit 0

lineWith:
  use arg text, needle
  do l over text~makeArray("0a"x)
    if l~pos(needle) > 0 then return l
  end
  return ""
ck:
  total = total + 1
  if arg(1) \== arg(2) then do
    fails = fails + 1
    say "FAIL" arg(3) "got ["arg(1)"] want ["arg(2)"]"
  end
  return
ckin:
  total = total + 1
  if arg(1)~pos(arg(2)) = 0 then do
    fails = fails + 1
    say "FAIL" arg(3) "missing ["arg(2)"] in ["arg(1)~left(200)"]"
  end
  return
::requires "NetworkDevices.cls"
::requires "SwitchSnmp.cls"
