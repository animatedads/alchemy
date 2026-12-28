/* run_footgun_tests.rex - v1.0 foot-gun fidelity suite.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* trunk replace + vlan.dat modal separate from running-config */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
call run "enable"; call run "configure terminal"; call run "hostname FG1"
call run "interface GigabitEthernet0/1"; call run "switchport mode trunk"
call run "switchport trunk allowed vlan 10,20"
call run "switchport trunk allowed vlan 30"
call ck sw~ifaceByName("Gi0/1")["trunk"], "30", "footgun trunk plain replaces"
call run "exit"
out = s~exec("vlan database")
call ckin out, "vlan.dat separate", "vlan database modal named"
call ck s~prompt, "FG1(vlan)#", "vlan database prompt"
call run "vlan 99 name LEGACY"
call run "vlan 100"
if sw~vlans~hasIndex(99) then call ck "early","pending","vlan db pending until exit"
else call ck "pending","pending","vlan db pending until exit"
out = s~exec("abort")
call ckin out, "discarded", "vlan db abort discards"
if sw~vlans~hasIndex(99) then call ck "applied","discarded","vlan db abort no apply"
else call ck "discarded","discarded","vlan db abort no apply"
call run "vlan database"; call run "vlan 99 name LEGACY"
out = s~exec("exit")
call ckin out, "APPLY completed", "vlan db exit applies"
call ck sw~vlans[99], "LEGACY", "vlan db vlan live"
if sw~runningConfig~pos("vlan 99") = 0 then call ck "absent","absent","vlan db not in running-config"
else call ck sw~runningConfig, "no vlan 99", "vlan db not in running-config"
call ckin s~exec("do show vlan database"), "vlan 99 name LEGACY", -
  "show vlan database"
/* write erase vs wr: startup gone, vlan.dat survives reload */
call run "end"
call ckin s~exec("wr"), "[OK]", "wr abbreviation writes"
call ckin s~exec("show startup-config"), "hostname FG1", "startup saved by wr"
call ckin s~exec("write erase"), "Erasing the nvram", "write erase"
call ckin s~exec("show startup-config"), "not present", "write erase startup gone"
out = s~exec("reload")
call ckin out, "factory defaults", "reload after write erase factory"
call ck sw~hostname, "Switch", "reload unsaved/factory hostname"
call ck sw~vlans[99], "LEGACY", "vlan.dat survives write erase + reload"

/* no switchport routed wipes L2 */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
call run "enable"; call run "configure terminal"; call run "hostname FG2"
call run "vlan 10"; call run "exit"
call run "interface GigabitEthernet0/1"
call run "switchport access vlan 10"; call run "spanning-tree portfast"
out = s~exec("no switchport")
call ckin out, "L2 config wiped", "no switchport wipes L2 named"
call ck sw~ifaceByName("Gi0/1")["mode"], "routed", "routed port mode"
call ck sw~ifaceByName("Gi0/1")["vlan"], 1, "routed vlan wiped"
call run "ip address 10.0.0.1 255.255.255.0"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.2","10.0.0.3",0)
call ckin d, "DROP routed-port-no-switchport", "routed port drops L2 frame"
call ckin s~exec("do show running-config | section interface GigabitEthernet0/1"), -
  "no switchport", "running-config routed"
call run "switchport"
call ck sw~ifaceByName("Gi0/1")["mode"], "access", "switchport restores L2"
call run "end"

/* debug all CPU peg + undebug */
t0 = sw~tickNow
call ckin s~exec("debug all"), "CPU pegged", "debug all named"
out = s~exec("show version")
call ckin out, "CLI lag 5 ticks", "debug all CLI lag output"
if sw~tickNow >= t0 + 5 then call ck "lag","lag","debug all ticks advance"
else call ck sw~tickNow, t0+5, "debug all ticks advance"
call ckin s~exec("show debugging"), "debug all is on", "show debugging"
call ckin s~exec("undebug all"), "turned off", "undebug all"
t0 = sw~tickNow; out = s~exec("show version")
call ck sw~tickNow, t0, "undebug stops lag"

/* reload in N parachute + cancel + unsaved lost */
call run "configure terminal"; call run "hostname SAVED"; call run "end"
call run "wr"
call run "configure terminal"; call run "hostname UNSAVED"; call run "end"
out = s~exec("reload in 3")
call ckin out, "parachute", "reload in parachute named"
call ckin s~exec("reload cancel"), "parachute disarmed", "reload cancel"
sw~advanceTick; sw~advanceTick; sw~advanceTick; sw~advanceTick
call ck sw~hostname, "UNSAVED", "cancelled parachute does not fire"
call run "reload in 2"
sw~advanceTick
call ck sw~hostname, "UNSAVED", "parachute not early"
out = sw~advanceTick
call ckin out~makeString("L"), "RELOAD parachute fired", "parachute fires on tick"
call ck sw~hostname, "SAVED", "reload unsaved config lost"

