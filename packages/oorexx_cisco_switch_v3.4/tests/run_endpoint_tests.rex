/* run_endpoint_tests.rex - v0.5 endpoint adapter. Tom Dyer / Muse. */
fails = 0; total = 0
SW = .CiscoSwitch~new
SW~cli(.array~of("enable","configure terminal","hostname SWLAB", -
  "vlan 10","exit","vlan 20","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 20","exit","end"))
OS4 = .NetworkEndpoint~new("OS4LINE","0200.0A0A.0001","10.0.10.10",10, -
  "AlchemyOS4","Host")
MVS = .NetworkEndpoint~new("MVS3172","0200.0B0B.0002","10.0.10.20",10, -
  "S/370 3172 station","Host")
call ck OS4~kind, "endpoint", "endpoint kind"
call ck OS4~linkState, "notconnect", "unplugged linkState"
call ckin OS4~sendFrame(MVS~macAddress), "% No connector attached", -
  "send unplugged refused named"
C1 = .NetworkConnector~new("os4-drop")
out = C1~connect(OS4, SW~port(1), .NetworkConnector~fibre)
call ckin out, "Connected OS4LINE", "endpoint connects to switch port"
C2 = .NetworkConnector~new("mvs-drop")
C2~connect(MVS, SW~port(2), .NetworkConnector~fibre)
call ck OS4~linkState, "connected", "endpoint linkState connected"
call ck SW~port(1)~linkState, "connected", "switch port connected"
/* double connect endpoint refused */
out = .NetworkConnector~new~connect(OS4, SW~port(4), .NetworkConnector~copper)
call ckin out, "% Port already connected", "endpoint double connect refused"
/* announce, learn, ping */
call ckin OS4~announce, "QUEUED MVS3172", "announce floods to peer endpoint"
call ckin MVS~announce, "QUEUED OS4LINE", "peer announce queued"
call ck SW~macEntry(OS4~macAddress,10) \= .nil, 1, "switch learned OS4 MAC"
call ck SW~macEntry(OS4~macAddress,10)["port"], "GigabitEthernet0/1", "OS4 MAC on port 1"
call ckin OS4~ping(MVS~macAddress, MVS~ipAddress), "PING OK", "endpoint ping ok"
f = OS4~nextFrame
call ck f["proto"], "arp", "receive queue FIFO arp first"
call ckin SW~cli(.array~of("show cdp neighbors detail"))~makeString("L"), -
  "Device ID: OS4LINE", "cdp sees OS4 endpoint"
call ckin SW~cli(.array~of("show cdp neighbors detail"))~makeString("L"), -
  "Platform: AlchemyOS4", "cdp platform from endpoint"
call ckin SW~cli(.array~of("show link Gi0/1"))~makeString("L"), -
  "Peer: OS4LINE endpoint", "show link endpoint peer"
/* switch ping needs an addressed SVI in the destination vlan:
   no SVI address, no source, named failure (Claude REQ-00016187) */
call ckin SW~ping("10.0.10.10"), "Success rate is 0 percent", -
  "switch ping no SVI fails"
call ckin SW~ping("10.0.10.10"), "No source address", -
  "switch ping no SVI named"
SW~cli(.array~of("enable","configure terminal", -
  "interface Vlan10","ip address 10.0.10.1 255.255.255.0","end"))
call ckin SW~ping("10.0.10.10"), "Success rate is 100 percent", -
  "switch ping endpoint ip"
call ckin SW~ping("10.0.10.10"), "source Vlan10 (10.0.10.1)", -
  "switch ping source SVI named"
call ckin SW~traceroute("10.0.10.20"), "MVS3172 (10.0.10.20) endpoint", -
  "traceroute endpoint hop"
call ckin SW~cli(.array~of("show internal"))~makeString("L"), -
  "--- ENDPOINTS ---", "internal endpoints section"
call ckin SW~showInternalJson, '"name":"OS4LINE"', "internal json endpoint"
/* NIC filtering: unknown unicast flood not queued at wrong endpoint */
before = MVS~queueDepth
d = OS4~sendFrame("0200.9999.9999","ip","","10.0.10.99")
call ckin d, "FILTERED not-addressed MVS3172", "nic filter named"
call ck MVS~queueDepth, before, "filtered frame not queued"
/* VLAN isolation: endpoint on vlan 20 does not hear vlan 10 */
OTHER = .NetworkEndpoint~new("OTHER","0200.0C0C.0003","10.0.20.30",20,"Host","Host")
C3 = .NetworkConnector~new("other-drop")
C3~connect(OTHER, SW~port(3), .NetworkConnector~fibre)
OTHER~announce
before = OTHER~queueDepth
OS4~announce
call ck OTHER~queueDepth, before, "vlan isolation endpoint hears nothing"
/* connector fault via endpoint */
call ckin OS4~injectFault("link-down",""), "Fault link-down injected", -
  "endpoint injects connector fault"
