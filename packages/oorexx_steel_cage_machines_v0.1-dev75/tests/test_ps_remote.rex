/* test_ps_remote.rex -- PowerShell remoting between Windows machines of a room: Invoke-Command -ComputerName, Enter-PSSession.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. Needs oorexx_cisco_switch v3.6.2 (code: Muse).
 *   ADMINPC  Windows 11           10.0.10.30   the lines are typed here
 *   FILESRV  Windows Server 2022  10.0.10.40
 *   web      Debian 12            10.0.10.50   no WinRM
 *   DC9      a Windows box that is NOT a machine of the room (as a domain controller of another package): 10.0.10.60, with a remote seat
 * The remoting goes over the virtual switch to port 5985 of the other card. The texts of errors are from general knowledge of
 * Windows; none of this could be compared with a run, because it needs two Windows machines.
 */
nl = "0a"x; passed = 0; failed = 0
net = .Network~new("ROOM"); sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "hostname SW1", "vlan 10", "exit", "interface range GigabitEthernet0/1-4", "switchport access vlan 10", "exit", "end"))
ha = .VirtualWindowsServer~new("ADMINPC", "0200.5749.0001", "", 10); hb = .VirtualWindowsServer~new("FILESRV", "0200.5749.0002", "", 10); hl = .VirtualLinux~new("web", "0200.4C49.0003", "", 10)
ha~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", ""); hb~setStatic("10.0.10.40", "255.255.255.0", "10.0.10.1", ""); hl~setStatic("10.0.10.50", "255.255.255.0", "10.0.10.1", "")
hd = .VirtualWindowsServer~new("DC9", "0200.5749.0009", "", 10); hd~setStatic("10.0.10.60", "255.255.255.0", "10.0.10.1", "")
net~add(sw); net~add(ha); net~add(hb); net~add(hl); net~add(hd); net~link(hd~port, sw~port(4), .NetworkConnector~fibre)
net~link(ha~port, sw~port(1), .NetworkConnector~fibre); linkB = net~link(hb~port, sw~port(2), .NetworkConnector~fibre); net~link(hl~port, sw~port(3), .NetworkConnector~fibre)
room = .MachineRoom~new
a = room~windows(ha, "Windows 11 with PowerShell 7.4."); b = room~windows(hb, "Windows Server 2022 with Windows PowerShell 5.1."); l = room~linux(hl, "Debian 12 with bash.")
b~world~service("Spooler", "Print Spooler", "Stopped")
s = a~session; .local~s = s
refusal = "failed with the following error message : WinRM cannot complete the operation. Verify that the specified computer name is valid, that the computer is accessible over the network, and that a firewall exception for the WinRM service is enabled and allows access from this computer."
say "Invoke-Command"
call is 1, T("Invoke-Command -ComputerName 10.0.10.40 -ScriptBlock { hostname }"), "FILESRV"
call is 2, T("Invoke-Command 10.0.10.40 { (Get-Service Spooler).Status }"), "Stopped"
call is "3 objects come back, and the shell here shows them", T("Invoke-Command -ComputerName 10.0.10.40 { Get-Service Spooler }"), nl || "Status   Name               DisplayName" || nl || "------   ----               -----------" || nl || "Stopped  Spooler            Print Spooler" || nl
call is "4 and can be used here", T("(Invoke-Command -ComputerName 10.0.10.40 { Get-Service Spooler }).PSComputerName"), "10.0.10.40"
call is "5 a variable of this side is not known on the other side", T("$x = 5; Invoke-Command -ComputerName 10.0.10.40 { ""x is [$x]"" }"), "x is []"
call is "6 -ArgumentList is", T("Invoke-Command -ComputerName 10.0.10.40 { ""got $($args[0]) and $($args[1])"" } -ArgumentList 7, 'b'"), "got 7 and b"
call is "7 a file is written on the other machine, not here", T("Invoke-Command -ComputerName 10.0.10.40 { Set-Content C:\made.txt 'from adminpc' }; Test-Path C:\made.txt"), "False"
call is "7b", b~world~exists("C:\made.txt") a~world~exists("C:\made.txt"), "1 0"
call is "8 the block starts in the Documents folder there", T("Invoke-Command -ComputerName 10.0.10.40 { Get-Content C:\made.txt; $PWD.Path }"), "from adminpc" || nl || "C:\Users\user\Documents"
call is "8b and the other machine's own directory is as it was", b~world~cwd, "C:\Users\user"
call is "9 an error there is reported here", T("Invoke-Command -ComputerName 10.0.10.40 { Get-Service Nope }"), "Get-Service: Cannot find any service with service name 'Nope'."
call is "10 a throw there ends the block, and the script here goes on", T("Invoke-Command -ComputerName 10.0.10.40 { throw 'bad day' }; 'goes on'"), "goes on" || nl || "bad day"
call is "11 nobody at the address", T("Invoke-Command -ComputerName 10.0.10.99 { hostname }"), "Invoke-Command: [10.0.10.99] Connecting to remote server 10.0.10.99" refusal
call is "12 a Linux machine has no WinRM", T("Invoke-Command -ComputerName 10.0.10.50 { hostname }"), "Invoke-Command: [10.0.10.50] Connecting to remote server 10.0.10.50" refusal
call is "13 with try and -ErrorAction Stop", T("try { Invoke-Command -ComputerName 10.0.10.99 { 1 } -ErrorAction Stop } catch { 'no such machine' }"), "no such machine"
call is "14 without a computer the block runs here", T("Invoke-Command { hostname }"), "ADMINPC"
call is "15 localhost is this machine", T("Invoke-Command -ComputerName localhost { hostname }"), "ADMINPC"
call is "16 two computers", T("Invoke-Command -ComputerName 10.0.10.40, localhost { hostname }"), "FILESRV" || nl || "ADMINPC"
call is "17 -Credential is not modelled", T("Invoke-Command -ComputerName 10.0.10.40 { 1 } -Credential admin"), "virtual PowerShell: Invoke-Command -Credential (passwords are not modelled) is not modelled"
call is "18 what is not modelled there is said here", T("Invoke-Command -ComputerName 10.0.10.40 { Get-ChildItem HKLM:\Software -Recurse }"), "virtual PowerShell: Get-ChildItem -recurse in the registry is not modelled"
say "Enter-PSSession"
call is 20, s~prompt, "PS C:\Users\user> "
call is 21, T("Enter-PSSession -ComputerName 10.0.10.40"), ""
call is "22 the prompt names the computer as it was typed", s~prompt, "[10.0.10.40]: PS C:\Users\user\Documents> "
call is 23, T("hostname"), "FILESRV"
call is "24 work there", T("Start-Service Spooler; (Get-Service Spooler).Status"), "Running"
call is "24b", b~world~services["spooler"]~isNil, .false
call is 25, T("exit"), ""
call is "26 back", s~prompt T("hostname"), "PS C:\Users\user>  ADMINPC"
call is "27 the service there stays started", T("Invoke-Command 10.0.10.40 { (Get-Service Spooler).Status }"), "Running"
call is 28, T("Enter-PSSession 10.0.10.40") || s~prompt, "[10.0.10.40]: PS C:\Users\user\Documents> "
call is "29 Exit-PSSession", T("Exit-PSSession") || s~prompt, "PS C:\Users\user> "
call is "30 Exit-PSSession at a prompt that is not remote does nothing", T("Exit-PSSession") || s~prompt, "PS C:\Users\user> "
call is "31 nobody there", T("Enter-PSSession 10.0.10.99") || "|" || s~prompt, "Enter-PSSession: [10.0.10.99] Connecting to remote server 10.0.10.99" refusal || "|PS C:\Users\user> "
call is "32 to itself is not modelled", T("Enter-PSSession localhost"), "virtual PowerShell: Enter-PSSession to the machine itself is not modelled"
say "the remoting door: a gate on a machine (v0.1-dev20)"
gate = .TestGate~new; b~remotingGate = gate
call is 40, T("Invoke-Command -ComputerName 10.0.10.40 { hostname }"), "Invoke-Command: [10.0.10.40] Connecting to remote server 10.0.10.40 failed with the following error message : Access is denied."
call is "41 the gate was asked with both machines", gate~asked, "ADMINPC FILESRV"
call is 42, T("Enter-PSSession 10.0.10.40") || "|" || s~prompt, "Enter-PSSession: [10.0.10.40] Connecting to remote server 10.0.10.40 failed with the following error message : Access is denied.|PS C:\Users\user> "
gate~open = .true
call is "43 the gate lets in", T("Invoke-Command -ComputerName 10.0.10.40 { hostname }"), "FILESRV"
call is "43b the gate was told of the arrival and of the departure, and saw who was the guest while the block ran", gate~log, "arrive ADMINPC>FILESRV | depart ADMINPC>FILESRV"
gate~log = ""; ignore = T("Enter-PSSession 10.0.10.40")
call is "43c a session: arrival at Enter-PSSession", gate~log b~remoteGuest~host~name, "arrive ADMINPC>FILESRV ADMINPC"
ignore = T("exit")
call is "43d and departure at exit", gate~log b~remoteGuest~isNil, "arrive ADMINPC>FILESRV | depart ADMINPC>FILESRV 1"
gate~log = ""
call is "43e a refusal in the block passes through, and the guest has left", T("Invoke-Command -ComputerName 10.0.10.40 { Get-ChildItem HKLM:\Software -Recurse }") "/" gate~log, "virtual PowerShell: Get-ChildItem -recurse in the registry is not modelled / arrive ADMINPC>FILESRV | depart ADMINPC>FILESRV"
b~remotingGate = .nil
say "the remoting door: a box that is not a machine of the room"
call is "44 without a seat: it answers on 5985, and the shell says what is missing", T("Invoke-Command -ComputerName 10.0.10.60 { hostname }"), "virtual PowerShell: Invoke-Command to 10.0.10.60: the machine at 10.0.10.60 answers on port 5985, but it is not a machine of this room and has no remote seat in it is not modelled"
seat = .TestSeat~new(hd); room~addRemoteSeat(seat)
call is "45 with a seat the block runs there", T("Invoke-Command -ComputerName 10.0.10.60 { $env:COMPUTERNAME }"), "DC9"
call is "46 objects come back from the seat", T("(Invoke-Command -ComputerName 10.0.10.60 { Get-Service NTDS }).Status"), "Running"
call is "46b", T("(Invoke-Command -ComputerName 10.0.10.60 { Get-Service NTDS }).PSComputerName"), "10.0.10.60"
call is "47 a session at the seat", T("Enter-PSSession 10.0.10.60") || s~prompt, "[10.0.10.60]: PS C:\Windows\system32> "
call is 48, T("$env:COMPUTERNAME"), "DC9"
call is "48b the seat saw who typed the line", seat~last, "ADMINPC $env:COMPUTERNAME"
call is "48c what the seat does not model is said at the prompt", T("hostname"), "virtual PowerShell: the program hostname is not modelled"
call is 49, T("Exit-PSSession") || s~prompt T("hostname"), "PS C:\Users\user>  ADMINPC"
seat~words = "Access is denied."
call is "50 the seat refuses", T("Invoke-Command -ComputerName 10.0.10.60 { 1 }"), "Invoke-Command: [10.0.10.60] Connecting to remote server 10.0.10.60 failed with the following error message : Access is denied."
signal on syntax name refused; room~addRemoteSeat(.object~new); call is "51 a seat must answer the five questions", "taken", "refused"; signal after51
refused: call is "51 a seat must answer the five questions", condition("O")~additional[1], "MachineRoom: a remote seat must answer host"
after51:
say "the other direction: the box that is not a machine of the room has the remoting cmdlets as a module (v0.1-dev24)"
seat~words = ""; seat~room = room; seat~teach
call is "52 from the box to a machine of the room", seat~type("Invoke-Command -ComputerName 10.0.10.40 { hostname }"), "FILESRV" || nl
call is "53 objects come back to the box", seat~type("(Invoke-Command -ComputerName 10.0.10.40 { Get-Service Spooler }).Status"), "Running" || nl
call is "54 a session from the box keeps its variables", seat~type("$s = New-PSSession 10.0.10.40; Invoke-Command -Session $s { $k = 6 }; Invoke-Command -Session $s { $k * 7 }; Remove-PSSession $s"), "42" || nl
call is "55 nobody there", seat~type("Invoke-Command -ComputerName 10.0.10.99 { 1 }")~left(60), "Invoke-Command: [10.0.10.99] Connecting to remote server 10."
call is "56 the box has no session of lines, so Enter-PSSession says so", seat~type("Enter-PSSession 10.0.10.40"), "virtual PowerShell: Enter-PSSession at a box that has no session of lines is not modelled."
call is "57 the gate of the target sees the box", gateSeen(b, seat), "DC9 FILESRV"
signal on syntax name noOwner; x = .PsRemoting~new(.object~new); call is "58 an owner must answer host and room", "taken", "refused"; signal after58
noOwner: call is "58 an owner must answer host and room", condition("O")~additional[1], "PsRemoting: the owner must answer host"
after58:
say "the switch port of FILESRV is shut"
sw~cli(.array~of("enable", "configure terminal", "interface GigabitEthernet0/2", "shutdown", "end"))
call is 33, T("Invoke-Command -ComputerName 10.0.10.40 { hostname }"), "Invoke-Command: [10.0.10.40] Connecting to remote server 10.0.10.40" refusal
say "said, not guessed"
call is 34, T("Get-EventLog System"), "virtual PowerShell: the cmdlet Get-EventLog is not modelled"
call is "35 ssh from Linux to a Windows machine: no ssh server there", l~run("ssh user@10.0.10.30 hostname")~err, "ssh: connect to host 10.0.10.30 port 22: Connection refused" || nl
call is "version", .CageMachine~module_version, "0.1-dev75"
say passed "passed," failed "failed"
exit failed > 0
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2)~changeStr("0a"x, "|"); say "   not:" arg(3)~changeStr("0a"x, "|"); return
/* a gate, as a virtual Active Directory would set one on a machine of a domain */
::class TestGate
::attribute open
::attribute asked
::attribute log
::method init; self~open = .false; self~asked = ""; self~log = ""
::method arrive; use strict arg from, to; self~note("arrive" from~host~name || ">" || to~host~name)
::method depart; use strict arg from, to; self~note("depart" from~host~name || ">" || to~host~name)
::method note; use strict arg x; if self~log == "" then self~log = x; else self~log = self~log "|" x
::method mayRemote
  use strict arg from, to
  self~asked = from~host~name to~host~name
  if self~open then return ""
  return "Access is denied."

