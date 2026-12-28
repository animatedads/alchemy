/* demo_bgp.rex - three-router BGP, transit leak and filter.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
net = .Network~new("BGP")
sw = .CiscoSwitch~new
r1 = .Router~new("R1")
r1a = r1~addInterface("GigabitEthernet0/0","0200.1111.0001","10.0.12.1","255.255.255.0",1)
r1b = r1~addInterface("GigabitEthernet0/1","0200.1111.0002","192.168.1.1","255.255.255.0",1)
r2 = .Router~new("R2")
r2a = r2~addInterface("GigabitEthernet0/0","0200.2222.0001","10.0.12.2","255.255.255.0",1)
r2b = r2~addInterface("GigabitEthernet0/1","0200.2222.0002","172.16.0.1","255.255.255.0",1)
r2c = r2~addInterface("GigabitEthernet0/2","0200.2222.0003","10.0.24.2","255.255.255.0",1)
r4 = .Router~new("R4")
r4a = r4~addInterface("GigabitEthernet0/0","0200.4444.0001","10.0.24.4","255.255.255.0",1)
r4b = r4~addInterface("GigabitEthernet0/1","0200.4444.0002","198.51.100.1","255.255.255.0",1)
net~add(sw); net~add(r1); net~add(r2); net~add(r4)
net~link(r1a, sw~port(1), .NetworkConnector~fibre)
net~link(r2a, sw~port(2), .NetworkConnector~fibre)
net~link(r2c, r4a, .NetworkConnector~fibre)
say net~topology
r1~bgpCli(.array~of("router bgp 65001","neighbor 10.0.12.2 remote-as 65002", -
  "network 192.168.1.0 mask 255.255.255.0"))
r2~bgpCli(.array~of("router bgp 65002","neighbor 10.0.12.1 remote-as 65001", -
  "neighbor 10.0.24.4 remote-as 65004","network 172.16.0.0 mask 255.255.255.0"))
r4~bgpCli(.array~of("router bgp 65004","neighbor 10.0.24.2 remote-as 65002", -
  "network 198.51.100.0 mask 255.255.255.0"))
r1~syncBgp; r2~syncBgp; r4~syncBgp; r2~syncBgp; r1~syncBgp
say r1~showBgpSummary
say "R1 table (transit leak visible):"
say r1~showBgpTable
r2~bgpCli(.array~of("ip prefix-list OWN seq 5 permit 172.16.0.0/16", -
  "neighbor 10.0.12.1 prefix-list OWN out"))
say r2~clearBgp("*", "soft-out")
say "R1 table after prefix-list outbound:"
say r1~showBgpTable
::requires "NetworkDevices.cls"
