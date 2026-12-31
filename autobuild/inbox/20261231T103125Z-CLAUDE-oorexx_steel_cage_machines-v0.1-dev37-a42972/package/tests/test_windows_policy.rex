/* test_windows_policy.rex -- three things on a Windows machine that the virtual Active Directory asked for (REQ-00016597):
 * a disabled service is not started, the table of Get-Service, and a registry that the ItemProperty cmdlets read and write.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. Needs this package only.
 * No Windows was beside this test: PowerShell 7 on Linux has no Get-Service and no registry, so these texts are from
 * general knowledge and not from a comparison, unlike tests/test_ps_format.rex.
 */
nl = "0a"x; t = .Tally~new
pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4.")
pc~service("Spooler", "Print Spooler", "Stopped"); pc~service("W32Time", "Windows Time", "Running"); pc~service("WinDefend", "Microsoft Defender Antivirus Service With A Very Long Name", "Running")
sh = .PsShell~new(pc); .local~sh = sh
say "services"
r = sh~run("Get-Service Spooler, W32Time"); t~is(1, r~out, nl || "Status   Name               DisplayName" || nl || "------   ----               -----------" || nl || "Stopped  Spooler            Print Spooler" || nl || "Running  W32Time            Windows Time" || nl || nl)
r = sh~run("Get-Service WinDefend"); t~has(2, r~out, "Running  WinDefend          Microsoft Defender Antivirus Service " || "e280a6"x || nl)
r = sh~run("Get-Service | Where-Object Status -eq Running | Select-Object -ExpandProperty Name"); t~is(3, r~out, "W32Time" || nl || "WinDefend" || nl)
r = sh~run("Set-Service Spooler -StartupType Disabled; Start-Service Spooler; (Get-Service Spooler).Status")
t~is(4, r~out, "Stopped" || nl); t~is(5, r~err, "Start-Service: Service 'Print Spooler (Spooler)' cannot be started due to the following error: Cannot start service 'Spooler' on computer '.'." || nl)
r = sh~run("Restart-Service Spooler -ErrorAction SilentlyContinue; (Get-Service Spooler).Status"); t~is(6, r~out || r~err, "Stopped" || nl)
r = sh~run("Stop-Service W32Time; (Get-Service W32Time).Status"); t~is(7, r~out, "Stopped" || nl)        /* a disabled service is not the rule for the others */
r = sh~run("Set-Service Spooler -StartupType Manual; Start-Service Spooler; (Get-Service Spooler).Status; (Get-Service Spooler).StartType"); t~is(8, r~out, "Running" || nl || "Manual" || nl)
r = sh~run("Set-Service Nope -StartupType Manual"); t~has(9, r~err, "Service Nope was not found")
t~is(10, raised("Set-Service Spooler -StartupType Boot"), "virtual PowerShell: Set-Service -StartupType Boot is not modelled.")
say "the registry"
pc~registry["HKLM\Software\Policies\Contoso\Desktop\Wallpaper"] = .array~of("String", "C:\corp.jpg")       /* as a policy of the virtual AD writes it */
pc~registry["HKLM\Software\Policies\Contoso\Desktop\LockMinutes"] = .array~of("DWord", 10)
r = sh~run("Test-Path HKLM:\Software\Policies\Contoso\Desktop; Test-Path HKLM:\Software\Nope; Test-Path HKCU:\Software; Test-Path hklm:\software\policies\contoso"); t~is(11, r~out, "True" || nl || "False" || nl || "True" || nl || "True" || nl)
r = sh~run("Get-ItemProperty HKLM:\Software\Policies\Contoso\Desktop")
t~is(12, r~out, nl || "LockMinutes  : 10" || nl || "Wallpaper    : C:\corp.jpg" || nl || "PSPath       : Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE\Software\Policies\Contoso\Desktop" || nl || -
  "PSParentPath : Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE\Software\Policies\Contoso" || nl || "PSChildName  : Desktop" || nl || "PSDrive      : HKLM" || nl || "PSProvider   : Microsoft.PowerShell.Core\Registry" || nl || nl)
