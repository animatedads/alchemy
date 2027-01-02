/* test_mac.rex -- an Apple machine of oorexx_steel_cage_machines on the virtual switch.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.
 *   mac1  macOS 15, zsh        VLAN 10  10.0.10.60
 *   lin1  Debian 12            VLAN 20  10.0.20.10
 *   router R1 between the VLANs
 * The texts of the Mac's tools are from the manual pages and general knowledge; no Mac was beside this test.
 */
nl = "0a"x; tab = "09"x
sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "hostname SW1", "vlan 10", "exit", "vlan 20", "exit", -
  "interface GigabitEthernet0/1", "switchport access vlan 10", "exit", "interface GigabitEthernet0/2", "switchport access vlan 20", "exit", -
  "interface GigabitEthernet0/3", "switchport access vlan 10", "exit", "interface GigabitEthernet0/4", "switchport access vlan 20", "exit", "end"))
net = .Network~new("ROOM")
hm = .VirtualLinux~new("mac1", "0200.4D41.0001", "", 10); hm~setStatic("10.0.10.60", "255.255.255.0", "10.0.10.1", "10.0.10.53")
hl = .VirtualLinux~new("lin1", "0200.4C49.0001", "", 20); hl~setStatic("10.0.20.10", "255.255.255.0", "10.0.20.1", "10.0.10.53")
router = .Router~new("R1")
r10 = router~addInterface("GigabitEthernet0/0", "0200.2222.0010", "10.0.10.1", "255.255.255.0", 10)
r20 = router~addInterface("GigabitEthernet0/1", "0200.2222.0020", "10.0.20.1", "255.255.255.0", 20)
net~add(sw); net~add(hm); net~add(hl); net~add(router)
cmac = net~link(hm~port, sw~port(1), .NetworkConnector~fibre); net~link(hl~port, sw~port(2), .NetworkConnector~fibre)
net~link(r10, sw~port(3), .NetworkConnector~fibre); net~link(r20, sw~port(4), .NetworkConnector~fibre)
room = .MachineRoom~new
mac = room~mac(hm, "macOS 15 with zsh."); lin = room~linux(hl, "Debian 12 with bash.")
lin~world~file("/home/admin/notes.txt", "on lin1" || nl)
t = .Tally~new
/* --- 1. it is a Mac: zsh, BSD tools, its own places */
r = mac~run("echo $SHELL; whoami; pwd; hostname; sw_vers -productName"); t~is(1, r~out, "/bin/zsh" || nl || "admin" || nl || "/Users/admin" || nl || "mac1" || nl || "macOS" || nl)
r = mac~run("ip addr"); t~is(2, r~status, 127); t~has(3, r~err, "zsh: command not found: ip")
r = mac~run("ss -tln"); t~is(4, r~status, 127)
r = mac~run("systemctl status ssh"); t~is(5, r~status, 127)
/* --- 2. the Mac's network tools go through the switch */
r = mac~run("ping -c 1 10.0.20.10"); t~is(6, r~status, 0)
t~is(7, r~out, "PING 10.0.20.10 (10.0.20.10): 56 data bytes" || nl || "64 bytes from 10.0.20.10: icmp_seq=0 ttl=64 time=0.512 ms" || nl || nl || "--- 10.0.20.10 ping statistics ---" || nl || "1 packets transmitted, 1 packets received, 0.0% packet loss" || nl || "round-trip min/avg/max/stddev = 0.512/0.512/0.512/0.000 ms" || nl)
r = mac~run("ping -c 1 10.0.20.99"); t~is(8, r~status, 2); t~has(9, r~out, "1 packets transmitted, 0 packets received, 100.0% packet loss")
r = mac~run("ping -c 1 nosuch.example"); t~is(10, r~status, 68); t~is(11, r~err, "ping: cannot resolve nosuch.example: Unknown host" || nl)
r = mac~run("ifconfig en0")
t~is(12, r~out, "en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500" || nl || tab || "ether 02:00:4d:41:00:01" || nl || tab || "inet 10.0.10.60 netmask 0xffffff00 broadcast 10.0.10.255" || nl || tab || "status: active" || nl)
r = mac~run("ifconfig | grep -c 'inet '"); t~is(13, r~out, "2" || nl)
r = mac~run("ifconfig eth0"); t~is(14, r~status, 1); t~has(15, r~err, "interface eth0 does not exist")
r = mac~run("netstat -rn | grep default"); t~has(16, r~out, "10.0.10.1"); t~has(17, r~out, "en0")
r = mac~run("route -n get default | grep gateway"); t~is(18, r~out, "    gateway: 10.0.10.1" || nl)
r = mac~run("networksetup -getdnsservers Ethernet"); t~is(19, r~out, "10.0.10.53" || nl)
r = mac~run("nc -z 10.0.20.10 22"); t~is(20, r~status, 0); t~is(21, r~err, "Connection to 10.0.20.10 port 22 [tcp/ssh] succeeded!" || nl)
r = mac~run("nc -z 10.0.20.10 23"); t~is(22, r~status, 1); t~has(23, r~err, "nc: connectx to 10.0.20.10 port 23 (tcp) failed: Connection refused")
r = mac~run("nc -z 10.0.20.10 22 && echo open || echo shut"); t~is(24, r~out, "open" || nl)
/* --- 3. what the door does not model is said */
r = mac~run("scutil --dns"); t~is(25, r~status, 126); t~has(26, r~err, "scutil: not modelled here")
r = mac~run("nc 10.0.20.10 22"); t~is(27, r~status, 126)
r = mac~run("traceroute 10.0.20.10"); t~is(28, r~status, 126)
/* --- 4. ssh both ways, and a session with the Mac's prompt */
r = mac~run("ssh admin@10.0.20.10 'cat notes.txt; hostname'"); t~is(29, r~out, "on lin1" || nl || "lin1" || nl)
r = lin~run("ssh admin@10.0.10.60 'echo $SHELL; pwd; sw_vers -productName'"); t~is(30, r~out, "/bin/zsh" || nl || "/Users/admin" || nl || "macOS" || nl)
s = hm~bash("admin"); t~is(31, s~prompt, "admin@mac1 ~ % ")
t~is(32, s~execute("mkdir -p Projects/cage; cd Projects/cage; pwd"), "/Users/admin/Projects/cage"); t~is(33, s~prompt, "admin@mac1 cage % ")
x = s~execute("ssh admin@10.0.20.10"); t~is(34, s~prompt, "admin@lin1:~$ "); t~has(35, s~execute("exit"), "closed."); t~is(36, s~prompt, "admin@mac1 cage % ")
s2 = hl~bash("admin"); x = s2~execute("ssh admin@10.0.10.60"); t~is(37, s2~prompt, "admin@mac1 ~ % "); x = s2~execute("exit"); t~is(48, mac~world~cwd, "/Users/admin/Projects/cage"); x = s2~execute("ssh admin@10.0.10.60"); t~is(38, s2~execute("launchctl list | head -1 | cut -c1-3"), "PID")
/* --- 5. break it: the Mac's cable */
ignore = cmac~injectFault("link-down", "")
r = mac~run("ping -c 1 10.0.20.10"); t~is(39, r~status, 2)
r = mac~run("nc -z 10.0.20.10 22"); t~is(40, r~status, 1); t~has(41, r~err, "Operation timed out")
r = mac~run("ifconfig en0 | grep status"); t~is(42, r~out, tab || "status: inactive" || nl)
ignore = cmac~clearFault("")
r = mac~run("ping -c 1 10.0.20.10 > /dev/null && echo back"); t~is(43, r~out, "back" || nl)
/* --- 6. a Mac world without a card is as it was, and the words must name macOS */
w = .ShellWorld~fromContext("macOS 15 with zsh."); r = .ShellExec~new(w)~run("ping -c 1 x"); t~is(44, r~status, 126)
r = .ShellExec~new(w)~run("networksetup -getdnsservers Ethernet"); t~is(45, r~status, 126)      /* there on every Mac: not "command not found" */
t~is(46, .MacNet~module_version, "0.1-dev71"); t~is(47, mac~kind, "mac")
exit t~report("test_mac")

::class Tally
::method init; expose n fails; n = 0; fails = 0
::method is
  expose n fails
  use strict arg id, got, want
  n = n + 1
  if got == want then return self
  fails = fails + 1; say "FAIL" id "got [" || got || "] want [" || want || "]"; return self
::method has
  expose n fails
  use strict arg id, text, part
  n = n + 1
  if text~pos(part) > 0 then return self
  fails = fails + 1; say "FAIL" id "[" || text || "] lacks [" || part || "]"; return self
::method report
  expose n fails
  use strict arg name
  if fails = 0 then do; say "PASS" name || ":" n "checks"; return 0; end
  say "FAIL" name || ":" fails "of" n; return 1

::requires "CageMachine.cls"
::requires "NetworkDevices.cls"
