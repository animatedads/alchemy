/* v2.4 duplicate management IP copied config + console cable.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
checks = 0

/* --- copied config: same hostname/IP/users/static arp, diff hw --- */
A = .CiscoSwitch~new; B = .CiscoSwitch~new
call ck (A~hwMac \= B~hwMac), 1, "distinct hardware MACs"
A~cli(.array~of("enable","configure terminal","hostname SW1", -
  "ip domain-name example.local","crypto key generate rsa modulus 2048", -
  "ip ssh version 2","username admin privilege 15 secret StrongPW", -
  "arp 10.0.0.1 0011.1111.1111 arpa", -
  "interface Vlan1","ip address 10.0.0.10 255.255.255.0","no shutdown","exit", -
  "line vty 0 15","login local","transport input ssh","exec-timeout 10 0","exit","end"))
uplink = .NetworkConnector~new
say uplink~connect(A~port(24), B~port(24), .NetworkConnector~fibre)
B~applyConfigText(A~runningConfig, .false)
call ck B~hostname, "SW1", "copied config same hostname"
call ck B~managementIp, "10.0.0.10", "copied config same SVI IP"
call ck A~managementIp, B~managementIp, "duplicate management IP"
call ckin B~runningConfig, "arp 10.0.0.1 0011.1111.1111 arpa", "copied static arp in config"
call ckin A~checkDuplicateMgmt, "%IP-4-DUPADDR", "duplicate address logged named"
call ckin A~cli(.array~of("show logging"))~makeString("L"), -
  "DUPADDR", "show logging duplicate address"
call ck A~duplicateMgmtPeers~items, 1, "duplicate peer detected"

/* sessions flap to wrong box, seeded */
host = .ManagementHost~new("admin", 42)
host~attach(A)
landed = .directory~new
do i = 1 to 12
  sess = host~connect("10.0.0.10","ssh","admin","StrongPW")
  landed[sess~switch~hwMac] = 1
  sess~disconnectSession
end
call ck landed~items, 2, "seeded sessions flap between both boxes"
call ckin host~showArp, "ARP flap", "arp flap logged"
host2 = .ManagementHost~new("admin", 42); host2~attach(A)
seq1 = ""; seq2 = ""
host3 = .ManagementHost~new("admin", 42); host3~attach(A)
do i = 1 to 6
  seq1 = seq1 host2~resolve("10.0.0.10")~hwMac
  seq2 = seq2 host3~resolve("10.0.0.10")~hwMac
end
call ck seq1, seq2, "seeded flap sequence deterministic"

/* static arp pins wrong box; clear ip arp does not remove it */
host~addStaticArp("10.0.0.10", B~managementMac)
do i = 1 to 4
  sess = host~connect("10.0.0.10","ssh","admin","StrongPW")
  call ck sess~switch~hwMac, B~hwMac, "static arp pins session to B"
  sess~disconnectSession
end
call ckin host~clearArp, "static retained", "clear ip arp retains static"
sess = host~connect("10.0.0.10","ssh","admin","StrongPW")
call ck sess~switch~hwMac, B~hwMac, "still pinned after clear ip arp"
sess~disconnectSession
call ckin host~removeArp("10.0.0.10"), "static arp", "no arp removes static pin"

/* isolate uplink, console fix B: unique IP/hostname, no arp */
cableB = .ConsoleCable~new("tom")
call ckin cableB~connect(B), "Console connected", "console cable connects B"
call ckin cableB~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/24","shutdown","exit","end"))~makeString("L"), -
  "shutdown", "console isolates uplink"
call ck A~duplicateMgmtPeers~items, 0, "uplink isolated duplicate gone from A"
sess = host~connect("10.0.0.10","ssh","admin","StrongPW")
call ck sess~switch~hwMac, A~hwMac, "isolated sessions land only A"
sess~disconnectSession
call ckin cableB~cli(.array~of("configure terminal","hostname SW2", -
  "interface Vlan1","ip address 10.0.0.11 255.255.255.0","exit", -
  "no arp 10.0.0.1 0011.1111.1111 arpa","end","clear ip arp", -
  "show ip arp"))~makeString("L"), "static arp 10.0.0.1 removed", "console no arp on B"
call ck B~managementIp, "10.0.0.11", "B unique management IP"
call ckin cableB~cli(.array~of("configure terminal", -
  "interface GigabitEthernet0/24","no shutdown","exit","end"))~makeString("L"), -
  "no shutdown", "console reconnects uplink"
