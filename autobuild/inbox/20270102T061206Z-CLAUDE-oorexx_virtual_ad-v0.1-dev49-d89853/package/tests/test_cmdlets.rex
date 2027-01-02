/* test_cmdlets.rex - the AD cmdlets in the virtual PowerShell, over the
   virtual network. Each change is read back from the directory itself.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
t = .AdTest~new("cmdlets")
s = .TwoSites~new; lab = s~lab; d = lab~controllers["DC1"]~domain; base = "DC=corp,DC=example"
lab~replicate; s~pc1~join("corp.example", "Administrator", "Lab-Admin-1")
sh = .PsShell~new(.WinPC~new); sh~addModule(.AdCmdlets~new(s~pc1)); .local["AD_TEST_SHELL"] = sh
pw = "$p = ConvertTo-SecureString 'Winter-2026x' -AsPlainText -Force;"
r = ps("Import-Module ActiveDirectory; New-ADOrganizationalUnit -Name Sales; New-ADOrganizationalUnit -Name Leavers -ProtectedFromAccidentalDeletion $false"); t~is(r, "", "OUs")
t~is(d~get(d~idByDn("OU=Sales,"base), "protected"), "TRUE", "a new OU is protected")
r = ps(pw "foreach ($n in 'Priya Shah','Tom Jones','Ann Lee') { $sam = ($n.Split(' ')[0]).ToLower(); New-ADUser -Name $n -SamAccountName $sam -Path 'OU=Sales,"base"' -AccountPassword $p -Enabled $true -Department Sales }"); t~is(r, "", "three users from a loop")
t~is(d~control(d~idBySam("priya")), 512, "enabled in the directory")
t~is(ps("(Get-ADUser -Filter *).Count"), "4", "Administrator and three")
t~is(ps("Get-ADUser -Filter {Enabled -eq $true -and Department -like 'S*'} | Sort-Object Name | ForEach-Object { $_.SamAccountName }"), "ann" || "0a"x || "priya" || "0a"x || "tom", "filter as a script block")
t~is(ps("$n = 'Ann*'; Get-ADUser -Filter ""Name -like '$n'"" | Select-Object -ExpandProperty Name"), "Ann Lee", "filter as a string with a variable")
t~is(ps("Get-ADUser -Filter '(Name -like ""Ann*"") -or (Name -like ""Tom*"")' | Measure-Object | Select-Object -ExpandProperty Count"), "2", "brackets and -or")
t~has(ps("Get-ADUser -Filter 'Name -eq fred'"), "needs quotes", "a bare word in a filter")
t~has(ps("Get-ADUser priya"), "DistinguishedName : CN=Priya Shah,OU=Sales," || base, "default display")
t~is(ps("(Get-ADUser priya).Department"), "", "a property that was not asked for is empty, without a word")
t~is(ps("(Get-ADUser priya -Properties Department).Department"), "Sales", "asked for, it is there")
t~has(ps("Get-ADUser priya -Properties Nonsense"), "properties are invalid", "unknown property")
t~has(ps("Get-ADUser nobody; 'next'"), "Cannot find an object with identity: 'nobody'", "not found"); t~has(shown, "next", "and the script goes on")
r = ps("New-ADGroup -Name GG-Sales -GroupScope Global; New-ADGroup DL-Prices DomainLocal; Get-ADUser -Filter 'Department -eq ""Sales""' | ForEach-Object { Add-ADGroupMember GG-Sales $_ }; Add-ADGroupMember -Identity DL-Prices -Members GG-Sales"); t~is(r, "", "groups")
t~is(d~ancestors(d~idBySam("tom"))~hasIndex(d~idBySam("DL-Prices")), 1, "nested in the directory")
t~is(ps("(Get-ADGroupMember DL-Prices).Name"), "GG-Sales", "direct member"); t~is(ps("(Get-ADGroupMember DL-Prices -Recursive).Count"), "3", "recursive members")
t~is(ps("Get-ADPrincipalGroupMembership tom | Sort-Object Name | ForEach-Object Name"), "Domain Users" || "0a"x || "GG-Sales", "groups of a user, with the primary group")
t~has(ps("Add-ADGroupMember GG-Sales tom"), "already a member", "twice")
/* a weak password: the account stays behind, disabled */
t~has(ps("$w = ConvertTo-SecureString 'abc' -AsPlainText -Force; New-ADUser -Name Weak -AccountPassword $w -Enabled $true"), "length, complexity", "weak password")
t~is(d~get(d~idBySam("Weak"), "enabled"), 0, "a disabled account is left behind")
/* -WhatIf and confirmation */
was = d~digest
t~is(ps("Remove-ADUser tom -WhatIf"), 'What if: Performing the operation "Remove" on target "CN=Tom Jones,OU=Sales,' || base || '".', "what if"); t~is(d~digest, was, "and nothing changed")
t~has(ps("Remove-ADUser tom"), "NonInteractive", "a removal asks first"); t~is(d~digest, was, "and nothing changed")
t~has(ps("Remove-ADOrganizationalUnit 'OU=Sales,"base"' -Recursive -Confirm:$false"), "Access is denied", "a protected OU")
t~is(d~idBySam("tom"), "", "but -Recursive had already removed the people in it")
/* changes */
r = ps("Disable-ADAccount ann -ErrorAction Stop"); t~has(r, "Cannot find", "ann went the same way")
r = ps(pw "New-ADUser Eve -AccountPassword $p -Enabled $true; Set-ADUser Eve -Title Boss -Replace @{info='x y'}; Move-ADObject (Get-ADUser Eve) -TargetPath 'OU=Leavers,"base"'; Rename-ADObject 'CN=Eve,OU=Leavers,"base"' -NewName 'Eve, the Boss'"); t~is(r, "", "set, move, rename")
eve = d~idBySam("Eve"); t~is(d~dnOf(eve), "CN=Eve\, the Boss,OU=Leavers," || base, "with a comma in the name"); t~is(d~get(eve, "title") d~get(eve, "info"), "Boss x y", "attributes")
r = ps("Get-ADUser -Filter 'Title -eq ""Boss""' | Disable-ADAccount; (Get-ADUser Eve).Enabled"); t~is(r, "False", "disabled down a pipeline")
t~is(ps("(Search-ADAccount -AccountDisabled -UsersOnly | Sort-Object Name).Name"), "Eve, the Boss" || "0a"x || "Weak", "search for disabled")
do 5; s~pc1~logon("priya", "wrong"); end
r = ps(pw "New-ADUser Lock -AccountPassword $p -Enabled $true"); do 5; s~pc1~logon("Lock", "wrong"); end
t~is(ps("(Search-ADAccount -LockedOut).Name"), "Lock", "locked out"); ps("Unlock-ADAccount Lock"); t~is(s~pc1~logon("Lock", "Winter-2026x")~code, "OK", "unlocked")
/* now Lock is logged on, and may not do much */
t~has(ps("Disable-ADAccount Administrator"), "Insufficient access rights", "an ordinary user"); t~is(ps("(Get-ADUser Administrator).Enabled"), "True", "may read")
s~pc1~logon("Administrator", "Lab-Admin-1")
r = ps("(Get-ADDomain).DNSRoot; (Get-ADDomainController -Filter *).Name; Test-ComputerSecureChannel"); t~is(r, "corp.example" || "0a"x || "DC1" || "0a"x || "DC2" || "0a"x || "True", "domain, controllers, trust")
t~is(ps("(Get-ADUser -Filter 'Name -eq ""Lock""' -Server DC2 | Measure-Object).Count"), "0", "DC2 has not heard of Lock yet")
/* not modelled: say so and do nothing */
was = d~digest; t~has(ps("Set-ADForest -LockoutThreshold 0"), "not modelled", "a cmdlet we do not have"); t~is(d~digest, was, "did nothing")
/* the network breaks */
s~cut("dc1"); s~cut("dc2"); t~has(ps("Get-ADUser Lock"), "Unable to contact the server", "no controller"); s~mend("dc1"); s~mend("dc2"); t~is(ps("(Get-ADUser Lock).Name"), "Lock", "and back")
/* what would it do? */
r = ps(pw "New-ADUser Zoe -AccountPassword $p -Enabled $true; Add-ADGroupMember 'Domain Admins' Zoe"); lab~replicate; was = d~digest
i = lab~rehearse(.Work~new("Disable-ADAccount Administrator; Disable-ADAccount Zoe; Add-ADGroupMember 'Enterprise Admins' Lock"))
t~has(i~string, "LOCKOUT  nobody is left who can log on as a Domain Admin", "the rehearsal sees the disaster"); t~has(i~string, "Lock gains Enterprise Admins", "and the new power")
t~is(d~digest, was, "and the domain is as it was"); t~is(s~pc1~logon("Zoe", "Winter-2026x")~code, "OK", "Zoe can still log on")
/* a parameter that Windows has and this module has not is called so */
t~has(ps("Get-ADUser priya -Partition 'DC=corp'"), "the parameter -Partition of Get-ADUser is not modelled", "a real parameter that is not here")
t~has(ps("New-ADUser quentin -City Paisley"), "the parameter -City of New-ADUser is not modelled", "and at a cmdlet that changes something"); t~is(d~idBySam("quentin"), "", "where nothing was done")
t~has(ps("Search-ADAccount -LockedOut -ResultSetSize 5"), "not modelled", "a switch"); t~has(ps("Get-ADUser priya -Nonsense 1"), "A parameter cannot be found", "an invented one does not exist")
m = .AdCmdlets~new(s~pc1); bad = ""
do n over m~cmdlets~allIndexes
  if m~unmodelled(n) = "" then bad = bad n":no-list"
  do w over m~unmodelled(n)~makeArray(" ")
    if wordpos(w~strip("T", "!"), m~cmdlets[n]~changestr("!", "")) > 0 | wordpos(w~strip("T", "!"), m~unmodelled(n)~changestr("!", "")) <> wordpos(w, m~unmodelled(n)) then bad = bad n":"w
  end
