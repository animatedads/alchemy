/* test_ps_session.rex -- PowerShell sessions that stay: New-PSSession, Invoke-Command -Session, Enter-PSSession -Session,
 * Get-PSSession, Remove-PSSession.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. Needs oorexx_cisco_switch v3.6.2 (code: Muse).
 *   ADMINPC  Windows 11 (PowerShell 7.4)   10.0.10.30   the lines are typed here
 *   FILESRV  Windows Server 2022           10.0.10.40
 *   APPSRV   Windows Server 2022           10.0.10.41
 * The tables and the error texts are from general knowledge of Windows; it needs several Windows machines, so nothing was
 * compared with a run.
 */
nl = "0a"x; passed = 0; failed = 0
net = .Network~new("ROOM"); sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "vlan 10", "exit", "interface range GigabitEthernet0/1-4", "switchport access vlan 10", "exit", "end"))
ha = .VirtualWindowsServer~new("ADMINPC", "0200.5749.0001", "", 10); hb = .VirtualWindowsServer~new("FILESRV", "0200.5749.0002", "", 10); hc = .VirtualWindowsServer~new("APPSRV", "0200.5749.0003", "", 10)
ha~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", ""); hb~setStatic("10.0.10.40", "255.255.255.0", "10.0.10.1", ""); hc~setStatic("10.0.10.41", "255.255.255.0", "10.0.10.1", "")
net~add(sw); net~add(ha); net~add(hb); net~add(hc)
net~link(ha~port, sw~port(1), .NetworkConnector~fibre); net~link(hb~port, sw~port(2), .NetworkConnector~fibre); net~link(hc~port, sw~port(3), .NetworkConnector~fibre)
room = .MachineRoom~new
a = room~windows(ha, "Windows 11 with PowerShell 7.4."); b = room~windows(hb, "Windows Server 2022 with Windows PowerShell 5.1."); c = room~windows(hc, "Windows Server 2022 with Windows PowerShell 5.1.")
s = a~session; .local~s = s
head = " Id Name            Transport ComputerName    ComputerType    State         ConfigurationName     Availability" || nl || " -- ----            --------- ------------    ------------    -----         -----------------     ------------" || nl
call is 1, T("$s = New-PSSession -ComputerName 10.0.10.40"), ""
call is "2 a session, shown", T("$s"), nl || head || "  1 Runspace1       WSMan     10.0.10.40      RemoteMachine   Opened        Microsoft.PowerShell     Available" || nl
call is 3, T("Invoke-Command -Session $s { $count = 41; hostname }"), "FILESRV"
call is "4 the session keeps its variables from one block to the next", T("Invoke-Command -Session $s { $count + 1 }"), "42"
call is "5 a block without the session does not see them", T("Invoke-Command -ComputerName 10.0.10.40 { ""[$count]"" }"), "[]"
call is "5b nor does a person at that machine", b~run("""[$count]""")~out, "[]" || nl
call is 6, T("$t = New-PSSession 10.0.10.41 -Name app"), ""
call is "7 two sessions are one table", T("Get-PSSession"), nl || head || "  1 Runspace1       WSMan     10.0.10.40      RemoteMachine   Opened        Microsoft.PowerShell     Available" || nl || "  2 app             WSMan     10.0.10.41      RemoteMachine   Opened        Microsoft.PowerShell     Available" || nl
call is "8 one block in two sessions", T("Invoke-Command -Session $s, $t { hostname }"), "FILESRV" || nl || "APPSRV"
call is "9 the other session has its own variables", T("Invoke-Command -Session $t { ""[$count]"" }"), "[]"
call is "10 a session has its own directory", T("Invoke-Command -Session $s { cd C:\Windows; $PWD.Path }") T("Invoke-Command -Session $s { $PWD.Path }") b~world~cwd, "C:\Windows C:\Windows C:\Users\user"
call is "11 objects come back with the computer", T("(Invoke-Command -Session $s { Get-Service | Select-Object -First 1 }).PSComputerName"), "10.0.10.40"
call is "12 Enter-PSSession -Session: the same variables and directory", T("Enter-PSSession -Session $s") || s~prompt || T("$count"), "[10.0.10.40]: PS C:\Windows> 41"
call is 13, T("$count = 50") || T("exit") || s~prompt, "PS C:\Users\user> "
call is "14 what was typed in the session is there for the next block", T("Invoke-Command -Session $s { $count }"), "50"
call is 15, T("(Get-PSSession).Count"), "2"
call is "16 by name, through the pipeline", T("Get-PSSession -Name app | Remove-PSSession") || T("(Get-PSSession | Measure-Object).Count"), "1"
call is "17 a removed session", T("Invoke-Command -Session $t { 1 }"), "Invoke-Command: Cannot perform operation because the runspace is not in the 'Opened' state. Current state of the runspace is 'Closed'."
call is "18 the object that was held knows it", T("$t.State"), "Closed"
call is 19, T("Remove-PSSession $s") || T("Get-PSSession"), ""
call is "20 nobody there: no session", T("$u = New-PSSession 10.0.10.99")~left(73), "New-PSSession: [10.0.10.99] Connecting to remote server 10.0.10.99 failed"
call is "21 several at once", T("New-PSSession 10.0.10.40, 10.0.10.41 | Select-Object Id, Name, ComputerName, State"), nl || "Id Name      ComputerName State" || nl || "-- ----      ------------ -----" || nl || " 3 Runspace3 10.0.10.40   Opened" || nl || " 4 Runspace4 10.0.10.41   Opened" || nl
call is "22 by id", T("Invoke-Command -Session (Get-PSSession -Id 4) { hostname }"), "APPSRV"
say "files to and from a session (v0.1-dev50)"
call is 40, T("$f = Get-PSSession -Id 3; Set-Content C:\note.txt 'from adminpc'; Copy-Item C:\note.txt -Destination C:\ -ToSession $f"), ""
call is "41 the file is on the other machine", b~world~exists("C:\note.txt") T("Invoke-Command -Session $f { Get-Content C:\note.txt }"), "1 from adminpc"
call is "42 a destination without a drive is counted from the directory of the session", T("Copy-Item C:\note.txt -Destination copy.txt -ToSession $f") || b~world~exists("C:\Users\user\Documents\copy.txt") a~world~exists("C:\Users\user\Documents\copy.txt"), "1 0"
call is "42b and the directory of that machine is as it was", b~world~cwd, "C:\Users\user"
call is "43 from the session to here", T("Invoke-Command -Session $f { Set-Content C:\made.txt 'on filesrv' }; Copy-Item C:\made.txt -Destination C:\got.txt -FromSession $f; Get-Content C:\got.txt"), "on filesrv"
call is "44 a folder with -Recurse", T("New-Item -ItemType Directory C:\kit | Out-Null; Set-Content C:\kit\a.txt 'a'; Set-Content C:\kit\b.txt 'b'; Copy-Item C:\kit -Destination C:\kit -ToSession $f -Recurse") || b~world~exists("C:\kit\a.txt") b~world~exists("C:\kit\b.txt"), "1 1"
call is "45 what is not there on the other machine", T("Copy-Item C:\nothing.txt -Destination C:\x.txt -FromSession $f"), "Copy-Item: Cannot find path 'C:\nothing.txt' because it does not exist."
call is "46 a folder that is not there on the other machine", T("Copy-Item C:\note.txt -Destination C:\nofolder\x.txt -ToSession $f"), "Copy-Item: Could not find a part of the path 'C:\nofolder\x.txt'."
call is "47 both at once", T("Copy-Item C:\note.txt C:\x.txt -ToSession $f -FromSession $f"), "Copy-Item: Parameter set cannot be resolved using the specified named parameters."
call is "48 what is no session", T("Copy-Item C:\note.txt C:\x.txt -ToSession 'FILESRV'"), "Copy-Item: Cannot bind parameter 'ToSession'. Cannot convert the value to type System.Management.Automation.Runspaces.PSSession."
call is "49 a copy on this machine is as before", T("Copy-Item C:\note.txt C:\note2.txt; Get-Content C:\note2.txt"), "from adminpc"
say "the switch port of FILESRV is shut"
sw~cli(.array~of("enable", "configure terminal", "interface GigabitEthernet0/2", "shutdown", "end"))
call is "23 its session is Broken, the other is not", T("Get-PSSession | Select-Object Id, State, Availability"), nl || "Id State  Availability" || nl || "-- -----  ------------" || nl || " 3 Broken None" || nl || " 4 Opened Available" || nl
call is 24, T("Invoke-Command -Session (Get-PSSession -Id 3) { hostname }"), "Invoke-Command: Cannot perform operation because the runspace is not in the 'Opened' state. Current state of the runspace is 'Broken'."
call is "25 with try", T("try { Invoke-Command -Session (Get-PSSession -Id 3) { 1 } -ErrorAction Stop } catch { 'the session is gone' }"), "the session is gone"
call is "26 Enter-PSSession in a broken session", T("Enter-PSSession -Id 3")~left(60) "|" s~prompt, "Enter-PSSession: Cannot perform operation because the runspa | PS C:\Users\user> "
call is "50 no copy into a broken session", T("Copy-Item C:\note.txt -Destination C:\late.txt -ToSession $f") b~world~exists("C:\late.txt"), "Copy-Item: Cannot perform operation because the runspace is not in the 'Opened' state. Current state of the runspace is 'Broken'. 0"
say "said, not guessed"
call is 27, T("Disconnect-PSSession -Id 4"), "virtual PowerShell: the cmdlet Disconnect-PSSession is not modelled"
call is 28, T("New-PSSession"), "virtual PowerShell: New-PSSession without -ComputerName (a session to this machine) is not modelled"
call is 29, T("New-PSSession 10.0.10.41 -Credential admin"), "virtual PowerShell: New-PSSession -Credential (passwords are not modelled) is not modelled"
call is "30 what is no session", T("Invoke-Command -Session 'x' { 1 }"), "Invoke-Command: Cannot bind parameter 'Session'. Cannot convert the value to type System.Management.Automation.Runspaces.PSSession."
call is "version", .CageMachine~module_version, "0.1-dev50"
say passed "passed," failed "failed"
exit failed > 0
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2)~changeStr("0a"x, "|"); say "   not:" arg(3)~changeStr("0a"x, "|"); return
::routine T
  return .local~s~execute(arg(1))
::requires "CageMachine.cls"
::requires "NetworkDevices.cls"
