/* demo_network.rex - thin network: OS4 endpoint + host + switch +
   router/NAT + internet. Architecture: Tom Dyer. Code: Muse. */
net = .Network~new("LAB")
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWLAB","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10","exit","end"))
host = .TestHost~new("HOST1","0200.1111.0001","",10)
os4 = .NetworkEndpoint~new("OS4LINE","0200.0A0A.0001","10.0.10.10",10, -
  "AlchemyOS4","Host")
router = .Router~new("R1")
rin = router~addInterface("GigabitEthernet0/0","0200.2222.0001","10.0.10.1","255.255.255.0",10)
rout = router~addInterface("GigabitEthernet0/1","0200.2222.0002","203.0.113.2","255.255.255.0",1)
router~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
router~enableNat("GigabitEthernet0/0","GigabitEthernet0/1")
router~setDhcpRelay("203.0.113.1")
inet = .Internet~new("INTERNET")
inet~addPublicHost("www.example.test","203.0.113.80","hello-from-internet")
inet~setDhcpPool("10.0.10.100",10,"10.0.10.1","203.0.113.53")
net~add(sw); net~add(host); net~add(os4); net~add(router); net~add(inet)
net~link(host~port, sw~port(1), .NetworkConnector~copper)
net~link(os4, sw~port(2), .NetworkConnector~fibre)
net~link(rin, sw~port(3), .NetworkConnector~fibre)
wan = net~link(rout, inet~port, .NetworkConnector~fibre)
say net~topology
say host~dhcp
say "arp OS4:" host~arp("10.0.10.10")
say host~ping("10.0.10.10")
say net~captureStart("/tmp/cisco-demo-network.pcap")
say "dns:" host~dnsLookup("www.example.test")
say net~sendHttp(host, "www.example.test", "/index")
say host~dnsLookup("nope.example.test")
say net~captureStop
say .Pcap~show("/tmp/cisco-demo-network.pcap")
say router~showRouting
say "vary OS4 off:" os4~varyOff
say host~ping("10.0.10.10")
say "vary OS4 on:" os4~varyOn
say host~ping("10.0.10.10")
::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
