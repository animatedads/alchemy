/* test_machines.rex -- machines of oorexx_steel_cage_machines on Muse's virtual switch.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28.
 * A switch with VLAN 10 and 20, a router between them, an internet behind NAT.
 *   lin1  Debian 12            VLAN 20  10.0.20.10
 *   lin2  openSUSE Leap 15.6   VLAN 10  10.0.10.20
 *   win1  Windows Server 2022  VLAN 10  10.0.10.30
 * Every check prints PASS or FAIL with its number, so a run is never a black box.
 */
nl = "0a"x
net = .Network~new("ROOM")
sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "hostname SW1", "vlan 10", "exit", "vlan 20", "exit", -
  "interface GigabitEthernet0/1", "switchport access vlan 20", "exit", -
  "interface GigabitEthernet0/2", "switchport access vlan 10", "exit", -
  "interface GigabitEthernet0/3", "switchport access vlan 10", "exit", -
  "interface GigabitEthernet0/4", "switchport access vlan 10", "exit", -
  "interface GigabitEthernet0/5", "switchport access vlan 20", "exit", "end"))
h1 = .VirtualLinux~new("lin1", "0200.4C49.0001", "", 20)
h2 = .VirtualLinux~new("lin2", "0200.4C49.0002", "", 10)
hw = .VirtualWindowsServer~new("WIN1", "0200.5749.0001", "", 10)
h1~setStatic("10.0.20.10", "255.255.255.0", "10.0.20.1", "203.0.113.53")
h2~setStatic("10.0.10.20", "255.255.255.0", "10.0.10.1", "203.0.113.53")
hw~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", "203.0.113.53")
router = .Router~new("R1")
r10 = router~addInterface("GigabitEthernet0/0", "0200.2222.0010", "10.0.10.1", "255.255.255.0", 10)
r20 = router~addInterface("GigabitEthernet0/2", "0200.2222.0020", "10.0.20.1", "255.255.255.0", 20)
rout = router~addInterface("GigabitEthernet0/1", "0200.2222.0002", "203.0.113.2", "255.255.255.0", 1)
router~addRoute("0.0.0.0", "0.0.0.0", "203.0.113.1", "GigabitEthernet0/1")
router~enableNat("GigabitEthernet0/0", "GigabitEthernet0/1")
router~addNatInside("GigabitEthernet0/2")
inet = .Internet~new("INTERNET")
inet~addPublicHost("www.example.test", "203.0.113.80", "hello-from-internet")
net~add(sw); net~add(h1); net~add(h2); net~add(hw); net~add(router); net~add(inet)
link1 = net~link(h1~port, sw~port(1), .NetworkConnector~fibre)
net~link(h2~port, sw~port(2), .NetworkConnector~fibre)
net~link(hw~port, sw~port(3), .NetworkConnector~fibre)
net~link(r10, sw~port(4), .NetworkConnector~fibre)
net~link(r20, sw~port(5), .NetworkConnector~fibre)
net~link(rout, inet~port, .NetworkConnector~fibre)

room = .MachineRoom~new
m1 = room~linux(h1, "Debian 12 with bash.")
m2 = room~linux(h2, "openSUSE Leap 15.6 with bash.")
mw = room~windows(hw, "Windows Server 2022 with Windows PowerShell 5.1.")
m2~world~file("/home/admin/notes.txt", "on lin2" || nl)

