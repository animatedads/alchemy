/* test_programs_everywhere.rex -- v0.1-dev27: a standard processor for all Windows machines, what is piped to a program, files of
 * a real folder put into a machine, a program of another system on a Linux and an Apple machine, the name that was typed for
 * the remoting gate, and a remote session of lines that loses its machine.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. Needs oorexx_cisco_switch v3.6.2 (code: Muse).
 *   ADMINPC  Windows 11 (PowerShell 7.4)   10.0.10.30   the lines are typed here
 *   FILESRV  Windows Server 2022           10.0.10.40
 *   WEB      Debian 12                     10.0.10.41
 *   MAC      macOS 15                      10.0.10.42
 * The words of bash and zsh for a program of another system are those of the real shells. The warnings of a lost session are
 * from general knowledge of PowerShell; nothing was compared with a run.
 */
nl = "0a"x; passed = 0; failed = 0
net = .Network~new("ROOM"); sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "vlan 10", "exit", "interface range GigabitEthernet0/1-4", "switchport access vlan 10", "exit", "end"))
ha = .VirtualWindowsServer~new("ADMINPC", "0200.5749.0001", "", 10); hb = .VirtualWindowsServer~new("FILESRV", "0200.5749.0002", "", 10)
hc = .VirtualLinux~new("WEB", "0200.5749.0003", "", 10); hd = .VirtualLinux~new("MAC", "0200.5749.0004", "", 10)
ha~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", ""); hb~setStatic("10.0.10.40", "255.255.255.0", "10.0.10.1", "")
hc~setStatic("10.0.10.41", "255.255.255.0", "10.0.10.1", ""); hd~setStatic("10.0.10.42", "255.255.255.0", "10.0.10.1", "")
net~add(sw); net~add(ha); net~add(hb); net~add(hc); net~add(hd)
net~link(ha~port, sw~port(1), .NetworkConnector~fibre); net~link(hb~port, sw~port(2), .NetworkConnector~fibre)
net~link(hc~port, sw~port(3), .NetworkConnector~fibre); net~link(hd~port, sw~port(4), .NetworkConnector~fibre)
room = .MachineRoom~new
a = room~windows(ha, "Windows 11 with PowerShell 7.4."); b = room~windows(hb, "Windows Server 2022 with Windows PowerShell 5.1.")
web = room~linux(hc, "Debian 12 with bash."); mac = room~mac(hd, "macOS 15 with zsh.")
s = a~session; .local~s = s

say "files of a real folder"
real = SysTempFileName("/tmp/sc27_????"); call SysMkDir real; call SysMkDir real || "/sub"
call put real || "/app.exe", pe(); call put real || "/sub/notes.txt", "a note" || nl; call put real || "/hello.sh", "#!/bin/sh" || nl || "echo hello $1" || nl
call is 1, a~loadFolder("C:\tools", real), 3
call is "2 they are there, the folder in the folder too", T("(Get-ChildItem C:\tools -Recurse -File).Name -join ' '"), "app.exe hello.sh notes.txt"
call is "3 byte for byte", a~world~node("C:\tools\app.exe")["data"] == pe(), .true
call is 4, T("Get-Content C:\tools\sub\notes.txt"), "a note"
call is "5 a folder that is not there", a~loadFolder("C:\x", real || "/nothere"), -1
call is 6, web~loadFolder("/opt/tools", real), 3
call is "7 on a Linux machine they may be executed", web~run("/opt/tools/hello.sh there")~out, "hello there" || nl

say "a standard processor for every Windows machine"
call is 8, .WinProgramDoor~standard == .WinProgramDoor, .true
call is "9 without one", T("C:\tools\app.exe")~abbrev("virtual PowerShell: running C:\tools\app.exe: it is a program for a processor (PE x64, .NET), and no processor is plugged"), .true
.WinProgramDoor~standard = .TestProcessor
call is "10 with one: the machine was not touched", T("C:\tools\app.exe one two"), "ran C:\tools\app.exe [one|two] with no input"
call is "11 the other Windows machine has it too", b~loadFolder("C:\tools", real) b~run("C:\tools\app.exe x")~out, "3 ran C:\tools\app.exe [x] with no input" || nl
call is "12 a door of the machine's own comes first", own(a), "its own"
call is "13 the standard is a program door", bad(), "WinProgramDoor: the standard is WinProgramDoor or a subclass of it"

