/* test_ps_registry.rex -- keys of the registry in the virtual PowerShell: Get-ChildItem, Remove-Item, Remove-ItemProperty.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. Needs this package only.
 * PowerShell on Linux has no registry, so nothing here could be compared with a run: the texts are from general knowledge of Windows.
 */
nl = "0a"x; passed = 0; failed = 0
pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4."); .local~pc = pc; sh = .PsShell~new(pc)
r = sh~run("New-Item HKLM:\Software\Acme | Out-Null; New-Item HKLM:\Software\Acme\App | Out-Null; New-Item HKLM:\Software\Acme\Empty | Out-Null; New-ItemProperty HKLM:\Software\Acme\App -Name Mode -Value 1 -PropertyType DWord | Out-Null; New-ItemProperty HKLM:\Software\Acme\App -Name InstallDir -Value 'C:\Acme' | Out-Null")
call is "set up", r~out || r~err, ""
call is "1 Get-ChildItem lists the keys below a key, with their values", out("Get-ChildItem HKLM:\Software\Acme"), nl || "    Hive: HKEY_LOCAL_MACHINE\Software\Acme" || nl || nl || "Name                           Property" || nl || "----                           --------" || nl || "App                            InstallDir : C:\Acme" || nl || "                               Mode       : 1" || nl || "Empty" || nl || nl
call is "2 the names", out("(Get-ChildItem HKLM:\Software\Acme).PSChildName"), "App" || nl || "Empty" || nl
call is "3 dir is the same cmdlet, and counts", out("(dir HKLM:\Software\Acme | Measure-Object).Count"), "2" || nl
call is "4 a key without keys below it gives nothing", out("Get-ChildItem HKLM:\Software\Acme\App"), ""
call is "5 a key that is not there", err("Get-ChildItem HKLM:\Software\Nope"), "Get-ChildItem: Cannot find path 'HKLM:\Software\Nope' because it does not exist." || nl
call is "6 -Recurse in the registry is not modelled", raised("Get-ChildItem HKLM:\Software\Acme -Recurse"), "virtual PowerShell: Get-ChildItem -recurse in the registry is not modelled."
call is "7 Remove-ItemProperty takes one value", out("Remove-ItemProperty HKLM:\Software\Acme\App -Name Mode; (Get-ItemProperty HKLM:\Software\Acme\App).InstallDir; Test-Path HKLM:\Software\Acme\App"), "C:\Acme" || nl || "True" || nl
call is "8 a value that is not there", err("Remove-ItemProperty HKLM:\Software\Acme\App -Name Mode"), "Remove-ItemProperty: Property Mode does not exist at path HKEY_LOCAL_MACHINE\Software\Acme\App." || nl
call is "9 the key stays when its last value goes", out("Remove-ItemProperty HKLM:\Software\Acme\App -Name InstallDir; Test-Path HKLM:\Software\Acme\App"), "True" || nl
call is "10 a key with keys below it: PowerShell would ask; not modelled, and nothing is removed", raised("Remove-Item HKLM:\Software\Acme"), "virtual PowerShell: Remove-Item's confirmation prompt for a key that has keys below it (give -Recurse) is not modelled."
call is "10b", out("Test-Path HKLM:\Software\Acme\App"), "True" || nl
call is "11 Remove-Item of a key without keys below it", out("Remove-Item HKLM:\Software\Acme\Empty; Test-Path HKLM:\Software\Acme\Empty; Test-Path HKLM:\Software\Acme"), "False" || nl || "True" || nl
call is "12 Remove-Item -Recurse takes all", out("Remove-Item HKLM:\Software\Acme -Recurse; Test-Path HKLM:\Software\Acme; Test-Path HKLM:\Software\Acme\App"), "False" || nl || "False" || nl
call is "13 again: it is not there", err("Remove-Item HKLM:\Software\Acme"), "Remove-Item: Cannot find path 'HKLM:\Software\Acme' because it does not exist." || nl
call is "14 with try and -ErrorAction Stop", out("try { Remove-Item HKLM:\Software\Acme -ErrorAction Stop } catch { 'gone already' }"), "gone already" || nl
call is "15 a whole hive is refused", raised("Remove-Item HKLM:\"), "virtual PowerShell: Remove-Item on a whole hive is not modelled."
call is "16 the registry of the machine is empty again", pc~registry~items, 0
call is "17 files are as before: Remove-Item of a file", out("Set-Content C:\t.txt 'x'; Remove-Item C:\t.txt; Test-Path C:\t.txt"), "False" || nl
say "a key is no file: what would write or copy a file there refuses plainly (before v0.1-dev18 these answered as if it were a file path)"
call is "18 Copy-Item from the registry", raised("Copy-Item HKCU:\Software\A HKCU:\Software\B"), "virtual PowerShell: the registry in Copy-Item is not modelled."
call is "19 Copy-Item to the registry", raised("Set-Content C:\f.txt 'x'; Copy-Item C:\f.txt HKCU:\Software\B"), "virtual PowerShell: the registry in Copy-Item is not modelled."
call is "20 Move-Item", raised("Move-Item HKCU:\Software\A C:\x"), "virtual PowerShell: the registry in Move-Item is not modelled."
call is "21 Set-Content", raised("Set-Content HKCU:\Software\A 'x'"), "virtual PowerShell: writing a file to a path of the registry is not modelled."
call is "22 Out-File", raised("'x' | Out-File HKCU:\Software\A"), "virtual PowerShell: writing a file to a path of the registry is not modelled."
call is "23 a redirection", raised("'x' > HKCU:\Software\A"), "virtual PowerShell: writing a file to a path of the registry is not modelled."
call is "version", .PsShell~module_version, "0.1-dev49"
say passed "passed," failed "failed"
exit failed > 0
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2)~changeStr("0a"x, "|"); say "   not:" arg(3)~changeStr("0a"x, "|"); return
::routine out
  r = .PsShell~new(.local~pc)~run(arg(1)); return r~out || r~err
::routine err
  r = .PsShell~new(.local~pc)~run(arg(1)); return r~err
::routine raised
  signal on syntax name caught
  r = .PsShell~new(.local~pc)~run(arg(1)); return "no refusal:" r~out || r~err
  caught: return condition("O")~message
::requires "PsShell.cls"