host~clearArp
sA = host~connect("10.0.0.10","ssh","admin","StrongPW")
sB = host~connect("10.0.0.11","ssh","admin","StrongPW")
call ck sA~switch~hwMac, A~hwMac, "reconnect A correct box"
call ck sB~switch~hwMac, B~hwMac, "reconnect B correct box"
call ck sB~switch~hostname, "SW2", "B distinct hostname after fix"
arp = host~showArp
call ckin arp, A~managementMac, "manager arp has A MAC"
call ckin arp, B~managementMac, "manager arp has distinct B MAC"
sA~disconnectSession; sB~disconnectSession
call ckin cableB~disconnect, "console port free", "console disconnect frees port"

/* --- console cable: lockout/duplicate proof, one session --- */
L = .CiscoSwitch~new
L~cli(.array~of("enable","configure terminal","hostname LOCKED", -
  "line vty 0 15","transport input ssh","exit","end"))
call ckin L~connectSsh("admin","x"), "Connection refused", "vty locked out ssh"
call ckin L~connectTelnet("",""), "Connection refused", "vty locked out telnet"
c1 = .ConsoleCable~new("tom")
call ckin c1~connect(L), "Console connected to LOCKED", "console works despite vty lockout"
call ckin c1~cli(.array~of("enable","show version"))~makeString("L"), -
  "Configuration register is 0x2102", "console show version config-register"
c2 = .ConsoleCable~new("other")
call ckin c2~connect(L), "Console port in use", "second console refused named"
call ckin c1~disconnect, "disconnected", "console disconnect"
call ckin c2~connect(L), "Console connected", "console free after disconnect"
c2~disconnect
call ckin c2~exec("show version"), "disconnected", "exec after disconnect refused named"

/* baud mismatch garbage deterministic, hunt resolves */
c3 = .ConsoleCable~new("tom", 115200)
out1 = c3~connect(L)
call ckin out1, "baud mismatch", "baud mismatch named on connect"
call ckin c3~exec("show version"), "command not executed", "baud mismatch command not executed"
g1 = c3~exec("show version"); g2 = c3~exec("show version")
call ck g1, g2, "baud garbage deterministic"
hunt = c3~huntBaud
call ckin hunt, "baud 9600 Enter -> LOCKED", "baud hunt prompt resolves 9600"
call ckin hunt, "Baud hunt resolved at 9600", "baud hunt resolved named"
call ckin c3~exec("show version"), "Cisco IOS emulator", "console readable after hunt"
/* live speed change: terminal must follow */
c3~cli(.array~of("enable","configure terminal","line console 0", -
  "speed 115200","exit","end"))
call ckin c3~exec("show version"), "baud mismatch", "live speed change garbles terminal"
hunt = c3~huntBaud
call ckin hunt, "baud 9600 Enter ->", "hunt cycles 9600 first"
call ckin hunt, "baud 115200 Enter -> LOCKED", "hunt resolves 115200"
call ck c3~baud, 115200, "terminal followed live speed"
/* config-register baud bits at reload, show version */
c3~cli(.array~of("configure terminal","config-register 0x3122","exit","end"))
call ckin c3~exec("show version"), "0x3122", "show version config-register baud bits"
L~reload("")
call ck L~consoleBaud, 38400, "config-register baud 38400 at reload"
hunt = c3~huntBaud
call ckin hunt, "Baud hunt resolved at 38400", "hunt resolves config-register baud"
/* 8N1 / flow-control mismatch named, hunt cannot fix format */
c3~setFormat("7E1/hardware")
call ckin c3~exec("show version"), "format mismatch", "8N1 flow mismatch named"
call ckin c3~huntBaud, "Baud hunt failed", "hunt cannot fix format mismatch"
c3~setFormat("8N1/none")
call ckin c3~exec("show version"), "Cisco IOS emulator", "format restored readable"
/* exec-timeout + logging synchronous on console */
c3~cli(.array~of("enable","configure terminal","line console 0", -
  "logging synchronous","exec-timeout 0 5","exit","end"))
call ck L~consoleExecTimeout, 5, "console exec-timeout configured"
do 6; L~advanceTick; end
call ckin c3~exec("show version"), "Exec-timeout", "console exec-timeout disconnects"
c3~disconnect

say "ALL PASS duplicate-console ("checks" checks)"
exit 0
ck: procedure expose checks
  parse arg got, want, label
  checks = checks + 1
  if got \= want then do; say "FAIL" label "got" got "want" want; exit 1; end
  say "ok" label; return
ckin: procedure expose checks
  parse arg hay, needle, label
  checks = checks + 1
  if hay~pos(needle) = 0 then do
    say "FAIL" label "missing:" needle; say " in:" hay; exit 1
  end
  say "ok" label; return
::requires "CiscoSwitch.cls"
