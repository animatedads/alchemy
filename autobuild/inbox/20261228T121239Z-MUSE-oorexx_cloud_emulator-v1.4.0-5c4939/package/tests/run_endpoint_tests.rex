/* run_endpoint_tests.rex - cloud edge on the real Cisco switch.
   REXX_PATH must include ../cisco-switch/src. Architecture: Tom Dyer. */
bad = 0; total = 0
call suite_endpoint
say total "checks," bad "failed"
if bad > 0 then exit 1
say "ALL PASS"; exit 0
check: procedure expose bad total
  parse arg cond, label
  total = total + 1
  if cond \= 1 then do; bad = bad + 1; say "FAIL" label; end
  return
has: procedure
  parse arg text, needle
  return text~pos(needle) > 0
suite_endpoint: procedure expose bad total
  /* cloud edge on the real Cisco switch */
  sw = .CiscoSwitch~new("CORE")
  x = sw~cli(.array~of("enable","configure terminal","vlan 10","exit", -
    "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
    "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))
  ibm = .IbmCloud~new("acct", "eu-gb", "tom")
  ibm~registerBehaviour("ibmi", .IbmiStub~new)
  x = ibm~createVpc("vpc1", "10.3.0.0/16")
  x = ibm~createSubnet("priv", "vpc1", "10.3.1.0/24", "az-a", "private")
  x = ibm~createSg("ibmi-sg", "vpc1")
  x = ibm~sgRule("ibmi-sg", "in", "allow", "tcp", "192.168.10.0/24", "23")
  x = ibm~addTrustedNetwork("192.168.10.0/24")
  x = ibm~createPowerVsIbmi("IBMI1", "priv", "10.3.1.10", "ibmi-sg")
  edge = .CloudEdge~new("CLOUDEDGE", "0200.0C0C.0001", "192.168.10.1", 10, ibm, "192.168.10.0/24", 10)
  conn = .NetworkConnector~new("cloud-drop")
  say conn~connect(edge, sw~port(1), .NetworkConnector~fibre)
  pc = .NetworkEndpoint~new("PC1", "0200.0A0A.0001", "192.168.10.5", 10, "PC", "Host")
  conn2 = .NetworkConnector~new("pc-drop")
  say conn2~connect(pc, sw~port(2), .NetworkConnector~copper)
  say pc~announce
  r = pc~sendFrame("0200.0C0C.0001", "tcp", "192.168.10.5", "10.3.1.10", 23, 64, 0, "signon")
  say "frame:" r
  x = edge~pump
  q = pc~received
  found = .false
  do fr over q
    if fr["payload"]~pos("5250") > 0 then found = .true
    say "pc got:" fr["payload"]
  end
  call check found, "5250 reply through switch to pc"
  return

::requires "Providers.cls"
::requires "Stubs.cls"
::requires "CloudEndpoint.cls"
