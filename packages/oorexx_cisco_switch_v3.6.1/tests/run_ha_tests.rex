/* v3.6 HA: HSRP/VRRP, StackWise, dual supervisor, fencing */
checks = 0
call testCli
call testWiredCli
call testUnpluggedGroup
call testHsrpFailover
call testVrrpPreemptTrack
call testSplitBrainFence
call testStackWise
call testDualSupervisor
say "ALL PASS ha" checks "checks"
exit 0
check: procedure expose checks; parse arg cond, label
  checks = checks + 1
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
mkSwitch: procedure; parse arg name
  sw = .CiscoSwitch~new
  sw~cli(.array~of("enable","configure terminal","hostname" name,-
    "interface Gi0/1","switchport mode trunk","no shutdown",-
    "interface Gi0/2","switchport mode trunk","no shutdown"))
  return sw
plug: procedure; use arg A, B
  c = .NetworkConnector~new
  c~connect(A~port(1), B~port(1), .NetworkConnector~fibre)
  return c
testWiredCli: procedure expose checks
  /* Claude's finding: SVI HSRP, equal priority, switches ping
     each other happily, yet both said Active. Hellos now cross
     the trunk as frames; higher SVI IP breaks the tie. */
  A = .CiscoSwitch~new; B = .CiscoSwitch~new
  A~cli(.array~of("enable","configure terminal","hostname W-A",-
    "interface Gi0/1","switchport mode trunk","no shutdown",-
    "interface Vlan1","ip address 10.0.0.2 255.255.255.0",-
    "standby 1 ip 10.0.0.254","no shutdown","end"))
  B~cli(.array~of("enable","configure terminal","hostname W-B",-
    "interface Gi0/1","switchport mode trunk","no shutdown",-
    "interface Vlan1","ip address 10.0.0.3 255.255.255.0",-
    "standby 1 ip 10.0.0.254","no shutdown","end"))
  c = plug(A,B)
  out = A~cli(.array~of("ping 10.0.0.3"))~makeString("L")
  call check out~pos("Success")>0 | out~pos("success")>0 | out~pos("!!!!!")>0, "wired switches ping"
  sa = A~cli(.array~of("show standby"))~makeString("L")
  sb = B~cli(.array~of("show standby"))~makeString("L")
  call check sa~pos("State Standby")>0, "svi equal pri A standby (lower ip)"
  call check sb~pos("State Active")>0, "svi equal pri B active (higher ip)"
  call check sa~pos("peer W-B 100 Active")>0, "A heard B hello over trunk"
  call check sb~pos("peer W-A 100 Standby")>0, "B heard A hello over trunk"
  /* cable cut: partition, both Active; heal: one steps down */
  c~disconnect
  sa = A~cli(.array~of("show standby"))~makeString("L")
  sb = B~cli(.array~of("show standby"))~makeString("L")
  call check sa~pos("State Active")>0, "cable cut A active (partition)"
  call check sb~pos("State Active")>0, "cable cut B active (split brain)"
  c2 = plug(A,B)
  sa = A~cli(.array~of("show standby"))~makeString("L")
  sb = B~cli(.array~of("show standby"))~makeString("L")
  call check sa~pos("State Standby")>0, "healed A steps down"
  call check sb~pos("State Active")>0, "healed B stays active"
  /* direct Gi HSRP, equal priority, no IPs: MAC tie-break */
  C = mkSwitch("W-C"); D = mkSwitch("W-D")
  C~cli(.array~of("enable","configure terminal","interface Gi0/1",-
    "standby 1 ip 10.0.0.254","end"))
  D~cli(.array~of("enable","configure terminal","interface Gi0/1",-
    "standby 1 ip 10.0.0.254","end"))
  cx = plug(C,D)
  sc = C~cli(.array~of("show standby"))~makeString("L")
  sd = D~cli(.array~of("show standby"))~makeString("L")
  actives = (sc~pos("State Active")>0) + (sd~pos("State Active")>0)
  call check actives = 1, "gi equal pri exactly one active"
  /* hello VLAN pruned from trunk: frames never arrive, both Active
     even though the cable is in and ping on vlan1 would work */
  E = .CiscoSwitch~new; F = .CiscoSwitch~new
  E~cli(.array~of("enable","configure terminal","hostname W-E",-
    "vlan 20","exit","interface Gi0/1","switchport mode trunk",-
    "switchport trunk allowed vlan 1","no shutdown",-
    "interface Vlan20","ip address 10.20.0.2 255.255.255.0",-
    "standby 1 ip 10.20.0.254","no shutdown","end"))
  F~cli(.array~of("enable","configure terminal","hostname W-F",-
    "vlan 20","exit","interface Gi0/1","switchport mode trunk",-
    "switchport trunk allowed vlan 1","no shutdown",-
    "interface Vlan20","ip address 10.20.0.3 255.255.255.0",-
    "standby 1 ip 10.20.0.254","no shutdown","end"))
  cx = plug(E,F)
  se = E~cli(.array~of("show standby"))~makeString("L")
  sf = F~cli(.array~of("show standby"))~makeString("L")
  call check se~pos("State Active")>0 & sf~pos("State Active")>0, -
    "hello vlan pruned both active"
  return
