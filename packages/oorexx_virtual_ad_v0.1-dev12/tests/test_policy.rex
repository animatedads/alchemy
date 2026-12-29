/* test_policy.rex MODEL FOLDER - Group Policy in a Steel Cage: who gets what,
   who may sign on where, and "what would this do?"
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("policy"); c = .SteelCage~fromFile(model, root); .local["POLICY_CAGE"] = c
base = "DC=shop,DC=example"; reg = "-Key 'HKLM\Software\Policies\Shop' -ValueName Colour -Type String -Value"
/* the start */
t~has(tell("HQPC: gpresult /r"), "Default Domain Policy", "a machine asks for its policy when it starts")
t~has(tell("DC2: Get-GPO 'Default Domain Policy'"), "31b2f340-016d-11d2-945f-00c04fb984f9", "the second controller has the policies too")
t~has(tell("DC1: Get-GPO Nonsense"), "A GPO named 'Nonsense' was not found in the shop.example domain", "one that is not there")
/* precedence. HQPC stands in an OU below another */
call tell "DC1: New-ADOrganizationalUnit Machines; New-ADOrganizationalUnit Desks -Path 'OU=Machines,"base"'; Move-ADObject 'CN=HQPC,CN=Computers,"base"' 'OU=Desks,OU=Machines,"base"'"
do n over .array~of("Top", "Mid", "Low", "Low2"); call tell "DC1: New-GPO "n"; Set-GPRegistryValue "n reg n; end
call tell "DC1: New-GPLink Top -Target '"base"'; New-GPLink Mid -Target 'OU=Machines,"base"'; New-GPLink Low -Target 'OU=Desks,OU=Machines,"base"'; New-GPLink Low2 -Target 'OU=Desks,OU=Machines,"base"'"
t~is(colour(), "Low", "the nearest OU wins, and there link order 1")
t~is(tell("DC1: (Get-GPInheritance 'OU=Desks,OU=Machines,"base"').InheritedGpoLinks.DisplayName"), "Low" || "0a"x || "Low2" || "0a"x || "Mid" || "0a"x || "Default Domain Policy" || "0a"x || "Top", "Get-GPInheritance shows the same order")
call tell "DC1: Set-GPLink Low2 -Target 'OU=Desks,OU=Machines,"base"' -Order 1"; t~is(colour(), "Low2", "Set-GPLink -Order 1")
call tell "DC1: Set-GPLink Mid -Target 'OU=Machines,"base"' -Enforced Yes"; t~is(colour(), "Mid", "an enforced link wins over the nearer ones")
call tell "DC1: Set-GPLink Top -Target '"base"' -Enforced Yes"; t~is(colour(), "Top", "and of two enforced links the higher place wins")
t~is(tell("DC1: (Get-GPInheritance 'OU=Desks,OU=Machines,"base"').InheritedGpoLinks[0].DisplayName"), "Top", "and is listed first")
call tell "DC1: Set-GPInheritance 'OU=Desks,OU=Machines,"base"' -IsBlocked Yes"; t~is(colour(), "Top", "block inheritance does not stop an enforced link")
call tell "DC1: Set-GPLink Top -Target '"base"' -Enforced No; Set-GPLink Mid -Target 'OU=Machines,"base"' -Enforced No"; t~is(colour(), "Low2", "but it stops the others")
t~has(tell("HQPC: gpresult /r"), "Blocked (SOM)", "and gpresult says so")
call tell "DC1: Set-GPInheritance 'OU=Desks,OU=Machines,"base"' -IsBlocked No; Set-GPLink Low2 -Target 'OU=Desks,OU=Machines,"base"' -LinkEnabled No"; t~is(colour(), "Low", "a disabled link")
call tell "DC1: Set-ADObject (Get-GPO Low).Path -Replace @{flags=2}"; t~is(colour(), "Mid", "a policy whose computer side is off")
t~has(tell("HQPC: gpresult /r"), "Disabled (GPO)", "and gpresult says so")
call tell "DC1: Remove-GPRegistryValue Mid -Key 'HKLM\Software\Policies\Shop' -ValueName Colour"; t~is(colour(), "Top", "a value taken out")
t~is(tell("DC1: (Get-GPRegistryValue Top -Key 'HKLM\Software\Policies\Shop' -ValueName colour).Value"), "Top", "Get-GPRegistryValue")
t~has(tell("DC1: Get-GPRegistryValue Mid -Key 'HKLM\Software\Policies\Shop'"), "was not found", "and where there is none")
call tell "DC1: Remove-GPO Top"; t~is(colour(), "", "a policy that is deleted"); t~is(tell("DC1: (Get-ADObject '"base"' -Properties gPLink).gPLink")~caselessPos("cn=policies")~sign, 1, "gPLink is there")
t~is(tell("DC1: (Get-GPInheritance '"base"').GpoLinks.Count"), "1", "its link went with it")
/* who may have it */
call tell "DC1: New-GPO Mark; New-GPLink Mark -Target 'OU=Desks,OU=Machines,"base"'; Set-GPRegistryValue Mark" reg "Mark; New-ADGroup Marked Global"
call tell "DC1: Set-GPPermission Mark -TargetName Marked -TargetType Group -PermissionLevel GpoApply"
t~has(tell("DC1: Set-GPPermission Mark -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel GpoRead"), "nothing was changed", "a lower right needs -Replace"); t~is(colour(), "Mark", "so all still have it")
call tell "DC1: Set-GPPermission Mark -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel GpoRead -Replace"; t~is(colour(), "", "only the group has it now"); t~has(tell("HQPC: gpresult /r"), "Denied (Security)", "and gpresult says so")
call tell "DC1: Add-ADGroupMember Marked 'HQPC$'"; t~is(colour(), "", "the machine is in the group, but its ticket does not know"); call tell "HQPC: restart"; t~is(colour(), "Mark", "after a restart it does")
/* the person's side, and MS16-072 */
call tell "DC1: New-GPO Drives; New-GPLink Drives -Target 'OU=Finance,"base"'; gpme Drives user logon-script 'Set-Content C:\Users\Public\hello.txt welcome'; gpme Drives user environment SHARE '\\DC1\finance'"
call tell "HQPC: logon priya Winter-2026x"; t~is(tell("HQPC: Get-Content C:\Users\Public\hello.txt"), "welcome", "a logon script runs"); t~is(tell("HQPC: $env:SHARE"), "\\DC1\finance", "and an environment variable is set")
call tell "DC1: Set-GPPermission Drives -TargetName GG-Finance -TargetType Group -PermissionLevel GpoApply; Set-GPPermission Drives -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel None -Replace"
call tell "HQPC: gpupdate"; t~has(tell("HQPC: gpresult /r /scope user"), "Not Applied (Unknown Reason)", "MS16-072: priya may have it, but the machine cannot read it")
call tell "DC1: Set-GPPermission Drives -TargetName 'Domain Computers' -TargetType Group -PermissionLevel GpoRead"; call tell "HQPC: gpupdate"; t~is(tell("HQPC: gpresult /r /scope user")~pos("Unknown Reason"), 0, "with Read for Domain Computers it works")
call tell "DC1: gpme Drives user logon-script 'Get-Content C:\nothing.txt'"; t~has(tell("HQPC: logon priya Winter-2026x"), "policy 'Drives': the logon script said:", "a script that fails is not kept quiet")
call tell "DC1: gpme Drives user logon-script none"; t~is(tell("HQPC: logon priya Winter-2026x"), "Signed in as priya by DC1", "none takes it out")
/* loopback */
call tell "DC1: New-GPO Kiosk; New-GPLink Kiosk -Target 'OU=Desks,OU=Machines,"base"'; Set-GPRegistryValue Kiosk -Key 'HKCU\Software\Kiosk' -ValueName On -Type DWord -Value 1; Set-GPRegistryValue Kiosk -Key 'HKLM\Software\Policies\Microsoft\Windows\System' -ValueName UserPolicyMode -Type DWord -Value 2"
call tell "HQPC: gpupdate /force"; u = tell("HQPC: gpresult /v /scope user"); t~has(u, "HKCU\Software\Kiosk\On = 1", "loopback: the machine's place decides for the person"); t~is(u~pos("SHARE"), 0, "replace: and her own is left out")
call tell "DC1: Set-GPRegistryValue Kiosk -Key 'HKLM\Software\Policies\Microsoft\Windows\System' -ValueName UserPolicyMode -Type DWord -Value 1"; call tell "HQPC: gpupdate"; u = tell("HQPC: gpresult /v /scope user"); t~is((u~pos("SHARE") > 0) + (u~pos("Kiosk\On") > 0), 2, "merge: she has both")
/* who may sign on */
call tell "DC1: New-GPO Doors; New-GPLink Doors -Target 'OU=Desks,OU=Machines,"base"'; gpme Doors computer deny-logon GG-Finance; gpme Doors computer service Spooler disabled"
t~has(tell("HQPC: logon ann Winter-2026x"), "Signed in", "before the refresh she gets in"); call tell "DC1: wait 91m"; t~has(tell("HQPC: logon ann Winter-2026x"), "isn't allowed", "ninety minutes later the machine has the policy and refuses")
t~has(tell("BRPC: logon ann Winter-2026x"), "Signed in", "elsewhere she signs on"); t~is(tell("HQPC: (Get-Service Spooler).Status"), "Stopped", "a service that policy disables is stopped")
call tell "cut DC1"; call tell "cut DC2"; t~has(tell("HQPC: logon priya Winter-2026x"), "isn't allowed", "without any controller the machine still knows its rule"); t~has(tell("HQPC: gpupdate"), "lack of network connectivity", "and gpupdate says why it fails")
t~is(tell("HQPC: $LASTEXITCODE"), "1", "with an exit code"); call tell "mend DC1"; call tell "mend DC2"
call tell "DC1: gpme Doors computer deny-logon none; gpme Doors computer allow-logon 'Domain Admins'"; call tell "HQPC: gpupdate"; t~has(tell("HQPC: logon ann Winter-2026x"), "isn't allowed", "allow: those who are not named stay out"); t~has(tell("HQPC: logon Administrator Lab-Admin-1"), "Signed in", "and those who are named get in")
/* another site, another copy */
call tell "DC2: wait 3h"; call tell "BRPC: gpupdate"; call tell "DC1: New-GPO Late; New-GPLink Late -Target '"base"'; Set-GPRegistryValue Late" reg "Late"; call tell "BRPC: gpupdate"; t~is(tell("BRPC: gpresult /v")~pos("Colour"), 0, "the branch's controller has not heard of it"); call tell "DC1: wait 3h"; call tell "BRPC: gpupdate"; t~has(tell("BRPC: gpresult /v"), "Colour = Late", "after three hours it has")
/* only an administrator changes policy */
call tell "BRPC: logon priya Winter-2026x"; t~has(tell("BRPC: Set-GPRegistryValue Late" reg "x"), "Access is denied", "priya cannot change a policy"); t~has(tell("BRPC: New-GPO Mine"), "Insufficient access rights", "nor make one"); t~is(tell("BRPC: (Get-GPO Late).DisplayName"), "Late", "but she can read it")
t~has(tell("DC1: Backup-GPO Late"), "not modelled", "what is not here says so"); t~has(tell("DC1: New-GPO Late"), "already exists", "two of one name"); t~has(tell("DC1: New-GPLink Late -Target 'CN=Users,"base"'"), "cannot be linked", "a container takes no link")
/* what would it do? */
call machines; was = machines()
w = tell("DC1: whatif gpme Late computer deny-logon 'Domain Users'"); t~has(w, "!! SIGN-ON  nobody can sign on at BRPC any more ('Late')", "whatif: everybody shut out"); t~is(w~pos("SIGN-ON  nobody can sign on at HQPC any more")~sign, 1, "at each machine")
w = tell("DC1: whatif Move-ADObject 'CN=HQPC,OU=Desks,OU=Machines,"base"' 'CN=Computers,"base"'"); t~has(w, "SIGN-ON  priya can now sign on at HQPC", "whatif: a machine that moves loses the rules of its OU")
w = tell("DC1: whatif Move-ADObject 'CN=priya,OU=Finance,"base"' 'OU=Leavers,"base"'"); t~has(w, "POLICY   priya no longer has environment SHARE", "whatif: and so does a person")
w = tell("DC1: whatif Set-ADDefaultDomainPasswordPolicy shop.example -MinPasswordLength 14"); t~has(w, "minpwdlength = 14", "whatif: a rule that harms nobody now is still told"); t~is(w~pos("NOTHING"), 0, "and is not called nothing")
t~has(tell("DC1: whatif Get-ADUser ann"), "NOTHING", "whatif: only reading"); t~has(tell("DC1: whatif Move-ADDirectoryServer"), "nothing was done", "whatif: not modelled")
call tell "DC1: whatif Set-Content C:\x.txt y; $z = 1"; t~is(machines() == was, 1, "controllers and machines are as they were, to the last bit"); t~is(tell("DC1: Test-Path C:\x.txt"), "False", "on the controller's disk too")
call tell "DC1: wait 20d"; w = tell("DC1: whatif Set-ADDefaultDomainPasswordPolicy shop.example -MaxPasswordAge 15.00:00:00"); t~has(w, "!! EXPIRED  priya", "whatif: passwords that are too old by the new rule"); t~is(w~pos("EXPIRED  Administrator"), 0, "but not the one that never expires")
/* a password that is set at the branch after a whatif there: the PDC emulator is still told */
call tell "DC2: whatif Set-ADAccountPassword ann -Reset -NewPassword (ConvertTo-SecureString 'Summer-2027x' -AsPlainText -Force)"; call tell "DC2: whatif Set-ADUser ann -Title a; whatif Set-ADUser ann -Title b"
call tell "DC2: Set-ADAccountPassword ann -Reset -NewPassword (ConvertTo-SecureString 'Spring-2027x' -AsPlainText -Force)"; t~is(c~thing("DC1")~nic~domain~get(c~thing("DC1")~nic~domain~idBySam("ann"), "key") == .AdDomain~keyOf("shop.example", "Spring-2027x"), 1, "the PDC emulator has the new password")
call tell "DC1: Set-ADDefaultDomainPasswordPolicy shop.example -LockoutThreshold 2 -LockoutDuration 01:00:00"; t~is(tell("DC1: (Get-ADDefaultDomainPasswordPolicy).LockoutDuration"), "01:00:00", "the domain's rules can be changed")
call tell "DC1: wait 3h"; call tell "BRPC: logon ann bad"; call tell "BRPC: logon ann bad"; t~has(tell("BRPC: logon ann Spring-2027x"), "locked out", "and hold: two wrong passwords now lock")
/* the registry of the machine */
call tell "BRPC: logon Administrator Lab-Admin-1"; acme = "Software\Policies\Acme"
call tell "DC1: New-GPO Reg; New-GPLink Reg -Target '"base"'; Set-GPRegistryValue Reg -Key 'HKLM\"acme"' -ValueName Limit -Type DWord -Value 7; Set-GPRegistryValue Reg -Key 'HKLM\Software\Acme' -ValueName Stays -Type String -Value on; Set-GPRegistryValue Reg -Key 'HKCU\"acme"' -ValueName Mine -Type String -Value a"; call tell "DC2: wait 3h"; call tell "BRPC: gpupdate"
t~is(tell("BRPC: Get-ItemPropertyValue HKLM:\"acme "Limit"), "7", "a value of a policy is in the registry"); t~is(tell("BRPC: Get-ItemPropertyValue HKCU:\"acme "Mine"), "a", "the person's too")
call tell "BRPC: Set-ItemProperty HKLM:\SOFTWARE\policies\acme -Name limit -Value 99"; call tell "BRPC: gpupdate"; t~is(tell("BRPC: Get-ItemPropertyValue HKLM:\"acme "Limit"), "7", "changed by hand, it comes back at the next refresh")
call tell "BRPC: logon priya Winter-2026x"; t~is(tell("BRPC: Get-ItemPropertyValue HKCU:\"acme "Mine"), "a", "priya has it in her own HKCU")
call tell "DC1: Remove-GPO Reg"; call tell "DC2: wait 3h"; call tell "BRPC: logon Administrator Lab-Admin-1"; call tell "BRPC: gpupdate"
t~is(tell("BRPC: Test-Path HKLM:\"acme), "False", "the policy is gone: its values below Policies go"); t~is(tell("BRPC: Get-ItemPropertyValue HKLM:\Software\Acme Stays"), "on", "and one that stands elsewhere stays"); t~is(tell("BRPC: Test-Path HKCU:\"acme), "False", "HKCU too")
call tell "DC1: gpme Late computer service Spooler disabled"; call tell "DC2: wait 3h"; call tell "BRPC: gpupdate"; t~has(tell("BRPC: Start-Service Spooler"), "cannot be started", "a service that policy disables cannot be started by hand")
/* two values that this machine obeys */
winlogon = "-Key 'HKLM\Software\Microsoft\Windows NT\CurrentVersion\Winlogon' -ValueName CachedLogonsCount -Type String -Value"; system = "-Key 'HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System' -Type String"
call tell "DC1: New-GPO Keep; New-GPLink Keep -Target '"base"'"; call tell "BRPC: logon ann Winter-2026x"; call tell "BRPC: logon priya Winter-2026x"; call tell "cut DC1"; call tell "cut DC2"
t~has(tell("BRPC: logon ann Winter-2026x"), "stored credentials", "without a controller those who were here before get in"); call tell "mend DC1"; call tell "mend DC2"
t~has(tell("DC1: whatif Set-GPRegistryValue Keep" winlogon "0"), "!! OFFLINE  nobody can sign on at BRPC while no controller answers", "whatif: a machine that forgets everybody"); t~is(tell("DC1: whatif Set-GPRegistryValue Keep" winlogon "1")~pos("OFFLINE"), 0, "one is not nobody")
call tell "DC1: Set-GPRegistryValue Keep" winlogon "1; Set-GPRegistryValue Keep" system "-ValueName LegalNoticeCaption -Value Notice; Set-GPRegistryValue Keep" system "-ValueName LegalNoticeText -Value 'Staff only'"; call tell "DC2: wait 3h"; call tell "BRPC: gpupdate"
t~has(tell("BRPC: logon priya Winter-2026x"), "[Notice: Staff only]", "the legal notice is shown"); call tell "cut DC1"; call tell "cut DC2"
t~has(tell("BRPC: logon ann Winter-2026x"), "isn't available", "it remembers one: ann was not the last"); t~has(tell("BRPC: logon priya Winter-2026x"), "stored credentials", "priya was"); call tell "mend DC1"; call tell "mend DC2"
call tell "DC1: Set-GPRegistryValue Keep" winlogon "0"; call tell "DC2: wait 3h"; call tell "BRPC: gpupdate"; call tell "BRPC: logon priya Winter-2026x"; call tell "cut DC1"; call tell "cut DC2"; t~has(tell("BRPC: logon priya Winter-2026x"), "isn't available", "none: nobody gets in"); call tell "mend DC1"; call tell "mend DC2"
now = c~digest; say "    " c~rematch(0); t~is(c~digest == now, 1, "a rematch that takes nothing back builds the same again")
/* no name of a cmdlet or parameter in two lists */
m = .GpCmdlets~new(.AdClient~new(.nil, .AdClock~new, "X")); bad = ""
do n over m~cmdlets~allIndexes; do p over m~unmodelled(n)~makeArray(" "); if wordpos(p~strip("T", "!"), m~cmdlets[n]~changestr("!", "")) > 0 then bad = bad n":"p; end; if wordpos(n, m~natives) > 0 then bad = bad n; end
t~is(bad, "", "each parameter is in one list only")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/hardening.match", root"/m")
say "    hardening:" m~judge; first = m~judge
t~has(m~do("DC1: whatif Remove-GPLink 'Front desk' -Target 'DC=shop,DC=example'"), "priya can now sign on at HQPC", "hardening: whatif shows the way"); t~has(m~do("DC1: whatif Remove-GPLink 'Front desk' -Target 'DC=shop,DC=example'"), "at BRPC", "hardening: and what it would open")
call onto m, "DC1: Remove-GPLink 'Front desk' -Target 'DC=shop,DC=example'; New-GPLink 'Front desk' -Target 'OU=FrontDesk,DC=shop,DC=example'"
call onto m, "HQPC: gpupdate /force"; call onto m, "HQPC: logon priya Winter-2026x"; t~has(m~do("HQPC: gpresult /r /scope user"), "Not Applied (Unknown Reason)", "hardening: she is in, and the share is still missing")
call onto m, "DC1: Set-GPPermission 'Finance share' -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel GpoApply"; call onto m, "DC2: replicate"; call onto m, "BRPC: gpupdate"; easy = m~judge
t~is(easy~word(1) < easy~word(3), 1, "hardening: to give it to everybody is not the answer"); call onto m, "DC1: Set-GPPermission 'Finance share' -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel None -Replace"
call onto m, "DC1: Set-GPPermission 'Finance share' -TargetName 'Domain Computers' -TargetType Group -PermissionLevel GpoRead"
call onto m, "DC2: replicate"; call onto m, "BRPC: gpupdate"; last = m~judge
t~is(first~word(1) < last~word(1), 1, "hardening: better than before"); t~is(last~word(1), last~word(3), "hardening: solved with Read for the machines")
do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300); end
exit t~finish
colour:
  call tell "HQPC: gpupdate"; x = tell("HQPC: gpresult /v /scope computer")
  if x~pos("Colour = ") = 0 then return ""
  parse var x "Colour = " x "("; return x~strip
/* all that the four machines hold; the switch counts its ticks, and may */
::routine machines
  t = ""
  do n over .array~of("DC1", "DC2", "HQPC", "BRPC"); t = t || n .local["POLICY_CAGE"]~thing(n)~holds || .local["POLICY_CAGE"]~do(n":" word("status whoami", 1 + (n~right(1) = "C"))) || "0a"x; end
  return t
::routine onto
  use arg m, line
  return m~do(line)
::routine tell
  use arg line
  return .local["POLICY_CAGE"]~do(line)
::requires "Match.cls"
::requires "AdTest.cls"
::requires "AdDomain.cls"
::requires "GpCmdlets.cls"
