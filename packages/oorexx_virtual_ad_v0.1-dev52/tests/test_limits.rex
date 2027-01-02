/* test_limits.rex MODEL FOLDER - what somebody with small rights gets, and not
   more: a helper who may create users in one OU and has one account and one
   group; his attempts to get further; the doors of the web server.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2 Jan 2027. */
parse arg model root .
t = .AdTest~new("limits"); call SysMkDir root; c = .SteelCage~fromFile(model, root); .local~cageOf = c; .local~tOf = t; ou = "OU=Help,DC=shop,DC=example"; pw = "(ConvertTo-SecureString Winter-2026x -AsPlainText -Force)"; no = "Insufficient access"
do l over .array~of("New-ADOrganizationalUnit Help", "New-ADUser hank -Path 'CN=Users,DC=shop,DC=example' -AccountPassword" pw "-Enabled $true", "New-ADUser vic -Path '"ou"' -AccountPassword" pw "-Enabled $true", "New-ADGroup VG -Path '"ou"' -GroupScope Global", 'dsacls "'ou'" /G "SHOP\hank:CC;user"', 'dsacls "CN=vic,'ou'" /G "SHOP\hank:GA"', 'dsacls "CN=VG,'ou'" /G "SHOP\hank:WP;member"'); ignore = c~do("DC1:" l); end
call hq "logon hank Winter-2026x"
/* what he creates */
call made "a1", 1, "a user", "objectClass: user"
call made "a2", 0, "not one that is trusted with the tickets of others for a service", "objectClass: user", "msDS-AllowedToDelegateTo: cifs/DC1.shop.example"
do u over .array~of("16777730", "524802", "8706", "67109378"); call made "b"u, 0, "nor by the number" u, "objectClass: user", "userAccountControl:" u; end
call made "a3", 1, "a number without trust", "objectClass: user", "userAccountControl: 514"
call made "a4", 0, "no computer that is called a user", "objectClass: computer", "objectClass: user"
call made "a5", 0, "in no order", "objectClass: user", "objectClass: computer"
call made "a6", 0, "no group", "objectClass: group"; call made "a7", 0, "nothing without a kind", "objectClass: top"
ignore = c~do("DC1: Add-KdsRootKey -EffectiveTime ((Get-Date).AddHours(-10))"); call made "a8", 0, "no managed account", "objectClass: user", "objectClass: msDS-GroupManagedServiceAccount"
call made "a9", 0, "not into a group by a name of the entry", "objectClass: user", "memberOf: CN=Domain Admins,CN=Users,DC=shop,DC=example"; call made "a10", 0, "nor by its number", "objectClass: user", "primaryGroupID: 512"
call made "a11", 0, "not under the name of a controller", "objectClass: user", "servicePrincipalName: HOST/DC1.shop.example"; call made "a12", 0, "nor of a computer", "objectClass: user", "servicePrincipalName: HOST/SRV1"; call made "a13", 0, "nor as its directory", "objectClass: user", "servicePrincipalName: ldap/DC1.shop.example/shop.example"; call made "a14", 1, "a free name of a service", "objectClass: user", "servicePrincipalName: HTTP/www.shop.example"; call made "a15", 0, "and not once more", "objectClass: user", "servicePrincipalName: HTTP/www.shop.example"
ignore = put("x1", "CN=Users,DC=shop,DC=example", .array~of("objectClass: user")); t~is(c~do("DC1: @(Get-ADObject -Filter 'cn -eq ""x1""').Count"), "0", "and not elsewhere")
/* the account that is his */
t~is(hq("Set-ADUser vic -Description new"), "", "his to change"); do x over .array~of("-TrustedForDelegation $true", "-Replace @{'msDS-AllowedToDelegateTo'='cifs/DC1.shop.example'}", "-Replace @{userAccountControl=524800}", "-Replace @{userAccountControl=16777728}", "-Replace @{userAccountControl=8192}", "-Replace @{userAccountControl=67108864}"); t~has(hq("Set-ADUser vic" x), no, x); end
t~has(hq("Set-ADUser vic -ServicePrincipalNames @{Add='HOST/DC1.shop.example'}"), "not unique", "not the name of a controller"); t~has(hq("Set-ADUser vic -ServicePrincipalNames @{Add='HOST/srv1'}"), "not unique", "nor of a server, in small letters"); t~is(hq("Set-ADUser vic -ServicePrincipalNames @{Add='HOST/other.example'}"), "", "a name that means nobody here"); t~is(c~do("DC1: Set-ADComputer SRV1 -ServicePrincipalNames @{Add='HOST/SRV1.shop.example'}"), "", "the computer itself may have it written down")
t~has(hq("Add-ADPrincipalGroupMembership vic 'Domain Admins'"), no, "no way into another group"); t~is(hq("Add-ADGroupMember VG vic"), "", "into his own group"); t~has(hq("Set-ADGroup VG -GroupScope Universal"), no, "he has its members, not the group"); t~has(hq("Add-ADGroupMember 'Domain Admins' VG"), no, "and the group goes nowhere"); t~has(hq("Set-ADUser vic -SamAccountName Administrator"), "already exists", "no name that is taken"); t~has(hq("Move-ADObject 'CN=vic,"ou"' 'CN=Users,DC=shop,DC=example'"), no, "not out of the OU")
/* what was deleted */
ignore = c~do("DC1: Remove-ADUser a3 -Confirm:$false"); find = "@(Get-ADObject -Filter 'samaccountname -eq ""a3""' -IncludeDeletedObjects).Count"; t~is(hq(find), "0", "what was deleted he does not see"); t~is(c~do("DC1:" find), "1", "an administrator does")
/* the machine */
do x over .array~of("New-LocalGroup x", "Rename-LocalGroup Users x", "Set-LocalGroup Administrators -Description x", "Remove-LocalGroup Users", "New-LocalUser x -NoPassword", "Add-LocalGroupMember Administrators hank"); t~has(hq(x), "denied", x); end
/* what belongs to the whole machine. He sits at it, and is no administrator of it */
do x over .array~of("Stop-Service Spooler", "Start-Service WinRM", "Restart-Service Spooler", "Set-Service Spooler -StartupType Disabled"); t~has(hq(x), "due to the following error", x); end; t~is(hq("(Get-Service Spooler).Status"), "Running", "the service runs on")
do x over .array~of("New-Item HKLM:\Software\X", "Set-ItemProperty HKLM:\Software\Microsoft -Name a -Value 1"); t~has(hq(x), "not allowed", x); end; t~is(hq("New-Item HKCU:\Software\X"), "", "HKCU is his own")
do x over .array~of("Set-Content C:\Windows\x.txt a", "New-Item C:\Windows\System32\x.txt", "New-Item 'C:\Program Files\x.txt'", "'a' > C:\windows\x.txt", "ldifde -f C:\Windows\x.ldf", "Remove-Item C:\Windows -Recurse", "Rename-Item C:\Windows x", "Move-Item C:\Windows C:\y", "Set-Content C:\Temp\..\Windows\x.txt a", "Set-Content c:/windows/x.txt a"); t~has(hq(x), "denied", x); end; t~is(hq("Set-Content C:\b.txt a; Get-Content C:\b.txt"), "a", "a folder that is nobody's"); t~has(hq("New-NetFirewallRule -DisplayName x -Action Allow"), "denied", "no hole in the firewall")
ignore = c~do("WEB1: logon hank Winter-2026x"); web = "C:\inetpub\wwwroot\money\web.auth"; t~has(c~do("WEB1: Set-Content" web "-Value 'allow *'"), "denied", "nor does he write the rules of the web server"); t~has(c~do("WEB1: Stop-Service W3SVC"), "cannot be stopped", "or stop it"); t~has(hq("Invoke-Command WEB1 { Set-Content" web "-Value 'allow *' }"), "denied", "from afar neither")
ignore = hq("logon Administrator Lab-Admin-1"); t~is(hq("New-Item HKLM:\Software\X; Set-Content C:\Windows\x.txt a; Get-Content C:\Windows\x.txt"), "a", "an administrator may"); t~has(hq("Stop-Service Spooler; (Get-Service Spooler).Status"), "Stopped", "this too"); c~do("power off DC1"); t~is(hq("New-Item HKLM:\Software\Y"), "", "the token of his logon is enough, without a controller"); c~do("power on DC1"); call hq "logoff"; t~has(hq("New-Item HKLM:\Software\Z"), "not allowed", "nobody is no administrator"); call hq "logon hank Winter-2026x"
/* the web server: every way to the folder that is not for him */
do u over .array~of("money/plan.htm", "Money/plan.htm", "MONEY//plan.htm", "staff/../money/plan.htm", "%6doney/plan.htm", "money%2fplan.htm", "money%5cplan.htm", "money\plan.htm", "money./plan.htm", "money%20/plan.htm", "money/plan.htm.", "money/plan.htm%20", "money/plan.htm::$DATA", "./money/./plan.htm", "..%2fwwwroot/money/plan.htm", "%252e/money/plan.htm", "money/web.auth", "money/WEB.AUTH", "money/web.auth.", "money/web.auth%20", "money/", "money", "../../Windows/win.ini", "money/sum.query", "MONEY/pay.query")
  r = web(u); t~is(r~pos("40") > 0 & r~pos("allow") = 0, .true, "GET" u "=>" r~left(min(r~length, 120)))