testUnpluggedGroup: procedure expose checks
  A = mkSwitch("U-A"); B = mkSwitch("U-B")
  g = .FirstHopGroup~new("hsrp",1,"10.0.0.254")
  g~addMember(A,"GigabitEthernet0/1",110,.true)
  g~addMember(B,"GigabitEthernet0/1",100,.true)
  g~advanceTick
  call check g~activeNames~items = 2, "unplugged group both active (no hellos)"
  cx = plug(A,B)
  g~advanceTick; g~advanceTick
  call check g~activeNames~items = 1, "plugged in exactly one active (epoch holder)"
  return
testCli: procedure expose checks
  A = mkSwitch("HA-A"); B = mkSwitch("HA-B")
  A~cli(.array~of("enable","configure terminal","redundancy mode rpr",-
    "switch priority 15","switch 2 provision emulator",-
    "interface Gi0/1","standby 1 ip 10.0.0.254","standby 1 priority 110",-
    "standby 1 preempt delay minimum 5","standby 1 timers 1 3",-
    "standby 1 track Gi0/2 decrement 20"))
  B~cli(.array~of("enable","configure terminal","interface Gi0/1",-
    "vrrp 2 ip 10.0.1.254","vrrp 2 priority 120","vrrp 2 preempt"))
  c = .NetworkConnector~new; c~connect(A~port(1),B~port(1),.NetworkConnector~fibre)
  out = A~cli(.array~of("enable","show standby brief"))~makeString("L")
  call check out~pos("0000.0c07.ac01")>0, "hsrp virtual mac"
  call check out~pos("effective 110")>0, "hsrp effective priority"
  call check out~pos("hello 1 hold 3")>0, "hsrp timers shown"
  out = B~cli(.array~of("enable","show standby"))~makeString("L")
  call check out~pos("0000.5e00.0102")>0, "vrrp virtual mac"
  rc = A~cli(.array~of("enable","show running-config"))~makeString("L")
  call check rc~pos("redundancy mode rpr")>0, "running redundancy"
  call check rc~pos("switch priority 15")>0, "running stack priority"
  call check rc~pos("standby 1 preempt delay minimum 5")>0, "running preempt delay"
  call check rc~pos("standby 1 track Gi0/2 decrement 20")>0, "running track"
  rc = B~cli(.array~of("enable","show running-config"))~makeString("L")
  call check rc~pos("vrrp 2 ip")>0 & rc~pos("standby 2 ip")=0, "vrrp not rewritten standby"
  out = A~cli(.array~of("enable","show redundancy"))~makeString("L")
  call check out~pos("mode rpr")>0, "show redundancy"
  out = A~cli(.array~of("enable","show switch"))~makeString("L")
  call check out~pos("Switch 2")>0 & out~pos("priority 15")>0, "show switch"
  out = A~cli(.array~of("enable","configure terminal","interface Gi0/1",-
    "standby 1 timers 3 3"))~makeString("L")
  call check out~pos("Hold timer must exceed")>0, "bad timers refused"
  /* track decrement flips election */
  A~cli(.array~of("end","configure terminal","interface Gi0/2","shutdown"))
  out = A~cli(.array~of("enable","show standby"))~makeString("L")
  call check out~pos("effective 90")>0, "track decrement applied"
  return
