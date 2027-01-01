/* test_protect.rex MODEL FOLDER - the group Protected Users: what it takes from
   its members, and the match "The armour".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. */
numeric digits 20
parse arg model root .
t = .AdTest~new("protect"); call SysMkDir root
c = .SteelCage~fromFile(model, root); folder = model~left(model~lastPos("/")); .local~cageOf = c; ann = "HQPC: logon ann Winter-2026x"; ben = "HQPC: logon ben Winter-2026x"; in = "DC1: Add-ADGroupMember 'Protected Users' ann"; out = "DC1: Remove-ADGroupMember 'Protected Users' ann -Confirm:$false"; no = "from an untrusted domain"; anon = "ANONYMOUS LOGON"; hq = c~thing("HQPC")~client
c~do("DC1: New-ADUser ben -Path 'CN=Users,DC=shop,DC=example' -AccountPassword (ConvertTo-SecureString Winter-2026x -AsPlainText -Force) -Enabled $true"); c~do("DC1: Add-ADGroupMember GG-Finance ben")
/* the group */
t~has(c~do("DC1: (Get-ADGroup 'Protected Users').SID"), "-525", "its number"); t~is(c~do("DC1: (Get-ADGroup 'Protected Users').GroupScope"), "Global", "its scope"); t~is(c~do("DC1: Get-ADGroupMember 'Protected Users'"), "", "nobody is in it")
/* NTLM */
c~do(ann); t~is(name(), "3", "before: by name"); t~is(byAddress(), "3", "and by address, which is NTLM"); t~is(life(), "36000", "ten hours"); c~do(in); t~has(byAddress(), no, "no NTLM, at once"); t~is(name(), "3", "Kerberos as ever"); t~has(c~do("DC1: Get-WinEvent -LogName Security -MaxEvents 30 | Where-Object Id -eq 4776 | Format-List Message"), "0xc000006e", "the controller writes down why"); c~do(ben); t~is(byAddress(), "3", "others are not touched")
c~do(ann); t~is(life(), "14400", "a new ticket: four hours"); c~do(out); t~is(byAddress(), "3", "taken out: NTLM works at once, whatever the ticket says")
c~do("DC1: New-ADGroup GG-Inner Global"); c~do("DC1: Add-ADGroupMember GG-Inner ann"); c~do("DC1: Add-ADGroupMember 'Protected Users' GG-Inner"); t~has(byAddress(), no, "through a group too"); c~do(ann); t~is(life(), "14400", "and the ticket"); c~do("DC1: Remove-ADGroupMember 'Protected Users' GG-Inner -Confirm:$false")
/* nobody passes the login on */
c~do(ann); c~do("SRV1: logon Administrator Lab-Admin-1"); c~do("SRV1: Add-LocalGroupMember 'Remote Management Users' 'SHOP\GG-Finance'"); c~do("DC1: Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount (Get-ADComputer SRV1)"); t~is(job(), "3", "SRV1 may speak for her"); c~do(in); t~has(job(), anon, "not for somebody in the group"); c~do(out); c~do("SRV1: klist purge -li 0x3e7"); t~is(job(), "3", "out of it: again")
c~do("DC1: Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount $null"); c~do("DC1: Set-ADComputer SRV1 -TrustedForDelegation $true"); c~do("SRV1: klist purge -li 0x3e7"); t~is(job(), "3", "a server trusted for everything"); c~do(in); t~has(job(), anon, "cannot either"); c~do("DC1: Set-ADComputer SRV1 -TrustedForDelegation $false"); c~do("SRV1: klist purge -li 0x3e7")
/* four hours, and then a new logon */
c~do(ann); c~do("DC1: wait 3h"); t~is(name(), "3", "three hours: good"); c~do("DC1: wait 2h"); t~has(name(), "Login failed", "five hours: over"); t~has(name(), "Login failed", "asking twice does not help"); t~has(c~do("HQPC: (Get-ADUser ann).Name"), "Unable to contact the server", "nor for the directory"); t~is(hq~session~user, "ann", "she still sits there"); t~has(c~do(ann), "Signed in as ann by DC1", "a new logon"); t~is(name(), "3", "is good again"); c~do("HQPC: klist purge"); t~has(name(), "Login failed", "a ticket thrown away does not come back by itself"); c~do(ben); c~do("DC1: wait 5h"); t~is(name(), "3", "five hours do nothing to others"); c~do("HQPC: klist purge"); t~is(name(), "3", "nor does the purge")
/* no controller */
c~do(ann); c~do(ben); c~do("DC1: Stop-Service NTDS"); t~has(c~do(ann), "your domain isn't available", "no logon from memory"); t~has(c~do(ben), "stored credentials", "others can"); c~do("DC1: Start-Service NTDS"); t~has(c~do(ann), "by DC1", "with a controller all is well"); c~do(out); c~do(ann); c~do("DC1: Stop-Service NTDS"); t~has(c~do(ann), "stored credentials", "out of the group she is remembered again"); c~do("DC1: Start-Service NTDS")
/* a wrong password is that first */
c~do(in); t~has(c~do("HQPC: logon ann Wrong-1x"), "incorrect", "a wrong password stays a wrong password")
/* a child domain, a branch, a trust: each has its own */
f = .SteelCage~fromFile(folder"adforest.cage", root"/f"); n = 0
do x over .CageAd~of(f)["labs"]; d = .CageAd~of(f)["labs"][x]~first~domain; n = n + (d~idBySam("Protected Users") <> ""); end; t~is(n, .CageAd~of(f)["labs"]~items, "each domain of a forest has the group"); t~is(n > 1, 1, "there are several")
b = .SteelCage~fromFile(folder"adbranch.cage", root"/b"); b~do("DC1: Add-ADGroupMember 'Protected Users' ann"); b~do("DC1: replicate"); b~do("BRDC: replicate"); k = b~thing("BRPC")~client; k~logon("ann", "Winter-2026x"); s = k~session~ticket; t~is(s~word(3) - s~word(2), 14400, "a read-only controller gives four hours too")
now = k~time; key = .AdDomain~keyOf("shop.example", "Winter-2026x"); t~is(k~passThrough("ann", now, .DirectoryCanonical~hash(key":"now)), "NO 52f", "head office refuses NTLM"); b~do("DC1: New-ADGroup Branch-Staff Global; Add-ADGroupMember Branch-Staff ann,(Get-ADComputer BRPC); Add-ADDomainControllerPasswordReplicationPolicy BRDC -AllowedList Branch-Staff"); b~do("BRDC: replicate"); b~do('DC1: repadmin /rodcpwdrepl BRDC DC1 "CN=ann,OU=Finance,DC=shop,DC=example" "CN=BRPC,CN=Computers,DC=shop,DC=example"'); b~do("DC1: Stop-Service NTDS"); now = k~time; t~is(k~passThrough("ann", now, .DirectoryCanonical~hash(key":"now)), "NO 52f", "the branch does so by itself"); t~has(k~logon("ann", "Winter-2026x")~text, "by BRDC", "while Kerberos works there"); b~do("DC1: Start-Service NTDS"); now = k~time; t~is(k~passThrough("priya", now, .DirectoryCanonical~hash(key":"now))~left(2) == "NO", 0, "to nobody else")
w = .SteelCage~fromFile(folder"adtrust.cage", root"/w"); w~do("DC1: Add-DnsServerConditionalForwarderZone -Name corp.example -MasterServers 10.0.20.5"); w~do("DC1: netdom trust shop.example /d:corp.example /add /ud:CORP\Administrator /pd:Corp-Admin-1"); w~do("CDC1: Add-DnsServerConditionalForwarderZone -Name shop.example -MasterServers 10.0.10.5"); k = w~thing("HQPC")~client; key = .AdDomain~keyOf("corp.example", "Autumn-2026c"); now = k~time; r = k~passThrough("CORP\eva", now, .DirectoryCanonical~hash(key":"now)); t~is(r~left(3) == "NO ", 0, "across a trust NTLM works" r); w~do("CDC1: Add-ADGroupMember 'Protected Users' eva"); now = k~time; r = k~passThrough("CORP\eva", now, .DirectoryCanonical~hash(key":"now)); t~is(r, "NO 52f", "across a trust her own domain refuses NTLM")
/* the match */
m = .Match~new(folder"../matches/armour.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "armour: broken" was); m~do("DC1: Remove-ADGroupMember 'Protected Users' GG-Privileged -Confirm:$false"); half = m~judge; t~is(half~word(1) < half~word(3), 1, "armour: too much undone" half); m~do("DC1: Add-ADGroupMember 'Protected Users' GG-Privileged"); m~do("DC1: Remove-ADGroupMember GG-Privileged svc_backup -Confirm:$false"); t~is(m~judge, was~word(3) "of" was~word(3), "armour: mended"); do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
::routine name; return sql("SQL1")
::routine byAddress; return sql("10.0.10.80")
::routine sql
  r = .cageOf~do("HQPC: sqlcmd -S" arg(1) "-d Payroll -W -h -1 -Q 'SET NOCOUNT ON; SELECT COUNT(*) FROM Pay'"); return r~strip("B", "0a"x)~makeArray("0a"x)[1]~strip
::routine life
  numeric digits 20; k = .cageOf~thing("HQPC")~client~session~ticket; return k~word(3) - k~word(2)
::routine job
  r = .cageOf~do("HQPC: Invoke-Command -ComputerName SRV1 { sqlcmd -S SQL1 -d Payroll -W -h -1 -Q 'SET NOCOUNT ON; SELECT COUNT(*) FROM Pay' }"); return r~strip("B", "0a"x)~makeArray("0a"x)[1]~strip
::requires "Match.cls"
::requires "AdTest.cls"
::requires "VirtualAd.cls"
