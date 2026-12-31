/* test_sites.rex MODEL FOLDER - sites, subnets and site links: which controller
   a machine takes, how soon controllers hear each other, and the match "The
   long way round".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("sites")
/* numbers */
t~is(.AdSites~subnetOf("10.0.20.5", "255.255.255.0"), "10.0.20.0/24", "address and mask"); t~is(.AdSites~subnetOf("172.16.99.7", "255.255.240.0"), "172.16.96.0/20", "a mask in the middle of an octet"); t~is(.AdSites~subnetOf("200.1.2.3", "255.255.255.255"), "200.1.2.3/32", "one address")
t~is(.AdSites~covers("10.0.20.48/28", "10.0.20.50"), 1, "inside"); t~is(.AdSites~covers("10.0.20.48/28", "10.0.20.64"), 0, "just outside"); t~is(.AdSites~covers("0.0.0.0/0", "255.1.1.1"), 1, "the whole world")
do bad over .array~of("10.0.20.5/24", "10.0.20.0", "10.0.20.0/33", "10.0.300.0/24", "10.0.20/24", "10.0.20.0/x"); t~is(.AdSites~subnetFits(bad), 0, "no subnet:" bad); end
t~is(.AdSites~minutes(20), 15, "20 minutes are 15"); t~is(.AdSites~minutes(23), 30, "23 are 30"); t~is(.AdSites~minutes(1), 15, "never below 15"); t~is(.AdSites~minutes(180), 180, "three hours stay")
/* ways over links */
d = .AdDomain~new("way.example", "DC1", .AdClock~new); d~found("Lab-Admin-1"); w = .AdSites~new(d); bd = d~baseDn
do s over .array~of("A", "B", "C", "D"); r = d~add("SITE", .AdSites~homeOf("SITE", bd), s, .directory~new); t~is(r~ok, 1, "site" s); end
call join "AB", "A B", 100, 60; call join "BC", "B C", 100, 30; call join "AC", "A C", 300, 15
t~is(w~way("A", "C"), "200 60 0", "two cheap links beat one dear one, at the pace of the slower"); t~is(w~way("A", "D"), "", "no link, no way"); t~is(w~way("A", "a"), "0 0 1", "at home")
t~is(d~add("SITE", bd, "X", .directory~new)~code, "AD_NAMING_VIOLATION", "a site stands with the sites"); t~is(d~add("SITE", .AdSites~homeOf("SITE", bd), "a b", .directory~new)~code, "AD_BAD_NAME", "a name that DNS cannot hold")
/* in the cage: the branch loses its subnet */
c = .SteelCage~fromFile(model, root); find = "nltest /dsgetdc:shop.example"
t~has(c~do("BRPC:" find), "\\DC2.shop.example", "nobody told the PC: its address did"); t~is(c~do("BRPC: nltest /dsgetsite")~makeArray("0a"x)[1], "BRANCH", "the site of the PC")
t~is(c~do("DC1: (Get-ADDomainController DC2).Site"), "BRANCH", "the site of a controller"); t~is(c~do("DC1: (Get-ADReplicationSubnet -Filter *).Name | Sort-Object")~translate(" ", "0a"x), "10.0.10.0/24 10.0.20.0/24", "the model made the subnets")
r = c~do("DC1: whatif Remove-ADReplicationSubnet 10.0.20.0/24 -Confirm:$false"); t~has(r, "BRPC is in no site any more (was BRANCH)", "whatif: who loses the site"); t~is(r~pos("HQPC"), 0, "and nobody else"); t~is(r~pos("BIN "), 0, "sites are not for the bin")
c~do("DC1: Remove-ADReplicationSubnet 10.0.20.0/24 -Confirm:$false"); c~do("DC2: replicate")
t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC2", "the PC keeps a good controller for twelve hours"); c~do("BRPC: logoff"); c~do("DC1: wait 1h"); t~has(c~do("BRPC: logon ann Winter-2026x"), "by DC2", "and does not ask again"); c~do("BRPC:" find "/force")
r = c~do("BRPC:" find "/force"); t~has(r, "\\DC1.shop.example", "without a site it takes any, over the long line"); t~is(r~pos("Our Site"), 0, "it is nowhere"); t~is(r~pos("CLOSE_SITE"), 0, "and not close")
t~has(c~do("BRPC: nltest /dsgetsite"), "ERROR_NO_SITENAME", "no site"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC1", "the sign-on goes there too")
t~has(c~do("DC1: Get-Content C:\Windows\debug\netlogon.log"), "12/28 10:00:00 [1024] SHOP: NO_CLIENT_SITE: BRPC 10.0.20.50", "the controller wrote it down")
/* mended: the PC finds home by itself, within a quarter of an hour */
c~do("DC1: New-ADReplicationSubnet 10.0.20.0/24 -Site BRANCH"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC1", "not at once"); c~do("DC1: wait 15m"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC2", "after a quarter of an hour")
c~do("DC2: Stop-Service NTDS"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC1", "its own is down"); c~do("DC2: Start-Service NTDS"); c~do("DC1: wait 10m"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC1", "ten minutes later"); c~do("DC1: wait 5m"); t~has(c~do("BRPC: logon priya Winter-2026x"), "by DC2", "and back again")
/* the narrowest subnet, and a site without a controller */
c~do("DC1: New-ADReplicationSite DEPOT; New-ADReplicationSubnet 10.0.20.48/28 DEPOT; New-ADReplicationSiteLink DEPOT-HQ DEPOT,HQ -Cost 20"); r = c~do("BRPC:" find "/force"); t~has(r, "Our Site Name: DEPOT", "the narrowest subnet counts"); t~has(r, "\\DC1.shop", "HQ is the cheapest way to DEPOT"); t~has(r, "CLOSE_SITE", "and looks after it")
c~do("DC1: New-ADReplicationSiteLink -Name DEPOT-BR -SitesIncluded DEPOT,BRANCH -Cost 10"); t~has(c~do("BRPC:" find "/force"), "\\DC1.shop", "the DNS of the branch has not heard of it"); c~do("DC2: replicate"); t~has(c~do("BRPC:" find "/force"), "\\DC2.shop", "now BRANCH is cheaper"); c~do("DC1: Set-ADReplicationSiteLink DEPOT-BR -Cost 500"); c~do("DC2: replicate"); t~has(c~do("BRPC:" find "/force"), "\\DC1.shop", "and now not")
t~has(c~do("DC1: Remove-ADReplicationSite HQ -Confirm:$false"), "only on a leaf object", "a site with a controller stays"); c~do("DC1: Remove-ADReplicationSite DEPOT -Confirm:$false"); t~is(c~do("DC1: @((Get-ADReplicationSubnet 10.0.20.48/28).Site).Count -eq 0 -or -not (Get-ADReplicationSubnet 10.0.20.48/28).Site"), "True", "its subnet belongs to nobody"); t~has(c~do("DC1: Remove-ADReplicationSubnet 10.0.20.48/28 -Confirm"), "NonInteractive", "asked first")
c~do("DC1: Remove-ADReplicationSubnet 10.0.20.48/28 -Confirm:$false")
/* the pace of a link */
t~has(c~do("DC1: whatif Set-ADReplicationSiteLink DEFAULTIPSITELINK -ReplicationFrequencyInMinutes 15"), "DC2 hears DC1 every 15 minutes (was every 180 minutes)", "whatif: sooner"); title = "(Get-ADUser ann -Properties Title).Title"
c~do("DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -ReplicationFrequencyInMinutes 30"); c~do("DC2: replicate"); c~do("DC1: wait 30m"); c~do("DC1: Set-ADUser ann -Title One"); c~do("DC1: wait 29m"); t~is(c~do("DC2:" title), "", "29 minutes: not yet"); c~do("DC1: wait 1m"); t~is(c~do("DC2:" title), "One", "30: there")
c~do("DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -Replace @{options=1}"); c~do("DC2: replicate"); c~do("DC1: Set-ADUser ann -Title Two; Start-Sleep 0"); c~do("DC1: wait 15s"); t~is(c~do("DC2:" title), "Two", "changes are passed on at once"); c~do("DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -Clear options"); c~do("DC2: replicate")
/* no link: silence, and nothing that looks like a failure */
r = c~do("DC1: whatif Set-ADReplicationSiteLink DEFAULTIPSITELINK -SitesIncluded @{Remove='BRANCH'}"); t~has(r, "!! SITE     DC2 hears DC1 no more by itself", "whatif: silence")
c~do("DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -SitesIncluded @{Remove='BRANCH'}"); c~do("DC2: replicate"); c~do("DC1: Set-ADUser ann -Title Three"); c~do("DC1: wait 5d"); t~is(c~do("DC2:" title), "Two", "five days, and nothing came"); t~is(c~do("DC2: repadmin /showrepl")~pos("failed"), 0, "nothing failed either")
c~do("DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -SitesIncluded @{Add='BRANCH'}"); c~do("DC2: replicate"); t~is(c~do("DC2:" title), "Three", "by hand it goes"); t~is(c~do("DC1: (Get-ADReplicationSiteLink DEFAULTIPSITELINK).SitesIncluded.Count"), "2", "both are in the link again")
/* a controller moves */
t~has(c~do("DC1: whatif Move-ADDirectoryServer DC2 HQ"), "DC2 is now in HQ (was BRANCH)", "whatif: a controller moves"); c~do("DC1: Move-ADDirectoryServer -Identity DC2 -Site HQ"); c~do("DC2: replicate"); t~is(c~do("DC2: nltest /dsgetsite")~makeArray("0a"x)[1], "HQ", "it knows"); t~has(c~do("DC1: repadmin /showrepl"), "HQ\DC2 via RPC", "repadmin too"); c~do("DC1: Set-ADUser ann -Title Four"); c~do("DC1: wait 15s"); t~is(c~do("DC2:" title), "Four", "in one site it takes 15 seconds"); c~do("DC1: Move-ADDirectoryServer DC2 BRANCH"); c~do("DC2: replicate")
/* a partition of its own, and who may touch it */
t~is(c~do('DC1: @(Get-ADObject -Filter ''Name -like "*BRANCH*"'').Count'), "0", "who asks the domain does not see it"); t~is(c~do('DC1: @(Get-ADObject -Filter ''Name -like "*BRANCH*"'' -SearchBase "CN=Configuration,DC=shop,DC=example").Count'), "1", "who asks there does")
c~do("HQPC: logon priya Winter-2026x"); t~has(c~do("HQPC: New-ADReplicationSite MINE"), "Insufficient access", "priya may not"); t~has(c~do("HQPC: Move-ADDirectoryServer DC2 HQ"), "Insufficient access", "nor move a controller"); c~do('DC1: dsacls "CN=DC2,OU=Domain Controllers,DC=shop,DC=example" /G "SHOP\priya:GW"'); c~do("DC1: wait 4h"); c~do("HQPC: logon priya Winter-2026x"); t~has(c~do("HQPC: Move-ADDirectoryServer DC2 HQ -Server DC1"), "Insufficient access", "not even who may write all of its attributes"); t~is(c~do("HQPC: (Get-ADReplicationSite).Name"), "HQ", "but look")
/* what is refused */
t~has(c~do("DC1: New-ADReplicationSubnet 10.0.20.5/24 HQ"), "bad syntax", "not the start of a subnet"); t~has(c~do("DC1: New-ADReplicationSubnet 10.9.0.0/16 NOWHERE"), "Cannot find an object", "an unknown site"); t~has(c~do("DC1: New-ADReplicationSite HQ"), "already in use", "twice"); t~has(c~do("DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -ReplicationFrequencyInMinutes 5"), "acceptable range", "five minutes are too few"); t~has(c~do("DC1: New-ADReplicationSiteLink X HQ,BRANCH -ReplicationSchedule 1"), "not modelled", "schedules are not here"); t~has(c~do("DC1: New-ADReplicationSubnet 2001:db8::/32 HQ"), "not modelled", "nor IPv6")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/longway.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "longway: broken" was); r = m~do("DC1: repadmin /replsummary"); t~is(r~pos("1722"), 0, "longway: nothing is red")
m~do("DC1: Set-ADReplicationSubnet 10.0.20.0/24 -Site BRANCH; Set-ADReplicationSiteLink DEFAULTIPSITELINK -SitesIncluded @{Add='BRANCH'}"); half = m~judge; t~is(half~word(1) < half~word(3), 1, "longway: DC2 has not heard of it" half)
m~do("DC2: repadmin /syncall /e"); m~do("BRPC: nltest /dsgetdc:shop.example /force"); t~is(m~judge, was~word(3) "of" was~word(3), "longway: mended"); do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
join: procedure expose d bd t
  use arg name, ends, cost, every
  a = .directory~new; l = .array~new; do e over ends~makeArray(" "); l~append("CN="e","||.AdSites~homeOf("SITE", bd)); end
  a["sitelist"] = l~makeString("L", "0a"x); a["cost"] = cost; a["replinterval"] = every
  t~is(d~add("SITELINK", .AdSites~homeOf("SITELINK", bd), name, a)~ok, 1, "link" name)
  return
::requires "Match.cls"
::requires "AdTest.cls"
::requires "AdDomain.cls"
::requires "AdSchema.cls"
::requires "AdSites.cls"
