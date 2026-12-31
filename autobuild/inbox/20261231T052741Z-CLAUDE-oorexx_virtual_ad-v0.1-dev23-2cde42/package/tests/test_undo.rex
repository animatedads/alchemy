/* test_undo.rex MODEL FOLDER - deletion and the Recycle Bin at a controller
   in a Steel Cage, and the match "The wrong OU".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("undo"); c = .SteelCage~fromFile(model, root); base = "DC=shop,DC=example"; bin = "'Recycle Bin Feature' ForestOrConfigurationSet shop.example"
gone = "Get-ADObject -IncludeDeletedObjects -Filter"
t~has(c~do("DC1: Get-ADOrganizationalUnit -Filter * | Sort-Object Name | ForEach-Object Name"), "Finance", "OUs are listed in a cage")
r = c~do("DC1: whatif Remove-ADUser priya -Confirm:$false"); t~has(r, "Recycle Bin is off", "whatif: what would come back"); t~is(c~do("DC1: ("gone "*).Count") - c~do("DC1: (Get-ADObject -Filter *).Count"), 1, "nobody is in the bin after whatif; only its container shows")
c~do("DC1: Remove-ADUser priya -Confirm:$false"); t~has(c~do("HQPC: logon priya Winter-2026x"), "incorrect", "priya is gone")
r = c~do("DC1:" gone "'samaccountname -eq ""priya""' -Properties LastKnownParent"); t~has(r, "CN=priya\0ADEL:", "she is found among the deleted"); t~has(r, "OU=Finance,"base, "with her last parent")
t~is(c~do("DC1: Get-ADObject -Filter 'samaccountname -eq ""priya""'"), "", "and not without the switch")
t~has(c~do("DC1: whatif Enable-ADOptionalFeature" bin "-Confirm:$false"), "!! BIN", "whatif: the bin comes too late for her"); t~has(c~do("DC1: whatif" gone "'samaccountname -eq ""priya""' | Restore-ADObject"), "RESTORED CN=priya,OU=Finance,"base", without password", "whatif: a shell")
t~is(c~do("DC1:" gone "'samaccountname -eq ""priya""' | Restore-ADObject"), "", "restored"); t~has(c~do("HQPC: logon priya Winter-2026x"), "incorrect", "but her password is gone")
t~is(c~do("DC1: (Get-ADPrincipalGroupMembership priya).Name"), "Domain Users", "and her groups"); t~has(c~do("DC1: (Get-ADOptionalFeature -Filter *).EnabledScopes.Count"), "0", "the bin is off")
c~do("DC1: Remove-ADUser tom -Confirm:$false"); t~has(c~do("DC1: Enable-ADOptionalFeature" bin), "irreversible", "it asks first"); t~is(c~do("DC1: Enable-ADOptionalFeature" bin "-Confirm:$false"), "", "the bin is on")
t~has(c~do("DC1: (Get-ADOptionalFeature 'Recycle Bin Feature').EnabledScopes"), "CN=Partitions", "and says so"); t~has(c~do("DC1: Enable-ADOptionalFeature" bin "-Confirm:$false"), "already enabled", "once only")
t~is(c~do("DC1:" gone "'samaccountname -eq ""tom""'"), "", "tom was deleted before: nothing is left to restore")
t~has(c~do("DC1: Disable-ADOptionalFeature" bin), "not modelled", "there is no way back"); t~has(c~do("DC1: Enable-ADOptionalFeature Nonsense ForestOrConfigurationSet shop.example -Confirm:$false"), "Cannot find an object", "an unknown feature")
/* a computer: its trust goes and comes */
c~do("DC1: Remove-ADComputer HQPC -Confirm:$false"); t~is(c~do("HQPC: trust"), "False", "the PC has lost its trust")
t~has(c~do("DC1:" gone "'Name -like ""HQPC*""' | Restore-ADObject -WhatIf"), 'operation "Restore"', "-WhatIf"); t~is(c~do("HQPC: trust"), "False", "changes nothing")
t~has(c~do("DC1:" gone "'Name -like ""HQPC*""' | Restore-ADObject -PassThru"), "CN=HQPC,CN=Computers", "restored whole"); t~is(c~do("HQPC: trust"), "True", "and trusted again")
t~has(c~do("DC1: Restore-ADObject ann"), "is not deleted", "one that lives")
/* order, another place, another name */
c~do("DC1: Set-ADOrganizationalUnit 'OU=Finance,"base"' -ProtectedFromAccidentalDeletion $false; Remove-ADOrganizationalUnit 'OU=Finance,"base"' -Recursive -Confirm:$false")
t~has(c~do("DC1:" gone "'samaccountname -eq ""ann""' | Restore-ADObject"), "parent is either uninstantiated or deleted", "the child before its OU")
t~is(c~do("DC1:" gone "'samaccountname -eq ""ann""' | Restore-ADObject -TargetPath 'OU=Leavers,"base"' -NewName 'Ann Two'"), "", "to another place"); t~has(c~do("DC1: (Get-ADUser ann).DistinguishedName"), "CN=Ann Two,OU=Leavers,"base, "by another name")
t~has(c~do("HQPC: logon ann Winter-2026x"), "Signed in as ann", "with her password")
t~is(c~do("DC1: Get-ADObject -Filter 'msDS-LastKnownRDN -eq ""Finance""' -IncludeDeletedObjects | Restore-ADObject;" gone "'LastKnownParent -eq ""OU=Finance,"base"""' | Restore-ADObject"), "", "the OU, then all that was in it")
c~do("DC2: replicate"); t~is(c~do("DC2: (Get-ADGroupMember DL-Payroll -Recursive).Name"), "Ann Two", "the rights are back, at the partner too")
c~do("DC1: New-GPO P; Remove-GPO P"); t~has(c~do("DC1:" gone "'objectClass -eq ""groupPolicyContainer""' | Restore-ADObject"), "not modelled", "a policy needs a backup")
c~do("DC1: Remove-ADUser ann -Confirm:$false; "); c~do("DC1: wait 181d"); t~is(c~do("DC1:" gone "'samaccountname -eq ""ann""'"), "", "after 180 days")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/wrongou.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "wrong OU: broken" was)
new = "(Get-ADUser priya)"
m~do("DC1: Remove-ADUser priya -Confirm:$false; Set-ADOrganizationalUnit 'OU=Finance,"base"' -ProtectedFromAccidentalDeletion $false; Remove-ADOrganizationalUnit 'OU=Finance,"base"' -Confirm:$false")
say m~do("DC1:" gone "'msDS-LastKnownRDN -eq ""Finance""' -Properties whenCreated | Sort-Object whenCreated | Select-Object -First 1 | Restore-ADObject")
say m~do("DC1:" gone "'LastKnownParent -eq ""OU=Finance,"base"""' | Restore-ADObject"); m~do("DC2: replicate")
t~is(m~judge, "8 of 8", "wrong OU: brought back from the bin")
do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(400); end
exit t~finish
::requires "Match.cls"
::requires "AdTest.cls"
