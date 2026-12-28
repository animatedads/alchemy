/* v3.2 MAC/STP/fault regressions, Claude REQ-00016205 (lane
   ibm-4361-emulator, MVS cursed network, observations on v2.6/v2.9):
   1 cable-break is physical down for STP/link/status, ring heals
   2 MAC table per address+VLAN (Catalyst), native correction recovers
   3 shutdown/unplug clears dynamic MACs on the port, static kept
   4 storm-control err-disable clears dynamic MACs too
   5 clear mac address-table dynamic [interface|vlan], static kept
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* ---------- 1. ring: cable-break heals round the other way ---------- */
A = .CiscoSwitch~new; B = .CiscoSwitch~new; C = .CiscoSwitch~new
do sw over .array~of(A,B,C)
  sw~cli(.array~of("enable","configure terminal","vlan 10","exit", -
    "interface Gi0/1","switchport access vlan 10","exit", -
    "interface Gi0/23","switchport mode trunk","exit", -
    "interface Gi0/24","switchport mode trunk","exit","end"))
end
A~cli(.array~of("enable","configure terminal","hostname RINGA", -
  "spanning-tree vlan 10 priority 4096","end"))
B~cli(.array~of("enable","configure terminal","hostname RINGB","end"))
C~cli(.array~of("enable","configure terminal","hostname RINGC","end"))
lab = .NetworkConnector~new("ring-ab")
lab~connect(A~port(23), B~port(23), .NetworkConnector~fibre)
lbc = .NetworkConnector~new("ring-bc")
lbc~connect(B~port(24), C~port(24), .NetworkConnector~fibre)
lca = .NetworkConnector~new("ring-ca")
lca~connect(C~port(23), A~port(24), .NetworkConnector~fibre)
HA = .NetworkEndpoint~new("HOSTA","0200.0000.00A1","10.0.10.11",10,"Host","Host")
HC = .NetworkEndpoint~new("HOSTC","0200.0000.00C1","10.0.10.13",10,"Host","Host")
da = .NetworkConnector~new("hosta-drop")
da~connect(HA, A~port(1), .NetworkConnector~fibre)
dc = .NetworkConnector~new("hostc-drop")
dc~connect(HC, C~port(1), .NetworkConnector~fibre)
HA~announce; HC~announce
call ck pingCount(HA,HC,10), 10, "ring baseline ping 10/10"
/* break the direct A-C cable at 40 m: STP must see physical down
   and heal via B, not blackhole on a forwarding-but-dead link */
call ckin A~port(24)~injectFault("cable-break","40"), -
  "Fault cable-break injected", "cable-break injected on ring link"
call ck A~port(24)~linkState, "notconnect", "cable-break A end notconnect"
call ck C~port(23)~linkState, "notconnect", "cable-break C end notconnect"
out = A~cli(.array~of("enable","show interfaces status"))~makeString("L")
call ckin lineWith(out,"Gi0/24"), "notconnect", "show interfaces status cable-break notconnect"
out = A~cli(.array~of("enable","show link Gi0/24"))~makeString("L")
call ckin out, "is notconnect", "show link cable-break notconnect"
call ckin out, "STP role disabled disabled", "stp disabled on cable-break"
call cknot out, "designated forwarding", "no designated forwarding on broken cable"
out = C~cli(.array~of("enable","show spanning-tree interface Gi0/23"))~makeString("L")
call ckin out, "disabled", "show spanning-tree disabled on cable-break"
call ck pingCount(HA,HC,10), 10, "ring cable-break heals via alternate path ping 10/10"
call ck pingCount(HC,HA,10), 10, "ring cable-break reverse ping 10/10"
/* clear restores the direct link */
A~port(24)~clearFault("cable-break")
call ck A~port(24)~linkState, "connected", "cable-break clear A end connected"
call ck C~port(23)~linkState, "connected", "cable-break clear C end connected"
call ck pingCount(HA,HC,10), 10, "ring restored ping 10/10"
/* same fault by CLI on the port's own connection: both ends agree */
out = A~cli(.array~of("enable","fault inject Gi0/24 cable-break 40"))~makeString("L")
call ckin out, "Fault cable-break injected", "cli cable-break on port connection"
call ck A~port(24)~linkState, "notconnect", "cli cable-break local notconnect"
call ck C~port(23)~linkState, "notconnect", "cli cable-break peer notconnect"
call ck pingCount(HA,HC,10), 10, "ring cli cable-break heals ping 10/10"
A~cli(.array~of("enable","fault clear Gi0/24 cable-break"))
call ck A~port(24)~linkState, "connected", "cli cable-break clear restores"
call ck pingCount(HA,HC,10), 10, "ring cli restored ping 10/10"

