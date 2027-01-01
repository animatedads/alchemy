/* test_aix_machine.rex -- an AIX machine of oorexx_steel_cage_machines on the virtual switch.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. The AIX world itself (ShellAix.cls) is checked by test_aix.rex.
 *   aix1  AIX 7.3, ksh   VLAN 10  10.0.10.70        lin1  Debian 12   VLAN 20  10.0.20.10       router R1 between
 * No AIX was beside this test: the texts are from IBM's AIX 7.3 documentation and from general knowledge.
 */
nl = "0a"x
sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "hostname SW1", "vlan 10", "exit", "vlan 20", "exit", -
  "interface GigabitEthernet0/1", "switchport access vlan 10", "exit", "interface GigabitEthernet0/2", "switchport access vlan 20", "exit", -
  "interface GigabitEthernet0/3", "switchport access vlan 10", "exit", "interface GigabitEthernet0/4", "switchport access vlan 20", "exit", "end"))
net = .Network~new("ROOM")
ha = .VirtualLinux~new("aix1", "0200.4149.0001", "", 10); ha~setStatic("10.0.10.70", "255.255.255.0", "10.0.10.1", "")
hl = .VirtualLinux~new("lin1", "0200.4C49.0001", "", 20); hl~setStatic("10.0.20.10", "255.255.255.0", "10.0.20.1", "")
router = .Router~new("R1")
r10 = router~addInterface("GigabitEthernet0/0", "0200.2222.0010", "10.0.10.1", "255.255.255.0", 10)
r20 = router~addInterface("GigabitEthernet0/1", "0200.2222.0020", "10.0.20.1", "255.255.255.0", 20)
net~add(sw); net~add(ha); net~add(hl); net~add(router)
caix = net~link(ha~port, sw~port(1), .NetworkConnector~fibre); net~link(hl~port, sw~port(2), .NetworkConnector~fibre)
net~link(r10, sw~port(3), .NetworkConnector~fibre); net~link(r20, sw~port(4), .NetworkConnector~fibre)
room = .MachineRoom~new
aix = room~aix(ha, "AIX 7.3 with ksh."); lin = room~linux(hl, "Debian 12 with bash.")
lin~world~file("/home/admin/notes.txt", "on lin1" || nl)
t = .Tally~new
/* --- 1. it is AIX: the Korn shell, the System Resource Controller, its own places */
r = aix~run("echo $0; whoami; pwd; hostname; uname -n; oslevel"); t~is(1, r~out, "ksh" || nl || "admin" || nl || "/home/admin" || nl || "aix1" || nl || "aix1" || nl || "7.3.0.0" || nl)
r = aix~run("ip addr"); t~is(2, r~status, 127); t~is(3, r~err, "ksh: ip:  not found." || nl)
r = aix~run("lssrc -s sshd | tail -1 | awk '{print $1, $4}'"); t~is(4, r~out, "sshd active" || nl)
/* --- 2. the network tools of AIX go through the switch */
r = aix~run("ping -c 1 10.0.20.10"); t~is(5, r~status, 0)
t~is(6, r~out, "PING 10.0.20.10: (10.0.20.10): 56 data bytes" || nl || "64 bytes from 10.0.20.10: icmp_seq=0 ttl=255 time=0 ms" || nl || nl || "--- 10.0.20.10 ping statistics ---" || nl || "1 packets transmitted, 1 packets received, 0% packet loss" || nl || "round-trip min/avg/max = 0/0/0 ms" || nl)
r = aix~run("ping -c 1 10.0.20.99"); t~is(7, r~status, 1); t~has(8, r~out, "100% packet loss")
r = aix~run("ping -c 1 nosuch"); t~is(9, r~status, 1); t~is(10, r~err, "0821-062 ping: host name nosuch NOT FOUND" || nl)
r = aix~run("ifconfig en0 | grep inet"); t~is(11, r~out, "        inet 10.0.10.70 netmask 0xffffff00 broadcast 10.0.10.255" || nl)
r = aix~run("ifconfig -a | grep -c flags"); t~is(12, r~out, "2" || nl)
r = aix~run("netstat -rn"); t~is(13, r~status, 126); t~has(14, r~err, "netstat: not modelled here")
/* --- 3. ssh both ways, and a session with the Korn shell's prompt */
r = aix~run("ssh admin@10.0.20.10 'cat notes.txt; hostname'"); t~is(15, r~out, "on lin1" || nl || "lin1" || nl)
r = lin~run("ssh admin@10.0.10.70 'echo $0; uname -s; oslevel -s'"); t~is(16, r~out, "ksh" || nl || "AIX" || nl || "7300-02-01-2346" || nl)
s = hl~bash("admin"); x = s~execute("ssh admin@10.0.10.70"); t~is(17, s~prompt, "$ "); t~is(18, s~execute("print -n in; print ' ksh'"), "in ksh")
t~has(19, s~execute("exit"), "closed."); t~is(20, s~prompt, "admin@lin1:~$ ")
/* --- 4. break it */
ignore = caix~injectFault("link-down", "")
r = aix~run("ping -c 1 10.0.20.10"); t~is(21, r~status, 1)
r = aix~run("ssh admin@10.0.20.10 true"); t~is(22, r~status, 255)
ignore = caix~clearFault("")
r = aix~run("ping -c 1 10.0.20.10 > /dev/null && print back"); t~is(23, r~out, "back" || nl)
t~is(24, .AixNet~module_version, "0.1-dev58"); t~is(25, aix~kind, "aix"); t~is(26, aix~homeOf("root"), "/")
exit t~report("test_aix_machine")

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