testHsrpFailover: procedure expose checks
  A = mkSwitch("F-A"); B = mkSwitch("F-B"); cx = plug(A,B)
  g = .FirstHopGroup~new("hsrp",1,"10.0.0.254")
  call check g~virtualMac = "0000.0c07.ac01", "group hsrp vmac"
  say g~addMember(A,"GigabitEthernet0/1",110,.true)
  say g~addMember(B,"GigabitEthernet0/1",100,.false)
  call check g~addMember(B,"GigabitEthernet0/1",100)~pos("Duplicate")>0, "duplicate member refused"
  g~advanceTick
  call check g~stateOf("F-A")="Active", "hsrp A active"
  call check g~stateOf("F-B")="Standby", "hsrp B standby"
  call check g~garps=1, "gratuitous arp on becoming active"
  call check g~writeState("F-A","booking","14C")~pos("written")>0, "active writes state"
  A~cli(.array~of("enable","configure terminal","interface Gi0/1","shutdown"))
  g~advanceTick
  call check g~stateOf("F-B")="Active", "failover on active interface down"
  call check g~readState("booking")="14C", "state survives failover"
  call check g~writeState("F-A","booking","STALE")~pos("FENCED")>0, "old active write fenced"
  call check g~readState("booking")="14C", "stale write did not overwrite"
  return
testVrrpPreemptTrack: procedure expose checks
  A = mkSwitch("V-A"); B = mkSwitch("V-B"); cx = plug(A,B)
  g = .FirstHopGroup~new("vrrp",7,"10.0.7.254")
  g~addMember(A,"GigabitEthernet0/1",100,.false)
  g~addMember(B,"GigabitEthernet0/1",90,.false)
  g~advanceTick
  call check g~stateOf("V-A")="Active", "vrrp initial master"
  /* B becomes higher priority but no preempt: stays backup */
  g~setTrack("V-A","GigabitEthernet0/2",30)
  A~cli(.array~of("enable","configure terminal","interface Gi0/2","shutdown"))
  call check g~effectivePriority("V-A")=70, "vrrp track effective"
  g~advanceTick
  call check g~stateOf("V-A")="Active", "no preempt incumbent stays"
  g~setPreemptDelay("V-B",2)
  g~advanceTick
  call check g~stateOf("V-A")="Active", "preempt delay not elapsed"
  g~advanceTick; g~advanceTick
  call check g~stateOf("V-B")="Active", "preempt after delay"
  return
testSplitBrainFence: procedure expose checks
  A = mkSwitch("S-A"); B = mkSwitch("S-B"); cx = plug(A,B)
  g = .FirstHopGroup~new("hsrp",1,"10.0.0.254")
  g~setTimers(1,3)
  g~addMember(A,"GigabitEthernet0/1",110,.true)
  g~addMember(B,"GigabitEthernet0/1",100,.true)
  g~advanceTick
  g~writeState("S-A","seat","14C-A")
  /* cable cut: B loses hellos, waits hold, then both Active.
     Witness only reachable from B side. */
  g~cutLink("S-A","S-B"); g~setWitness("S-B")
  g~advanceTick
  call check g~stateOf("S-B")="Standby", "hold timer before partition takeover"
  g~advanceTick; g~advanceTick; g~advanceTick
  call check g~activeNames~items=2, "split brain both active reproduced"
  call check g~show~pos("SPLIT-BRAIN")>0, "split brain named in show"
  call check g~writeState("S-B","seat","14C-B")~pos("written")>0, "witness side writes"
  call check g~writeState("S-A","seat","STALE-A")~pos("FENCED")>0, "stale primary fenced in partition"
  call check g~readState("seat")="14C-B", "new primary data intact"
  /* heal: epoch beats A's higher priority */
  g~healLink("S-A","S-B"); g~setWitness("S-A S-B")
  g~advanceTick
  call check g~stateOf("S-B")="Active", "higher epoch wins on heal"
  call check g~stateOf("S-A")="Standby", "stale primary steps down"
  call check g~readState("seat")="14C-B", "heal did not copy stale over new"
  return
