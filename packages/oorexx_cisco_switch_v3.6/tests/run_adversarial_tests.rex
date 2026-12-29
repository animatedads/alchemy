/* run_adversarial_tests.rex - v1.1 adversarial batch 3.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* portfast loop + BPDU guard err-disable, limbo, recovery */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
call run "enable"; call run "configure terminal"; call run "hostname ADV1"
call run "vlan 10"; call run "exit"
call run "interface GigabitEthernet0/4"
call run "switchport access vlan 10"; call run "spanning-tree portfast"
call run "spanning-tree bpduguard enable"; call run "exit"; call run "end"
d = sw~injectFrame("0200.BBBB.0001","0180.C200.0000","Gi0/4",10,"bpdu","","",0)
call ckin d, "DROP bpdu-guard err-disabled", "portfast bpdu guard err-disable"
call ck sw~ifaceByName("Gi0/4")["errDisabled"], 1, "err-disabled limbo state"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/4",10,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "DROP err-disabled", "err-disabled drops data"
call run "configure terminal"; call run "interface GigabitEthernet0/4"
call run "shutdown"
out = s~exec("no shutdown")
call ckin out, "Err-disabled cleared", "shutdown/no shutdown recovery"
call ck sw~ifaceByName("Gi0/4")["errDisabled"], 0, "recovered from limbo"
call run "exit"; call run "end"
/* recovery timer */
call run "configure terminal"
call run "errdisable recovery cause psecure-violation interval 3"
call run "interface GigabitEthernet0/5"
call run "switchport port-security"; call run "switchport port-security maximum 1"
call run "exit"; call run "end"
sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/5",1,"ip","10.0.0.1","10.0.0.2",0)
d = sw~injectFrame("CCCC.CCCC.CCCC","BBBB.BBBB.BBBB","Gi0/5",1,"ip","10.0.0.3","10.0.0.2",0)
call ckin d, "err-disabled", "port-security err-disable for timer"
sw~advanceTick; sw~advanceTick
call ck sw~ifaceByName("Gi0/5")["errDisabled"], 1, "recovery timer not early"
out = sw~advanceTick
call ckin out~makeString("L"), "ERRDISABLE-RECOVERED", "errdisable recovery timer"
call ck sw~ifaceByName("Gi0/5")["errDisabled"], 0, "timer recovered"

/* native VLAN mismatch untagged cross-VLAN + CDP warning */
a = .CiscoSwitch~new; b = .CiscoSwitch~new
sa = .CiscoSession~new(a); sb = .CiscoSession~new(b)
do l over .array~of("enable","configure terminal","hostname SWA","vlan 10","exit","vlan 20","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk","switchport trunk native vlan 10","exit","end")
  sa~exec(l)
end
do l over .array~of("enable","configure terminal","hostname SWB","vlan 10","exit","vlan 20","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 20","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk","switchport trunk native vlan 20","exit","end")
  sb~exec(l)
end
bridge = .NetworkConnector~new("native-link")
bridge~connect(a~port(24), b~port(24), .NetworkConnector~fibre)
call ckin sa~exec("show cdp neighbors"), "%CDP-4-NATIVE_VLAN_MISMATCH", "cdp native mismatch warning"
call ckin sa~exec("show cdp neighbors"), "untagged traffic crosses VLANs", "cdp cross-vlan named"
/* B host in vlan20 speaks first, learned on B Gi1 vlan20 */
b~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/1",0,"ip","10.0.20.2","10.0.10.1",0)
/* A host vlan10 to B host: untagged native10 -> B native20 -> vlan20 delivery */
d = a~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.10.1","10.0.20.2",0)
call ckin d, "SWB:FORWARD GigabitEthernet0/1", "native mismatch cross-vlan delivery"
call ckin d, "vlan 20", "cross-vlan landed vlan 20"

