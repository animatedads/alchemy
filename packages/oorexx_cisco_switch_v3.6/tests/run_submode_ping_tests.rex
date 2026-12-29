/* run_submode_ping_tests.rex - v2.9 Claude REQ-00016187.
   1) global config commands in config submodes (IOS behaviour):
      pasted configs omit exit between blocks.
   2) switch ping needs an addressed SVI in the destination
      vlan/subnet or a routed path; success learns MAC/ARP.
   Architecture: Tom Dyer. Code: Muse. */
fails = 0; total = 0

/* ---- 1. global commands in submodes change mode ---- */
sw = .CiscoSwitch~new
outs = sw~cli(.array~of("enable","configure terminal", -
  "vlan 10","vlan 20","name VOICE", -
  "interface Gi0/1","switchport access vlan 10", -
  "vlan 30","name THIRTY", -
  "line vty 0 4","exec-timeout 5 0", -
  "ip access-list extended EDGE","permit tcp any any eq 22", -
  "hostname SUBMODE","interface Gi0/2","description after-acl","end"))
joined = outs~makeString("L")
call ck joined~pos("% Invalid"), 0, "global commands in submodes accepted"
call ckin joined, "(config-vlan)# vlan 20", "vlan in config-vlan prompt"
call ckin joined, "(config-if)# vlan 30", "vlan in config-if prompt"
call ckin joined, "(config-line)# ip access-list extended EDGE", -
  "acl in config-line prompt"
call ckin joined, "SUBMODE(config-std-nacl)# interface Gi0/2", -
  "hostname and interface in config-acl"
call ckin sw~cli(.array~of("show vlan brief"))~makeString("L"), -
  "VOICE", "vlan 20 named after submode jump"
call ck sw~ifaceByName("Gi0/1")["vlan"], 10, "interface configured before vlan jump"
call ck sw~ifaceByName("Gi0/2")["desc"], "after-acl", "interface after acl configured"
/* show/exit/end exist in both lists: not ambiguous in a submode */
outs = sw~cli(.array~of("enable","configure terminal","vlan 50", -
  "show vlan brief","exit","interface Gi0/5","show interfaces status","end"))
call ck outs~makeString("L")~pos("% Ambiguous"), 0, -
  "show exit end unambiguous in submode"

/* range: global runs once, range survives it, vlan leaves range */
sw~cli(.array~of("enable","configure terminal","interface range Gi0/3-4", -
  "switchport access vlan 20","hostname RANGED","description ranged-ports", -
  "vlan 40","name FORTY","end"))
call ck sw~hostname, "RANGED", "global hostname in range once"
call ck sw~ifaceByName("Gi0/3")["desc"], "ranged-ports", "range desc port 3 after global"
call ck sw~ifaceByName("Gi0/4")["desc"], "ranged-ports", "range desc port 4 after global"
call ck sw~ifaceByName("Gi0/4")["vlan"], 20, "range vlan port 4"

/* pasted config without exit between blocks */
paste = .CiscoSwitch~new
outs = paste~cli(.array~of("enable","configure terminal", -
  "hostname PASTE","ip domain-name lab.local", -
  "crypto key generate rsa modulus 2048", -
  "username admin privilege 15 secret pastePW", -
  "vlan 10","name DATA_USERS","vlan 20","name VOICE_PHONES", -
  "interface GigabitEthernet0/1","description UPLINK", -
  "switchport mode trunk","switchport trunk allowed vlan 10,20", -
  "interface GigabitEthernet0/2","switchport access vlan 10", -
  "switchport voice vlan 20", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0", -
  "ip default-gateway 10.0.10.254", -
  "line vty 0 4","transport input ssh", -
  "line vty 5 15","transport input ssh", -
  "ip access-list extended EDGE-IN","permit tcp any any eq 22", -
  "deny ip any any","hostname PASTE2","end"))
joined = outs~makeString("L")
call ck joined~pos("% Invalid"), 0, "pasted config without exit no invalid"
call ck paste~hostname, "PASTE2", "pasted hostname after acl block"
call ckin paste~runningConfig, "name DATA_USERS", "pasted vlan 10 name"
call ckin paste~runningConfig, "name VOICE_PHONES", "pasted vlan 20 name"
call ckin paste~runningConfig, "ip default-gateway 10.0.10.254", -
  "pasted global after SVI block"
