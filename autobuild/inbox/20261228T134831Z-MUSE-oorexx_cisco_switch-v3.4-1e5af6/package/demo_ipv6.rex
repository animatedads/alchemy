/* v2.7 IPv6 demo: dual-stack, SLAAC, rogue RA, BGP AF trap */
sw=.CiscoSwitch~new; v6=.Ipv6Service~new; say sw~registerIpv6(v6)
say sw~cli(.array~of("enable","configure terminal","hostname SW6", -
  "interface Vlan10","ip address 10.10.10.1 255.255.255.0", -
  "ipv6 address 2001:db8:10::1/64","end"))~makeString("L")
host=.Ipv6Host~new("HOST1","0200.5555.0001","10.10.10.50")
say "host link-local" host~linkLocalAddr()
say v6~sendRa(sw,"Vlan10",host)
say sw~cli(.array~of("enable","configure terminal", -
  "ipv6 unicast-routing","interface GigabitEthernet0/5", -
  "ipv6 nd raguard","end"))~makeString("L")
say v6~sendRa(sw,"Vlan10",host)
say "host global" host~globalAddr() "gateway" host~v6gateway
say v6~ndResolve(host~globalAddr(),host~macAddress,"Vlan10")
say v6~rogueRa(sw,"GigabitEthernet0/5","2001:db8:bad::/64","fe80::bad")
say sw~cli(.array~of("enable","show ipv6 interface brief", -
  "show ipv6 route","show ipv6 neighbors", -
  "ping ipv6 2001:db8:10::1"))~makeString("L")
::requires "CiscoSwitch.cls"
::requires "Ipv6.cls"