/* duplex auto vs hardcoded full fallback late collisions */
a = .CiscoSwitch~new; b = .CiscoSwitch~new
sa = .CiscoSession~new(a); sb = .CiscoSession~new(b)
do l over .array~of("enable","configure terminal","hostname DUPA", -
  "interface GigabitEthernet0/1","duplex full","exit","end"); sa~exec(l); end
do l over .array~of("enable","configure terminal","hostname DUPB", -
  "interface GigabitEthernet0/1","duplex auto","exit","end"); sb~exec(l); end
link = .NetworkConnector~new("duplex-link")
link~connect(a~port(1), b~port(1), .NetworkConnector~fibre)
call ck b~effectiveDuplex(b~ifaceByName("Gi0/1")), "half", "auto falls back half vs hardcoded full"
call ck a~effectiveDuplex(a~ifaceByName("Gi0/1")), "full", "hardcoded full stays full"
call ckin sb~exec("show interfaces status | include Gi0/1"), "half", "status shows half fallback"
collisions = 0
do i = 1 to 9
  d = b~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/1",1,"ip","10.0.0.2","10.0.0.1",0,1400)
  if d~pos("late-collision") > 0 then collisions = collisions + 1
end
if collisions >= 1 then call ck "coll","coll","late collisions under load"
else call ck collisions, ">=1", "late collisions under load"
call ckin sb~exec("show logging buffered"), "Late collision", "late collision logged"

/* copy merge vs configure replace */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
call run "enable"; call run "configure terminal"; call run "hostname MERGE1"
call run "vlan 10"; call run "name SAVEDVLAN"; call run "exit"; call run "end"; call run "wr"
call run "configure terminal"; call run "hostname MERGED"; call run "vlan 20"; call run "exit"; call run "end"
out = s~exec("copy startup-config running-config")
call ckin out, "merged", "copy startup running merges named"
call ck sw~hostname, "MERGE1", "merge applies startup hostname"
if sw~vlans~hasIndex(20) then call ck "kept","kept","merge keeps unsaved vlan 20"
else call ck "gone","kept","merge keeps unsaved vlan 20"
out = s~exec("configure replace startup-config")
call ckin out, "replaced", "configure replace named"
if sw~vlans~hasIndex(20) then call ck "kept","kept","replace vlan.dat vlan survives (trap)"
else call ck "gone","kept","replace vlan.dat vlan survives (trap)"
call ck sw~vlans[10], "SAVEDVLAN", "replace startup vlan present"

/* wrong-args per command named */
call ckin s~exec("show vlan brief extra"), "% Invalid arguments for show", "wrong args show named"
call run "configure terminal"
call ckin s~exec("hostname A B"), "% Invalid hostname arguments", "wrong args hostname named"
call ckin s~exec("switchport mode banana"), "% Invalid arguments for switchport", -
  "wrong args switchport named"
call run "interface GigabitEthernet0/1"
call ckin s~exec("ip address 10.0.0.1"), "% Invalid arguments for ip", "wrong args ip named"
call ckin s~exec("ip address banana split"), "% Invalid IP address/mask", "bad ip named"
call ckin s~exec("duplex banana"), "% Invalid duplex", "bad duplex named"
call run "end"

/* numbered ACL delete whole vs named sequence */
call run "configure terminal"
call run "access-list 100 permit tcp any any eq 80"
call run "access-list 100 deny ip any any"
call ckin s~exec("do show access-lists"), "100", "numbered acl listed"
out = s~exec("no access-list 100")
call ckin out, "deleted whole (2 lines", "numbered acl delete whole"
if sw~acls~hasIndex(100) then call ck "there","gone","numbered acl gone"
else call ck "gone","gone","numbered acl gone"
call run "ip access-list extended NAMED"
call run "10 permit tcp any any eq 80"
call run "20 permit tcp any any eq 443"
call run "30 deny ip any any"
out = s~exec("no 20")
call ckin out, "Sequence 20 deleted", "named acl sequence delete"
call ck sw~acls["NAMED"]["rules"]~items, 2, "named acl other lines remain"
call ckin s~exec("no 99"), "% No sequence 99", "named acl missing sequence named"
call run "exit"; call run "end"