call ckin paste~runningConfig, "transport input ssh", "pasted vty ssh"
/* journal replay of the pasted config reproduces the digest */
store = .CiscoStateStore~new
r = store~replay(paste~journal)
call ck r[3], paste~stateDigest, "pasted config journal replay identical"
/* vlan database modal stays modal */
outs = paste~cli(.array~of("enable","configure terminal","vlan database", -
  "interface Gi0/1","abort","end"))
call ckin outs~makeString("L"), "% Invalid", -
  "interface refused in vlan database modal"

/* ---- 2. ping source / VLAN / route ---- */
/* Claude's exact case: no SVI, host vlan 10, port vlan 1 */
a = .CiscoSwitch~new
host = .TestHost~new("H1","0200.0000.0020","10.0.10.20",10)
c = .NetworkConnector~new("h-drop")
c~connect(host~port, a~port(1), .NetworkConnector~fibre)
out = a~ping("10.0.10.20")
call ckin out, "Success rate is 0 percent (0/5)", "claude case ping fails"
call ckin out, "No source address", "claude case no source named"
call ckin out, "Destination vlan 10 not carried", "claude case wrong vlan named"
call ckin out, "GigabitEthernet0/1 access vlan 1", "claude case port vlan named"
call ck a~macs~items, 0, "claude case mac table empty consistent"
call ckin a~traceroute("10.0.10.20"), "No source address", -
  "traceroute no SVI named"

/* correct port vlan, still no SVI */
a~cli(.array~of("enable","configure terminal","vlan 10", -
  "interface Gi0/1","switchport access vlan 10","end"))
out = a~ping("10.0.10.20")
call ckin out, "No source address", "correct vlan no SVI still fails"
call ck a~macs~items, 0, "failed ping learns no MAC"
/* addressed SVI in wrong vlan, subnet matches destination */
a~cli(.array~of("enable","configure terminal", -
  "interface Vlan1","ip address 10.0.10.1 255.255.255.0","end"))
out = a~ping("10.0.10.20")
call ckin out, "Success rate is 0 percent", "wrong-vlan SVI ping fails"
call ckin out, "destination is in vlan 10", "wrong-vlan SVI named"
call ckin out, "no routed path", "wrong-vlan SVI no routed path named"
/* SVI in destination vlan, wrong subnet */
a~cli(.array~of("enable","configure terminal", -
  "interface Vlan10","ip address 10.0.99.1 255.255.255.0","end"))
out = a~ping("10.0.10.20")
call ckin out, "subnet does not contain the destination", -
  "wrong-subnet SVI named"