/* ip domain-lookup typo freeze */
t0 = sw~tickNow
out = s~exec("shwo")
call ckin out, "Translating", "domain-lookup typo translating"
call ckin out, "freeze: 30 ticks", "domain-lookup freeze named"
if sw~tickNow >= t0 + 30 then call ck "froze","froze","domain-lookup ticks"
else call ck sw~tickNow, t0+30, "domain-lookup ticks"
call run "configure terminal"; call run "no ip domain-lookup"; call run "end"
t0 = sw~tickNow
out = s~exec("shwo")
call ckin out, "% Invalid input", "no domain-lookup invalid immediate"
call ck sw~tickNow, t0, "no domain-lookup no freeze"

/* logging synchronous reprint */
call run "configure terminal"; call run "line console 0"
call run "logging synchronous"; call run "exit"
call run "interface GigabitEthernet0/2"
out = s~exec("shutdown")
call ckin out, "%LINK-5-CHANGED", "logging synchronous log inline"
call ckin out, "(config-if)#", "logging synchronous prompt reprint"
call run "no shutdown"; call run "exit"; call run "end"

/* ip routing ignores default-gateway */
call run "configure terminal"
call run "interface Vlan1"; call run "ip address 10.0.0.2 255.255.255.0"; call run "exit"
call run "ip default-gateway 10.0.0.254"
call ckin s~exec("do show ip route"), "S*   0.0.0.0/0", "gateway route before ip routing"
call run "ip routing"
out = s~exec("do show ip route")
call ckin out, "ignored: ip routing enabled", "ip routing ignores gateway named"
if out~pos("S*   0.0.0.0") = 0 then call ck "gone","gone","ip routing default route gone"
else call ck out, "no S*", "ip routing default route gone"
call run "no ip routing"; call run "end"

/* mac hyphen train + show ip int br */
sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/3",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin s~exec("show mac address-table"), "AAAA.AAAA.AAAA", "mac dot format default"
call run "configure terminal"
call ckin s~exec("train mac-format hyphen"), "train setting", "mac hyphen train setting"
call run "end"
call ckin s~exec("show mac address-table"), "AAAA-AAAA-AAAA", "mac hyphen format"
call ckin s~exec("show ip int br"), "OK? Method Status", "show ip int br wording"
call run "configure terminal"; call run "train mac-format dot"; call run "end"

/* ACL implicit deny access-class VTY lockout */
call run "configure terminal"
call run "ip access-list standard VTYONLY"
call run "permit host 10.0.0.5"; call run "exit"
call run "line vty 0 4"; call run "access-class VTYONLY in"; call run "exit"; call run "end"
call ckin sw~connectTelnet("","","10.0.0.9"), "implicit deny", "access-class implicit deny lockout"
call ckin sw~connectTelnet("","","10.0.0.9"), "VTY lockout", "access-class lockout named"
call ckin sw~cli(.array~of("show version"))~makeString("L"), -
  "Cisco IOS emulator", "console unaffected by vty access-class"
call run "configure terminal"; call run "line vty 0 4"
call run "no access-class in"; call run "exit"; call run "end"

/* transport input ssh before RSA lockout */
call run "configure terminal"; call run "line vty 0 4"
out = s~exec("transport input ssh")
call ckin out, "crypto key generate rsa", "transport ssh warning no keys"
call run "exit"; call run "end"
call ckin sw~connectSsh("admin","x"), "no RSA keys", "ssh before RSA lockout"
call ckin sw~cli(.array~of("show version"))~makeString("L"), -
  "Cisco IOS emulator", "console unaffected by vty transport lockout"
call run "configure terminal"
call ckin s~exec("crypto key generate rsa"), "domain-name first", "crypto before domain refused"
call run "ip domain-name example.local"
call ckin s~exec("crypto key generate rsa modulus 2048"), "Generating 2048 bit RSA keys", "generate RSA keys"
call run "username admin privilege 15 secret StrongPW"
call run "end"
sshSess = sw~connectSsh("admin","StrongPW")
call ck sshSess~privilege, 15, "ssh after RSA allowed"

/* service password-encryption type7 weak vs secret hash */
call run "configure terminal"
call run "enable password plainpw"
call ckin s~exec("do show running-config | include enable password"), -
  "enable password plainpw", "enable password plaintext without service"
call run "service password-encryption"
out = s~exec("do show running-config | include enable password")
if out~pos("plainpw") = 0 then call ck "hidden","hidden","type7 hides plaintext"
else call ck out, "no plainpw", "type7 hides plaintext"
call ckin out, "enable password 7", "type7 in running-config"
coded = out~word(4)
call ck sw~type7Decode(coded), "plainpw", "type7 reversible weak"
call ckin s~exec("do show running-config | include reversible"), -
  "reversible encoding, not a hash (weak)", "type7 weak named"
call run "enable secret s3cretPW"
out = s~exec("do show running-config | include enable secret")
call ckin out, "enable secret 5", "secret hashed type5"
if out~pos("s3cretPW") = 0 then call ck "hash","hash","secret plaintext absent"
else call ck out, "no secret plain", "secret plaintext absent"
call run "end"
s2 = .CiscoSession~new(sw)
call ckin s2~exec("enable"), "% Password required", "enable gated password/secret"
call ckin s2~exec("enable plainpw"), "% Bad secrets", "secret overrides password"
s3 = .CiscoSession~new(sw)
call ck s3~exec("enable s3cretPW"), "", "enable secret works"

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
