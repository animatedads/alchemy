/* test_cage.rex MODEL FOLDER - the virtual AD inside a Steel Cage.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
parse arg model root .
t = .AdTest~new("cage"); c = .SteelCage~fromFile(model, root); at = c~steps~items
t~has(c~do("DC2: (Get-ADUser priya).DistinguishedName"), "CN=priya,OU=Finance,DC=shop,DC=example", "the second controller fetches its copy when it is first used")
t~is(c~do("DC1: (Get-ADGroupMember DL-Payroll -Recursive | Sort-Object Name).Name"), "ann" || "0a"x || "priya", "the model's script was run")
clean = c~digest
t~is(clean~pos("Winter-2026x") + clean~pos("Lab-Admin-1"), 0, "no password in what is held")
d = c~thing("DC1")~nic~domain
t~is(clean~pos(d~get(d~idBySam("priya"), "key")) + clean~pos(d~policy("krbtgtKey")) + clean~pos(c2x(d~policy("krbtgtKey"))), 0, "and no key made from one"); at = c~steps~items
/* people and machines */
t~has(c~do("HQPC: logon priya Winter-2026x"), "by DC1", "head office signs on at DC1"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC2", "the branch at DC2")
t~is(c~do("BRPC: whoami"), "shop\priya", "whoami"); t~is(c~do("BRPC: trust"), "True", "the machine is a member")
t~has(c~do("HQPC: logon tom Winter-2026x"), "disabled", "tom has left")
t~has(c~do("BRPC: Get-ADUser ann"), "SamAccountName    : ann", "AD cmdlets at a member"); t~has(c~do("BRPC: Remove-ADUser ann -Confirm:$false"), "Insufficient access rights", "with her own rights only")
t~is(c~do("BRPC: Test-Path C:\Windows"), "True", "and the rest of the machine's PowerShell is there")
t~has(c~do("HQPC: Move-ADDirectoryServer"), "not modelled", "a real cmdlet that is not here is called not modelled"); t~has(c~do("HQPC: Get-ADNonsense"), "not recognized", "an invented one is not recognized")
/* the other machines see a controller as a machine */
t~has(c~do("WEB: ping -c 1 10.0.10.5"), " 0% packet loss", "ping from the Linux machine"); t~has(c~do("WEB: nc -z 10.0.10.5 389; nc -z 10.0.10.5 3389"), "389 port succeeded", "an open port")
t~has(c~do("WEB: nc -z 10.0.10.5 3389"), "refused", "a closed one"); t~has(c~do("BRPC: ping dc1.shop.example"), "Reply from 10.0.10.5", "the domain's DNS serves the switch's own hosts")
/* time and replication */
c~do("DC1: Set-ADUser ann -Title Boss"); t~has(c~do("DC1: wait 1h"), "10:00:00", "an hour goes by"); t~is(c~do("DC2: (Get-ADUser ann -Properties Title).Title"), "", "the branch has not heard: another site")
c~do("DC1: wait 2h"); t~is(c~do("DC2: (Get-ADUser ann -Properties Title).Title"), "Boss", "after three hours it has")
/* faults */
c~do("DC2: Stop-Service NTDS"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC1", "the directory service stopped: the other controller serves"); t~has(c~do("BRPC: ping 10.0.20.5"), "Reply from", "the machine itself still answers")
c~do("DC2: Start-Service NTDS"); c~do("cut DC1"); t~has(c~do("DC2: replicate"), "1722", "a cut cable stops replication"); c~do("cut DC2")
t~has(c~do("BRPC: logon priya Winter-2026x"), "stored credentials", "nobody answers"); t~has(c~do("BRPC: logon ann Winter-2026x"), "domain isn't available", "and ann was never here"); c~do("mend DC1"); c~do("mend DC2")
c~do("BRPC: skew 900"); t~has(c~do("BRPC: logon priya Winter-2026x"), "time and/or date difference", "a wrong clock"); c~do("BRPC: skew 0")
c~do("DC1: Remove-ADComputer HQPC -Confirm:$false"); t~is(c~do("HQPC: trust"), "False", "its account is gone"); t~is(c~digest == clean, 0, "the digest sees all this")
say "    " c~rematch(c~steps~items - at); t~is(c~digest == clean, 1, "a rematch puts everything back"); t~is(c~do("HQPC: trust"), "True", "and HQPC is trusted")
/* models that are wrong say so */
t~has(wrong(.array~of("switch CORE", "uses VirtualAd.cls", "adpc P 10.0.10.9 vlan 10 port 3 shop.example"), root"/w1"), "needs a controller", "a member without a controller")
t~has(wrong(.array~of("switch CORE", "uses VirtualAd.cls", "dc D 10.0.10.9 vlan 10 port 3 admin X"), root"/w2"), "first word is the domain", "a controller without a domain")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/payday.match", root"/m")
t~is(m~judge, "7 of 10", "payday: broken; no replication has been tried yet")
m~do("DC1: Enable-ADAccount priya"); m~do("DC1: Add-ADGroupMember DL-Payroll GG-Finance"); m~do("DC2: replicate")
t~is(m~judge, "6 of 10", "payday: mended at head office only; the branch is no better, and replication is seen to fail")
m~do("CORE: configure terminal; ip access-list extended HQIN; no 5; end"); t~is(m~judge~word(1) < 10, 1, "payday: the port is open, but nobody has replicated yet")
m~do("DC1: wait 3h"); t~is(m~judge, "10 of 10", "payday: time alone does the rest")
do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300); end
exit t~finish
wrong: procedure
  use arg lines, root
  signal on syntax name said
  x = .SteelCage~new(lines, root); return "nothing was said"
said: return condition("O")~message
::requires "Match.cls"
::requires "AdTest.cls"