/* correct SVI: success, MAC and ARP learned consistently */
a~cli(.array~of("enable","configure terminal", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0","end"))
out = a~ping("10.0.10.20")
call ckin out, "Success rate is 100 percent (5/5)", "correct SVI ping succeeds"
call ckin out, "source Vlan10 (10.0.10.1)", "ping source named"
call ck a~macEntry(host~macAddress,10) \= .nil, 1, "successful ping learns MAC"
call ck a~macEntry(host~macAddress,10)["port"], "GigabitEthernet0/1", -
  "learned MAC on attachment port"
call ck a~macEntry(host~macAddress,10)["vlan"], 10, "learned MAC in destination vlan"
call ckin a~cli(.array~of("show mac address-table"))~makeString("L"), -
  host~macAddress, "show mac table agrees with ping"
call ckin a~cli(.array~of("show ip arp"))~makeString("L"), -
  "10.0.10.20", "successful ping learns ARP"

/* correct SVI, port in wrong vlan: named, nothing learned */
b = .CiscoSwitch~new
host2 = .TestHost~new("H2","0200.0000.0030","10.0.10.30",10)
c2 = .NetworkConnector~new("h2-drop")
c2~connect(host2~port, b~port(1), .NetworkConnector~fibre)
b~cli(.array~of("enable","configure terminal","vlan 10", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0","end"))
out = b~ping("10.0.10.30")
call ckin out, "Success rate is 0 percent", "port wrong vlan ping fails"
call ckin out, "Destination vlan 10 not carried", "port wrong vlan named"
call ck b~macs~items, 0, "port wrong vlan learns no MAC"

/* routed inter-VLAN: ip routing, egress SVI in destination vlan */
d = .CiscoSwitch~new
host3 = .TestHost~new("H3","0200.0000.0040","10.0.20.40",20)
c3 = .NetworkConnector~new("h3-drop")
c3~connect(host3~port, d~port(1), .NetworkConnector~fibre)
d~cli(.array~of("enable","configure terminal","ip routing", -
  "vlan 10","vlan 20","interface Gi0/1","switchport access vlan 20", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0", -
  "interface Vlan20","ip address 10.0.20.1 255.255.255.0","end"))
out = d~ping("10.0.20.40")
call ckin out, "Success rate is 100 percent", "routed inter-vlan ping succeeds"
call ckin out, "routed egress Vlan20", "routed egress named"

/* default-gateway routed path to peer switch destination vlan */
ga = .CiscoSwitch~new; gb = .CiscoSwitch~new
bridge = .NetworkConnector~new("gw-bridge")
bridge~connect(ga~port(24), gb~port(24), .NetworkConnector~fibre)
host4 = .TestHost~new("H4","0200.0000.0050","10.0.20.50",20)
c4 = .NetworkConnector~new("h4-drop")
c4~connect(host4~port, gb~port(1), .NetworkConnector~fibre)
ga~cli(.array~of("enable","configure terminal","hostname GA", -
  "vlan 10","vlan 20","interface Gi0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10,20", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0", -
  "ip default-gateway 10.0.10.2","end"))
gb~cli(.array~of("enable","configure terminal","hostname GB","ip routing", -
  "vlan 10","vlan 20","interface Gi0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10,20", -
  "interface Gi0/1","switchport access vlan 20", -
  "interface Vlan10","ip address 10.0.10.2 255.255.255.0", -
  "interface Vlan20","ip address 10.0.20.1 255.255.255.0","end"))
out = ga~ping("10.0.20.50")
call ckin out, "Success rate is 100 percent", "default-gateway ping succeeds"
call ckin out, "default-gateway 10.0.10.2 via Vlan10", "gateway path named"
call ck ga~macEntry(host4~macAddress,20) \= .nil, 1, -
  "gateway ping learns destination MAC toward trunk"
/* ip routing ignores default-gateway */
ga~cli(.array~of("enable","configure terminal","ip routing","end"))
out = ga~ping("10.0.20.50")
call ckin out, "Success rate is 0 percent", "ip routing gateway ignored fails"
call ckin out, "ignored with ip routing enabled", "gateway ignored named"

/* peer SVI ping, trunk does not carry destination vlan */
pa = .CiscoSwitch~new; pb = .CiscoSwitch~new
pbBridge = .NetworkConnector~new("peer-bridge")
pbBridge~connect(pa~port(1), pb~port(22), .NetworkConnector~fibre)
pa~cli(.array~of("enable","configure terminal","hostname PA","vlan 10", -
  "interface Gi0/1","switchport mode trunk", -
  "switchport trunk allowed vlan 1", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0","end"))
pb~cli(.array~of("enable","configure terminal","hostname PB","vlan 10", -
  "interface Gi0/22","switchport mode trunk", -
  "switchport trunk allowed vlan 1", -
  "interface Vlan10","ip address 10.0.10.2 255.255.255.0","end"))
out = pa~ping("10.0.10.2")
call ckin out, "Success rate is 0 percent", "trunk pruned peer ping fails"
call ckin out, "Vlan 10 not carried", "trunk pruned named"
pa~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "switchport trunk allowed vlan add 10","end"))
pb~cli(.array~of("enable","configure terminal","interface Gi0/22", -
  "switchport trunk allowed vlan add 10","end"))
out = pa~ping("10.0.10.2")
call ckin out, "Success rate is 100 percent", "trunk allowed peer ping succeeds"
call ck pa~macEntry(pb~hwMac,10) \= .nil, 1, "peer ping learns peer MAC"

say "TESTS" total "FAILS" fails
if fails = 0 then say "ALL PASS"
exit fails
ck: procedure expose fails total
  parse arg got, want, name; total = total + 1
  if got = want then say "PASS" name
  else do; fails = fails + 1; say "FAIL" name "got ["got"] want ["want"]"; end
  return
ckin: procedure expose fails total
  parse arg got, want, name; total = total + 1
  if got~pos(want) > 0 then say "PASS" name
  else do; fails = fails + 1; say "FAIL" name "missing ["want"] in ["got~left(300)"]"; end
  return
::requires "NetworkDevices.cls"
