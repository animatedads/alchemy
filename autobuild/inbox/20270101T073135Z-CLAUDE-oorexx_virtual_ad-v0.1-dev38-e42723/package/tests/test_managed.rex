/* test_managed.rex MODEL FOLDER - group managed service accounts: a password
   that nobody knows, and who may fetch it. Architecture: Tom Dyer.
   Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg model root .
t = .AdTest~new("managed"); call SysMkDir root; call SysMkDir root"/p"; call SysMkDir root"/b"; c = .SteelCage~fromFile(model, root); .local~cageOf = c; boss = "logon Administrator Lab-Admin-1"; ann = "logon ann Winter-2026x"; lost = "logon failure"
q = 'HQPC: sqlcmd -S SQL1 -d Payroll -W -h -1 -Q "SELECT auth_scheme FROM sys.dm_exec_connections WHERE session_id = @@SPID"'
/* the key of the domain */
t~has(ad("New-ADServiceAccount gSql -DNSHostName gsql.shop.example"), "Key does not exist", "no key yet"); t~has(ad("Add-KdsRootKey -EffectiveImmediately"), "-", "a key, and its number"); t~has(ad("New-ADServiceAccount gSql -DNSHostName gsql.shop.example"), "Key does not exist", "immediately is in ten hours")
t~is(ad("@(Get-KdsRootKey).Count"), "1", "it is there all the same"); r = ad("Add-KdsRootKey -EffectiveTime '27/12/2026 23:00:00'"); t~has(r, "-", "a lab counts back"); t~is(ad("@(Get-KdsRootKey | Where-Object { $_.KeyId -eq '"r"' }).Count"), "1", "two now, and each has its number")
/* the account */
t~has(ad("New-ADServiceAccount gSql"), "DNSHostName", "it wants the name of a host"); t~has(ad("New-ADServiceAccount gMuchTooLongAName -DNSHostName x.shop.example"), "range of values", "15 letters at most")
t~is(ad("New-ADGroup SqlHosts Global; New-ADServiceAccount gSql -DNSHostName gsql.shop.example -PrincipalsAllowedToRetrieveManagedPassword SqlHosts -ManagedPasswordIntervalInDays 7"), "", "made")
t~is(ad("$a = Get-ADServiceAccount gSql -Properties *; $a.SamAccountName + ' ' + $a.Enabled + ' ' + $a.ObjectClass + ' ' + $a.ManagedPasswordIntervalInDays"), "gSql$ True msDS-GroupManagedServiceAccount 7", "what it is")
t~is(ad("(Get-ADServiceAccount gSql -Properties PrincipalsAllowedToRetrieveManagedPassword).PrincipalsAllowedToRetrieveManagedPassword"), "CN=SqlHosts,CN=Users,DC=shop,DC=example", "who may fetch"); t~is(ad("(Get-ADServiceAccount -Filter *).Name"), "gSql", "found"); t~has(ad("Get-ADServiceAccount SQL1"), "Cannot find", "a computer is none")
t~has(ad("Set-ADAccountPassword gSql -Reset -NewPassword (ConvertTo-SecureString Other-2027x -AsPlainText -Force)"), "unwilling", "nobody sets its password"); t~has(ad("Set-ADObject (Get-ADServiceAccount gSql) -Replace @{'msDS-ManagedPasswordInterval'=1}"), "range of values", "nor the interval, later")
t~has(ad("New-ADServiceAccount gOne -RestrictToSingleComputer -DNSHostName x"), "not modelled", "the other kinds are said")
/* the service: three causes, one at a time */
c~do("SQL1:" boss); t~has(at("sc.exe config MSSQLSERVER obj= SHOP\gSql$"), "SUCCESS", "sc takes it without a password"); t~has(at("Restart-Service MSSQLSERVER"), lost, "SQL1 may not fetch the password")
t~is(at("Test-ADServiceAccount gSql")~word(1)~makeArray("0a"x)[1], "False", "the test says so"); t~has(at("Test-ADServiceAccount gSql"), "permission to use the group MSA", "and why"); t~has(at("Install-ADServiceAccount gSql"), "Cannot install service account", "nor be installed")
call ad "Add-ADGroupMember SqlHosts (Get-ADComputer SQL1)"; t~is(at("Test-ADServiceAccount gSql")~makeArray("0a"x)[1], "False", "in the group, with the ticket of before"); t~has(at("Start-Service MSSQLSERVER"), lost, "so the service too")
t~has(at("klist purge -li 0x3e7"), "purged", "the machine asks for a new ticket"); t~is(at("Test-ADServiceAccount gSql"), "True", "now it may"); t~is(at("Install-ADServiceAccount gSql"), "", "and install"); t~is(at("Start-Service MSSQLSERVER"), "", "it starts"); t~has(at("sc.exe qc MSSQLSERVER"), "SHOP\gSql$", "as the managed account")
c~do("HQPC:" ann); t~is(c~do(q)~word(1)~makeArray("0a"x)[1], "NTLM", "nobody has given it the name of the service"); r = ad("setspn -Q MSSQLSvc/sql1.shop.example"); t~has(r, "No such SPN", "the old name is gone")
call ad "Set-ADServiceAccount gSql -ServicePrincipalNames @{Add='MSSQLSvc/sql1.shop.example','MSSQLSvc/sql1.shop.example:1433'}"; c~do("HQPC:" ann); t~is(c~do(q)~word(1)~makeArray("0a"x)[1], "KERBEROS", "with the name, Kerberos")
/* time goes by */
d = c~thing("DC1")~nic~domain; id = d~idBySam("gSql$"); was = d~get(id, "key"); c~do("DC1: wait 8d"); c~do("HQPC:" ann); t~is(c~do(q)~word(1)~makeArray("0a"x)[1], "KERBEROS", "eight days later the service still opens"); t~is(d~get(id, "key") <> was, 1, "with another password"); now = d~time
t~is(d~check(id, .DirectoryCanonical~hash(was":"now), now, .false), "52e", "the old one is good for nothing"); t~is(at("Restart-Service MSSQLSERVER"), "", "and it starts again")
/* who may not */
call ad "Set-ADGroup SqlHosts -GroupCategory Distribution"; x = at("klist purge -li 0x3e7"); t~is(at("Test-ADServiceAccount gSql")~makeArray("0a"x)[1], "False", "a distribution group lets nobody in"); call ad "Set-ADServiceAccount gSql -PrincipalsAllowedToRetrieveManagedPassword (Get-ADComputer SQL1)"; t~is(at("Test-ADServiceAccount gSql"), "True", "the computer itself in the list")
c~do("HQPC:" boss); t~is(c~do("HQPC: Test-ADServiceAccount gSql")~makeArray("0a"x)[1], "False", "an administrator at another machine: it is the machine that counts"); call ad "Set-ADServiceAccount gSql -Enabled $false"; t~is(at("Test-ADServiceAccount gSql")~makeArray("0a"x)[1], "False", "nobody fetches for a disabled account"); t~has(at("Restart-Service MSSQLSERVER"), lost, "disabled"); call ad "Set-ADServiceAccount gSql -Enabled $true"
t~is(ad("whatif New-ADServiceAccount gTwo -DNSHostName x.shop.example")~pos("gTwo") > 0, 1, "a rehearsal shows it"); c~do("HQPC:" ann); t~has(c~do("HQPC: Add-KdsRootKey -EffectiveImmediately"), "denied", "ann makes no key"); t~is(ad("@(Get-KdsRootKey).Count"), "2", "two as before")
call ad "Remove-ADServiceAccount gSql -Confirm:$false"; t~has(at("Start-Service MSSQLSERVER"), lost, "the account is gone")
/* the match "The password that nobody knows" */
m = .Match~new(filespec("L", model) || "../matches/nobody.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "nobody: broken" was)
m~do("DC1: Add-ADGroupMember SqlHosts (Get-ADComputer SQL1)"); t~has(m~do("SQL1: Start-Service MSSQLSERVER"), lost, "the group alone does not do it: the ticket is of before"); m~do("SQL1: klist purge -li 0x3e7"); t~is(m~do("SQL1: Start-Service MSSQLSERVER"), "", "it runs"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "ann still comes in the old way, or not at all" was)
do n over .array~of("MSSQLSvc/sql1.shop.example", "MSSQLSvc/sql1.shop.example:1433"); m~do("DC1: setspn -D" n "svc_old"); m~do("DC1: setspn -S" n "gSql$"); end; m~do("HQPC: logon ann Winter-2026x"); was = m~judge; t~is(was~word(1), was~word(3), "nobody: mended" was)
/* two controllers come to the same password without asking each other; a read-only one asks above */
kds = "DC1: Add-KdsRootKey -EffectiveTime '27/12/2026 23:00:00'"; c = .SteelCage~fromFile(model~changeStr("adsql", "adpair"), root"/p"); c~do(kds); c~do("DC1: New-ADServiceAccount gSql -DNSHostName gsql.shop.example"); c~do("DC1: wait 2h"); c~do("DC1: wait 31d")
keys = ""; do n over .array~of("DC1", "DC2"); d = c~thing(n)~nic~domain; d~renewManaged; id = d~idBySam("gSql$"); keys = keys d~get(id, "key") d~get(id, "epoch"); end; t~is(keys~subWord(1, 2), keys~subWord(3, 2), "the same at both"); t~is(keys~word(2), "1", "the second interval")
c = .SteelCage~fromFile(model~changeStr("adsql", "adbranch"), root"/b"); c~do(kds); c~do("DC1: New-ADServiceAccount gSql -DNSHostName gsql.shop.example -PrincipalsAllowedToRetrieveManagedPassword (Get-ADComputer BRPC)"); c~do("DC1: wait 4h"); c~do("BRPC: logon Administrator Lab-Admin-1"); t~is(c~do("BRPC: Test-ADServiceAccount gSql"), "True", "in the branch, by way of the read-only controller")
t~is(c~thing("BRDC")~nic~domain~get(c~thing("BRDC")~nic~domain~idBySam("gSql$"), "key"), "", "which keeps nothing of it")
exit t~finish
::routine ad; use strict arg x; return .cageOf~do("DC1:" x)
::routine at; use strict arg x; return .cageOf~do("SQL1:" x)
::requires "Match.cls"
::requires "AdTest.cls"
::requires "AdDomain.cls"
