/* run_virtual_host_tests.rex - v2.8 virtual Windows/Linux hosts.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; checks = 0

/* topology: Win DHCP VLAN10, Linux static VLAN20, inter-VLAN router
   with NAT to internet, all plugged via NetworkConnectors */
net = .Network~new("VLAB")
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWVLAB", -
  "vlan 10","name DATA","exit","vlan 20","name SERVERS","exit", -
  "interface GigabitEthernet0/1","description WIN-SRV01", -
  "switchport mode access","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","description linux01", -
  "switchport mode access","switchport access vlan 20","exit", -
  "interface GigabitEthernet0/3","description R1-VLAN10", -
  "switchport mode access","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/4","description R1-VLAN20", -
  "switchport mode access","switchport access vlan 20","exit","end"))
win = .VirtualWindowsServer~new("WIN-SRV01","0200.5749.0001","",10)
lin = .VirtualLinux~new("linux01","0200.4C49.0001","",20)
call ckin lin~setStatic("10.0.20.10","255.255.255.0","10.0.20.1","203.0.113.53"), -
  "static linux01 10.0.20.10/24", "linux static addressing"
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
winLink = net~link(win~port, sw~port(1), .NetworkConnector~copper)
linLink = net~link(lin~port, sw~port(2), .NetworkConnector~fibre)
net~link(rin10, sw~port(3), .NetworkConnector~fibre)
net~link(rin20, sw~port(4), .NetworkConnector~fibre)
wanLink = net~link(rout, inet~port, .NetworkConnector~fibre)
call ckin net~topology, "devices 5 links 5", "virtual hosts topology"
call ck win~linkState, "connected", "windows link connected via switch"
call ck lin~linkState, "connected", "linux link connected via switch"
call ck win~vlan, 10, "windows vlan 10"
call ck lin~vlan, 20, "linux vlan 20"

/* DHCP for Windows through switch + router relay */
ps = win~powershell("Administrator")
call ckin ps~prompt, "PS C:\Users\Administrator> ", "powershell prompt shape"
call ckin ps~execute("Get-NetIPAddress"), "DHCP pending", -
  "powershell no address before dhcp named"
call ckin win~useDhcp, "leased 10.0.10.100 gateway 10.0.10.1", -
  "windows dhcp lease through switch"
call ckin ps~execute("Get-NetIPAddress"), "10.0.10.100", -
  "Get-NetIPAddress shows lease"
call ckin ps~execute("ipconfig /all"), "DHCP Enabled. . . . . . . . . . : Yes", -
  "ipconfig dhcp enabled"
call ckin ps~execute("ipconfig /all"), "DNS Servers . . . . . . . . . . : 203.0.113.53", -
  "ipconfig dns from dhcp"
call ckin ps~execute("route print"), "0.0.0.0     10.0.10.1", -
  "route print default via gateway"
call ckin ps~execute("Get-NetAdapter"), "Ethernet Virtual Ethernet Adapter       Up", -
  "Get-NetAdapter up"

/* bash shapes, static addressing */
sh = lin~bash("admin")
call ckin sh~prompt, "admin@linux01:~$ ", "bash prompt shape"
call ckin sh~execute("ip addr"), "inet 10.0.20.10/24 brd 10.0.20.255 scope global static eth0", -
  "ip addr static"
call ckin sh~execute("ip route"), "default via 10.0.20.1 dev eth0", -
  "ip route default"
call ckin sh~execute("cat /etc/resolv.conf"), "nameserver 203.0.113.53", -
  "resolv.conf dns"
call ckin sh~execute("systemctl status ssh"), "Active: active (running)", -
  "systemctl ssh active"
call ckin sh~execute("systemctl status nginx"), "Active: inactive (dead)", -
  "systemctl nginx inactive"
call ckin sh~execute("systemctl status nosuch"), "could not be found", -
  "systemctl unknown unit named"
call ckin sh~execute("ss -tlnp"), "0.0.0.0:22", "ss listening ssh"
if sh~execute("ss -tlnp")~pos(":80") = 0 then -
  call ck "absent","absent","ss nginx not listening while inactive"
else call ck "present","absent","ss nginx not listening while inactive"

/* traffic between hosts across VLANs through router */
call ckin ps~execute("Test-NetConnection 10.0.20.10"), "PingSucceeded    : True", -
  "powershell Test-NetConnection linux across vlan"
call ckin sh~execute("ping -c 1 10.0.10.100"), "1 received, 0% packet loss", -
  "bash ping windows across vlan"
call ckin ps~execute("Test-NetConnection 10.0.20.10 -Port 22"), -
  "TcpTestSucceeded : True", "powershell tcp to linux ssh port shape"
  /* note: frame token reaches linux host; ssh service state checked via ss */

/* DNS + internet from both, pcap capture of the run */
call ckin net~captureStart("/tmp/cisco-virtual-hosts.pcap"), -
  "Network capture started", "pcap capture start"
call ckin ps~execute("Resolve-DnsName www.example.test"), "203.0.113.80", -
  "Resolve-DnsName answer"
call ckin ps~execute("Resolve-DnsName nope.example.test"), -
  "DNS name does not exist", "Resolve-DnsName nxdomain shape"
call ckin ps~execute("Invoke-WebRequest http://www.example.test/index"), -
  "StatusCode        : 200", "Invoke-WebRequest 200 through NAT"
call ckin ps~execute("Invoke-WebRequest http://www.example.test/index"), -
  "hello-from-internet", "Invoke-WebRequest content token"
call ckin sh~execute("dig www.example.test"), "www.example.test. 300 IN A 203.0.113.80", -
  "dig answer"
call ckin sh~execute("dig nope.example.test"), "status: NXDOMAIN", -
  "dig nxdomain"