t = .Tally~new
/* --- 1. the Linux shell still is the SLAM shell, and now has a card */
r = m1~run("echo hi > f.txt; cat f.txt; hostname; whoami; pwd")
t~is(1, r~out, "hi" || nl || "lin1" || nl || "admin" || nl || "/home/admin" || nl); t~is(2, r~status, 0)
r = m1~run("ping -c 1 10.0.10.20")
t~is(3, r~status, 0); t~has(4, r~out, "1 received, 0% packet loss"); t~hasNot(5, r~out, "FORWARD")
r = m1~run("ping -c 1 10.0.10.20 > /dev/null && echo up || echo down"); t~is(6, r~out, "up" || nl)
r = m1~run("ping -c 1 10.0.10.99"); t~is(7, r~status, 1); t~has(8, r~out, "100% packet loss"); t~hasNot(9, r~out, "DROP")
r = m1~run("ping -c 1 nosuch.example.test"); t~is(10, r~status, 2); t~has(11, r~err, "Name or service not known")
r = m1~run("host www.example.test"); t~is(12, r~out, "www.example.test has address 203.0.113.80" || nl)
r = m1~run("host nosuch.example.test"); t~is(13, r~status, 1)
r = m1~run("curl -s http://www.example.test/index"); t~is(14, r~out, "hello-from-internet" || nl); t~is(15, r~status, 0)
r = m1~run("ip addr | grep -c 10.0.20.10"); t~is(16, r~out, "1" || nl)
r = m1~run("ss -tln | grep -c ':22 '"); t~is(17, r~out, "1" || nl)
/* --- 2. what the door does not model is still said, with 126 */
r = m1~run("ip link set eth0 down; echo next"); t~is(18, r~out, "next" || nl); t~has(19, r~err, "ip: not modelled here; nothing was done: ip link set eth0 down")
r = m1~run("traceroute 10.0.10.20"); t~is(20, r~status, 127)
r = m1~run("curl https://www.example.test/"); t~is(21, r~status, 126)
/* --- 3. ssh through the switch and the router */
r = m1~run("ssh admin@10.0.10.20 'cat notes.txt; hostname; whoami'")
t~is(22, r~out, "on lin2" || nl || "lin2" || nl || "admin" || nl); t~is(23, r~status, 0)
r = m1~run("ssh admin@10.0.10.20 'cat nosuch.txt'"); t~is(24, r~status, 1); t~has(25, r~err, "No such file or directory")
r = m1~run("ssh bob@10.0.10.20 true"); t~is(26, r~status, 255); t~has(27, r~err, "bob@10.0.10.20: Permission denied")
h2~setServiceStatus("ssh", "inactive")
r = m1~run("ssh admin@10.0.10.20 true"); t~is(28, r~status, 255); t~has(29, r~err, "port 22: Connection refused")
h2~setServiceStatus("ssh", "active")
link1~injectFault("link-down", "")
r = m1~run("ssh admin@10.0.10.20 true"); t~is(30, r~status, 255); t~hasNot(31, r~out || r~err, "on lin2")
r = m1~run("ping -c 1 10.0.10.20"); t~is(32, r~status, 1)
link1~clearFault("")
r = m1~run("ssh admin@10.0.10.20 true"); t~is(33, r~status, 0)
r = m1~run("ssh admin@10.0.10.30 true"); t~is(34, r~status, 255)     /* Windows: no ssh service on the card */
/* --- 4. a session at a prompt, with ssh into the other machine and back */
s = h1~bash("admin")
t~is(35, s~class~id, "CAGESESSION"); t~is(36, s~prompt, "admin@lin1:~$ ")
t~is(37, s~execute("cd /tmp; pwd"), "/tmp"); t~is(38, s~prompt, "admin@lin1:/tmp$ ")
x = s~execute("ssh admin@10.0.10.20"); t~is(39, s~depth, 2); t~is(40, s~prompt, "admin@lin2:~$ ")
t~is(41, s~execute("hostname; cat notes.txt"), "lin2" || nl || "on lin2")
t~is(42, s~execute("echo made-here > made.txt; ls"), "made.txt" || nl || "notes.txt")
t~has(43, s~execute("exit"), "closed."); t~is(44, s~prompt, "admin@lin1:/tmp$ ")
t~is(45, m2~world~exists("/home/admin/made.txt"), .true); t~is(46, m1~world~exists("/home/admin/made.txt"), .false)
t~is(47, h1~shellJournal~items > 4, .true)
/* --- 5. Windows: PowerShell with the network tools as a module */
r = mw~run("(Test-NetConnection 10.0.20.10 -Port 22).TcpTestSucceeded"); t~is(48, r~out, "True" || nl)
r = mw~run("$t = Test-NetConnection 10.0.20.10 -Port 23; $t.TcpTestSucceeded; $t.PingSucceeded"); t~is(49, r~out, "False" || nl || "True" || nl); t~has(50, r~err, "WARNING: TCP connect to")
r = mw~run("if ((Test-NetConnection lin-nosuch).PingSucceeded) { 'up' } else { 'down' }"); t~is(51, r~out, "down" || nl)
r = mw~run("Test-NetConnection 10.0.20.10 -Port 22"); t~has(52, r~out, "TcpTestSucceeded : True"); t~has(53, r~out, "RemotePort       : 22")
r = mw~run("(Resolve-DnsName www.example.test).IPAddress"); t~is(54, r~out, "203.0.113.80" || nl)
r = mw~run("Resolve-DnsName nosuch.example.test; 'next'"); t~is(55, r~out, "next" || nl); t~has(56, r~err, "DNS name does not exist")
r = mw~run("@(ping 10.0.20.10 | Where-Object { $_ -like '*Received = 1*' }).Count"); t~is(57, r~out, "1" || nl)
r = mw~run("ping 10.0.20.99 | Out-Null; $LASTEXITCODE"); t~is(58, r~out, "1" || nl)
r = mw~run("hostname; $env:COMPUTERNAME"); t~is(59, r~out, "WIN1" || nl || "WIN1" || nl)
r = mw~run("$x = 41"); r = mw~run("$x + 1"); t~is(60, r~out, "42" || nl)                 /* the session keeps its variables */
r = mw~run("tracert 10.0.20.10"); t~has(61, r~err, "is not modelled")
sw7 = hw~powershell("Administrator"); t~is(62, sw7~class~id, "CAGESESSION"); t~has(63, sw7~execute("ipconfig"), "10.0.10.30")
/* --- 6. the module hook, as oorexx_virtual_ad asked for it (REQ-00016345) */
mod = .ToyModule~new; mw~powershell~addModule(mod)
r = mw~run("Get-Toy -Identity anna"); t~is(64, r~out, "toy anna" || nl)
r = mw~run("(Get-Toy anna).Colour; ""$(Get-Toy bob)"""); t~is(65, r~out, "red" || nl || "CN=bob" || nl)
r = mw~run("Remove-Toy anna -WhatIf"); t~is(66, r~out, "What if: Performing the operation ""Remove"" on target ""anna""." || nl); t~is(67, mod~removed, 0)
r = mw~run("Remove-Toy anna"); t~is(68, mod~removed, 1)
r = mw~run("Get-Toy -Nosuch 1"); t~has(69, r~err, "A parameter cannot be found that matches parameter name 'Nosuch'")
r = mw~run("Get-Toy anna, bob | ForEach-Object { $_.Name }"); t~is(70, r~out, "anna" || nl || "bob" || nl)
r = mw~run("Get-ToyBox"); t~has(76, r~err, "the cmdlet Get-ToyBox is not modelled")          /* module~refuses */
r = mw~run("Get-Toy anna -Credential x"); t~has(77, r~err, "the parameter -Credential of Get-Toy is not modelled")   /* module~unmodelled */
r = mw~run("Get-Toy anna -Filter x"); t~is(78, r~out, "toy anna" || nl)
r = mw~run("Get-Toy anna, bob | Format-Table Name, Colour"); t~is(79, r~out, nl || "Name Colour" || nl || "---- ------" || nl || "anna red" || nl || "bob  red" || nl || nl)
r = mw~run("Get-Toy anna | Format-List"); t~is(80, r~out, nl || "Name   : anna" || nl || "Colour : red" || nl || nl)
r = mw~run("Test-NetConnection 10.0.20.10 -Port 22 | Select-Object RemotePort, TcpTestSucceeded | Format-List"); t~is(81, r~out, nl || "RemotePort       : 22" || nl || "TcpTestSucceeded : True" || nl || nl)
r = mw~run("ipconfig | Select-String 10.0.10.30 | Measure-Object | ForEach-Object { $_.Count }"); t~is(82, r~out, "1" || nl)
/* --- 7. a world without a card is as it was: no network, said plainly */
w = .ShellWorld~fromContext("Debian 12 with bash."); r = .ShellExec~new(w)~run("ping -c 1 host")
t~is(71, r~status, 126); t~has(72, r~err, "ping: not modelled here")
p = .WinPC~fromContext("Windows 11 with PowerShell 7.4."); r = .PsShell~new(p)~run("Test-NetConnection x")
t~has(73, r~err, "is not recognized"); t~has(74, raised(p, "Remove-Item x -WhatIf"), "-WhatIf is not modelled")   /* raised, so the decision engine hangs on */
/* --- 8. every class answers its version */
do c over .array~of(.MachineRoom, .CageMachine, .CageSession, .LinuxNet, .WinNet, .ShellWorld, .PsShell)
  t~is(75, c~module_version, "0.1-dev22")
