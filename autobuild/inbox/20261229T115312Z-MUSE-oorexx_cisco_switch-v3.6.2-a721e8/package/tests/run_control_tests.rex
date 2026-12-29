/* run_control_tests.rex - v0.6 L2 control plane.
   STP convergence, EtherChannel/LACP, port-security, DTP/VTP.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* ---------- STP triangle: root election, roles, loop prevention --- */
A = .CiscoSwitch~new; B = .CiscoSwitch~new; C = .CiscoSwitch~new
A~cli(.array~of("enable","configure terminal","hostname SWA", -
  "spanning-tree priority 4096","spanning-tree bridge-address 0000.0000.000A", -
  "vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/10","switchport access vlan 10","exit","end"))
B~cli(.array~of("enable","configure terminal","hostname SWB", -
  "spanning-tree bridge-address 0000.0000.000B","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/10","switchport access vlan 10","exit","end"))
C~cli(.array~of("enable","configure terminal","hostname SWC", -
  "spanning-tree bridge-address 0000.0000.000C","vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/10","switchport access vlan 10","exit","end"))
AB = .NetworkConnector~new("ab"); AB~connect(A~port(1), B~port(1), .NetworkConnector~fibre)
BC = .NetworkConnector~new("bc"); BC~connect(B~port(2), C~port(2), .NetworkConnector~fibre)
AC = .NetworkConnector~new("ac"); AC~connect(A~port(3), C~port(3), .NetworkConnector~fibre)

out = A~cli(.array~of("show spanning-tree detail"))~makeString("L")
call ckin out, "root ID priority 4096 address 0000.0000.000A hostname SWA", "stp root is lowest priority"
call ckin out, "Root port none", "root switch has no root port"
call ckin out, "BPDU journal", "bpdu journal shown"
call ckin out, "BPDU rx", "bpdu journal entries"
outB = B~cli(.array~of("show spanning-tree detail"))~makeString("L")
call ckin outB, "Root port GigabitEthernet0/1", "B root port toward A"
call ckin outB, "Gi0/2      designated", "B designated on B-C segment"
outC = C~cli(.array~of("show spanning-tree detail"))~makeString("L")
call ckin outC, "Root port GigabitEthernet0/3", "C root port toward A"
call ckin outC, "Gi0/2      alternate", "C alternate blocking on B-C"
call ckin outC, "blocking", "C blocking state named"

/* broadcast reaches each endpoint exactly once despite the loop */
EPA = .NetworkEndpoint~new("EPA","0200.0000.00A1","10.0.10.1",10,"Host","Host")
EPB = .NetworkEndpoint~new("EPB","0200.0000.00B1","10.0.10.2",10,"Host","Host")
EPC = .NetworkEndpoint~new("EPC","0200.0000.00C1","10.0.10.3",10,"Host","Host")
ConnA = .NetworkConnector~new("epa"); ConnA~connect(EPA, A~port(10), .NetworkConnector~fibre)
ConnB = .NetworkConnector~new("epb"); ConnB~connect(EPB, B~port(10), .NetworkConnector~fibre)
ConnC = .NetworkConnector~new("epc"); ConnC~connect(EPC, C~port(10), .NetworkConnector~fibre)
EPA~sendFrame("FFFF.FFFF.FFFF","ip","10.0.10.1","10.0.10.255",0,64,10,"bcast1")
call ck EPB~queueDepth, 1, "broadcast delivered once to B endpoint"
call ck EPC~queueDepth, 1, "broadcast delivered once to C endpoint, no loop"
call ckin EPC~announce, "ANNOUNCE", "C endpoint announce"
call ckin EPA~ping(EPC~macAddress, EPC~ipAddress), "PING OK", "ping across triangle"

/* link fault reconverges: C root port moves to B-C */
tcBefore = C~stpTcCount
AC~injectFault("link-down","")
outC = C~cli(.array~of("show spanning-tree detail"))~makeString("L")
call ckin outC, "Root port GigabitEthernet0/2", "C reconverges root port via B"
call ckin outC, "Gi0/2      root", "C root role on B-C after fault"
if C~stpTcCount > tcBefore then call ck "tc","tc","topology change counted"
else call ck C~stpTcCount, ">"tcBefore, "topology change counted"
call ckin outC, "TCN topology-change", "tcn in bpdu journal"
call ckin EPA~ping(EPC~macAddress, EPC~ipAddress), "PING OK", "ping heals via B after fault"
AC~clearFault("")
outC = C~cli(.array~of("show spanning-tree detail"))~makeString("L")
call ckin outC, "Root port GigabitEthernet0/3", "C reconverges back to direct root port"
call ckin outC, "Gi0/2      alternate", "C blocking again after heal"

