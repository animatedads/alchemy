/* run_device_tests.rex - v0.8 internet + test devices.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* thin network: OS4 endpoint + host + switch + router + internet */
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
l1 = net~link(host~port, sw~port(1), .NetworkConnector~copper)
l2 = net~link(os4, sw~port(2), .NetworkConnector~fibre)
l3 = net~link(rin, sw~port(3), .NetworkConnector~fibre)
l4 = net~link(rout, inet~port, .NetworkConnector~fibre)
call ckin net~topology, "devices 5 links 4", "network topology counts"
call ckin net~topology, "link link4 fibre", "network topology links"

/* DHCP through router relay to internet DHCP service */
call ckin host~dhcp, "leased 10.0.10.100 gateway 10.0.10.1 dns 203.0.113.53", -
  "dhcp lease via relay"
call ck host~ipAddress, "10.0.10.100", "host ip from dhcp"
call ck host~gateway, "10.0.10.1", "host gateway from dhcp"
/* ARP + ping OS4 endpoint */
call ck host~arp("10.0.10.10"), "0200.0A0A.0001", "arp resolves OS4 endpoint"
call ckin host~ping("10.0.10.10"), "PING OK", "ping OS4 endpoint"
/* DNS + HTTP through NAT to internet public host, captured */
call ckin net~captureStart("/tmp/cisco-network.pcap"), "Network capture started", -
  "network capture start"
call ck host~dnsLookup("www.example.test"), "203.0.113.80", "dns lookup via NAT"
call ckin host~dnsLookup("nope.example.test"), "% DNS NXDOMAIN", -
  "unknown dns name refused named"
call ckin net~sendHttp(host, "www.example.test", "/index"), -
  "HTTP 200 www.example.test /index hello-from-internet", "http get through NAT"
call ckin host~ping("203.0.113.80"), "PING OK", "ping public host through NAT"
call ckin host~tcpConnect("203.0.113.80", 22), "% TCP connection refused", -
  "closed public port refused named"
call ckin host~ntp("203.0.113.123"), "NTP HOST1 server 203.0.113.123 tick", "ntp reply"
call ckin net~captureStop, "network-capture", "network capture stop"
rc = .Pcap~read("/tmp/cisco-network.pcap")
call ck rc["ok"], 1, "network capture pcap reads"
if rc["frames"]~items >= 4 then call ck "frames","frames","network capture frames"
else call ck rc["frames"]~items, ">=4", "network capture frames"
if router~natMappings~items >= 1 then call ck "nat","nat","nat mapping recorded"
else call ck router~natMappings~items, ">=1", "nat mapping recorded"
call ckin router~showRouting, "S 0.0.0.0/0 via 203.0.113.1", "router static default route"
/* connector fault loss on internet link */
l4~injectFault("link-down","")
call ckin host~ping("203.0.113.80"), "PING FAIL", "internet link fault partitions"
l4~clearFault("")
call ckin host~ping("203.0.113.80"), "PING OK", "internet link heals"

/* TestServer services + counters */
srv = .TestServer~new("SRV1","0200.3333.0001","10.0.10.20",10)
srv~addHttpPage("/status","server-ok")
srv~addDnsRecord("srv.lab","10.0.10.20")
net~add(srv)
l5 = net~link(srv~port, sw~port(4), .NetworkConnector~copper)
sw~cli(.array~of("configure terminal","interface GigabitEthernet0/4", -
  "switchport access vlan 10","end"))
call ckin host~httpGet("10.0.10.20","/status"), "HTTP 200 10.0.10.20 /status server-ok", -
  "test server http"
call ckin host~httpGet("10.0.10.20","/missing"), "% HTTP 404", "test server http 404"
call ckin host~tcpConnect("10.0.10.20",7), "TCP CONNECTED", "test server echo port open"
before = host~queueDepth
host~sendFrame(srv~macAddress,"udp",host~ipAddress,"10.0.10.20",7,64,10,"echo:hello")
f = host~waitPayload("echo-reply:hello", before)
if f \= .nil then call ck "echo","echo","test server echo reply"
else call ck "none","echo","test server echo reply"
if srv~counters["http"] >= 1 then call ck "counters","counters","server counters counted"
else call ck srv~counters["http"], ">=1", "server counters counted"

/* router ACL deny + firewall default deny */
router~addAcl("GigabitEthernet0/0","in","deny","tcp","any","203.0.113.80",80)
call ckin host~httpGet("www.example.test","/index"), "% TCP connect timeout", -
  "router acl denies http"
router~addAcl("GigabitEthernet0/0","in","permit","tcp","any","203.0.113.80",80)
/* first-match: deny still wins, named in counters */
if router~counters["acl-deny"] >= 1 then call ck "acl","acl","router acl deny counted"
else call ck router~counters["acl-deny"], ">=1", "router acl deny counted"
fw = .Firewall~new("FW1")
fwIn = fw~addInterface("GigabitEthernet0/0","0200.4444.0001","10.0.20.1","255.255.255.0",1)
fwOut = fw~addInterface("GigabitEthernet0/1","0200.4444.0002","203.0.113.3","255.255.255.0",1)
fw~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
call ck fw~aclCheck("GigabitEthernet0/0","in","tcp","10.0.20.5","203.0.113.80",80), 0, -
  "firewall default deny"
fw~addAcl("GigabitEthernet0/0","in","permit","tcp","any","203.0.113.80",80)
call ck fw~aclCheck("GigabitEthernet0/0","in","tcp","10.0.20.5","203.0.113.80",80), 1, -
  "firewall permit rule wins"

/* unknown internet host refused named */
before = host~queueDepth
mac = host~arp("10.0.10.1")
dec = host~sendFrame(mac,"icmp",host~ipAddress,"198.51.100.9",0,64,10,"echo-request")
call ckin dec, "DROP internet-unknown-host 198.51.100.9", "unknown public ip refused named"

/* freeze/thaw devices */
frozen = host~freeze; host2 = .TestHost~thaw(frozen)
call ck host2~freeze, frozen, "host freeze thaw identical"
call ck host2~ipAddress, "10.0.10.100", "host thaw ip preserved"
frozen = inet~freeze; inet2 = .Internet~thaw(frozen)
call ck inet2~freeze, frozen, "internet freeze thaw identical"
frozen = router~freeze; router2 = .Router~thaw(frozen)
call ck router2~freeze, frozen, "router freeze thaw identical"
frozen = srv~freeze; srv2 = .TestServer~thaw(frozen)
call ck srv2~freeze, frozen, "server freeze thaw identical"
call ckin net~freeze, "NETWORK 1", "network freeze topology"

say "TESTS" total "FAILS" fails
if fails > 0 then exit 1
say "ALL PASS"
exit 0
ck: procedure expose fails total
  parse arg got, want, name
  total = total + 1
  if got \== want then do; fails = fails + 1; say "FAIL" name "got ["got"] want ["want"]"; end
  else say "PASS" name
  return
ckin: procedure expose fails total
  parse arg got, needle, name
  total = total + 1
  if got~pos(needle) = 0 then do; fails = fails + 1; say "FAIL" name "missing ["needle"] in ["got"]"; end
  else say "PASS" name
  return
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
