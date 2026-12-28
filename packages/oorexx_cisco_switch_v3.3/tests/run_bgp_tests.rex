/* run_bgp_tests.rex - v1.2 BGP deterministic.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0
net = .Network~new("BGP-LAB")
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname BGPSW","end"))
r1 = .Router~new("R1")
r1a = r1~addInterface("GigabitEthernet0/0","0200.1111.0001","10.0.12.1","255.255.255.0",1)
r1b = r1~addInterface("GigabitEthernet0/1","0200.1111.0002","192.168.1.1","255.255.255.0",1)
r1c = r1~addInterface("GigabitEthernet0/2","0200.1111.0003","10.0.13.1","255.255.255.0",1)
r2 = .Router~new("R2")
r2a = r2~addInterface("GigabitEthernet0/0","0200.2222.0001","10.0.12.2","255.255.255.0",1)
r2b = r2~addInterface("GigabitEthernet0/1","0200.2222.0002","172.16.0.1","255.255.255.0",1)
r2c = r2~addInterface("GigabitEthernet0/2","0200.2222.0003","10.0.24.2","255.255.255.0",1)
r4 = .Router~new("R4")
r4a = r4~addInterface("GigabitEthernet0/0","0200.4444.0001","10.0.24.4","255.255.255.0",1)
r4b = r4~addInterface("GigabitEthernet0/1","0200.4444.0002","198.51.100.1","255.255.255.0",1)
r3 = .Router~new("R3")
r3a = r3~addInterface("GigabitEthernet0/0","0200.3333.0001","10.0.13.3","255.255.255.0",1)
net~add(sw); net~add(r1); net~add(r2); net~add(r4); net~add(r3)
net~link(r1a, sw~port(1), .NetworkConnector~fibre)
net~link(r2a, sw~port(2), .NetworkConnector~fibre)
net~link(r2c, r4a, .NetworkConnector~fibre)
net~link(r1c, r3a, .NetworkConnector~fibre)

/* Active: neighbor configured, peer not reciprocating */
r1~bgpCli(.array~of("router bgp 65001","bgp router-id 1.1.1.1", -
  "neighbor 10.0.12.2 remote-as 65002", -
  "neighbor 10.0.12.2 soft-reconfiguration inbound", -
  "network 192.168.1.0 mask 255.255.255.0", -
  "network 10.9.0.0 mask 255.255.255.0"))
call ckin r1~neighborState("10.0.12.2"), "Active peer-", "bgp active failing named"
r2~bgpCli(.array~of("router bgp 65002","bgp router-id 2.2.2.2", -
  "neighbor 10.0.12.1 remote-as 65001", -
  "neighbor 10.0.24.4 remote-as 65004", -
  "network 172.16.0.0 mask 255.255.255.0"))
call ck r1~neighborState("10.0.12.2"), "Established", "bgp established when reciprocal"
r1~syncBgp; r2~syncBgp
call ck r1~neighborState("10.0.12.2"), "Established", "bgp established ebgp"
call ckin r1~showBgpSummary, "10.0.12.2", "show bgp summary neighbor"
call ckin r1~showBgpSummary, "Established", "show bgp summary state"
call ckin r1~showBgpTable, "172.16.0.0/24", "bgp table learned route"
call ckin r1~showBgpTable, "as-path 65002", "bgp as-path prepend"
call ckin r2~showBgpAdvertised("10.0.12.1"), "172.16.0.0/24", "show advertised"
call ckin r1~showBgpReceived("10.0.12.2"), "pre-policy", "show received soft-reconfig"
call ckin r2~showBgpReceived("10.0.12.1"), "not stored", "received-routes trap no soft-reconfig"
/* network exact-match only silent nothing */
call ckin r2~showBgpReceived("10.0.12.1"), "not stored", "received trap again"
adv = r1~showBgpAdvertised("10.0.12.2")
call ckin adv, "192.168.1.0/24", "network exact advertised"
if adv~pos("10.9.0.0") = 0 then call ck "silent","silent","network no exact match silent"
else call ck adv, "no 10.9", "network no exact match silent"

