/* run_ops_tests.rex - v1.3 OSPF/PoE/env/cpu/TDR/flash/boot.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* OSPF adjacency, passive default trap, MTU EXSTART */
r1 = .Router~new("OR1")
r1a = r1~addInterface("GigabitEthernet0/0","0200.1111.0001","10.0.12.1","255.255.255.0",1)
r1b = r1~addInterface("GigabitEthernet0/1","0200.1111.0002","172.16.1.1","255.255.255.0",1)
r2 = .Router~new("OR2")
r2a = r2~addInterface("GigabitEthernet0/0","0200.2222.0001","10.0.12.2","255.255.255.0",1)
r2b = r2~addInterface("GigabitEthernet0/1","0200.2222.0002","172.16.2.1","255.255.255.0",1)
net = .Network~new("OSPF")
net~add(r1); net~add(r2)
net~link(r1a, r2a, .NetworkConnector~fibre)
r1~ospfCli(.array~of("router ospf 1","router-id 1.1.1.1", -
  "passive-interface default", -
  "network 10.0.12.0 0.0.0.255 area 0", -
  "network 172.16.1.0 0.0.0.255 area 0"))
r2~ospfCli(.array~of("router ospf 1","router-id 2.2.2.2", -
  "network 10.0.12.0 0.0.0.255 area 0", -
  "network 172.16.2.0 0.0.0.255 area 0"))
call ckin r1~showOspfNeighbor, "Down", "passive default no adjacency"
call ckin r1~showOspfNeighbor, "passive-interface", "passive trap named"
r1~ospfCli(.array~of("no passive-interface GigabitEthernet0/0"))
call ckin r1~showOspfNeighbor, "Full", "ospf adjacency full"
call ckin r1~showOspfRoutes, "172.16.2.0/24", "ospf route neighbor LAN"
call ckin r1~showRouting, "Codes: C - connected, L - local, S - static, O - OSPF, B - BGP", -
  "route codes C L S O B"
call ckin r1~showRouting, "O 172.16.2.0/24", "route code O entry"
call ckin r1~showRouting, "L 10.0.12.1/32", "route code L entry"
/* MTU mismatch stuck EXSTART */
r2~setInterfaceMtu("GigabitEthernet0/0", 1400)
call ckin r1~showOspfNeighbor, "ExStart", "ospf mtu mismatch exstart"
call ckin r1~showOspfNeighbor, "MTU mismatch", "exstart reason named"
if r1~showOspfRoutes~pos("172.16.2.0") = 0 then -
  call ck "none","none","exstart no routes"
else call ck r1~showOspfRoutes, "no routes", "exstart no routes"
r2~setInterfaceMtu("GigabitEthernet0/0", 1500)
call ckin r1~showOspfNeighbor, "Full", "mtu fixed full again"
/* redistribute connected classful vs subnets */
r2~ospfCli(.array~of("redistribute connected"))
call ckin r1~showOspfRoutes, "172.16.0.0/16", "redistribute classful only"
r2~ospfCli(.array~of("redistribute connected subnets"))
call ckin r1~showOspfRoutes, "172.16.2.0/24", "redistribute subnets exact"
/* router-id clear process */
out = r1~ospfCli(.array~of("router-id 9.9.9.9"))
call ckin out~makeString("L"), "pending; clear ip ospf process", "router-id pending named"
call ck r1~ospfRouterIdText, "1.1.1.1", "router-id unchanged before clear"
call ckin r1~clearOspfProcess, "router-id now 9.9.9.9", "clear ospf process router-id"
call ck r1~ospfRouterIdText, "9.9.9.9", "router-id after clear"

/* switch ops */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
call run "enable"; call run "configure terminal"; call run "hostname OPS1"
call run "vlan 99"; call run "name LEGACY"; call run "exit"
call run "interface range Gi0/1-3"
call run "channel-group 1 mode active"; call run "exit"; call run "end"
out = s~exec("show etherchannel summary")
call ckin out, "Flags: P - bundled, I - individual, s - suspended, D - down", -
  "etherchannel flags legend"
call ckin out, "Gi0/1(s)", "etherchannel suspended flag"
/* PoE budget denied */
call run "configure terminal"
call run "interface GigabitEthernet0/5"
call run "power inline consumption 300"; call run "exit"
call run "interface GigabitEthernet0/6"
call run "power inline consumption 100"; call run "exit"
call run "interface GigabitEthernet0/7"
call run "power inline consumption 10"
call run "power inline never"; call run "exit"; call run "end"
out = s~exec("show power inline")
call ckin out, "budget 370 W", "poe budget"
call ckin out, "Gi0/5 demand 300 W granted", "poe granted"
call ckin out, "Gi0/6 demand 100 W denied PoE-budget-exceeded", "poe denied budget"
call ckin out, "Gi0/7 demand 10 W denied power-inline-never", "poe never denied"
call ckin s~exec("show env all"), "Temperature:", "show env all"
out = s~exec("show processes cpu sorted")
call ckin out, "sorted", "cpu sorted named"
if out~pos("BGP Router") < out~pos("OSPF Router") then -
  call ck "sorted","sorted","cpu descending order"