/* DTP accidental trunk */
a = .CiscoSwitch~new; b = .CiscoSwitch~new
sa = .CiscoSession~new(a); sb = .CiscoSession~new(b)
do l over .array~of("enable","configure terminal","hostname DTPA", -
  "interface GigabitEthernet0/1","switchport mode dynamic desirable","exit","end"); sa~exec(l); end
do l over .array~of("enable","configure terminal","hostname DTPB", -
  "interface GigabitEthernet0/1","switchport mode dynamic auto","exit","end"); sb~exec(l); end
dtp = .NetworkConnector~new("dtp-link")
dtp~connect(a~port(1), b~port(1), .NetworkConnector~copper)
call ck a~effectiveMode(a~ifaceByName("Gi0/1")), "trunk", "dtp desirable accidental trunk"
call ck b~effectiveMode(b~ifaceByName("Gi0/1")), "trunk", "dtp auto dragged into trunk"

/* enable password vs secret override */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
call run "enable"; call run "configure terminal"
call run "enable password plainpw"; call run "end"
s2 = .CiscoSession~new(sw)
call ck s2~exec("enable plainpw"), "", "password works alone"
call run "configure terminal"; call run "enable secret s3cretPW"; call run "end"
s3 = .CiscoSession~new(sw)
call ckin s3~exec("enable plainpw"), "% Bad secrets", "secret overrides password"
s4 = .CiscoSession~new(sw)
call ck s4~exec("enable s3cretPW"), "", "secret works override"

/* banner delimiter truncation executing rest */
call run "configure terminal"
out = s~exec("banner motd #Hello operators#hostname PWNED")
call ckin out, "Banner truncated at delimiter", "banner delimiter truncation named"
call ck sw~bannerMotd, "Hello operators", "banner text truncated"
call ck sw~hostname, "PWNED", "banner rest executed"
call ckin s~exec("banner motd #never closed"), "% Banner delimiter", "banner unclosed named"
call run "hostname ADV2"; call run "end"

/* clock set lost reboot + timestamps */
call ckin s~exec("clock set 12:00:00 28 December 2026"), "lost on reload", "clock set named"
call ckin s~exec("show clock"), "12:00:00 28 December 2026", "show clock set"
call run "configure terminal"; call run "interface GigabitEthernet0/2"
call run "shutdown"; call run "exit"; call run "end"
call ckin s~exec("show logging buffered"), "12:00:00", "log timestamp uses clock"
call run "wr"; out = s~exec("reload")
call ckin s~exec("show clock"), "clock not set", "clock lost on reboot"

/* terminal monitor console-only logs */
vty = .CiscoSession~new(sw); vty~exec("enable s3cretPW")
console = .CiscoSession~new(sw); console~exec("enable s3cretPW")
console~exec("configure terminal"); console~exec("interface GigabitEthernet0/3")
console~exec("shutdown"); console~exec("exit"); console~exec("end")
out = vty~exec("show version")
if out~pos("%LINK-5-CHANGED") = 0 then call ck "quiet","quiet","vty no console logs by default"
else call ck out, "no log", "vty no console logs by default"
call ckin vty~exec("terminal monitor"), "Terminal monitor on", "terminal monitor on"
console~exec("configure terminal"); console~exec("interface GigabitEthernet0/3")
out = console~exec("no shutdown")
console~exec("exit"); console~exec("end")
out = vty~exec("show version")
call ckin out, "%LINK-3-UPDOWN", "terminal monitor copies logs to vty"
call ckin vty~exec("no terminal monitor"), "Terminal monitor off", "terminal monitor off"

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
::requires "CiscoSwitch.cls"