end
exit t~report("test_machines")

/* the message of the condition a bare PsShell raises for a script */
::routine raised
  use strict arg pc, script
  signal on syntax name caught
  r = .PsShell~new(pc)~run(script)
  return ""
caught:
  return condition("O")~additional[1]~string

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
::method hasNot
  expose n fails
  use strict arg id, text, part
  n = n + 1
  if text~pos(part) = 0 then return self
  fails = fails + 1; say "FAIL" id "[" || text || "] has [" || part || "]"; return self
::method report
  expose n fails
  use strict arg name
  if fails = 0 then do; say "PASS" name || ":" n "checks"; return 0; end
  say "FAIL" name || ":" fails "of" n; return 1

/* a module in the form oorexx_virtual_ad asked for */
::class ToyModule
::attribute removed
::method init; self~removed = 0
::method cmdlets
  d = .directory~new; d["get-toy"] = "identity filter"; d["remove-toy"] = "identity"; return d
::method run
  use strict arg shell, name, b
  if name == "remove-toy" then do
    who = shell~str(shell~p(b, "identity", 1))
    if shell~has(b, "whatif") then return .array~of("What if: Performing the operation ""Remove"" on target """ || who || """.")
    self~removed = self~removed + 1; return .array~new
  end
  out = .array~new
  ids = shell~p(b, "identity", 1)
  if \ids~isA(.Array) then ids = .array~of(ids)
  do id over ids
    o = .PsObj~new("toy"); o~set("Name", shell~str(id)); o~set("Colour", "red"); out~append(o)
  end
  return out
::method refuses
  use strict arg name
  return name == "get-toybox"
::method unmodelled
  use strict arg name
  return "credential server"
::method display
  use strict arg shell, obj
  if obj~type \== "toy" then return .nil
  return "toy" obj~get("Name") || "0a"x
::method text
  use strict arg shell, obj
  if obj~type \== "toy" then return .nil
  return "CN=" || obj~get("Name")

::requires "CageMachine.cls"
::requires "NetworkDevices.cls"
