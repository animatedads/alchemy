/* demo_virtual_hosts.rex - virtual Windows Server (PowerShell, DHCP,
   VLAN 10) + virtual Linux (bash, static, VLAN 20) plugged via
   NetworkConnectors into a switch, inter-VLAN router/NAT, internet.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
net = .Network~new("VLAB")
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWVLAB", -
  "vlan 10","exit","vlan 20","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 20","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/4","switchport access vlan 20","exit","end"))
win = .VirtualWindowsServer~new("WIN-SRV01","0200.5749.0001","",10)
lin = .VirtualLinux~new("linux01","0200.4C49.0001","",20)
say lin~setStatic("10.0.20.10","255.255.255.0","10.0.20.1","203.0.113.53")
router = .Router~new("R1")
rin10 = router~addInterface("GigabitEthernet0/0","0200.2222.0010","10.0.10.1","255.255.255.0",10)
rin20 = router~addInterface("GigabitEthernet0/2","0200.2222.0020","10.0.20.1","255.255.255.0",20)
rout = router~addInterface("GigabitEthernet0/1","0200.2222.0002","203.0.113.2","255.255.255.0",1)
router~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
router~enableNat("GigabitEthernet0/0","GigabitEthernet0/1")
router~addNatInside("GigabitEthernet0/2")
router~setDhcpRelay("203.0.113.1")
inet = .Internet~new("INTERNET")
inet~addPublicHost("www.example.test","203.0.113.80","hello-from-internet")
inet~setDhcpPool("10.0.10.100",10,"10.0.10.1","203.0.113.53")
net~add(sw); net~add(win); net~add(lin); net~add(router); net~add(inet)
net~link(win~port, sw~port(1), .NetworkConnector~copper)
linLink = net~link(lin~port, sw~port(2), .NetworkConnector~fibre)
net~link(rin10, sw~port(3), .NetworkConnector~fibre)
net~link(rin20, sw~port(4), .NetworkConnector~fibre)
net~link(rout, inet~port, .NetworkConnector~fibre)
say net~topology
say win~useDhcp
ps = win~powershell("Administrator")
do out over ps~run(.array~of("Get-NetIPAddress","ipconfig /all", -
    "route print","Test-NetConnection 10.0.20.10 -Port 22", -
    "Resolve-DnsName www.example.test", -
    "Invoke-WebRequest http://www.example.test/index","Get-Service DNS"))
  say out
end
sh = lin~bash("admin")
do out over sh~run(.array~of("ip addr","ip route","ping -c 1 10.0.10.100", -
    "dig www.example.test","curl http://www.example.test/index", -
    "ss -tlnp","systemctl status ssh"))
  say out
end
say "fault: linux cable link-down"
linLink~injectFault("link-down","")
say sh~execute("ip addr")
say sh~execute("ping -c 1 10.0.10.100")
linLink~clearFault("")
say "healed:" sh~execute("ping -c 1 10.0.10.100")
say "windows shell journal:"
do e over win~shellJournal; say " "e; end
say "linux shell journal:"
do e over lin~shellJournal; say " "e; end
::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
::requires "VirtualHosts.cls"
