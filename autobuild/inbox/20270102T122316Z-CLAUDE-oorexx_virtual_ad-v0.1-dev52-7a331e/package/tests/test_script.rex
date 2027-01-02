/* test_script.rex MODEL FOLDER - Group Policy says which scripts of PowerShell
   may run, for Windows PowerShell and for PowerShell 7; and "Unsigned".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. */
parse arg model root .
t = .AdTest~new("script"); call SysMkDir root; c = .SteelCage~fromFile(model, root); folder = model~left(model~lastPos("/")); nl = "0a"x
off = "running scripts is disabled on this system"; unsigned = "is not digitally signed"; hello = "C:\scripts\hello.ps1"; now = "Get-ExecutionPolicy"
k5 = "-Key 'HKLM\Software\Policies\Microsoft\Windows\PowerShell'"; k7 = "-Key 'HKLM\Software\Policies\Microsoft\PowerShellCore'"
/* as Windows comes: a PC runs none, a server runs its own */
t~has(c~do("HQPC:" hello), off, "a new PC"); t~is(c~do("SRV1:" hello "-who tom"), "hello tom", "a server"); c~do("HQPC: Set-ExecutionPolicy RemoteSigned"); c~do("OLDPC: Set-ExecutionPolicy RemoteSigned"); t~is(c~do("HQPC:" hello), "hello world", "switched on by hand"); t~is(c~do("HQPC: Get-ExecutionPolicy -Scope MachinePolicy"), "Undefined", "no policy yet")
/* the setting for Windows PowerShell */
c~do("DC1: New-GPO Scripts | New-GPLink -Target 'DC=shop,DC=example'"); c~do("DC1: Set-GPRegistryValue Scripts" k5 "-ValueName EnableScripts -Type DWord -Value 1"); c~do("OLDPC: gpupdate"); t~is(c~do("OLDPC:" hello), "hello world", "switched on, without a word which: no rule"); c~do("DC1: Set-GPRegistryValue Scripts" k5 "-ValueName ExecutionPolicy -Type String -Value AllSigned"); t~is(c~do("OLDPC:" hello), "hello world", "it has not asked yet")
c~do("DC1: wait 2h"); t~has(c~do("OLDPC:" hello), unsigned, "two hours later it has"); t~is(c~do("OLDPC:" now), "AllSigned", "the rule"); t~is(c~do("OLDPC: Get-ExecutionPolicy -Scope MachinePolicy"), "AllSigned", "from Group Policy"); t~is(c~do("OLDPC: Get-ExecutionPolicy -Scope LocalMachine"), "RemoteSigned", "the own setting is still there")
t~has(c~do("SRV1:" hello), unsigned, "the server obeys as well"); t~has(c~do("OLDPC: Set-ExecutionPolicy Bypass -Scope Process"), "overridden by a policy", "nobody gets past it by hand"); t~has(c~do("OLDPC:" hello), unsigned, "indeed not"); t~has(c~do("OLDPC: Set-ExecutionPolicy Bypass -Scope MachinePolicy"), "Cannot set execution policy", "nor at its own place")
/* PowerShell 7 does not look there */
c~do("HQPC: gpupdate"); t~is(c~do("HQPC:" hello), "hello world", "PowerShell 7 goes on"); t~has(c~do("HQPC: gpresult /r /scope computer"), "Scripts", "though the policy is applied"); t~is(c~do("HQPC: (Get-ItemProperty 'HKLM:\Software\Policies\Microsoft\Windows\PowerShell').ExecutionPolicy"), "AllSigned", "and stands in the registry")
c~do("DC1: Set-GPRegistryValue Scripts" k7 "-ValueName UseWindowsPowerShellPolicySetting -Type DWord -Value 1"); c~do("HQPC: gpupdate"); t~has(c~do("HQPC:" hello), unsigned, "told to use the other setting"); c~do("DC1: Set-GPRegistryValue Scripts" k7 "-ValueName UseWindowsPowerShellPolicySetting -Type DWord -Value 0"); c~do("DC1: Set-GPRegistryValue Scripts" k7 "-ValueName EnableScripts -Type DWord -Value 0"); c~do("HQPC: gpupdate"); t~has(c~do("HQPC:" hello), off, "a setting of its own: disabled"); t~is(c~do("HQPC:" now), "Restricted", "which is Restricted")
c~do("OLDPC: gpupdate"); t~is(c~do("OLDPC:" now), "AllSigned", "the old PC does not look at the new key")
/* the person's side, below the machine's */
c~do("DC1: Set-GPRegistryValue Scripts -Key 'HKCU\Software\Policies\Microsoft\Windows\PowerShell' -ValueName EnableScripts -Type DWord -Value 1"); c~do("DC1: Set-GPRegistryValue Scripts -Key 'HKCU\Software\Policies\Microsoft\Windows\PowerShell' -ValueName ExecutionPolicy -Type String -Value unrestricted"); c~do("OLDPC: logon ann Winter-2026x"); t~is(c~do("OLDPC: Get-ExecutionPolicy -Scope UserPolicy"), "Unrestricted", "ann has a rule of her own"); t~is(c~do("OLDPC:" now), "AllSigned", "the machine's is stronger")
c~do("DC1: Remove-GPRegistryValue Scripts" k5 "-ValueName EnableScripts"); c~do("OLDPC: gpupdate"); t~is(c~do("OLDPC:" now), "Unrestricted", "without it hers counts"); t~is(c~do("OLDPC:" hello), "hello world", "and the script runs"); c~do("OLDPC: logoff"); c~do("OLDPC: logon Administrator Lab-Admin-1"); c~do("OLDPC: logoff"); t~is(c~do("OLDPC: Get-ExecutionPolicy -Scope UserPolicy"), "Undefined", "it goes with the person")
/* somebody edits the registry, somebody takes the link away */
c~do("OLDPC: logon Administrator Lab-Admin-1"); c~do("OLDPC: New-ItemProperty 'HKLM:\Software\Policies\Microsoft\Windows\PowerShell' -Name EnableScripts -Value 0 -PropertyType DWord"); t~is(c~do("OLDPC:" now), "Restricted", "by hand, in the registry"); c~do("DC1: Remove-GPLink Scripts -Target 'DC=shop,DC=example'"); c~do("HQPC: gpupdate"); t~is(c~do("HQPC:" now), "RemoteSigned", "no link, no rule"); t~is(c~do("HQPC:" hello), "hello world", "as before")
/* a script of the policy itself runs all the same */
c~do("DC1: New-GPO Start | New-GPLink -Target 'DC=shop,DC=example'"); c~do("DC1: gpme Start computer startup-script '$env:SEEN = ''yes'''"); c~do("DC1: Set-GPRegistryValue Start" k7 "-ValueName EnableScripts -Type DWord -Value 0"); c~do("HQPC: restart"); t~is(c~do("HQPC: $env:SEEN"), "yes", "the startup script"); t~is(c~do("HQPC:" now), "Restricted", "under the hardest rule")
/* the match */
m = .Match~new(folder"../matches/unsigned.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "unsigned: broken" was); m~do("DC1: Set-GPRegistryValue 'Only signed scripts'" k7 "-ValueName UseWindowsPowerShellPolicySetting -Type DWord -Value 1"); m~do("HQPC: gpupdate"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "half of it" was)
m~do("DC1: New-ADOrganizationalUnit Servers; Get-ADComputer SRV1 | Move-ADObject -TargetPath 'OU=Servers,DC=shop,DC=example'"); m~do("DC1: New-GPO 'Server scripts' | New-GPLink -Target 'OU=Servers,DC=shop,DC=example'"); m~do("DC1: Set-GPRegistryValue 'Server scripts'" k5 "-ValueName ExecutionPolicy -Type String -Value RemoteSigned"); m~do("SRV1: restart"); was = m~judge; t~is(was~word(1), was~word(3), "unsigned: mended" was)
exit t~finish
::requires "SteelCage.cls"
::requires "Match.cls"
::requires "AdTest.cls"