call ckin sh~execute("curl http://www.example.test/index"), -
  "hello-from-internet", "curl through NAT from vlan20"
call ckin sh~execute("curl -I http://www.example.test/index"), -
  "HTTP/1.1 200 OK", "curl -I headers"
call ckin net~captureStop, "network-capture", "pcap capture stop"
rc = .Pcap~read("/tmp/cisco-virtual-hosts.pcap")
call ck rc["ok"], 1, "virtual host pcap reads"
if rc["frames"]~items >= 4 then call ck "frames","frames","pcap frames captured"
else call ck rc["frames"]~items, ">=4", "pcap frames captured"

/* services + unknown commands in shell shape */
call ckin ps~execute("Get-Service DNS"), "Running   DNS", "Get-Service DNS running"
call ckin ps~execute("Get-Service Spooler"), "Stopped   Spooler", -
  "Get-Service spooler stopped"
call ckin ps~execute("Get-Service NoSuch"), "Cannot find any service", -
  "Get-Service unknown named"
call ckin ps~execute("Frobnicate-Thing"), "is not recognized as the name of a cmdlet", -
  "powershell unknown cmdlet shape"
call ckin sh~execute("frobnicate"), "bash: frobnicate: command not found", -
  "bash unknown command shape"
call ckin ps~execute("whoami"), "win-srv01\administrator", "powershell whoami"
call ckin sh~execute("whoami"), "admin", "bash whoami"

/* journal who typed what */
call ckin win~shellJournal~makeString("L"), -
  "[Administrator@WIN-SRV01 powershell] Get-NetIPAddress", -
  "windows shell journal who typed what"
call ckin lin~shellJournal~makeString("L"), -
  "[admin@linux01 bash] ip addr", "linux shell journal who typed what"

/* connector fault disconnect: both ends observe, heal restores */
linLink~injectFault("link-down","")
call ck lin~linkState, "notconnect", "linux link down on connector fault"
call ckin sh~execute("ip addr"), "state DOWN", "ip addr shows DOWN under fault"
call ckin sh~execute("ping -c 1 10.0.10.100"), "100% packet loss", -
  "bash ping fails under link fault"
call ckin ps~execute("Test-NetConnection 10.0.20.10"), "PingSucceeded    : False", -
  "powershell sees linux partition"
linLink~clearFault("")
call ck lin~linkState, "connected", "linux link heals"
call ckin sh~execute("ping -c 1 10.0.10.100"), "0% packet loss", -
  "bash ping heals after fault clear"

/* accidental disconnect of windows cable, reconnect */
call ckin win~disconnectLink, "Disconnected", "windows cable disconnect"
call ck win~linkState, "notconnect", "windows notconnect after disconnect"
call ckin ps~execute("Get-NetAdapter"), "Disconnected", -
  "Get-NetAdapter disconnected"
winLink2 = .NetworkConnector~new("win-replug")
call ckin winLink2~connect(win~port, sw~port(1), .NetworkConnector~copper), -
  "Connected", "windows replugged"
call ck win~linkState, "connected", "windows reconnected"
call ckin ps~execute("Test-NetConnection 10.0.20.10"), "PingSucceeded    : True", -
  "traffic restored after replug"

/* overloadable session class: estate shell adapter point */
estate = .EstateShellStub~new
call ckin win~setShellSessionClass(.EstatePowerShellSession, "EstatePowerShellSession"), -
  "installed", "estate shell session class installed"
ps2 = win~powershell("Administrator")
call ckin ps2~execute("Get-Date"), "estate-shell Get-Date overloaded", -
  "overloaded session execute wins"
call ckin win~shellJournal~makeString("L"), "Get-Date", -
  "overloaded session still journals who typed what"

/* freeze/thaw both hosts byte-identical incl services + journal */
frozen = win~freeze; win2 = .VirtualWindowsServer~thaw(frozen)
call ck win2~freeze, frozen, "windows freeze thaw identical"
call ck win2~ipAddress, "10.0.10.100", "windows thaw dhcp lease preserved"
call ckin win2~powershell("Administrator")~execute("Get-Service DNS"), -
  "Running   DNS", "windows thaw services preserved"
frozen = lin~freeze; lin2 = .VirtualLinux~thaw(frozen)
call ck lin2~freeze, frozen, "linux freeze thaw identical"
call ck lin2~ipAddress, "10.0.20.10", "linux thaw static preserved"
call ckin lin2~bash("admin")~execute("systemctl status ssh"), -
  "active (running)", "linux thaw services preserved"
frozen = router~freeze; router2 = .Router~thaw(frozen)
call ck router2~freeze, frozen, "router multi-inside NAT freeze thaw identical"

if fails = 0 then say "VIRTUAL HOST TESTS ALL PASS ("checks" checks)"
else do; say "VIRTUAL HOST TESTS FAIL" fails "of" checks; exit 1; end
exit 0

ck: procedure expose fails checks
  parse arg got, want, name; checks = checks + 1
  if got = want then say "PASS" name
  else do; say "FAIL" name "got ["got"] want ["want"]"; fails = fails + 1; end
  return
ckin: procedure expose fails checks
  parse arg text, needle, name; checks = checks + 1
  if text~pos(needle) > 0 then say "PASS" name
  else do
    say "FAIL" name "missing ["needle"] in:"; say text; fails = fails + 1
  end
  return

::class EstateShellStub
::class EstatePowerShellSession public subclass PowerShellSession
/* stand-in for estate virtual PowerShell: overrides execute */
::method execute
  host = self~host; user = self~user; shellName = self~shellName
  use arg line
  host~recordShell(user, shellName, line)
  if line~strip~lower = "get-date" then -
    return "estate-shell Get-Date overloaded tick" host~tickNow
  return self~execute:super(line)

::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
::requires "VirtualHosts.cls"
