/* demo_two_switches.rex - Tom Dyer's API shape, 28 Dec 2026.
   Run: REXX_PATH=src rexx demo_two_switches.rex */
A = .CiscoSwitch~new
B = .CiscoSwitch~new
Bridge = .NetworkConnector~new
say Bridge~connect(A~port(1), B~port(22), .NetworkConnector~fibre)
A~cli(.array~of("enable","configure terminal","hostname SWA", -
  "vlan 10","name USERS","exit", -
  "interface GigabitEthernet0/1","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))
B~cli(.array~of("enable","configure terminal","hostname SWB", -
  "vlan 10","name USERS","exit", -
  "interface GigabitEthernet0/22","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10","exit","end"))
/* host on B Gi0/3 speaks first so B learns it, then A host sends to it */
say B~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/3",0,"ip","10.0.0.2","10.0.0.1",0)
say A~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/2",0,"ip","10.0.0.1","10.0.0.2",0)
say "--- A mac table"
do l over A~cli(.array~of("show mac address-table")); say l; end
say "--- B mac table"
do l over B~cli(.array~of("show mac address-table")); say l; end
/* interactive sessions, stdin until exit/quit/EOF:
   A~cli
   B~cli
*/
::requires "CiscoSwitch.cls"
