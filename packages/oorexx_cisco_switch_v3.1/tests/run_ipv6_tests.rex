/* v2.7 IPv6 */
fails=0; checks=0
/* address math */
call check .Ipv6Addr~normalize("2001:0DB8:0:0:0:ff00:42:8329")="2001:db8::ff00:42:8329", "normalize compress"
call check .Ipv6Addr~valid("2001:db8::1") & \.Ipv6Addr~valid("2001:db8:::1") & \.Ipv6Addr~valid("10.0.0.1"), "valid/invalid/v4 refused"
call check .Ipv6Addr~eui64("0011.2233.4455")="211:22ff:fe33:4455", "EUI-64 U/L flip + fffe"
call check .Ipv6Addr~linkLocal("0011.2233.4455")="fe80::211:22ff:fe33:4455", "link-local fe80 EUI-64"
call check .Ipv6Addr~solicitedNode("2001:db8::1")="ff02::1:ff00:0001", "solicited-node multicast"
call check .Ipv6Addr~inPrefix("2001:db8:10::5","2001:db8:10::",64) & \.Ipv6Addr~inPrefix("2001:db8:11::5","2001:db8:10::",64), "prefix match"
/* module absent refused */
sw0=.CiscoSwitch~new
out=sw0~cli(.array~of("enable","configure terminal","ipv6 unicast-routing"))~makeString("L")
call check out~pos("IPv6 module not loaded")>0, "module-not-loaded named"
out=sw0~cli(.array~of("enable","show ipv6 route"))~makeString("L")
call check out~pos("module not loaded")>0, "show ipv6 module-not-loaded"
/* global trap: address without unicast-routing */
sw=.CiscoSwitch~new; v6=.Ipv6Service~new; say sw~registerIpv6(v6)
out=sw~cli(.array~of("enable","configure terminal","interface Vlan10","ip address 10.10.10.1 255.255.255.0","ipv6 address 2001:db8:10::1/64","end"))~makeString("L")
say out
call check out~pos("unicast-routing off")>0, "address accepted, routing off warned"
host=.Ipv6Host~new("HOST1","0200.5555.0001","10.10.10.50")
call check host~linkLocalAddr()="fe80::55ff:fe55:1", "host link-local EUI-64:" host~linkLocalAddr()
r=v6~sendRa(sw,"Vlan10",host); say r
call check r~pos("no-ra")>0 & host~globalAddr()="", "no RA/SLAAC without unicast-routing"
out=sw~cli(.array~of("enable","ping ipv6 2001:db8:10::1"))~makeString("L")
call check out~pos("100 percent")>0, "ping own v6"
call check v6~packet(sw,"Vlan10","tcp","2001:db8:10::50","2001:db8:99::1")~pos("unicast-routing off")>0, "forwarding drop routing off"
/* enable routing, SLAAC */
sw~cli(.array~of("enable","configure terminal","ipv6 unicast-routing","end"))
r=v6~sendRa(sw,"Vlan10",host); say r
call check r~pos("SLAAC 2001:db8:10::55ff:fe55:1")>0, "SLAAC EUI-64 address:" host~globalAddr()
call check host~v6gateway~left(5)="fe80:", "gateway is RA link-local source"
call check r~pos("DAD NS")>0, "DAD solicited-node"
out=sw~cli(.array~of("enable","show ipv6 interface brief","show ipv6 route"))~makeString("L")
say out
call check out~pos("dual-stack")>0 & out~pos("10.10.10.1")>0, "dual-stack v4+v6 same SVI"
call check out~pos("C  2001:db8:10::/64")>0, "connected route"
call check out~pos("L 2001:db8:10::1/128")>0, "local /128 route"
/* ND vs ARP */
r=v6~ndResolve(host~globalAddr(),host~macAddress,"Vlan10"); say r
call check r~pos("solicited-node")>0 & r~pos("not broadcast/ARP")>0, "ND NS/NA no ARP"
out=sw~cli(.array~of("enable","show ipv6 neighbors"))~makeString("L")
call check out~pos("REACHABLE")>0, "neighbor cache"
out=sw~cli(.array~of("enable","clear ipv6 neighbors","show ipv6 neighbors"))~makeString("L")
call check out~pos("empty")>0, "clear neighbors"
/* link-local ping needs zone, route link-local next-hop needs iface */
out=sw~cli(.array~of("enable","ping ipv6 fe80::1"))~makeString("L")
call check out~pos("zone id")>0, "link-local ping zone trap"
out=sw~cli(.array~of("enable","configure terminal","ipv6 route 2001:db8:99::/64 fe80::2","end"))~makeString("L")
call check out~pos("requires egress interface")>0, "link-local next-hop trap"
out=sw~cli(.array~of("enable","configure terminal","ipv6 route 2001:db8:99::/64 fe80::2 Vlan10","end","ping ipv6 2001:db8:99::5"))~makeString("L")
say out
call check out~pos("100 percent")>0 & out~pos("fe80::2")>0, "static via link-local+iface ping"
/* RA suppress / managed / other-config + DHCPv6 */
sw~cli(.array~of("enable","configure terminal","interface Vlan10","ipv6 nd ra suppress","end"))
r=v6~sendRa(sw,"Vlan10",.Ipv6Host~new("H2","0200.5555.0002",""))
call check r~pos("ra suppress")>0, "RA suppress"
sw~cli(.array~of("enable","configure terminal","interface Vlan10","no ipv6 nd ra suppress","ipv6 nd managed-config-flag","exit","ipv6 dhcp pool LAN6","address prefix 2001:db8:10::/64","dns-server 2001:db8:99::53","end"))
host3=.Ipv6Host~new("H3","0200.5555.0003","")
r=v6~sendRa(sw,"Vlan10",host3); say r
call check r~pos("M flag")>0 & host3~globalAddr()="", "managed: no SLAAC address"
r=v6~dhcpv6Assign("LAN6",host3); say r
call check host3~globalAddr()~pos("2001:db8:10::")=1 & host3~v6dns="2001:db8:99::53", "DHCPv6 stateful addr+dns"
out=sw~cli(.array~of("enable","show ipv6 dhcp pool"))~makeString("L")
call check out~pos("LAN6")>0, "show dhcpv6 pool"
/* ACLv6 */
sw~cli(.array~of("enable","configure terminal","ipv6 access-list EDGE6 deny tcp any 2001:db8:10::/64","ipv6 access-list EDGE6 permit ipv6 any any","interface Vlan10","ipv6 traffic-filter EDGE6 in","end"))
r=v6~packet(sw,"Vlan10","tcp","2001:db8:66::1","2001:db8:10::50"); say r
call check r~pos("DROP")>0 & r~pos("DENY")>0, "ACLv6 deny first match"
r=v6~packet(sw,"Vlan10","udp","2001:db8:66::1","2001:db8:10::50")
call check r~pos("FORWARD")>0, "ACLv6 permit"
out=sw~cli(.array~of("enable","show ipv6 access-list"))~makeString("L")
call check out~pos("implicit deny")>0 & out~pos("matches")>0, "show aclv6 counters implicit deny"
call check v6~aclEval("EDGE6","tcp","2001:db8:66::1","2001:db8:77::1")~pos("PERMIT")>0, "aclv6 permit any any"
/* RA guard + ND inspection first-hop */
sw~cli(.array~of("enable","configure terminal","interface GigabitEthernet0/5","ipv6 nd raguard","ipv6 nd inspection","end"))
r=v6~rogueRa(sw,"GigabitEthernet0/5","2001:db8:bad::/64","fe80::bad"); say r
call check r~pos("DROP ra-guard")>0, "rogue RA dropped host port"
r=v6~rogueRa(sw,"Vlan10","2001:db8:bad::/64","fe80::bad")
call check r~pos("no RA guard")>0, "unguarded RA accepted named"
sw~cli(.array~of("enable","configure terminal","interface GigabitEthernet0/1","ipv6 nd raguard trust","end"))
r=v6~rogueRa(sw,"GigabitEthernet0/1","2001:db8:10::/64","fe80::1")
call check r~pos("accepted")>0, "RA guard trust router port"
r=v6~naSpoof(sw,"GigabitEthernet0/5",host3~globalAddr(),"0200.dead.beef"); say r
call check r~pos("DROP nd-inspection")>0, "spoofed NA dropped binding mismatch"
r=v6~naSpoof(sw,"GigabitEthernet0/5","2001:db8:10::99","0200.5555.0099")
call check r~pos("no binding")>0, "static host no binding disappears"
out=sw~cli(.array~of("enable","show ipv6 first-hop-security"))~makeString("L")
call check out~pos("RA guard drops 1")>0, "first-hop counters"
/* OSPFv3 */
sw2=.CiscoSwitch~new; v62=.Ipv6Service~new; sw2~registerIpv6(v62)
out=sw2~cli(.array~of("enable","configure terminal","ipv6 router ospf 1","interface Vlan10","ipv6 address 2001:db8:10::2/64","ipv6 ospf 1 area 0","end","show ipv6 ospf neighbor"))~makeString("L")
say out
call check out~pos("unicast-routing off")>0, "OSPFv3 dead without unicast-routing"
sw2~cli(.array~of("enable","configure terminal","ipv6 unicast-routing","end"))
out=sw2~cli(.array~of("enable","show ipv6 ospf neighbor"))~makeString("L")
call check out~pos("FULL via fe80:")>0, "OSPFv3 adjacency over link-local"
/* BGP address-family activate trap */
out=sw~cli(.array~of("enable","configure terminal","router bgp 65001","no bgp default ipv4-unicast","bgp neighbor 2001:db8:99::2 remote-as 65002","end","show bgp ipv6 unicast summary"))~makeString("L")
say out
call check out~pos("Idle (not activated")>0, "BGP v6 neighbor idle without activate"
sw~cli(.array~of("enable","configure terminal","address-family ipv6","neighbor 2001:db8:99::2 activate","exit-address-family","end"))
out=sw~cli(.array~of("enable","show bgp ipv6 unicast summary"))~makeString("L")
call check out~pos("Established")>0, "BGP v6 established after activate"
/* NAT66/NPT */
sw~cli(.array~of("enable","configure terminal","ipv6 nat prefix fd00:10::/64 2001:db8:10::/64","end"))
r=v6~packet(sw,"Vlan10","tcp","fd00:10::50","2001:db8:99::1"); say r
call check r~pos("nptv6")>0 & r~pos("2001:db8:10::50")>0, "NPTv6 prefix rewrite"
out=sw~cli(.array~of("enable","show ipv6 nat translations","show running-config"))~makeString("L")
call check out~pos("NAT66 stateful not configured")>0, "NAT66 named not stateful"
call check out~pos("ipv6 unicast-routing")>0 & out~pos("ipv6 nat prefix")>0, "running-config ipv6 lines"
/* per-interface enable / autoconfig / invalid */
out=sw~cli(.array~of("enable","configure terminal","interface GigabitEthernet0/7","ipv6 enable","ipv6 address autoconfig","ipv6 address 2001:db8:::1/64","ipv6 address 2001:db8:7::1 link-local","end"))~makeString("L")
say out
call check out~pos("link-local fe80:")>0, "ipv6 enable link-local"
call check out~pos("SLAAC autoconfig")>0, "autoconfig"
call check out~pos("Invalid IPv6 address")>0, "invalid address refused"
call check out~pos("must be fe80")>0, "non-link-local link-local refused"
if fails=0 then say "IPV6 TESTS ALL PASS ("checks" checks)"
else do; say "IPV6 TESTS FAIL" fails "of" checks; exit 1; end
exit 0
check: procedure expose fails checks
  parse arg ok, name; checks=checks+1
  if ok then say "PASS" name; else do; say "FAIL" name; fails=fails+1; end
  return
::requires "CiscoSwitch.cls"
::requires "Ipv6.cls"