/* a seat, as a domain controller that is not a CageMachine would register one */
::class TestSeat
::attribute host
::attribute words
::attribute last
::attribute room
::method teach                 /* the remoting cmdlets for this box: it is the owner, with host and room */
  expose shell
  shell~addModule(.PsRemoting~new(self))
::method type                  /* a line typed at the box itself */
  expose shell
  use strict arg line
  signal on syntax name said
  r = shell~run(line); return r~out || r~err
  said: return condition("O")~message
::method init
  expose pc shell
  use strict arg host
  self~host = host; self~words = ""; self~last = ""
  pc = .WinPC~fromContext("Windows Server 2022 with Windows PowerShell 5.1."); pc~env["COMPUTERNAME"] = "DC9"
  pc~service("NTDS", "Active Directory Domain Services", "Running")
  if \pc~isDir("C:\Windows\system32") then pc~mkdir("C:\Windows\system32")
  pc~cwd = "C:\Windows\system32"
  shell = .PsShell~new(pc); shell~keep = .true
::method remoteMay; use strict arg from; return self~words
::method remoteBlock; expose shell; use strict arg from, stmts, args; return shell~runBlock(stmts, args)
::method remoteLine
  expose shell
  use strict arg from, line
  self~last = from~host~name line
  r = shell~run(line); return r~out || r~err
::method remoteCwd; expose pc; return pc~cwd

::routine gateSeen
  use strict arg target, seat
  g = .TestGate~new; g~open = .true; target~remotingGate = g
  ignore = seat~type("Invoke-Command -ComputerName 10.0.10.40 { 1 }")
  target~remotingGate = .nil
  return g~asked

::routine T
  return .local~s~execute(arg(1))
::requires "CageMachine.cls"
::requires "NetworkDevices.cls"
