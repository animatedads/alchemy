/* Fault injection on NetworkConnection objects. Tom Dyer / Muse. */
fails = 0; total = 0

call setup
/* baseline */
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "FLOOD", "baseline flood"
d = frame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2")
call ckin d, "FORWARD GigabitEthernet0/1", "baseline forward"

/* unknown fault refused by name */
out = s~exec("fault inject Gi0/1 frobnicate")
call ckin out, "% Unknown fault frobnicate", "unknown fault refused"
out = s~exec("fault inject Gi0/99 link-down")
call ckin out, "% Unknown connection", "unknown connection refused"

/* link-down ingress + egress, clear heals */
out = s~exec("fault inject Gi0/1 link-down")
call ckin out, "Fault link-down injected", "link-down injected"
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "DROP fault-link-down", "link-down ingress drop"
d = frame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2")
/* link-down cleared AAAA's dynamic entry on Gi0/1 (v3.2), so this
   is unknown-unicast flood and the faulted egress is named */
call ckin d, "fault-link-down GigabitEthernet0/1", "link-down egress drop"
out = s~exec("show faults")
call ckin out, "link-down", "show faults lists link-down"
out = s~exec("show connections")
call ckin out, "GigabitEthernet0/1", "show connections lists port"
s~exec("fault clear Gi0/1 link-down")
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "FORWARD", "link-down cleared heals"

/* loss-every exact */
s~exec("fault inject Gi0/1 loss-every 3")
drops = 0
do i = 1 to 9
  d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
  if d~pos("fault-loss") > 0 then drops = drops + 1
end
call ck drops, 3, "loss-every 3 drops exactly 3 of 9"
s~exec("fault clear Gi0/1")

/* seeded loss determinism: same seed same pattern */
call setup
s~exec("fault inject Gi0/1 loss 50 42")
pat1 = ""
do i = 1 to 20
  d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
  if d~pos("fault-loss") > 0 then pat1 = pat1 || "X"; else pat1 = pat1 || "."
end
call setup
s~exec("fault inject Gi0/1 loss 50 42")
pat2 = ""
do i = 1 to 20
  d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
  if d~pos("fault-loss") > 0 then pat2 = pat2 || "X"; else pat2 = pat2 || "."
end
call ck pat2, pat1, "seeded loss replay identical"
if pat1~pos("X") = 0 | pat1~pos(".") = 0 then call ck "degenerate","mixed","seeded loss mixed"
else call ck "mixed","mixed","seeded loss mixed"

/* link-flap schedule + replay via journal */
call setup
s~exec("fault inject Gi0/1 link-flap 4 1")
pat = ""
do i = 1 to 8
  d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
  if d~pos("fault-link-flap") > 0 then pat = pat || "X"; else pat = pat || "."
end
call ck pat, "...X...X", "link-flap period 4 down 1 schedule"
store = .CiscoStateStore~new
r = store~replay(sw~journal)
call ck r[3], sw~stateDigest, "flap journal replay identical digest"

/* corruption FCS */
call setup
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
d = frame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2")
s~exec("fault inject Gi0/1 corrupt-every 2")
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "FORWARD", "corrupt-every first passes"
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "DROP fault-fcs-error", "corruption FCS drop at receiver"
s~exec("fault clear Gi0/1")

/* MTU blackhole */
s~exec("fault inject Gi0/1 mtu 1500")
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0,9000)
call ckin d, "DROP fault-mtu-blackhole", "mtu oversize drop"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0,1400)
call ckin d, "FORWARD", "mtu undersize passes"
s~exec("fault clear Gi0/1")

/* storm control */
s~exec("fault inject Gi0/1 storm-control 2")
drops = 0
do i = 1 to 5
  d = frame("AAAA.AAAA.AAAA","FFFF.FFFF.FFFF","Gi0/1")
  if d~pos("fault-storm-control") > 0 then drops = drops + 1
end
call ck drops, 3, "storm-control caps broadcast at 2 per window"
s~exec("fault clear Gi0/1")

/* wrong VLAN tag */
s~exec("fault inject Gi0/1 wrong-vlan 20")
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "DROP", "wrong-vlan retag drops or misdelivers"
if d~pos("vlan 20") > 0 | d~pos("access-vlan-mismatch") > 0 then -
  call ck "named","named","wrong-vlan named in decision"
else call ck d,"named","wrong-vlan named in decision"
s~exec("fault clear Gi0/1")

/* MAC spoof: learning follows spoofed source */
s~exec("fault inject Gi0/2 mac-spoof AAAA.AAAA.AAAA")
d = frame("CCCC.CCCC.CCCC","BBBB.BBBB.BBBB","Gi0/2")
call ckin sw~macEntry("AAAA.AAAA.AAAA",10)["port"], "GigabitEthernet0/2", "mac-spoof relearns spoofed mac"
s~exec("fault clear Gi0/2")

/* STP blocking */
s~exec("fault inject Gi0/1 stp-blocking")
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "DROP fault-stp-blocking", "stp blocking drop"
s~exec("fault clear Gi0/1")

/* duplex mismatch collisions under load */
call setup
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
d = frame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2")
s~exec("fault inject Gi0/1 duplex-mismatch")
d1 = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
d2 = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
d3 = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d2, "fault-duplex-collision", "duplex mismatch collision under load"
s~exec("fault clear Gi0/1")

/* latency: delayed, delivered on tick, order preserved */
call setup
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
d = frame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2")
s~exec("fault inject Gi0/1 latency 2")
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
call ckin d, "DELAYED", "latency delays frame"
out = sw~advanceTick
call ck out~items, 0, "latency not delivered early"
out = sw~advanceTick
call ck out~items, 1, "latency delivered on tick"
call ckin out[1], "FORWARD", "latency delivered decision"
s~exec("fault clear Gi0/1")

/* freeze/thaw with active fault identical */
s~exec("fault inject Gi0/1 loss 30 777")
d = frame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1")
frozen = sw~freeze
sw2 = .CiscoSwitch~thaw(frozen)
call ck sw2~freeze, frozen, "freeze thaw with active fault byte identical"
call ck sw2~stateDigest, sw~stateDigest, "freeze thaw fault digest"

/* two-switch trunk fault partitions then heals */
seg = .VnetSegment~new("labnet2")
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
a~joinSegment(seg,"Gi0/24"); b~joinSegment(seg,"Gi0/24")
b~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/1",0,"ip","10.0.0.2","10.0.0.1",0)
d = a~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "SWB:FORWARD", "trunk healthy delivers"
sa~exec("fault inject Gi0/24 link-down")
d = a~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0)
if d~pos("SWB:FORWARD") > 0 then call ck "delivered","partitioned","trunk fault partitions"
else call ck "partitioned","partitioned","trunk fault partitions"
sa~exec("fault clear Gi0/24")
b~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/1",0,"ip","10.0.0.2","10.0.0.1",0)
d = a~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "SWB:FORWARD", "trunk heals and relearns"

say "TESTS" total "FAILS" fails
if fails > 0 then exit 1
say "ALL PASS"
exit 0

setup: procedure expose sw s
  sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
  do l over .array~of("enable","configure terminal","hostname SW1", -
    "vlan 10","exit","vlan 20","exit", -
    "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
    "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
    "interface GigabitEthernet0/3","switchport access vlan 20","exit","end")
    s~exec(l)
  end
  return
frame: procedure expose sw
  parse arg src, dst, port
  return sw~injectFrame(src,dst,port,0,"ip","10.0.0.1","10.0.0.2",0)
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