/* varyOff is a topology change, varyOn heals */
tcBefore = C~stpTcCount
call ckin EPC~varyOff, "VRYCFG *OFF", "endpoint vary off"
if C~stpTcCount > tcBefore then call ck "tc","tc","varyOff topology change counted"
else call ck C~stpTcCount, ">"tcBefore, "varyOff topology change counted"
call ckin EPA~ping(EPC~macAddress, EPC~ipAddress), "PING FAIL", "ping fails varied off"
call ckin EPC~varyOn, "VRYCFG *ON", "endpoint vary on"
call ckin EPA~ping(EPC~macAddress, EPC~ipAddress), "PING OK", "ping heals varied on"

/* freeze/thaw preserves control state byte-identically */
frozen = A~freeze; A2 = .CiscoSwitch~thaw(frozen)
call ck A2~freeze, frozen, "freeze thaw control state byte identical"
call ck A2~stateDigest, A~stateDigest, "freeze thaw control digest"

/* ---------- EtherChannel / LACP ---------- */
D = .CiscoSwitch~new; E = .CiscoSwitch~new
D~cli(.array~of("enable","configure terminal","hostname SWD","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","channel-group 1 mode active","exit", -
  "interface GigabitEthernet0/2","switchport mode trunk","channel-group 1 mode active","exit", -
  "interface Port-channel1","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/10","switchport access vlan 10","exit","end"))
E~cli(.array~of("enable","configure terminal","hostname SWE","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","channel-group 1 mode passive","exit", -
  "interface GigabitEthernet0/2","switchport mode trunk","channel-group 1 mode passive","exit", -
  "interface Port-channel1","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/10","switchport access vlan 10","exit","end"))
DE1 = .NetworkConnector~new("de1"); DE1~connect(D~port(1), E~port(1), .NetworkConnector~fibre)
DE2 = .NetworkConnector~new("de2"); DE2~connect(D~port(2), E~port(2), .NetworkConnector~fibre)
out = D~cli(.array~of("show etherchannel summary"))~makeString("L")
call ckin out, "protocol lacp state bundled bundled 2/2", "lacp active/passive bundles"
call ckin D~cli(.array~of("show lacp neighbor"))~makeString("L"), "partner SWE", "lacp neighbor shown"
m1 = D~chooseChannelMember(1,"AAAA.AAAA.AAAA","BBBB.BBBB.BBBB",10,"ip","10.0.0.1","10.0.0.2",0)
m2 = D~chooseChannelMember(1,"AAAA.AAAA.AAAA","BBBB.BBBB.BBBB",10,"ip","10.0.0.1","10.0.0.2",0)
call ck m1["name"], m2["name"], "flow hash deterministic same member"
seen = .set~new
do i = 1 to 40
  mm = D~chooseChannelMember(1,"AAAA.AAAA.AA"i~right(2,"0"),"BBBB.BBBB.BBBB",10,"ip","10.0.0.1","10.0.0.2",0)
  seen~put(mm["name"])
end
call ck seen~items, 2, "flow hash uses both members"
dec = E~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/10",0,"ip","10.0.10.2","10.0.10.1",0)
call ckin dec, "Port-channel1", "frame crosses etherchannel"
call ckin D~cli(.array~of("show mac address-table"))~makeString("L"), -
  "BBBB.BBBB.BBBB", "mac learned over channel"
dec = D~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/10",0,"ip","10.0.10.1","10.0.10.2",0)
call ckin dec, "FORWARD Port-channel1 member", "known unicast forwards via logical"
call ckin dec, "via-etherchannel", "etherchannel decision named"
call ckin dec, "SWE:FORWARD GigabitEthernet0/10", "peer delivers to access port"
/* member fault failover */
DE1~injectFault("link-down","")
out = D~cli(.array~of("show etherchannel summary"))~makeString("L")
call ckin out, "bundled 1/2", "member fault leaves one bundled"
dec = D~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/10",0,"ip","10.0.10.1","10.0.10.2",0)
call ckin dec, "SWE:FORWARD", "frame failover to surviving member"
DE1~clearFault("")
call ckin D~cli(.array~of("show etherchannel summary"))~makeString("L"), -
  "bundled 2/2", "member heal rebundles"
/* passive/passive never bundles */
D~cli(.array~of("configure terminal","interface GigabitEthernet0/1","channel-group 1 mode passive","exit", -
  "interface GigabitEthernet0/2","channel-group 1 mode passive","exit","end"))
out = D~cli(.array~of("show etherchannel summary"))~makeString("L")
call ckin out, "state suspended", "lacp passive/passive suspended"
call ckin out, "mode-incompatible passive/passive", "suspension reason named"
dec = D~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",10,"ip","10.0.10.1","10.0.10.2",0)
call ckin dec, "DROP etherchannel-suspended", "suspended member drops named"
D~cli(.array~of("configure terminal","interface GigabitEthernet0/1","channel-group 1 mode active","exit", -
  "interface GigabitEthernet0/2","channel-group 1 mode active","exit","end"))
