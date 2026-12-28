/* run_tests.rex - scripted CLI assertions. Tom Dyer / Muse. */
fails = 0; total = 0
sw = .CiscoSwitch~new
s = .CiscoSession~new(sw)
call ck s~prompt, "Switch>", "user prompt"
call run "enable"; call run "configure terminal"
call run "hostname CORE1"
call ck s~prompt, "CORE1(config)#", "hostname prompt"
call run "enable secret s3cretPW"
call run "vlan 10"; call run "name USERS"; call run "exit"
call run "vlan 20"; call run "name SERVERS"; call run "exit"
call run "interface GigabitEthernet0/1"
call run "description desk"
call run "switchport mode access"
call run "switchport access vlan 10"
call run "spanning-tree portfast"
call run "exit"
call run "interface GigabitEthernet0/2"
call run "switchport access vlan 10"; call run "exit"
call run "interface GigabitEthernet0/3"
call run "switchport access vlan 20"; call run "exit"
call run "interface GigabitEthernet0/24"
call run "switchport mode trunk"
call run "switchport trunk allowed vlan 10"
call run "exit"
call run "interface Vlan1"
call run "ip address 192.168.1.2 255.255.255.0"; call run "exit"
call run "end"
/* abbreviation + refusal */
out = s~exec("sh vlan br")
call ckin out, "USERS", "abbreviated show vlan brief"
out = s~exec("frobnicate")
call ckin out, "Translating frobnicate", "unknown typo domain-lookup freeze"
call run "configure terminal"
out = s~exec("i")
call run "end"
call ckin out, "% Ambiguous command", "ambiguous refused"
out = s~exec("show running-config")
call ckin out, "enable secret 5", "secret hashed in config"
if out~pos("s3cretPW") > 0 then call ck "leaked", "clean", "secret plaintext absent"
else call ck "clean", "clean", "secret plaintext absent"
/* forwarding: learn then unicast, vlan isolation, trunk prune */
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "FLOOD", "unknown unicast floods"
if d~pos("GigabitEthernet0/3") > 0 then call ck "crossed", "isolated", "vlan isolation"
else call ck "isolated", "isolated", "vlan isolation"
call ckin d, "GigabitEthernet0/24(tagged 10)", "trunk carries vlan10"
d = sw~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2",0,"ip","10.0.0.2","10.0.0.1",0)
call ck d, "FORWARD GigabitEthernet0/1 vlan 10 known-unicast", "learned unicast"
d = sw~injectFrame("CCCC.CCCC.CCCC","DDDD.DDDD.DDDD","Gi0/3",0,"ip","10.0.1.1","10.0.1.2",0)
if d~pos("GigabitEthernet0/24") > 0 then call ck "trunked", "pruned", "trunk prunes vlan20"
else call ck "pruned", "pruned", "trunk prunes vlan20"
d = sw~injectFrame("CCCC.CCCC.CCCC","AAAA.AAAA.AAAA","Gi0/3",20,"ip","10.0.1.1","10.0.0.1",0)
/* per-VLAN table (v3.2): AAAA known only in vlan 10 is unknown in
   vlan 20, so it floods vlan 20 only -- no mac-in-other-vlan drop,
   and it never reaches the vlan 10 port */
call ckin d, "DROP flood-no-forwarding-egress vlan 20 unknown-unicast", "cross vlan isolated flood"
if d~pos("GigabitEthernet0/1") > 0 then call ck "crossed","isolated","cross vlan never reaches vlan10 port"
else call ck "isolated","isolated","cross vlan never reaches vlan10 port"
/* shutdown */
call run "configure terminal"
call run "interface GigabitEthernet0/2"; call run "shutdown"; call run "exit"; call run "end"
d = sw~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2",0,"ip","10.0.0.2","10.0.0.1",0)
call ckin d, "DROP ingress-shutdown", "shutdown drop"
call run "configure terminal"
call run "interface GigabitEthernet0/2"; call run "no shutdown"; call run "exit"
/* ACL */
call run "ip access-list extended BLOCKTELNET"
call run "deny tcp any any eq 23"
call run "permit ip any any"
call run "exit"
call run "interface GigabitEthernet0/1"
call run "ip access-group BLOCKTELNET in"; call run "exit"; call run "end"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"tcp","10.0.0.1","10.0.0.2",23)
call ckin d, "DROP acl-in BLOCKTELNET", "acl deny telnet"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"tcp","10.0.0.1","10.0.0.2",443)
/* shutdown of Gi0/2 cleared BBBB's dynamic entry (v3.2): unknown
   unicast floods until BBBB speaks again and relearns */
call ckin d, "FLOOD", "acl permit https floods after shutdown clear"
d = sw~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2",0,"ip","10.0.0.2","10.0.0.1",0)
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"tcp","10.0.0.1","10.0.0.2",443)
call ckin d, "FORWARD GigabitEthernet0/2", "relearned unicast after shutdown"
out = s~exec("show access-lists")
call ckin out, "deny tcp any any eq 23 (1 matches)", "acl hit counter"
/* persistence */
tmp = "/tmp/cisco-switch-test.cfg"
call SysFileDelete tmp
out = sw~writeMemory(tmp)
d1 = sw~digest
sw2 = .CiscoSwitch~new
out = sw2~reload(tmp)
call ck sw2~digest, d1, "save reload identical digest"
call ck sw2~hostname, "CORE1", "reload hostname"
out = sw2~eraseStartup(tmp)
if stream(tmp,"c","query exists") = "" then call ck "gone","gone","erase startup"
else call ck "there","gone","erase startup"
/* enable secret gate */
s2 = .CiscoSession~new(sw2)
out = s2~exec("enable")
call ckin out, "% Password required", "enable gated"
out = s2~exec("enable wrong")
call ckin out, "% Bad secrets", "bad secret refused"
out = s2~exec("enable s3cretPW")
call ck s2~prompt, "CORE1#", "enable with secret"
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
::requires "CiscoSession.cls"
