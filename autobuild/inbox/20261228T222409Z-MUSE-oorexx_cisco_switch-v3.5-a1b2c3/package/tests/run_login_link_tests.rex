/* run_login_link_tests.rex - v0.4 login, link, internal. Tom/Muse. */
fails = 0; total = 0
/* configure login local with priv15 and priv1 users, banner */
A = .CiscoSwitch~new; B = .CiscoSwitch~new
Bridge = .NetworkConnector~new
Bridge~connect(A~port(1), B~port(22), .NetworkConnector~fibre)
cfg = .array~of("enable","configure terminal","hostname SWA", -
  "banner motd Welcome to SWA lab", -
  "banner login Authorized users only", -
  "username tom privilege 15 secret s3cretPW", -
  "username guest privilege 1 secret guestPW", -
  "enable secret enablePW", -
  "vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit", -
  "interface Vlan10","ip address 10.0.0.1 255.255.255.0","exit", -
  "line console 0","login local","exit","end","logout")
outs = A~cli(cfg)
joined = outs~makeString("L")
call ckin joined, "Logging out", "logout after config"
call ck A~loginLocal, 1, "login local configured"
/* scripted login success priv15 */
outs = A~cli(.array~of("tom","s3cretPW","show privilege", -
  "configure terminal","end","logout"))
joined = outs~makeString("L")
call ckin joined, "Welcome to SWA lab", "banner motd shown"
call ckin joined, "Authorized users only", "banner login shown"
call ckin joined, "Username: tom", "username prompt"
call ckin joined, "Password: ********", "password masked in scripted echo"
call ckin joined, "Welcome, tom (privilege 15)", "login success priv15"
call ckin joined, "Current privilege level is 15", "show privilege 15"
call ck joined~pos("s3cretPW"), 0, "password absent from output"
/* priv1 gate */
outs = A~cli(.array~of("guest","guestPW","show privilege", -
  "configure terminal","enable wrongPW","enable enablePW", -
  "configure terminal","end","logout"))
joined = outs~makeString("L")
call ckin joined, "Welcome, guest (privilege 1)", "login success priv1"
call ckin joined, "% Privilege level 15 required", "priv1 configure refused"
call ckin joined, "% Bad secrets", "priv1 enable wrong secret refused"
call ckin joined, "Enter configuration commands", "priv1 enable secret then config"
/* lockout after 3 attempts */
outs = A~cli(.array~of("tom","wrong1","tom","wrong2","tom","wrong3","show version"))
joined = outs~makeString("L")
call ckin joined, "% Login failed: 3 attempts, disconnecting", "lockout after 3"
call ck joined~pos("Welcome,"), 0, "lockout no welcome"
/* bypass flag named, not silent */
outs = A~cli(.array~of("show users"), "bypass-login")
joined = outs~makeString("L")
call ckin joined, "% Login bypassed for scripted session (bypass-login)", "bypass named"
call ckin joined, "username tom privilege 15 secret set (hashed)", "show users hashed"
call ck joined~pos("s3cretPW"), 0, "show users no plaintext"
/* B config + SVI for ping/cdp */
B~cli(.array~of("enable","configure terminal","hostname SWB","vlan 10","exit", -
  "interface GigabitEthernet0/22","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit", -
  "interface Vlan10","ip address 10.0.0.2 255.255.255.0","exit","end"), "bypass-login")
/* link visibility */
outs = A~cli(.array~of("show link Gi0/1","show connector Gi0/1", -
  "show interfaces Gi0/1 detail","show cdp neighbors", -
  "show cdp neighbors detail","test link Gi0/1","ping 10.0.0.2", -
  "traceroute 10.0.0.2"), "bypass-login")
joined = outs~makeString("L")
call ckin joined, "Connector: bridge medium fibre", "show link medium"
call ckin joined, "Peer: SWB GigabitEthernet0/22 linkState connected", "show link peer both ends"
call ckin joined, "Negotiated speed 1000 Mb/s, duplex full, MTU 1500", "show link negotiated"
call ckin joined, "Counters in", "show link counters"
call ckin joined, "last-flap-tick", "show link last flap"
call ckin joined, "SWB", "cdp neighbor present"
call ckin joined, "Device ID: SWB", "cdp detail device"
call ckin joined, "Capabilities: Switch IGMP", "cdp detail capabilities"
call ckin joined, "test link GigabitEthernet0/1 -> SWB", "test link probe"
call ckin joined, "replies 5/5", "test link replies"
call ckin joined, "Success rate is 100 percent (5/5)", "ping success"
call ckin joined, "SWB (10.0.0.2)", "traceroute hop"
/* partition: cdp absent, ping fails, test link fails */
Bridge~injectFault("link-down", "")
outs = A~cli(.array~of("show cdp neighbors","ping 10.0.0.2","test link Gi0/1"), "bypass-login")
joined = outs~makeString("L")
call ckin joined, "% No CDP neighbors", "cdp absent under fault named"
call ckin joined, "Success rate is 0 percent (0/5)", "ping partition fails"
call ckin joined, "FAIL link notconnect", "test link partition fails"
Bridge~clearFault("")
outs = A~cli(.array~of("ping 10.0.0.2"), "bypass-login")
call ckin outs~makeString("L"), "Success rate is 100 percent", "ping heals"
/* internal dump */
outs = A~cli(.array~of("show internal"), "bypass-login")
joined = outs~makeString("L")
do sec over .array~of("--- CONFIG ---","--- LOGIN ---","--- VLANS ---", -
    "--- INTERFACES ---","--- MAC TABLE ---","--- ACL COUNTERS ---", -
    "--- CONNECTIONS AND FAULTS ---","--- CONNECTORS ---", -
    "--- SPANNING TREE ---","--- BUFFERS AND QUEUES ---", -
    "--- JOURNAL ---","journal-length","stateDigest" A~stateDigest)
  call ckin joined, sec, "internal section" sec
end
call ck joined~pos("s3cretPW"), 0, "internal no plaintext secret"
call ck joined~pos("guestPW"), 0, "internal no guest plaintext"
/* internal json */
outs = A~cli(.array~of("show internal json"), "bypass-login")
json = ""
do l over outs
  if l~left(1) = "{" then json = l
end
call ckin json, '"hostname":"SWA"', "json hostname"
call ckin json, '"stateDigest":"'A~stateDigest'"', "json digest matches"
call ckin json, '"loginLocal":1', "json login local"
call ckin json, '"medium":"fibre"', "json connector medium"
call ck json~right(1), "}", "json closes"
call ck json~pos("s3cretPW"), 0, "json no plaintext secret"
/* freeze/thaw preserves login config */
frozen = A~freeze
A2 = .CiscoSwitch~thaw(frozen)
call ck A2~freeze, frozen, "freeze thaw login byte identical"
call ck A2~loginLocal, 1, "thaw login local preserved"
call ck A2~checkUser("tom","s3cretPW"), 15, "thaw user preserved"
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
::requires "CiscoSwitch.cls"