testStackWise: procedure expose checks
  A = mkSwitch("ST-A"); B = mkSwitch("ST-B"); C = mkSwitch("ST-C")
  st = .StackWiseCluster~new
  say st~addMember(A,1,15); say st~addMember(B,2,10); say st~addMember(C,3,5)
  st~advanceTick
  call check st~stateOf("ST-A")="Master", "stack master priority"
  call check st~stateOf("ST-B")="Member", "stack member"
  st~writeState("ST-A","config","v1")
  st~powerOff("ST-A"); st~advanceTick
  call check st~stateOf("ST-B")="Master", "stack failover master down"
  st~writeState("ST-B","config","v2")
  st~powerOn("ST-A"); st~advanceTick
  call check st~stateOf("ST-B")="Master", "returning old master does not reclaim"
  call check st~writeState("ST-A","config","STALE")~pos("FENCED")>0, "old stack master fenced"
  /* partition + duplicate number merge */
  D = mkSwitch("ST-D")
  out = st~addMember(D,2,20)
  call check out~pos("already used")>0, "duplicate stack number named"
  st~advanceTick
  call check st~numberOf("ST-D")\=2, "duplicate renumbered on merge"
  call check st~show~pos("StackWise")>0, "stack show"
  /* split brain stack */
  st2 = .StackWiseCluster~new
  X = mkSwitch("SX"); Y = mkSwitch("SY")
  st2~addMember(X,1,15); st2~addMember(Y,2,10); st2~advanceTick
  st2~writeState("SX","k","old")
  st2~cutLink("SX","SY"); st2~setWitness("SY"); st2~advanceTick
  call check st2~masterNames~items=2, "stack split brain both master"
  st2~writeState("SY","k","new")
  call check st2~writeState("SX","k","stale")~pos("FENCED")>0, "stack stale master fenced"
  st2~healLink("SX","SY"); st2~setWitness("SX SY"); st2~advanceTick
  call check st2~stateOf("SY")="Master", "stack epoch wins heal"
  call check st2~readState("k")="new", "stack stale copy prevented"
  return
testDualSupervisor: procedure expose checks
  d = .DualSupervisor~new("CORE1","sso")
  d~addSupervisor("SUP5",110,"15.2"); d~addSupervisor("SUP6",100,"15.2")
  call check d~addSupervisor("SUP7",90)~pos("exactly two")>0, "third supervisor refused"
  d~electInitial
  call check d~activeName="SUP5", "supervisor active priority"
  out = d~switchover
  call check out~pos("not synced")>0, "sso switchover unsynced refused"
  call check d~syncStandby~pos("synced")>0, "standby syncs"
  d~writeState("SUP5","route","default")
  out = d~switchover
  call check d~activeName="SUP6", "sso switchover"
  call check out~pos("stateful")>0, "sso stateful named"
  call check d~writeState("SUP5","route","STALE")~pos("FENCED")>0, "old supervisor fenced"
  /* version mismatch */
  d2 = .DualSupervisor~new("CORE2","sso")
  d2~addSupervisor("A",110,"15.2"); d2~addSupervisor("B",100,"15.0")
  d2~electInitial
  call check d2~syncStandby~pos("version mismatch")>0, "sso version mismatch refused"
  /* heartbeat partition: standby promotes, stale fenced on heal */
  d3 = .DualSupervisor~new("CORE3","sso")
  d3~addSupervisor("P",110); d3~addSupervisor("Q",100)
  d3~electInitial; d3~syncStandby
  d3~writeState("P","data","before")
  d3~cutHeartbeat("Q"); d3~setWitness("Q")
  d3~advanceTick; d3~advanceTick; d3~advanceTick; d3~advanceTick
  call check d3~stateOf("Q")="Active", "standby promotes heartbeat lost"
  call check d3~stateOf("P")="Active", "old active isolated split brain"
  d3~writeState("Q","data","after")
  call check d3~writeState("P","data","STALE")~pos("FENCED")>0, "isolated supervisor fenced"
  out = d3~healHeartbeat("Q")
  call check out~pos("stale active fenced")>0, "heal fences stale supervisor"
  call check d3~activeName="Q", "new supervisor keeps active"
  call check d3~readState("data")="after", "supervisor stale copy prevented"
  /* failure promotion + RPR */
  d4 = .DualSupervisor~new("CORE4","rpr")
  d4~addSupervisor("M",110); d4~addSupervisor("N",100)
  d4~electInitial; d4~failActive; d4~advanceTick
  call check d4~activeName="N", "supervisor failure promotion"
  call check d4~show~pos("mode rpr")>0, "redundancy show rpr"
  return
::requires "HighAvailability.cls"