call ckin D~cli(.array~of("show etherchannel summary"))~makeString("L"), -
  "bundled 2/2", "active restores bundle"
call ckin D~showInternalJson, '"etherchannels"', "internal json etherchannels"
call ckin D~showInternalJson, '"stp"', "internal json stp"

/* ---------- port-security ---------- */
F = .CiscoSwitch~new
F~cli(.array~of("enable","configure terminal","hostname SWF","vlan 10","exit", -
  "errdisable recovery cause psecure-violation interval 2", -
  "interface GigabitEthernet0/1","switchport access vlan 10", -
  "switchport port-security","switchport port-security maximum 2", -
  "switchport port-security mac-address sticky", -
  "switchport port-security violation restrict","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10", -
  "switchport port-security","switchport port-security maximum 1", -
  "switchport port-security violation shutdown","exit", -
  "interface GigabitEthernet0/4","switchport access vlan 10","spanning-tree portfast", -
  "spanning-tree bpduguard enable","exit","end"))
dec = F~injectFrame("1111.1111.1111","2222.2222.2222","Gi0/1",0,"ip","10.0.10.1","10.0.10.2",0)
call ckin dec, "FLOOD", "port-security first mac passes"
dec = F~injectFrame("2222.2222.2222","1111.1111.1111","Gi0/2",0,"ip","10.0.10.2","10.0.10.1",0)
dec = F~injectFrame("3333.3333.3333","9999.9999.9999","Gi0/1",0,"ip","10.0.10.3","10.0.10.1",0)
call ckin dec, "FLOOD", "port-security second mac passes sticky"
dec = F~injectFrame("4444.4444.4444","1111.1111.1111","Gi0/1",0,"ip","10.0.10.4","10.0.10.1",0)
call ckin dec, "DROP port-security-restrict", "restrict violation drops third mac"
call ckin dec, "violations 1", "restrict violation counted"
dec = F~injectFrame("1111.1111.1111","2222.2222.2222","Gi0/1",0,"ip","10.0.10.1","10.0.10.2",0)
call ckin dec, "FORWARD", "restrict keeps secure mac forwarding"
call ckin F~cli(.array~of("show running-config"))~makeString("L"), -
  "switchport port-security mac-address sticky 1111.1111.1111", "sticky mac in running-config"
call ckin F~cli(.array~of("show port-security"))~makeString("L"), -
  "secure-mac 3333.3333.3333 sticky", "show port-security sticky macs"
/* shutdown violation err-disables, manual clear recovers */
dec = F~injectFrame("5555.5555.5555","1111.1111.1111","Gi0/3",0,"ip","10.0.10.5","10.0.10.1",0)
call ckin dec, "FORWARD", "shutdown-mode first mac passes"
dec = F~injectFrame("6666.6666.6666","1111.1111.1111","Gi0/3",0,"ip","10.0.10.6","10.0.10.1",0)
call ckin dec, "DROP port-security-shutdown err-disabled", "shutdown violation err-disables"
call ck F~port(3)~linkState, "err-disabled", "err-disabled link state"
dec = F~injectFrame("5555.5555.5555","1111.1111.1111","Gi0/3",0,"ip","10.0.10.5","10.0.10.1",0)
call ckin dec, "DROP err-disabled", "err-disabled drops secure mac too"
call ckin F~cli(.array~of("clear errdisable interface GigabitEthernet0/3"))~makeString("L"), -
  "Err-disabled cleared", "manual errdisable clear"
dec = F~injectFrame("5555.5555.5555","1111.1111.1111","Gi0/3",0,"ip","10.0.10.5","10.0.10.1",0)
call ckin dec, "FORWARD", "recovered port forwards"
/* timed recovery */
dec = F~injectFrame("7777.7777.7777","1111.1111.1111","Gi0/3",0,"ip","10.0.10.7","10.0.10.1",0)
call ckin dec, "err-disabled", "second violation err-disables again"
out = F~advanceTick~makeString("L") F~advanceTick~makeString("L")
call ckin out, "ERRDISABLE-RECOVERED GigabitEthernet0/3", "timed errdisable recovery"
/* bpdu guard */
dec = F~injectFrame("0000.0000.0009","0180.C200.0000","Gi0/4",0,"bpdu","","",0)
call ckin dec, "DROP bpdu-guard err-disabled", "bpdu guard err-disables portfast port"
F~cli(.array~of("clear errdisable interface GigabitEthernet0/4"))
frozen = F~freeze; F2 = .CiscoSwitch~thaw(frozen)
call ck F2~freeze, frozen, "freeze thaw port-security byte identical"
call ckin F~showInternalJson, '"portSecurity"', "internal json port-security"