else call ck out, "BGP before OSPF", "cpu descending order"
call run "debug all"
out = s~exec("show processes cpu sorted")
call ckin out, "Debug            85%", "cpu debug peg sorted top"
call run "undebug all"
/* TDR copper only + cable break */
host = .TestHost~new("H1","0200.9999.0001","10.0.0.5",1)
cu = .NetworkConnector~new("cu-link")
cu~connect(host~port, sw~port(10), .NetworkConnector~copper)
call ckin s~exec("test cable-diagnostics tdr interface Gi0/10"), "Normal length", "tdr normal copper"
cu~injectFault("cable-break", "42")
call ckin s~exec("show cable-diagnostics tdr interface Gi0/10"), -
  "Open distance 42 m", "tdr distance to break"
host2 = .TestHost~new("H2","0200.9999.0002","10.0.0.6",1)
fi = .NetworkConnector~new("fi-link")
fi~connect(host2~port, sw~port(11), .NetworkConnector~fibre)
call ckin s~exec("test cable-diagnostics tdr interface Gi0/11"), -
  "% TDR only supported on copper", "tdr fibre refused named"
/* flash / boot / delete vlan.dat vs write erase */
call run "wr"
call ckin s~exec("dir flash:"), "vlan.dat", "dir flash vlan.dat"
call ckin s~exec("dir flash:"), "config.text", "dir flash config"
call ckin s~exec("show boot"), "Config register is 0x2102", "show boot register"
call ckin s~exec("write erase"), "Erasing", "write erase again"
call ckin s~exec("dir flash:"), "vlan.dat", "write erase leaves vlan.dat"
out = s~exec("delete flash:vlan.dat")
call ckin out, "live VLANs remain until reload", "delete vlan.dat named"
call ck sw~vlans[99], "LEGACY", "delete vlan.dat live remains"
out = s~exec("reload")
if sw~vlans~hasIndex(99) then call ck "there","gone","vlan gone after delete+reload"
else call ck "gone","gone","vlan gone after delete+reload"
/* config-register 0x2142 blank boot */
call run "configure terminal"; call run "hostname SAVEDOPS"; call run "end"; call run "wr"
call run "configure terminal"
out = s~exec("config-register 0x2142")
call ckin out, "skips startup-config", "config-register warning"
call run "end"
out = s~exec("reload")
call ckin out, "0x2142: startup-config skipped, blank boot", "2142 blank boot"
call ck sw~hostname, "Switch", "2142 hostname blank"
call ckin s~exec("show boot"), "0x2142", "show boot 2142"
call run "configure terminal"; call run "config-register 0x2102"; call run "end"
out = s~exec("reload")
call ck sw~hostname, "SAVEDOPS", "2102 startup restored"
/* archive differences */
call run "configure terminal"; call run "hostname CHANGED"; call run "end"
out = s~exec("show archive config differences")
call ckin out, "- hostname SAVEDOPS", "archive diff removed"
call ckin out, "+ hostname CHANGED", "archive diff added"
/* terminal length pagination */
call ckin s~exec("terminal length 5"), "--More-- pagination", "terminal length set"
out = s~exec("show running-config")
call ckin out, "--More--", "pagination more marker"
call ckin s~exec("terminal length 0"), "pagination disabled", "terminal length 0"
out = s~exec("show running-config")
if out~pos("--More--") = 0 then call ck "none","none","no pagination length 0"
else call ck out, "no more", "no pagination length 0"
/* show ip route codes on switch */
call run "configure terminal"
call run "interface Vlan1"; call run "ip address 10.0.0.1 255.255.255.0"
call run "exit"; call run "end"
call ckin s~exec("show ip route"), "O - OSPF, B - BGP", "switch route codes"
call ckin s~exec("show ip route"), "L    10.0.0.1/32", "switch local route"

say "TESTS" total "FAILS" fails
if fails > 0 then exit 1
say "ALL PASS"
exit 0
run: procedure expose s
  parse arg line
  out = s~exec(line)
  if out~left(1) = "%" then say "UNEXPECTED" line "->" out
  return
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
::requires "NetworkDevices.cls"