end
t~is(bad, "", "each cmdlet has its list, and no parameter is in both")
t~has(ps("Get-ADUser ann tom"), "positional parameter cannot be found that accepts argument 'tom'", "one argument too many"); t~has(ps("New-ADGroup GG-X Global Security"), "accepts argument 'Security'", "the third of two"); t~is(ps("New-ADGroup GG-X Global; (Get-ADGroup GG-X).GroupScope"), "Global", "two are right"); t~has(ps("Get-KdsRootKey x"), "accepts argument 'x'", "and where none is taken")
lab~close
exit t~finish
ps:
  use arg script
  shown = run(sh, script)
  return shown
run: procedure
  use arg shell, script
  signal on syntax name notModelled
  r = shell~run(script)
  return (r~out || r~err)~strip("B", "0a"x)
notModelled:
  c = condition("O"); m = ""
  if c["ADDITIONAL"]~items > 0 then m = c["ADDITIONAL"][1]~string
  if m~pos("not modelled") = 0 then do; say c~message c~program c~position; raise propagate; end
  return m
::class Work
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-28"
::method init; expose script; use strict arg script
::method run
  expose script
  sh = .local["AD_TEST_SHELL"]; r = sh~run(script); return r~out || r~err
::requires "AdCmdlets.cls"
::requires "TwoSites.cls"
::requires "AdTest.cls"