r = sh~run("(Get-ItemProperty HKLM:\Software\Policies\Contoso\Desktop).Wallpaper; Get-ItemPropertyValue HKLM:\Software\Policies\Contoso\Desktop -Name lockminutes; (Get-ItemPropertyValue HKLM:\Software\Policies\Contoso\Desktop LockMinutes) * 60"); t~is(13, r~out, "C:\corp.jpg" || nl || "10" || nl || "600" || nl)
r = sh~run("Get-ItemPropertyValue HKLM:\Software\Policies\Contoso\Desktop -Name Nope"); t~is(14, r~err, "Get-ItemPropertyValue: Property Nope does not exist at path HKEY_LOCAL_MACHINE\Software\Policies\Contoso\Desktop." || nl)
r = sh~run("Get-ItemProperty HKLM:\Software\Nope"); t~is(15, r~err, "Get-ItemProperty: Cannot find path 'HKLM:\Software\Nope' because it does not exist." || nl)
r = sh~run("New-Item HKCU:\Software\Mine; Set-ItemProperty HKCU:\Software\Mine -Name Colour -Value blue; New-ItemProperty -Path HKCU:\Software\Mine -Name Count -Value 3 -PropertyType DWord; Get-ItemPropertyValue HKCU:\Software\Mine Count; Get-ItemPropertyValue HKCU:\Software\Mine Colour")
t~is(16, r~out || r~err, "3" || nl || "blue" || nl); t~is(17, pc~registry["HKCU\Software\Mine\Count"][1] pc~registry["HKCU\Software\Mine\Count"][2], "DWord 3")
r = sh~run("New-ItemProperty -Path HKCU:\Software\Mine -Name Count -Value 4"); t~is(18, r~err, "New-ItemProperty: The property already exists." || nl)
r = sh~run("Set-ItemProperty HKCU:\Software\Mine -Name Count -Value 5; Get-ItemPropertyValue HKCU:\Software\Mine Count; Set-ItemProperty HKCU:\Software\Mine -Name Count -Value many"); t~is(19, r~out, "5" || nl); t~has(20, r~err, "The parameter is incorrect.")
r = sh~run("Get-ItemProperty HKCU:\Software\Mine | Format-List Colour, Count"); t~is(21, r~out, nl || "Colour : blue" || nl || "Count  : 5" || nl || nl)
r = sh~run("Set-ItemProperty HKCU:\Software\Nope -Name a -Value b"); t~has(22, r~err, "Cannot find path 'HKCU:\Software\Nope'")
r = sh~run("New-Item HKCU:\Software\A\B\C"); t~has(23, r~err, "Cannot find path 'HKCU:\Software\A\B'"); r = sh~run("New-Item HKCU:\Software\A\B\C -Force; Test-Path HKCU:\Software\A\B"); t~is(24, r~out, "True" || nl)
t~is(25, raised("Get-ChildItem HKLM:\Software -Recurse"), "virtual PowerShell: Get-ChildItem -recurse in the registry is not modelled.")      /* from v0.1-dev18 Get-ChildItem lists keys; see test_ps_registry.rex */
t~is(26, raised("Copy-Item HKCU:\Software\Mine HKCU:\Software\Yours"), "virtual PowerShell: the registry in Copy-Item is not modelled.")
t~is(27, raised("Set-ItemProperty HKCU:\Software\Mine -Name B -Value 1 -Type Binary"), "virtual PowerShell: the registry type Binary is not modelled.")
say "a copy of the machine has its own registry, and the snapshot tells them apart"
c = pc~copy; c~registry["HKCU\Software\Mine\Colour"][2] = "red"
t~is(28, pc~registry["HKCU\Software\Mine\Colour"][2], "blue"); t~is(29, c~snapshot == pc~snapshot, .false); t~is(30, pc~copy~snapshot == pc~snapshot, .true)
r = sh~run("Test-Path C:\Windows; New-Item C:\Users\user\note.txt -Value hi | Out-Null; Get-Content C:\Users\user\note.txt"); t~is(31, r~out, "True" || nl || "hi" || nl)       /* files are as they were */
exit t~report("test_windows_policy")

::routine raised
  signal on syntax name caught
  r = .sh~run(arg(1)); return "no refusal:" r~out || r~err
  caught: return condition("O")~message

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

::requires "PsShell.cls"