say "what is piped to a program"
call is 14, T("'one', 'two', 3 | C:\tools\app.exe"), "ran C:\tools\app.exe [] with input one|two|3"
call is 15, T("Get-Content C:\tools\sub\notes.txt | C:\tools\app.exe -v"), "ran C:\tools\app.exe [-v] with input a note"
call is "16 the next program does not see it", T("C:\tools\app.exe"), "ran C:\tools\app.exe [] with no input"
call is "17 and a program in a remote block", T("Invoke-Command 10.0.10.40 { 'far' | C:\tools\app.exe }"), "ran C:\tools\app.exe [] with input far"
.WinProgramDoor~standard = .WinProgramDoor

say "a program of another system on a Linux and an Apple machine"
call is 18, show(web~run("/opt/tools/app.exe")), "bash: /opt/tools/app.exe: cannot execute binary file: Exec format error [126]"
call is 19, mac~loadFolder("/Users/Shared/tools", real) show(mac~run("/Users/Shared/tools/app.exe")), "3 zsh: exec format error: /Users/Shared/tools/app.exe [126]"
web~world~file("/opt/tools/elf", "7F454C46"x || copies("00"x, 60), "0755"); mac~world~file("/Users/Shared/tools/elf", "7F454C46"x || copies("00"x, 60), "0755")
call is "20 a program of Linux on the Mac", show(mac~run("/Users/Shared/tools/elf")), "zsh: exec format error: /Users/Shared/tools/elf [126]"
call is "21 a program of Linux on Linux needs a processor", show(web~run("/opt/tools/elf")), "bash: /opt/tools/elf: a program for a processor (elf), and no processor is plugged into this machine; nothing was done [126]"
call is "22 a command by its whole path", show(web~run("/bin/ls /opt/tools/sub")) "/" show(mac~run("/bin/ls /Users/Shared/tools/sub")), "notes.txt [0] / notes.txt [0]"
call is "23 a file without the right to execute", show(web~run("chmod 644 /opt/tools/hello.sh; /opt/tools/hello.sh")), "bash: /opt/tools/hello.sh: Permission denied [126]"

say "the remoting gate learns the name that was typed"
gate = .NameGate~new; b~remotingGate = gate
call is 24, T("Invoke-Command -ComputerName 10.0.10.40 { hostname }") "/" gate~last, "FILESRV / 10.0.10.40"
gate~banned = "10.0.10.40"
call is "25 the gate can refuse by it", T("Invoke-Command -ComputerName 10.0.10.40 { hostname }")~abbrev("Invoke-Command: [10.0.10.40] Connecting to remote server 10.0.10.40 failed with the following error message : Not by that name."), .true
gate~banned = ""; gate~last = ""
call is 27, T("$p = New-PSSession 10.0.10.40; $p.State") "/" gate~last, "Opened / 10.0.10.40"
b~remotingGate = .OldGate~new
call is "28 a gate of the old kind is asked as before", T("Invoke-Command -ComputerName 10.0.10.40 { hostname }"), "FILESRV"
b~remotingGate = .nil

