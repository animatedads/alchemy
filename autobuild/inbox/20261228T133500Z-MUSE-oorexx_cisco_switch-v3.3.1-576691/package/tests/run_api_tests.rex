/* run_api_tests.rex - Tom API v0.3. Tom Dyer / Muse. */
fails = 0; total = 0
/* exact Tom shape */
A = .CiscoSwitch~new
B = .CiscoSwitch~new
Bridge = .NetworkConnector~new
out = Bridge~connect(A~port(1), B~port(22), .NetworkConnector~fibre)
call ckin out, "Connected", "tom api connect fibre"
call ckin out, "mtu 9000", "fibre properties named"
call ck A~port(1)~linkState, "connected", "link state A end"
call ck B~port(22)~linkState, "connected", "link state B end"
call ck .NetworkConnector~properties("copper")["mtu"], 1500, "copper mtu"
call ck .NetworkConnector~properties("serial")["latency"], 4, "serial latency"
call ck .NetworkConnector~properties("dac")["speed"], 10000, "dac speed"
/* double-connect refused */
C = .CiscoSwitch~new
Bridge2 = .NetworkConnector~new
out = Bridge2~connect(A~port(1), C~port(1), .NetworkConnector~copper)
call ckin out, "% Port already connected", "double connect refused"
out = Bridge~connect(A~port(2), C~port(2), .NetworkConnector~copper)
call ckin out, "% Connector already connected", "connector reuse refused"
/* configure via cli arrays, trunk vlan preserved */
A~cli(.array~of("enable","configure terminal","hostname SWA","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))
outs = B~cli(.array~of("enable","configure terminal","hostname SWB","vlan 10","exit", -
  "interface GigabitEthernet0/22","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10","exit","end", -
  "show vlan brief"))
call ckin outs~makeString("L"), "SWB# show vlan brief", "cli scripted prompt+output"
B~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/3",0,"ip","10.0.0.2","10.0.0.1",0)
d = A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "via-connector:bridge(fibre)", "frame traverses connector"
call ckin d, "SWB:FORWARD GigabitEthernet0/3 vlan 10", "peer forwards vlan preserved"
/* connector fault partition/heal, CLI fault inject bridge */
outs = A~cli(.array~of("fault inject bridge link-down"))
call ckin outs~makeString("L"), "Fault link-down injected on bridge", "cli fault inject bridge"
call ck A~port(1)~linkState, "notconnect", "link down A end"
call ck B~port(22)~linkState, "notconnect", "link down B end"
d = A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "fault-link-down", "connector fault partitions"
Bridge~clearFault("")
d = A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "SWB:FORWARD", "connector heals"
/* fibre mtu vs copper mtu + latency: jumbo needs port MTU raised
   (v3.3 port-MTU enforcement, Claude SNMP observation) */
A~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/1","mtu 9000","end"))
B~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/22","mtu 9000","end"))
d = A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0,2000)
call ckin d, "SWB:FORWARD", "fibre carries 2000 byte frame"
Bridge~disconnect
out = Bridge~connect(A~port(1), B~port(22), .NetworkConnector~copper)
call ckin out, "latency 1", "copper reconnect latency named"
d = A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0,2000)
call ckin d, "connector-mtu", "copper mtu drops 2000 byte frame"
d = A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0)
call ckin d, "DELAYED bridge latency 1", "copper latency delays"
delivered = A~advanceTick
call ckin delivered~makeString("L"), "SWB:FORWARD", "copper latency delivered on tick"
/* shutdown port connect refused */
D = .CiscoSwitch~new
D~cli(.array~of("enable","configure terminal","interface GigabitEthernet0/1","shutdown","end"))
out = .NetworkConnector~new~connect(D~port(1), C~port(5), .NetworkConnector~fibre)
call ckin out, "% Port is shutdown", "shutdown connect refused"
/* freeze/thaw with connector stub + reconnect */
frozen = A~freeze
A2 = .CiscoSwitch~thaw(frozen)
call ckin frozen, "CONNECTOR bridge copper GigabitEthernet0/1 SWB GigabitEthernet0/22", "freeze includes connector"
call ck A2~freeze, frozen, "freeze thaw connector byte identical"
Bridge~disconnect
stub = A2~connectorFor("GigabitEthernet0/1")
out = stub~reconnect(B~port(22))
call ckin out, "Reconnected bridge", "thawed connector reconnects"
d = A2~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0)
delivered = A2~advanceTick
call ckin delivered~makeString("L"), "SWB:", "reconnected connector delivers"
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
  else do; fails = fails + 1; say "FAIL" name "got ["got"] want containing ["want"]"; end
  return
::requires "CiscoSwitch.cls"
