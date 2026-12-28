/* demo_duplicate_ip.rex - copied config duplicate management IP,
   console cable fix, baud hunt. v2.4.
   Run: REXX_PATH=src rexx demo_duplicate_ip.rex */
A = .CiscoSwitch~new; B = .CiscoSwitch~new
A~cli(.array~of("enable","configure terminal","hostname SW1", -
  "username admin privilege 15 secret StrongPW", -
  "arp 10.0.0.1 0011.1111.1111 arpa", -
  "interface Vlan1","ip address 10.0.0.10 255.255.255.0","no shutdown","exit","end"))
uplink = .NetworkConnector~new
say uplink~connect(A~port(24), B~port(24), .NetworkConnector~fibre)
B~applyConfigText(A~runningConfig, .false)
say "copied config: A" A~hostname A~managementIp A~managementMac -
  " B" B~hostname B~managementIp B~managementMac
say A~checkDuplicateMgmt
host = .ManagementHost~new("admin", 42); host~attach(A)
do i = 1 to 6
  sess = host~connect("10.0.0.10","telnet","","")
  say "session" i "landed on" sess~switch~managementMac -
    "(prompt says" sess~switch~hostname")"
  sess~disconnectSession
end
say host~showArp
say ""
say "== console cable to B (network cannot be trusted), isolate uplink"
cable = .ConsoleCable~new("tom", 115200)
say cable~connect(B)
say cable~huntBaud
do l over cable~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/24","shutdown","exit", -
  "hostname SW2","interface Vlan1", -
  "ip address 10.0.0.11 255.255.255.0","exit", -
  "no arp 10.0.0.1 0011.1111.1111 arpa","end","clear ip arp")); say l; end
do l over cable~cli(.array~of("configure terminal", -
  "interface GigabitEthernet0/24","no shutdown","exit","end")); say l; end
host~clearArp
sA = host~connect("10.0.0.10","telnet","","")
sB = host~connect("10.0.0.11","telnet","","")
say "A session on" sA~switch~hostname sA~switch~managementMac
say "B session on" sB~switch~hostname sB~switch~managementMac
say host~showArp
say cable~disconnect
::requires "CiscoSwitch.cls"
