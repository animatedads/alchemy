/* State features: freeze/thaw, journal replay, vnet, state jump. */
fails = 0; total = 0
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
do l over .array~of("enable","configure terminal","hostname SW1", -
  "vlan 10","name USERS","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit","end")
  s~exec(l)
end
sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0)
sw~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2",0,"ip","10.0.0.2","10.0.0.1",0)
/* freeze/thaw byte identical */
frozen = sw~freeze
sw2 = .CiscoSwitch~thaw(frozen)
call ck sw2~freeze, frozen, "freeze thaw byte identical"
call ck sw2~stateDigest, sw~stateDigest, "freeze thaw digest"
/* journal replay identical */
store = .CiscoStateStore~new
r = store~replay(sw~journal)
call ck r[1], 0, "replay no snapshot jumped 0"
call ck r[3], sw~stateDigest, "journal replay identical digest"
/* state jump skips known prefix */
store2 = .CiscoStateStore~new
prefixSw = .CiscoSwitch~new; ps = .CiscoSession~new(prefixSw)
do i = 1 to 10
  e = sw~journal[i]
  if e~left(4) = "CLI " then do
    cmd = e~substr(5)
    if cmd~left(1) = "[" then parse var cmd . "]" cmd
    ps~exec(cmd~strip)
  end
end
store2~snapshot(prefixSw)
r2 = store2~replay(sw~journal)
call ck r2[1], 10, "state jump skipped known prefix"
call ck r2[2], sw~journal~items - 10, "state jump stepped remainder"
call ck r2[3], sw~stateDigest, "state jump identical digest"
/* two switches trunk via vnet segment */
seg = .VnetSegment~new("labnet")
a = .CiscoSwitch~new; b = .CiscoSwitch~new
sa = .CiscoSession~new(a); sb = .CiscoSession~new(b)
do l over .array~of("enable","configure terminal","hostname SWA","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit","end")
  sa~exec(l)
end
do l over .array~of("enable","configure terminal","hostname SWB","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit","end")
  sb~exec(l)
end
a~joinSegment(seg, "Gi0/24"); b~joinSegment(seg, "Gi0/24")
/* B learns its host first */
b~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/1",0,"ip","10.0.0.2","10.0.0.1",0)
d = a~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "via-vnet:labnet", "frame crossed vnet segment"
call ckin d, "SWB:FORWARD GigabitEthernet0/1", "peer switch delivered to access port"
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