say "a remote session of lines that loses its machine"
call is 29, T("Enter-PSSession 10.0.10.40") s~prompt, " [10.0.10.40]: PS C:\Users\user\Documents> "
call is 30, T("hostname"), "FILESRV"
sw~cli(.array~of("enable", "configure terminal", "interface GigabitEthernet0/2", "shutdown", "end"))
lost = T("hostname")
call is "31 the next line is not run", lost~abbrev("WARNING: The network connection to 10.0.10.40 has been interrupted. Attempting to reconnect for up to 4 minutes...") lost~right(30), "1 The line was not run: hostname"
call is "32 the prompt is the machine's own again", s~prompt "/" T("hostname"), "PS C:\Users\user>  / ADMINPC"
call is "33 nobody is left at the other machine", b~remoteGuest == .nil, .true
sw~cli(.array~of("enable", "configure terminal", "interface GigabitEthernet0/2", "no shutdown", "end"))
call is 34, T("Enter-PSSession -Session $p") s~prompt, " [10.0.10.40]: PS C:\Users\user\Documents> "
sw~cli(.array~of("enable", "configure terminal", "interface GigabitEthernet0/2", "shutdown", "end"))
call is "35 a session that was kept is Broken after it", T("dir")~abbrev("WARNING: The network connection to") T("$p.State"), "1 Broken"
sw~cli(.array~of("enable", "configure terminal", "interface GigabitEthernet0/2", "no shutdown", "end"))
call is "36 leaving is not a line for the other machine", T("Enter-PSSession 10.0.10.40") T("exit") s~prompt, "  PS C:\Users\user> "
say "values of this shell in a block that runs at another machine: $using: (v0.1-dev29)"
call is 37, T("$folder = 'C:\tools'; $n = 2; Invoke-Command 10.0.10.40 { ""$(hostname) $using:folder $($using:n + 1)"" }"), "FILESRV C:\tools 3"
call is "38 without it the other machine does not know the variable", T("Invoke-Command 10.0.10.40 { ""[$folder]"" }"), "[]"
call is 39, T("$q = New-PSSession 10.0.10.40; Invoke-Command -Session $q { (Get-ChildItem $using:folder -File).Count }"), "2"
call is "40 at the machine itself there is nothing remote", T("Invoke-Command localhost { $using:folder }")~abbrev("A Using variable cannot be retrieved."), .true
call SysFileDelete real || "/app.exe"; call SysFileDelete real || "/sub/notes.txt"; call SysFileDelete real || "/hello.sh"; call SysRmDir real || "/sub"; call SysRmDir real
say passed "passed," failed "failed"
if failed > 0 then exit 1
exit 0

is: procedure expose passed failed
  use arg n, got, want
  if got == want then passed = passed + 1
  else do; failed = failed + 1; say "FAILED" n; say "   got:" got; say "   not:" want; end
  return
T: return .local~s~execute(arg(1))
show: procedure
  use arg r
  return (r~out || r~err)~strip("T", "0a"x) "[" || r~status || "]"
put: procedure
  use arg f, data
  o = .stream~new(f); o~open("write replace"); o~charOut(data); o~close; return
own: procedure
  use arg m
  m~world~programs = .OwnDoor~new; got = .local~s~execute("C:\tools\app.exe"); m~world~programs = .nil; return got
bad: signal on syntax name wrong
  .WinProgramDoor~standard = .OldGate; return "taken"
  wrong: return condition("O")["ADDITIONAL"][1]

::routine pe
  at = 128
  s = "MZ" || copies("00"x, 58) || d2c(at, 4)~reverse || copies("00"x, at - 64)
  coff = "PE" || "0000"x || x2c("8664")~reverse || copies("00"x, 14) || d2c(240, 2)~reverse || d2c(2, 2)~reverse
  opt = x2c("020B")~reverse || copies("00"x, 66) || d2c(3, 2)~reverse || copies("00"x, 112 - 70)
  return s || coff || opt || copies("00"x, 14 * 8) || d2c(8192, 4)~reverse || d2c(72, 4)~reverse || copies("00"x, 8)

::class TestProcessor subclass WinProgramDoor
::method binary
  use strict arg shell, path, node, words, info
  shell~exitOf(0); in = "no input"; if shell~stdin \== .nil then in = "input" shell~stdin~makeString("L", "|")
  return .array~of("ran" path "[" || words~makeString("L", "|") || "] with" in)
::class OwnDoor subclass WinProgramDoor
::method binary; use strict arg shell, path, node, words, info; shell~exitOf(0); return .array~of("its own")
::class NameGate
::attribute last
::attribute banned
::method init; self~last = ""; self~banned = ""
::method mayRemoteAs
  use strict arg from, to, typed
  self~last = typed
  if typed == self~banned then return "Not by that name."
  return ""
::method mayRemote; use strict arg from, to; return "asked without the name"
::class OldGate
::method mayRemote; use strict arg from, to; return ""
::requires "CageMachine.cls"