/* transit AS leak between two ISP peers */
r4~bgpCli(.array~of("router bgp 65004","bgp router-id 4.4.4.4", -
  "neighbor 10.0.24.2 remote-as 65002", -
  "network 198.51.100.0 mask 255.255.255.0"))
r4~syncBgp; r2~syncBgp; r1~syncBgp
call ckin r1~showBgpTable, "198.51.100.0/24", "transit leak route reached R1"
call ckin r1~showBgpTable, "as-path 65002 65004", "transit leak as-path witnessed"
call ckin r4~showBgpTable, "192.168.1.0/24", "transit leak reverse"
/* prefix-list outbound stops leak, soft-out */
r2~bgpCli(.array~of("ip prefix-list OWN seq 5 permit 172.16.0.0/16", -
  "neighbor 10.0.12.1 prefix-list OWN out"))
out = r2~clearBgp("*", "soft-out")
call ckin out, "soft outbound", "clear soft-out named"
adv = r2~showBgpAdvertised("10.0.12.1")
if adv~pos("198.51.100.0") = 0 then call ck "stopped","stopped","prefix-list outbound stops transit"
else call ck adv, "no transit", "prefix-list outbound stops transit"
call ckin adv, "172.16.0.0/24", "prefix-list permits own"
/* route-map implicit deny inbound + local-pref */
r1~bgpCli(.array~of("ip prefix-list ONLY172 seq 5 permit 172.16.0.0/16", -
  "route-map IN permit 10","match ip address prefix-list ONLY172", -
  "set local-preference 200", -
  "neighbor 10.0.12.2 route-map IN in"))
out = r1~clearBgp("*", "soft-in")
call ckin out, "soft inbound", "clear soft-in reapplies"
call ckin r1~showBgpTable, "localpref 200", "route-map set local-pref"
/* remove prefix-list out on R2 by replacing with permit all, leak returns
   but R1 route-map implicit deny blocks it */
r2~bgpCli(.array~of("ip prefix-list ALL seq 5 permit 0.0.0.0/0", -
  "neighbor 10.0.12.1 prefix-list ALL out"))
r2~syncBgp
if r1~showBgpTable~pos("198.51.100.0") = 0 then -
  call ck "denied","denied","route-map implicit deny blocks transit"
else call ck r1~showBgpTable, "no 198", "route-map implicit deny blocks transit"
call ckin r1~showBgpReceived("10.0.12.2"), "198.51.100.0/24", -
  "received-routes pre-policy shows denied route"

/* iBGP next-hop unchanged unreachable unless next-hop-self */
r1~bgpCli(.array~of("neighbor 10.0.13.3 remote-as 65001"))
r3~bgpCli(.array~of("router bgp 65001","bgp router-id 3.3.3.3", -
  "neighbor 10.0.13.1 remote-as 65001"))
r1~syncBgp; r3~syncBgp
call ck r3~neighborState("10.0.13.1"), "Established", "ibgp established"
call ckin r3~showBgpTable, "172.16.0.0/24", "ibgp route received"
call ckin r3~showBgpTable, "next-hop 10.0.12.2", "ibgp next-hop unchanged"
call ckin r3~showBgpTable, "unreachable-next-hop", "ibgp unreachable trap"
r1~bgpCli(.array~of("neighbor 10.0.13.3 next-hop-self"))
r1~syncBgp
call ckin r3~showBgpTable, "next-hop 10.0.13.1", "next-hop-self rewrites"
if r3~showBgpTable~pos("unreachable") = 0 then -
  call ck "reach","reach","next-hop-self reachable"
else call ck r3~showBgpTable, "reachable", "next-hop-self reachable"