/* ---------- DTP + VTP ---------- */
G = .CiscoSwitch~new; H = .CiscoSwitch~new; I = .CiscoSwitch~new
G~cli(.array~of("enable","configure terminal","hostname SWG", -
  "vtp domain LAB","vtp mode server","vlan 10","name USERS","exit", -
  "vlan 20","name SERVERS","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","exit", -
  "interface GigabitEthernet0/2","switchport mode dynamic auto","exit", -
  "interface GigabitEthernet0/3","switchport mode trunk","exit","end"))
H~cli(.array~of("enable","configure terminal","hostname SWH", -
  "vtp domain LAB","vtp mode client", -
  "interface GigabitEthernet0/1","switchport mode dynamic desirable","exit","end"))
I~cli(.array~of("enable","configure terminal","hostname SWI", -
  "vtp domain LAB","vtp mode transparent","vlan 99","name LOCAL","exit", -
  "interface GigabitEthernet0/1","switchport mode dynamic desirable","exit","end"))
GH = .NetworkConnector~new("gh"); GH~connect(G~port(1), H~port(1), .NetworkConnector~fibre)
call ckin H~cli(.array~of("show dtp interface GigabitEthernet0/1"))~makeString("L"), -
  "negotiated trunk", "dtp desirable negotiates trunk"
out = H~cli(.array~of("show vtp status"))~makeString("L")
call ckin out, "mode client", "vtp client mode shown"
call ckin out, "10:USERS", "vtp client learned vlan 10"
call ckin out, "20:SERVERS", "vtp client learned vlan 20"
call ck H~vtpRevision, G~vtpRevision, "vtp revision synchronised"
out = H~cli(.array~of("configure terminal","vlan 30","end"))~makeString("L")
call ckin out, "% VTP client mode: VLAN database is read-only", "vtp client vlan create refused"
GI = .NetworkConnector~new("gi"); GI~connect(G~port(2), I~port(1), .NetworkConnector~fibre)
call ckin I~cli(.array~of("show vtp status"))~makeString("L"), "99:LOCAL", -
  "vtp transparent keeps local vlan"
if G~vlans~hasIndex(99) then call ck "propagated","local","transparent vlan not propagated"
else call ck "local","local","transparent vlan not propagated"
call ck I~vtpRevision, 0, "vtp transparent revision stays 0"
/* dtp auto/auto stays access */
J = .CiscoSwitch~new; K = .CiscoSwitch~new
J~cli(.array~of("enable","configure terminal","hostname SWJ", -
  "interface GigabitEthernet0/1","switchport mode dynamic auto","exit","end"))
K~cli(.array~of("enable","configure terminal","hostname SWK", -
  "interface GigabitEthernet0/1","switchport mode dynamic auto","exit","end"))
JK = .NetworkConnector~new("jk"); JK~connect(J~port(1), K~port(1), .NetworkConnector~copper)
call ckin J~cli(.array~of("show dtp interface GigabitEthernet0/1"))~makeString("L"), -
  "negotiated access", "dtp auto/auto stays access"
/* revision trap: rogue higher revision overwrites the server */
R = .CiscoSwitch~new
R~cli(.array~of("enable","configure terminal","hostname ROGUE", -
  "vtp domain LAB","vtp mode server","vtp revision 99", -
  "interface GigabitEthernet0/1","switchport mode trunk","exit","end"))
GR = .NetworkConnector~new("gr"); GR~connect(G~port(3), R~port(1), .NetworkConnector~fibre)
out = G~cli(.array~of("show vtp status"))~makeString("L")
call ckin out, "revision 99", "revision trap raises server revision"
call ckin out, "VTP revision trap: server overwritten by ROGUE", "revision trap named"
if G~vlans~hasIndex(10) then call ck "kept","wiped","revision trap wipes vlan database"
else call ck "wiped","wiped","revision trap wipes vlan database"
call ckin G~showInternalJson, '"vtp"', "internal json vtp"

/* ---------- refusals by name ---------- */
out = G~cli(.array~of("configure terminal","spanning-tree mode mst","end"))~makeString("L")
call ckin out, "% Spanning-tree mode mst not implemented", "mst refused by name"
out = G~cli(.array~of("configure terminal","vtp version 3","end"))~makeString("L")
call ckin out, "% VTP version 3 not implemented", "vtp v3 refused by name"
out = G~cli(.array~of("configure terminal","spanning-tree priority 1000","end"))~makeString("L")
call ckin out, "% Invalid spanning-tree priority", "bad priority refused"
out = D~cli(.array~of("configure terminal","interface GigabitEthernet0/5", -
  "channel-group 1 mode bogus","exit","end"))~makeString("L")
call ckin out, "% Invalid channel mode bogus", "bad channel mode refused"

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
