/* test_domain_join.rex -- a Windows machine of this package joins the virtual Active Directory.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28.
 * The domain, its controllers and the AD cmdlets are oorexx_virtual_ad (code: Claude (Opus 5.6)), unchanged.
 * The card of the machine is a VirtualWindowsServer of oorexx_cisco_switch v3.6.2 (code: Muse), which carries bytes.
 *   head office  switch HQ, VLAN 10, 10.0.10.0/24: controller DC1 (10.0.10.11), Windows PC1 (10.0.10.51)
 *   branch       switch BR, VLAN 20, 10.0.20.0/24: Linux LIN1 (10.0.20.60)
 *   router R1 between them
 */
nl = "0a"x
hq = aSwitch("HQ", 10); br = aSwitch("BR", 20)
router = .Router~new("R1")
r1 = router~addInterface("Gi0/0", "0200.2222.0001", "10.0.10.1", "255.255.255.0", 10)
r2 = router~addInterface("Gi0/1", "0200.2222.0002", "10.0.20.1", "255.255.255.0", 20)
cables = .directory~new
call cable cables, "hq-router", r1, hq, 1; call cable cables, "br-router", r2, br, 1
lab = .AdLab~new("corp.example")
dc1 = lab~firstController("DC1", "0200.0000.0011", "10.0.10.11", 10, "Lab-Admin-1", "10.0.10.1", , "HQ")
call cable cables, "dc1", dc1, hq, 2
card = .VirtualWindowsServer~new("PC1", "0200.0000.0051", "", 10)
card~setStatic("10.0.10.51", "255.255.255.0", "10.0.10.1", "10.0.10.11")
call cable cables, "pc1", card~port, hq, 3
lcard = .VirtualLinux~new("lin1", "0200.0000.0060", "", 20)
lcard~setStatic("10.0.20.60", "255.255.255.0", "10.0.20.1", "10.0.10.11")
call cable cables, "lin1", lcard~port, br, 3

room = .MachineRoom~new
pc1 = room~windows(card, "Windows 11 with Windows PowerShell 5.1.")
lin1 = room~linux(lcard, "Debian 12 with bash.")
t = .Tally~new
/* --- 1. the machine sees the controller's ports, before it is a member */
r = pc1~run("(Test-NetConnection 10.0.10.11 -Port 389).TcpTestSucceeded; (Test-NetConnection 10.0.10.11 -Port 9389).TcpTestSucceeded; (Test-NetConnection 10.0.10.11 -Port 25).TcpTestSucceeded")
t~is(1, r~out, "True" || nl || "True" || nl || "False" || nl)
r = lin1~run("ping -c 1 10.0.10.11 > /dev/null && echo dc-up"); t~is(2, r~out, "dc-up" || nl)
/* --- 2. join and log on, through the machine's own card */
member = lab~member(pc1~host, "10.0.10.11", "10.0.10.1", , "HQ")
j = member~join("corp.example", "Administrator", "Lab-Admin-1")
t~is(3, j~code, "OK"); say "   join:" j~text
t~is(4, member~logon("Administrator", "wrong-password")~code \== "OK", .true)
g = member~logon("Administrator", "Lab-Admin-1"); t~is(5, g~code, "OK")
/* --- 3. the AD cmdlets on the machine's PowerShell, through the module door */
pc1~powershell~addModule(.AdCmdlets~new(member))
r = pc1~run("Import-Module ActiveDirectory; (Get-ADDomain).DNSRoot"); t~is(6, r~out, "corp.example" || nl); t~is(7, r~err, "")
r = pc1~run("$p = ConvertTo-SecureString 'Winter-2026x' -AsPlainText -Force; New-ADOrganizationalUnit -Name Sales -ProtectedFromAccidentalDeletion $false; foreach ($n in 'Priya Shah','Tom Jones','Ann Lee') { $sam = ($n.Split(' ')[0]).ToLower(); New-ADUser -Name $n -SamAccountName $sam -Path 'OU=Sales,DC=corp,DC=example' -AccountPassword $p -Enabled $true -Department Sales }")
t~is(8, r~out || r~err, "")
r = pc1~run("(Get-ADUser -Filter *).Count"); t~is(9, r~out, "4" || nl)
/* the formatters of this package on the objects of that package */
r = pc1~run("Get-ADUser -Filter 'Department -eq ""Sales""' | Sort-Object Name | Format-Table Name, SamAccountName, Enabled")
t~is(10, r~out, nl || "Name       SamAccountName Enabled" || nl || "----       -------------- -------" || nl || "Ann Lee    ann               True" || nl || "Priya Shah priya             True" || nl || "Tom Jones  tom               True" || nl || nl)
r = pc1~run("Get-ADUser tom | Select-Object Name, SamAccountName | Format-List")
t~is(11, r~out, nl || "Name           : Tom Jones" || nl || "SamAccountName : tom" || nl || nl)
r = pc1~run("Get-ADUser -Filter * | Select-Object Name | Select-String Priya | ForEach-Object { $_.Line }"); t~has(12, r~out || r~err, "Priya")
r = pc1~run("Disable-ADAccount tom; (Get-ADUser tom).Enabled"); t~is(13, r~out, "False" || nl)
t~is(14, member~logon("tom", "Winter-2026x")~code \== "OK", .true)
t~is(15, member~logon("priya", "Winter-2026x")~code, "OK")
/* --- 4. the door says what is not modelled */
r = pc1~run("Get-ADForest"); t~has(16, r~err, "is not modelled")
r = pc1~run("Remove-ADUser ann -WhatIf"); t~has(17, r~out, "What if: Performing the operation ""Remove"" on target ""CN=Ann Lee,OU=Sales,DC=corp,DC=example"".")
r = pc1~run("(Get-ADUser -Filter *).Count"); t~is(18, r~out, "4" || nl)
/* --- 5. break it: the cable of the controller */
ignore = cables["dc1"]~injectFault("link-down", "")
r = pc1~run("(Test-NetConnection 10.0.10.11 -Port 389).TcpTestSucceeded"); t~is(19, r~out, "False" || nl)
r = pc1~run("Get-ADUser priya; 'next'"); t~has(20, r~out, "next"); t~is(21, r~err \== "", .true); say "   with the controller's cable cut:" r~err~makeArray(nl)[1]
ignore = cables["dc1"]~clearFault("")
r = pc1~run("(Get-ADUser priya).SamAccountName"); t~is(22, r~out, "priya" || nl)
/* --- 6. a session at the prompt of the machine */
s = card~powershell("Administrator")
t~has(23, s~execute("Get-ADUser priya -Properties Department | Format-List Name, Department"), "Department : Sales")
lab~close
exit t~report("test_domain_join")

::routine aSwitch
  use strict arg name, vlan
  sw = .CiscoSwitch~new
  cmds = .array~of("enable", "configure terminal", "hostname" name, "vlan" vlan, "name SITE", "exit")
  do i = 1 to 4; cmds~appendAll(.array~of("interface GigabitEthernet0/" || i, "switchport access vlan" vlan, "no shutdown", "exit")); end
  cmds~append("end")
  sw~cli(cmds)
  return sw

::routine cable
  use strict arg cables, name, end1, sw, port
  c = .NetworkConnector~new(name)
  r = c~connect(end1, sw~port(port), .NetworkConnector~fibre)
  if r~left(1) = "%" then raise syntax 93.900 array(r)
  cables[name] = c
  return ""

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
::requires "AdLab.cls"
::requires "AdCmdlets.cls"
::requires "CiscoSwitch.cls"
::requires "NetworkDevices.cls"