call ck OS4~linkState, "notconnect", "fault drops endpoint link"
call ck SW~port(1)~linkState, "notconnect", "fault drops switch port"
call ckin OS4~ping(MVS~macAddress, MVS~ipAddress), "PING FAIL", -
  "ping fails under connector fault"
call ckin SW~cli(.array~of("show cdp neighbors"))~makeString("L"), -
  "% No CDP neighbor on GigabitEthernet0/1", "cdp absent under fault"
OS4~clearFault("")
call ckin OS4~ping(MVS~macAddress, MVS~ipAddress), "PING OK", "fault clears, ping heals"
/* VRYCFG *OFF drops the real port */
call ckin OS4~varyOff, "VRYCFG *OFF OS4LINE varied off", "vary off named"
call ck OS4~linkState, "varied-off", "endpoint varied-off state"
call ck SW~port(1)~linkState, "notconnect", "vary off drops real port"
call ck SW~macEntry(OS4~macAddress,10) = .nil, 1, "vary off ages learned MAC"
call ckin SW~cli(.array~of("show cdp neighbors"))~makeString("L"), -
  "% No CDP neighbor on GigabitEthernet0/1", "cdp neighbour disappears vary off"
call ckin OS4~sendFrame(MVS~macAddress), "% VRYCFG *OFF", -
  "varied off send refused named"
call ckin MVS~ping(OS4~macAddress, OS4~ipAddress), "PING FAIL", -
  "peer ping fails vary off"
call ckin MVS~ping(OS4~macAddress, OS4~ipAddress), -
  "DROP endpoint-varied-off OS4LINE", "frame to varied off dropped named"
call ckin SW~ping("10.0.10.10"), "Success rate is 0 percent", -
  "switch ping varied off fails"
call ckin OS4~varyOff, "already varied off", "double vary off refused named"
/* VRYCFG *ON heals and relearns */
call ckin OS4~varyOn, "VRYCFG *ON OS4LINE varied on", "vary on named"
call ck SW~port(1)~linkState, "connected", "vary on restores port"
call ck SW~macEntry(OS4~macAddress,10) \= .nil, 1, "vary on MAC relearned"
call ckin OS4~ping(MVS~macAddress, MVS~ipAddress), "PING OK", "ping heals vary on"
call ckin SW~cli(.array~of("show cdp neighbors detail"))~makeString("L"), -
  "Device ID: OS4LINE", "cdp neighbour returns vary on"
/* copper latency endpoint: delayed, delivered on tick */
CU = .NetworkEndpoint~new("CUHOST","0200.0D0D.0004","10.0.10.40",10,"Host","Host")
C4 = .NetworkConnector~new("cu-drop")
C4~connect(CU, SW~port(4), .NetworkConnector~copper)
SW~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/4","switchport access vlan 10","end"))
d = CU~announce
call ckin d, "DELAYED cu-drop latency 1", "copper endpoint latency named"
SW~advanceTick
call ck SW~macEntry(CU~macAddress,10) \= .nil, 1, "copper announce delivered on tick"
/* endpoint freeze/thaw byte identical incl queue + varied state */
OS4~varyOff
frozen = OS4~freeze
OS4B = .NetworkEndpoint~thaw(frozen)
call ck OS4B~freeze, frozen, "endpoint freeze thaw byte identical"
call ck OS4B~variedOff, 1, "thaw varied state preserved"
call ck OS4B~queueDepth, OS4~queueDepth, "thaw queue preserved"
OS4~varyOn
/* switch freeze with endpoint peer: stub reconnects to endpoint */
frozenSw = SW~freeze
call ckin frozenSw, "CONNECTOR os4-drop fibre GigabitEthernet0/1 OS4LINE OS4LINE", -
  "switch freeze names endpoint peer"
SW2 = .CiscoSwitch~thaw(frozenSw)
call ck SW2~freeze, frozenSw, "switch freeze thaw endpoint byte identical"
C1~disconnect
stub = SW2~connectorFor("GigabitEthernet0/1")
call ckin stub~reconnect(OS4), "Reconnected os4-drop", -
  "thawed stub reconnects to endpoint"
call ckin OS4~ping(MVS~macAddress, MVS~ipAddress), "PING FAIL", -
  "reconnected to thawed switch, old peer path gone named fail"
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
::requires "NetworkEndpoint.cls"