/* clear hard resets and re-establishes */
out = r1~clearBgp("*", "hard")
call ckin out, "hard clear", "clear hard named"
call ck r1~neighborState("10.0.12.2"), "Established", "hard clear re-established"
call ckin r1~showBgpTable, "172.16.0.0/24", "hard clear routes relearned"
/* remote-as mismatch Active */
r1~bgpCli(.array~of("neighbor 10.0.12.2 remote-as 65999"))
call ckin r1~neighborState("10.0.12.2"), "Active remote-as-mismatch", "remote-as mismatch active"
r1~bgpCli(.array~of("neighbor 10.0.12.2 remote-as 65002"))
r1~syncBgp; r2~syncBgp

/* address-family activate trap */
r5 = .Router~new("R5")
r5a = r5~addInterface("GigabitEthernet0/0","0200.5555.0001","10.0.56.5","255.255.255.0",1)
r5b = r5~addInterface("GigabitEthernet0/1","0200.5555.0002","10.5.0.1","255.255.255.0",1)
r6 = .Router~new("R6")
r6a = r6~addInterface("GigabitEthernet0/0","0200.6666.0001","10.0.56.6","255.255.255.0",1)
r6b = r6~addInterface("GigabitEthernet0/1","0200.6666.0002","10.6.0.1","255.255.255.0",1)
net~add(r5); net~add(r6)
net~link(r5a, r6a, .NetworkConnector~fibre)
r5~bgpCli(.array~of("router bgp 65005","no bgp default ipv4-unicast", -
  "neighbor 10.0.56.6 remote-as 65006","network 10.5.0.0 mask 255.255.255.0"))
r6~bgpCli(.array~of("router bgp 65006","no bgp default ipv4-unicast", -
  "neighbor 10.0.56.5 remote-as 65005","network 10.6.0.0 mask 255.255.255.0"))
r5~syncBgp; r6~syncBgp
call ckin r5~neighborState("10.0.56.6"), "address-family-not-activated", "af activate trap state"
if r5~showBgpTable~pos("10.6.0.0") = 0 then call ck "none","none","af trap no routes"
else call ck r5~showBgpTable, "no routes", "af trap no routes"
r5~bgpCli(.array~of("address-family ipv4","neighbor 10.0.56.6 activate"))
r6~bgpCli(.array~of("address-family ipv4","neighbor 10.0.56.5 activate"))
r5~syncBgp; r6~syncBgp
call ckin r5~showBgpTable, "10.6.0.0/24", "af activate routes flow"

/* best path deterministic subset unit witnesses */
mk = .directory~new
base = .directory~new
base["prefix"] = "203.0.113.0"; base["mask"] = "255.255.255.0"
base["nextHop"] = "10.0.12.2"; base["asPath"] = .array~of(65002)
base["origin"] = "i"; base["med"] = 100; base["localPref"] = 100
base["weight"] = 0; base["peer"] = "10.0.12.2"; base["peerAs"] = 65002
base["ibgp"] = .false; base["ageTick"] = 5; base["routerId"] = "2.2.2.2"
better = base~copy; better["weight"] = 10
call ck r1~bgpBetter(better, base), 1, "best path weight wins"
better = base~copy; better["localPref"] = 200
call ck r1~bgpBetter(better, base), 1, "best path localpref wins"
better = base~copy; better["asPath"] = .array~new
call ck r1~bgpBetter(better, base), 1, "best path shorter aspath wins"
better = base~copy; better["med"] = 50
call ck r1~bgpBetter(better, base), 1, "best path lower med wins"
better = base~copy; better["routerId"] = "1.1.1.1"
call ck r1~bgpBetter(better, base), 1, "best path lower router-id wins"
better = base~copy; better["ibgp"] = .true
call ck r1~bgpBetter(base, better), 1, "best path ebgp over ibgp"

/* freeze/thaw router with BGP */
frozen = r1~freeze
r1x = .Router~thaw(frozen)
call ck r1x~freeze, frozen, "router bgp freeze thaw identical"
call ck r1x~bgpAs, 65001, "bgp asn thawed"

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
::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
