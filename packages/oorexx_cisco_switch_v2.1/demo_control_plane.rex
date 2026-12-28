/* demo_control_plane.rex - v0.6 cursed L2 control plane.
   Triangle STP, EtherChannel, VTP revision trap, port-security.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Run: REXX_PATH=src rexx demo_control_plane.rex */
A = .CiscoSwitch~new; B = .CiscoSwitch~new; C = .CiscoSwitch~new
A~cli(.array~of("enable","configure terminal","hostname SWA", -
  "spanning-tree priority 4096","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport mode trunk","switchport trunk allowed vlan 10","exit","end"))
B~cli(.array~of("enable","configure terminal","hostname SWB","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport mode trunk","switchport trunk allowed vlan 10","exit","end"))
C~cli(.array~of("enable","configure terminal","hostname SWC","vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport mode trunk","switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport mode trunk","switchport trunk allowed vlan 10","exit","end"))
AB = .NetworkConnector~new("ab"); AB~connect(A~port(1), B~port(1), .NetworkConnector~fibre)
BC = .NetworkConnector~new("bc"); BC~connect(B~port(2), C~port(2), .NetworkConnector~fibre)
AC = .NetworkConnector~new("ac"); AC~connect(A~port(3), C~port(3), .NetworkConnector~fibre)
say "--- SWC spanning-tree (alternate blocking breaks the loop)"
say C~showSpanningTree(.false,"","")
say "--- fault A-C link-down: SWC reconverges via SWB"
AC~injectFault("link-down","")
say C~showSpanningTree(.false,"","")
AC~clearFault("")
say "--- healed"
say C~showSpanningTree(.false,"","")
::requires "CiscoSwitch.cls"