end
t~has(web("index.htm"), "<", "the open page he gets"); ignore = c~do("WEB1: logon Administrator Lab-Admin-1")
call rules "'allow *'"; t~has(web("money/plan.htm"), "<", "a rule for all who signed on"); call rules "'allow *','deny SHOP\VG'"; ignore = c~do("DC1: Add-ADGroupMember VG hank"); t~has(web("money/plan.htm"), "<", "the new group counts after the next logon"); call hq "logon hank Winter-2026x"; t~has(web("money/plan.htm"), "401", "a no is stronger, wherever it stands"); call rules "'deny SHOP\Nobody','allow *'"; t~has(web("money/plan.htm"), "401", "a no for a name that nobody knows shuts the door")
exit t~finish
::routine hq; use strict arg x; return .cageOf~do("HQPC:" x)~strip("B", "0a"x)
::routine web; use strict arg u; return hq("(Invoke-WebRequest 'http://WEB1/"u"' -UseDefaultCredentials).Content")
::routine rules; use strict arg x; ignore = .cageOf~do("WEB1: Set-Content C:\inetpub\wwwroot\money\web.auth -Value" x)
::routine put
  use strict arg cn, where, rows
  x = "'dn: CN="cn","where"','changetype: add'"; do l over rows; x = x",'"l"'"; end
  ignore = hq("Set-Content C:\a.ldf -Value" x",'sAMAccountName:" cn"'"); return hq("ldifde -i -f C:\a.ldf")
::routine made
  use arg cn, want, what; rows = .array~new; do i = 4 to arg(); rows~append(arg(i)); end
  r = put(cn, "OU=Help,DC=shop,DC=example", rows); .tOf~is(.cageOf~do("DC1: @(Get-ADObject -Filter 'cn -eq """cn"""').Count")~strip("B", "0a"x), want, what "=>" r~changeStr("0a"x, " ")~right(150))
::requires "Match.cls"
::requires "AdTest.cls"
