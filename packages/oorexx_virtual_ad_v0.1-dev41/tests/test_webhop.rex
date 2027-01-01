/* test_webhop.rex MODEL FOLDER - a page reads the database as the visitor, and
   "Some see it, some do not". Architecture: Tom Dyer. Code: Claude (Opus 5.6),
   1 Jan 2027. */
parse arg model root .
t = .AdTest~new("webhop"); call SysMkDir root; folder = model~left(model~lastPos("/")); nl = "0a"x
c = .SteelCage~fromFile(model, root); .local~cageOf = c; ann = "HQPC: logon ann Winter-2026x"; admin = "HQPC: logon Administrator Lab-Admin-1"; spn = "MSSQLSvc/SQL1.shop.example:1433"; forget = "WEB1: klist purge -li 0x3e7"; anon = "ANONYMOUS LOGON"; rows = "<td>1</td><td>2100.00</td>"
c~do("WEB1: logon Administrator Lab-Admin-1"); c~do(ann)
/* as it is */
t~has(page("pay"), "500", "nothing is set"); t~has(last(), anon, "the log says who came to the database"); t~is(c~do("WEB1: whoami"), "shop\administrator", "who sat there sits there again")
/* the list at the server */
c~do("DC1: Set-ADComputer WEB1 -Add @{'msDS-AllowedToDelegateTo'='"spn"'}"); t~has(page("pay"), "500", "the refusal is remembered"); c~do(forget); t~has(page("pay"), rows, "her rows"); t~has(page("who"), "SHOP\ann", "under her name"); t~is(c~do("WEB1: whoami"), "shop\administrator", "after a good page too")
t~has(page("pay", "10.0.10.90"), "500", "by the address: NTLM gives the server nothing to show"); t~has(last(), anon, "so nobody came"); t~has(last(), "NTLM", "the log has both")
c~do("WEB1: Add-LocalGroupMember 'Remote Management Users' 'SHOP\GG-Finance'"); t~has(c~do("HQPC: Invoke-Command -ComputerName WEB1 { sqlcmd -S SQL1 -Q 'SELECT 1' }"), anon, "for remoting the list alone is not enough"); c~do(forget)
c~do("DC1: Set-ADUser ann -AccountNotDelegated $true"); t~has(page("pay"), "500", "a sensitive account"); c~do("DC1: Set-ADUser ann -AccountNotDelegated $false"); c~do(forget); c~do("DC1: Add-ADGroupMember 'Protected Users' ann"); t~has(page("pay"), "500", "Protected Users"); c~do("DC1: Remove-ADGroupMember 'Protected Users' ann -Confirm:$false"); c~do(forget); t~has(page("pay"), rows, "as before")
c~do("DC1: Set-ADComputer WEB1 -Remove @{'msDS-AllowedToDelegateTo'='"spn"'}"); c~do(forget); t~has(page("pay"), "500", "off the list")
/* the list at the database */
c~do("DC1: Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount (Get-ADComputer WEB1)"); c~do(forget); t~has(page("who"), "SHOP\ann", "the database lets the server in"); c~do("DC1: Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount $null"); c~do(forget); t~has(page("who"), "500", "and no longer")
/* as the pool */
t~has(page("sum"), "500", "the computer has no login"); t~has(last(), "SHOP\WEB1$", "and it came as itself"); c~do("SRV1: logon Administrator Lab-Admin-1")
t~is(sql("CREATE LOGIN [SHOP\WEB1$] FROM WINDOWS; USE Payroll; CREATE USER [SHOP\WEB1$]; ALTER ROLE db_datareader ADD MEMBER [SHOP\WEB1$]")~pos("Msg"), 0, "a login for the computer"); t~has(page("sum"), "<td>6350.50</td>", "the sum, by the rights of the pool"); t~is(c~do("WEB1: whoami"), "shop\administrator", "the administrator still sits there")
/* an account for the pool */
c~do("DC1: New-ADUser svc_web -Path 'CN=Users,DC=shop,DC=example' -AccountPassword (ConvertTo-SecureString Web-Service-1 -AsPlainText -Force) -Enabled $true"); c~do("DC1: setspn -S HTTP/web1.shop.example svc_web"); c~do("WEB1: appcmd set apppool DefaultAppPool /processModel.identityType:SpecificUser /processModel.userName:SHOP\svc_web /processModel.password:Web-Service-1"); c~do("WEB1: Restart-Service w3svc")
c~do("DC1: Set-ADComputer WEB1 -Add @{'msDS-AllowedToDelegateTo'='"spn"'}"); t~has(page("pay"), "500", "the list of the computer no longer counts"); c~do("DC1: Set-ADUser svc_web -Add @{'msDS-AllowedToDelegateTo'='"spn"'}"); c~do(forget); t~has(page("pay"), rows, "that of the account does"); t~has(page("sum"), "500", "and as the pool it is somebody else"); t~has(last(), "SELECT permission was denied", "svc_web is in the domain, and has no rights there")
/* what a value may not do, and pages that are none */
put = "WEB1: Set-Content C:\inetpub\wwwroot\money\"; ignore = sql("USE Payroll; UPDATE Staff SET Name = '<b>&' WHERE Id = 2"); c~do(put"staff.query ""server SQL1`ndatabase Payroll`nas visitor`nSELECT Name FROM Staff WHERE Id = 2"""); t~has(page("staff"), "<td>&lt;b&gt;&amp;</td>", "a value is no piece of the page")
c~do(put"bad.query 'hello'"); t~has(page("bad"), "500", "no question in it"); t~has(last(), "cannot be read", "the log says so"); c~do(put"err.query ""server SQL1`ndatabase Payroll`nas visitor`nSELECT * FROM Nowhere"""); t~has(page("err"), "500", "an error of the database"); t~has(last(), "Nowhere", "in the log"); c~do(put"gone.query ""server SQL9`ndatabase Payroll`nas visitor`nSELECT 1"""); t~has(page("gone"), "500", "no such server"); t~is(c~do("WEB1: whoami"), "shop\administrator", "after all these errors he still sits there")
good = .AdSqlLink~method("ASK"); .AdSqlLink~define("ASK", .Breaks~method("ASK")); t~has(page("pay"), "500", "the program itself breaks"); t~has(last(), "Runtime Error", "the log says it"); t~is(c~do("WEB1: whoami"), "shop\administrator", "and even then he sits there"); .AdSqlLink~define("ASK", good)
/* the match */
say "the match"; m = .Match~new(folder"../matches/somesee.match", root"/m"); was = m~judge; t~is(was~word(1), was~word(3) - 1, "somesee: only priya's page is missing" was)
m~do("DC1: Set-ADUser svc_web -TrustedForDelegation $true"); m~do(forget); half = m~judge; t~is(half~word(1) < was~word(1), 1, "somesee: the shortcut makes it worse" half); m~do("DC1: Set-ADUser svc_web -TrustedForDelegation $false"); m~do("DC1: Set-ADUser priya -AccountNotDelegated $false"); m~do(forget); t~is(m~judge, was~word(3) "of" was~word(3), "somesee: mended"); do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
::routine page; use strict arg name, host = "web1"; return .cageOf~do("HQPC: (iwr http://"host"/money/"name".query -UseDefaultCredentials).Content")
::routine last; l = .cageOf~thing("WEB1")~service~log; return l[l~items]
::routine sql; return .cageOf~do('SRV1: sqlcmd -S SQL1 -Q "'arg(1)'"')
::class Breaks
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-01"
::method ask; return 1 / 0
::requires "Match.cls"
::requires "AdTest.cls"
::requires "AdSql.cls"