/* ---------- 2. per-VLAN MAC table: same MAC, two VLANs ---------- */
sw = .CiscoSwitch~new; s = .CiscoSession~new(sw)
do l over .array~of("enable","configure terminal","hostname PERVLAN", -
  "vlan 10","exit","vlan 20","exit","vlan 30","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/2","switchport access vlan 20","exit", -
  "interface Gi0/3","switchport access vlan 10","exit", -
  "interface Gi0/4","switchport access vlan 20","exit", -
  "interface Gi0/5","switchport access vlan 10","exit", -
  "interface Gi0/6","switchport access vlan 20","exit","end")
  s~exec(l)
end
X = "0200.1111.1111"
sw~injectFrame(X,"0200.2222.2222","Gi0/1",0,"ip")
sw~injectFrame(X,"0200.3333.3333","Gi0/2",0,"ip")
call ck sw~macEntries(X)~items, 2, "same MAC learned in two VLANs"
call ck sw~macEntry(X,10)["port"], "GigabitEthernet0/1", "MAC vlan10 entry port"
call ck sw~macEntry(X,20)["port"], "GigabitEthernet0/2", "MAC vlan20 entry port"
d = sw~injectFrame("0200.2222.2222",X,"Gi0/3",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/1 vlan 10", "vlan10 lookup forwards vlan10 port"
d = sw~injectFrame("0200.3333.3333",X,"Gi0/4",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/2 vlan 20", "vlan20 lookup forwards vlan20 port"
out = s~exec("show mac address-table")
call ck occurrences(out,X), 2, "show mac lists same MAC once per VLAN"
call ckin out, "10       " || X, "show mac vlan10 line"
call ckin out, "20       " || X, "show mac vlan20 line"
/* static entries are per-VLAN too, and learning does not move them */
s~exec("configure terminal")
s~exec("mac address-table static 0200.4444.4444 vlan 10 interface Gi0/5")
s~exec("mac address-table static 0200.4444.4444 vlan 20 interface Gi0/6")
s~exec("end")
call ck sw~macEntries("0200.4444.4444")~items, 2, "static same MAC two VLANs"
sw~injectFrame("0200.4444.4444","0200.2222.2222","Gi0/1",0,"ip")
call ck sw~macEntry("0200.4444.4444",10)["port"], "GigabitEthernet0/5", -
  "dynamic learning does not move static vlan10 entry"
d = sw~injectFrame("0200.2222.2222","0200.4444.4444","Gi0/3",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/5 vlan 10", "static vlan10 forwards"
d = sw~injectFrame("0200.3333.3333","0200.4444.4444","Gi0/4",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/6 vlan 20", "static vlan20 forwards"
out = s~exec("show running-config")
call ck occurrences(out,"mac address-table static 0200.4444.4444"), 2, -
  "running-config both static per-VLAN lines"
/* forgetMac: scoped to one VLAN, or every VLAN; static retained */
call ck sw~forgetMac(X,10), "forgot" X "vlan 10", "forgetMac scoped return"
call ck sw~macEntry(X,10) = .nil, 1, "forgetMac vlan10 removed"
call ck sw~macEntry(X,20) \= .nil, 1, "forgetMac vlan10 leaves vlan20"
sw~injectFrame(X,"0200.2222.2222","Gi0/1",0,"ip")
call ck sw~forgetMac(X), "forgot" X, "forgetMac all-VLAN return"
call ck sw~macEntries(X)~items, 0, "forgetMac removes every VLAN"
call ck sw~forgetMac("0200.4444.4444"), "forgot 0200.4444.4444", -
  "forgetMac static return"
call ck sw~macEntries("0200.4444.4444")~items, 2, "forgetMac retains static entries"

/* ---------- 2b. wrong native VLAN, corrected: taken back ---------- */
na = .CiscoSwitch~new; nb = .CiscoSwitch~new
na~cli(.array~of("enable","configure terminal","hostname NATA","vlan 10","exit","vlan 20","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/24","switchport mode trunk","switchport trunk native vlan 10","exit","end"))
nb~cli(.array~of("enable","configure terminal","hostname NATB","vlan 10","exit","vlan 20","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/24","switchport mode trunk","switchport trunk native vlan 20","exit","end"))
nlink = .NetworkConnector~new("native-wrong")
nlink~connect(na~port(24), nb~port(24), .NetworkConnector~fibre)
NH1 = .NetworkEndpoint~new("NHOST1","0200.0000.00B1","10.0.10.21",10,"Host","Host")
NH2 = .NetworkEndpoint~new("NHOST2","0200.0000.00B2","10.0.10.22",10,"Host","Host")
nd1 = .NetworkConnector~new("nhost1-drop")
nd1~connect(NH1, na~port(1), .NetworkConnector~fibre)
nd2 = .NetworkConnector~new("nhost2-drop")
nd2~connect(NH2, nb~port(1), .NetworkConnector~fibre)
NH1~announce; NH2~announce
call ck pingCount(NH1,NH2,3), 0, "wrong native vlan ping fails"
/* the mislanded learning is in vlan 20 on B, separate from vlan 10 */
call ck nb~macEntry(NH1~macAddress,20) \= .nil, 1, "wrong native learned in vlan20 on B"
nb~cli(.array~of("enable","configure terminal","interface Gi0/24", -
  "switchport trunk native vlan 10","end"))
call ck pingCount(NH1,NH2,10), 10, "native corrected ping recovers 10/10"
call ck nb~macEntry(NH1~macAddress,10) \= .nil, 1, "native corrected learned in vlan10 on B"
call ck nb~macEntry(NH1~macAddress,20) \= .nil, 1, "stale vlan20 entry coexists, harmless"
call ck pingCount(NH2,NH1,10), 10, "native corrected reverse ping 10/10"

/* ---------- twin-card taken-back: duplicate MAC, then removed ---- */
tw = .CiscoSwitch~new
tw~cli(.array~of("enable","configure terminal","vlan 10","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/2","switchport access vlan 10","exit", -
  "interface Gi0/3","switchport access vlan 10","exit","end"))
H = "0200.5555.5555"; P = "0200.6666.6666"
tw~injectFrame(H,P,"Gi0/1",0,"ip")
tw~injectFrame(P,H,"Gi0/2",0,"ip")
d = tw~injectFrame(P,H,"Gi0/2",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/1", "twin baseline host on Gi0/1"
/* twin card / desk loop presents the same MAC on Gi0/3: entry taken */
tw~injectFrame(H,P,"Gi0/3",0,"ip")
call ck tw~macEntry(H,10)["port"], "GigabitEthernet0/3", "duplicate MAC takes entry"
d = tw~injectFrame(P,H,"Gi0/2",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/3", "frames taken to twin port"
/* twin removed and its port shutdown: entry cleared, flood recovers */
tw~cli(.array~of("enable","configure terminal","interface Gi0/3","shutdown","end"))
call ck tw~macEntry(H,10) = .nil, 1, "shutdown twin port clears taken entry"
d = tw~injectFrame(P,H,"Gi0/2",0,"ip")
call ckin d, "FLOOD", "taken-back floods after shutdown clear"
call ckin d, "GigabitEthernet0/1", "taken-back flood reaches real host port"
tw~injectFrame(H,P,"Gi0/1",0,"ip")
d = tw~injectFrame(P,H,"Gi0/2",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/1", "taken-back relearned on real port"
/* again, recovered by clear instead of shutdown */
tw~cli(.array~of("enable","configure terminal","interface Gi0/3","no shutdown","end"))
tw~injectFrame(H,P,"Gi0/3",0,"ip")
call ck tw~macEntry(H,10)["port"], "GigabitEthernet0/3", "twin takes entry again"
out = tw~cli(.array~of("enable","clear mac address-table dynamic interface Gi0/3"))~makeString("L")
call ckin out, "Cleared 1 dynamic", "clear interface twin port"
call ck tw~macEntry(H,10) = .nil, 1, "clear removes taken entry"
d = tw~injectFrame(P,H,"Gi0/2",0,"ip")
call ckin d, "FLOOD", "taken-back floods after clear"
tw~injectFrame(H,P,"Gi0/1",0,"ip")
d = tw~injectFrame(P,H,"Gi0/2",0,"ip")
call ckin d, "FORWARD GigabitEthernet0/1", "taken-back relearned after clear"

/* ---------- 3. shutdown / unplug clears dynamic, static kept ----- */
sd = .CiscoSwitch~new; ss = .CiscoSession~new(sd)
do l over .array~of("enable","configure terminal","vlan 10","exit","vlan 20","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/2","switchport access vlan 10","exit", -
  "interface Gi0/3","switchport access vlan 10","exit", -
  "interface Gi0/24","switchport mode trunk","exit", -
  "mac address-table static 0200.7777.7777 vlan 10 interface Gi0/1","end")
  ss~exec(l)
end
sd~injectFrame("0200.0000.0011","0200.0000.0012","Gi0/1",0,"ip")
sd~injectFrame("0200.0000.0012","0200.0000.0011","Gi0/2",0,"ip")
call ck sd~macEntry("0200.0000.0011",10) \= .nil, 1, "shutdown setup learned"
ss~exec("configure terminal"); ss~exec("interface Gi0/1"); ss~exec("shutdown"); ss~exec("end")
call ck sd~macEntry("0200.0000.0011",10) = .nil, 1, "shutdown clears dynamic on port"
call ck sd~macEntry("0200.7777.7777",10) \= .nil, 1, "shutdown retains static on port"
call ck sd~macEntry("0200.0000.0012",10) \= .nil, 1, "shutdown leaves other ports"
ss~exec("configure terminal"); ss~exec("interface Gi0/1"); ss~exec("no shutdown"); ss~exec("end")
sd~injectFrame("0200.0000.0011","0200.0000.0012","Gi0/1",0,"ip")
call ck sd~macEntry("0200.0000.0011",10) \= .nil, 1, "no shutdown relearns"
/* trunk shutdown clears every VLAN learned on it */
sd~injectFrame("0200.0000.0021","0200.0000.0011","Gi0/24",10,"ip")
sd~injectFrame("0200.0000.0022","0200.0000.0011","Gi0/24",20,"ip")
ss~exec("configure terminal"); ss~exec("interface Gi0/24"); ss~exec("shutdown"); ss~exec("end")
call ck sd~macEntry("0200.0000.0021",10) = .nil, 1, "trunk shutdown clears vlan10"
call ck sd~macEntry("0200.0000.0022",20) = .nil, 1, "trunk shutdown clears vlan20"
/* unplug endpoint: dynamic gone, static on that port kept */
ss~exec("configure terminal")
ss~exec("mac address-table static 0200.7777.7778 vlan 10 interface Gi0/3")
ss~exec("end")
EP = .NetworkEndpoint~new("UNPLUG","0200.0000.0031","10.0.10.31",10,"Host","Host")
ec = .NetworkConnector~new("unplug-drop")
ec~connect(EP, sd~port(3), .NetworkConnector~fibre)
EP~announce
call ck sd~macEntry(EP~macAddress,10) \= .nil, 1, "unplug setup learned"
call ckin ec~disconnect, "Disconnected", "unplug disconnect named"
call ck sd~macEntry(EP~macAddress,10) = .nil, 1, "unplug clears dynamic on port"
call ck sd~macEntry("0200.7777.7778",10) \= .nil, 1, "unplug retains static on port"
call ck sd~port(3)~linkState, "notconnect", "unplugged port linkState notconnect (no cable, v3.4)"
ec2 = .NetworkConnector~new("replug-drop")
ec2~connect(EP, sd~port(3), .NetworkConnector~fibre)
EP~announce
call ck sd~macEntry(EP~macAddress,10) \= .nil, 1, "replug relearns"

/* ---------- 4. storm-control err-disable clears dynamic ---------- */
st = .CiscoSwitch~new
st~cli(.array~of("enable","configure terminal","vlan 10","exit", -
  "interface Gi0/1","switchport access vlan 10", -
  "storm-control broadcast level 2 action shutdown","exit", -
  "interface Gi0/2","switchport access vlan 10","exit", -
  "mac address-table static 0200.8888.8888 vlan 10 interface Gi0/1","end"))
st~injectFrame("0200.0000.0041","0200.0000.0042","Gi0/1",0,"ip")
st~injectFrame("0200.0000.0042","0200.0000.0041","Gi0/2",0,"ip")
call ck st~macEntry("0200.0000.0041",10) \= .nil, 1, "storm setup learned"
d = ""
do i = 1 to 3
  d = st~injectFrame("0200.0000.0041","FFFF.FFFF.FFFF","Gi0/1",0,"ip")
end
call ckin d, "DROP storm-control-shutdown", "storm-control err-disables"
call ck st~ifaceByName("Gi0/1")["errDisabled"], 1, "storm port err-disabled state"
call ck st~port(1)~linkState, "err-disabled", "storm port linkState err-disabled"
call ck st~macEntry("0200.0000.0041",10) = .nil, 1, "storm err-disable clears dynamic"
call ck st~macEntry("0200.8888.8888",10) \= .nil, 1, "storm err-disable retains static"
call ck st~macEntry("0200.0000.0042",10) \= .nil, 1, "storm leaves other ports"
out = st~cli(.array~of("enable","show interfaces status"))~makeString("L")
call ckin lineWith(out,"Gi0/1"), "err-disabled", "status shows storm err-disabled"
st~cli(.array~of("enable","clear errdisable interface Gi0/1"))
st~injectFrame("0200.0000.0041","0200.0000.0042","Gi0/1",0,"ip")
call ck st~macEntry("0200.0000.0041",10) \= .nil, 1, "storm recovery relearns"

/* ---------- 5. clear mac address-table dynamic forms ------------- */
cl = .CiscoSwitch~new; cs = .CiscoSession~new(cl)
do l over .array~of("enable","configure terminal","vlan 10","exit","vlan 20","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/2","switchport access vlan 10","exit", -
  "interface Gi0/3","switchport access vlan 20","exit", -
  "interface Gi0/4","switchport access vlan 20","exit", -
  "mac address-table static 0200.9999.9991 vlan 10 interface Gi0/1", -
  "mac address-table static 0200.9999.9992 vlan 20 interface Gi0/3","end")
  cs~exec(l)
end
cl~injectFrame("0200.0000.0051","0200.0000.0052","Gi0/1",0,"ip")
cl~injectFrame("0200.0000.0052","0200.0000.0051","Gi0/2",0,"ip")
cl~injectFrame("0200.0000.0053","0200.0000.0054","Gi0/3",0,"ip")
cl~injectFrame("0200.0000.0054","0200.0000.0053","Gi0/4",0,"ip")
call ck cl~macs~items, 6, "clear setup 4 dynamic + 2 static"
/* privileged mode only */
us = .CiscoSession~new(cl)
out = us~exec("clear mac address-table dynamic")
call ckin out, "%", "clear dynamic refused in user mode"
call ck cl~macs~items, 6, "user-mode clear removed nothing"
out = cs~exec("clear mac address-table dynamic interface Gi0/1")
call ckin out, "Cleared 1 dynamic MAC address(es) on GigabitEthernet0/1", -
  "clear interface form count"
call ck cl~macEntry("0200.0000.0051",10) = .nil, 1, "clear interface removes its dynamic"
call ck cl~macEntry("0200.0000.0052",10) \= .nil, 1, "clear interface leaves other port"
call ck cl~macEntry("0200.9999.9991",10) \= .nil, 1, "clear interface retains static"
out = cs~exec("clear mac address-table dynamic vlan 20")
call ckin out, "Cleared 2 dynamic MAC address(es) in vlan 20", "clear vlan form count"
call ck cl~macEntry("0200.0000.0053",20) = .nil, 1, "clear vlan removes vlan20 dynamic"
call ck cl~macEntry("0200.0000.0054",20) = .nil, 1, "clear vlan removes both vlan20"
call ck cl~macEntry("0200.0000.0052",10) \= .nil, 1, "clear vlan leaves vlan10"
call ck cl~macEntry("0200.9999.9992",20) \= .nil, 1, "clear vlan retains static"
out = cs~exec("clear mac address-table dynamic interface Gi0/99")
call ckin out, "% Invalid interface", "clear interface invalid refused"
out = cs~exec("clear mac address-table dynamic vlan 99")
call ckin out, "% Invalid VLAN 99", "clear vlan unconfigured refused"
out = cs~exec("clear mac address-table dynamic vlan banana")
call ckin out, "% Invalid VLAN id", "clear vlan non-numeric refused"
call ck cl~macEntry("0200.0000.0052",10) \= .nil, 1, "refused clears removed nothing"
out = cs~exec("clear mac address-table dynamic")
call ckin out, "Cleared 1 dynamic MAC address(es) (static retained)", -
  "clear all dynamic count"
call ck cl~macs~items, 2, "clear all leaves only static entries"
call ck cl~macEntry("0200.9999.9991",10) \= .nil, 1, "clear all retains static vlan10"
call ck cl~macEntry("0200.9999.9992",20) \= .nil, 1, "clear all retains static vlan20"
out = cs~exec("clear mac address-table dynamic")
call ckin out, "Cleared 0 dynamic", "clear empty dynamic count zero"
/* abbreviation, as IOS allows */
cl~injectFrame("0200.0000.0051","0200.0000.0052","Gi0/1",0,"ip")
out = cs~exec("clear mac add dyn int Gi0/1")
call ckin out, "Cleared 1 dynamic", "clear abbreviated form"

/* ---------- freeze/thaw + journal replay, per-VLAN table --------- */
fz = .CiscoSwitch~new; fs = .CiscoSession~new(fz)
do l over .array~of("enable","configure terminal","hostname FREEZE32", -
  "vlan 10","exit","vlan 20","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/2","switchport access vlan 20","exit", -
  "interface Gi0/3","switchport access vlan 10","exit", -
  "mac address-table static 0200.AAAA.AAA1 vlan 10 interface Gi0/1", -
  "mac address-table static 0200.AAAA.AAA1 vlan 20 interface Gi0/2","end")
  fs~exec(l)
end
fz~injectFrame("0200.BBBB.BBB1","0200.CCCC.CCC1","Gi0/1",0,"ip")
fz~injectFrame("0200.BBBB.BBB1","0200.CCCC.CCC1","Gi0/2",0,"ip")
fz~injectFrame("0200.CCCC.CCC1","0200.BBBB.BBB1","Gi0/3",0,"ip")
fs~exec("clear mac address-table dynamic interface Gi0/3")
call ck fz~macEntries("0200.BBBB.BBB1")~items, 2, "freeze setup same MAC two VLANs"
frozen = fz~freeze
fz2 = .CiscoSwitch~thaw(frozen)
call ck fz2~freeze, frozen, "freeze thaw per-VLAN byte identical"
call ck fz2~stateDigest, fz~stateDigest, "freeze thaw per-VLAN digest"
call ck fz2~macEntry("0200.BBBB.BBB1",10)["port"], "GigabitEthernet0/1", -
  "thawed vlan10 entry"
call ck fz2~macEntry("0200.BBBB.BBB1",20)["port"], "GigabitEthernet0/2", -
  "thawed vlan20 entry"
call ck fz2~macEntries("0200.AAAA.AAA1")~items, 2, "thawed static two VLANs"
store = .CiscoStateStore~new
r = store~replay(fz~journal)
call ck r[3], fz~stateDigest, "journal replay per-VLAN + clear identical digest"
call ck r[4]~macEntries("0200.BBBB.BBB1")~items, 2, "replayed same MAC two VLANs"
call ck r[4]~macEntry("0200.CCCC.CCC1",10) = .nil, 1, "replayed clear interface applied"

/* endpoint vary: forgetMac clears every VLAN, static kept */
vs = .CiscoSwitch~new
vs~cli(.array~of("enable","configure terminal","vlan 10","exit","vlan 20","exit","vlan 30","exit", -
  "interface Gi0/1","switchport access vlan 10","exit", -
  "interface Gi0/2","switchport access vlan 20","exit", -
  "mac address-table static 0200.0000.0061 vlan 30 interface Gi0/1","end"))
VE = .NetworkEndpoint~new("VARYEP","0200.0000.0061","10.0.10.61",10,"Host","Host")
vc = .NetworkConnector~new("vary-drop")
vc~connect(VE, vs~port(1), .NetworkConnector~fibre)
VE~announce
vs~injectFrame(VE~macAddress,"0200.0000.0062","Gi0/2",0,"ip")
call ck vs~macEntries(VE~macAddress)~items, 3, "vary setup dynamic two VLANs + static"
VE~varyOff
call ck vs~macEntry(VE~macAddress,10) = .nil, 1, "vary off forgets vlan10"
call ck vs~macEntry(VE~macAddress,20) = .nil, 1, "vary off forgets vlan20"
call ck vs~macEntry(VE~macAddress,30) \= .nil, 1, "vary off retains static vlan30"
VE~varyOn
call ck vs~macEntry(VE~macAddress,10) \= .nil, 1, "vary on relearns vlan10"
call ck vs~macEntry(VE~macAddress,20) = .nil, 1, "vary on does not relearn vlan20"

say "TESTS" total "FAILS" fails
if fails > 0 then exit 1
say "ALL PASS mac-stp-fault"
exit 0

pingCount:
  use arg fromEp, toEp, n
  ok = 0
  do i = 1 to n
    if fromEp~ping(toEp~macAddress, toEp~ipAddress)~pos("PING OK") > 0 then -
      ok = ok + 1
  end
  return ok
occurrences: procedure
  parse arg hay, needle
  n = 0; at = 1
  do forever
    at = hay~pos(needle, at)
    if at = 0 then leave
    n = n + 1; at = at + needle~length
  end
  return n
lineWith: procedure
  parse arg text, needle
  do l over text~makeArray("0a"x)
    if l~pos(needle) > 0 then return l
  end
  return ""
ck: procedure expose fails total
  parse arg got, want, name; total = total + 1
  if got \== want then do
    fails = fails + 1; say "FAIL" name "got ["got"] want ["want"]"
  end
  else say "PASS" name
  return
ckin: procedure expose fails total
  parse arg got, needle, name; total = total + 1
  if got~pos(needle) > 0 then say "PASS" name
  else do
    fails = fails + 1
    say "FAIL" name "missing ["needle"] in ["got~left(300)"]"
  end
  return
cknot: procedure expose fails total
  parse arg got, needle, name; total = total + 1
  if got~pos(needle) = 0 then say "PASS" name
  else do
    fails = fails + 1; say "FAIL" name "unexpected ["needle"]"
  end
  return
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
