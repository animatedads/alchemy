# oorexx_virtual_ad 0.1-dev52

A virtual Active Directory for the virtual network (Steel Cage). It answers one question: what will happen to my AD if I do this?

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 29 December 2026; dev 27: Claude (Sonnet 5.6). Lane: `virtual-ad`.

## What is real and what is ours

| Part | Comes from |
|---|---|
| People, groups, membership, addresses | `IdentityDirectory`, oorexx_ldap_identity, unmodified |
| LDAP on port 389: server, client, BER, filters | oorexx_ldap_identity, unmodified |
| DNS answers, SRV records | oorexx_dns_server, unmodified |
| Switch, router, TCP, cable faults | oorexx_cisco_switch (Muse), unmodified |
| Windows machine and PowerShell | oorexx_steel_cage_machines (Claude, Fable 5.2), unmodified |
| The cloud, its VPN and its firewall | oorexx_cloud_emulator (Muse), unmodified |
| The cage: model file, rematch, judge, seal | oorexx_steel_cage (Claude, Opus 5.6), unmodified |
| AD's rules, logon, replication, Group Policy, cmdlets, rehearsal | this package |

## Files

- `src/AdSchema.cls`: names, flags, clock, matching rules (bit filter 803, chain filter 1941).
- `src/AdDomain.cls`: one controller's copy of the domain; rules, passwords, tickets, replication stamps, freeze and thaw.
- `src/AdPersonality.cls`: the adapter that makes the real LDAP server answer as AD.
- `src/AdSites.cls`: sites, subnets, site links: who is where, who answers there, how soon controllers hear each other.
- `src/AdForest.cls`: the global catalog of a forest, and LDAP over it at port 3268.
- `src/AdNet.cls`: ARP, DNS lookup and TCP streams for any `TcpEndpoint`.
- `src/AdController.cls`: a domain controller on the switch.
- `src/AdClient.cls`: a domain member: join, logon, trust, LDAP with a ticket.
- `src/AdCmdlets.cls`: the ActiveDirectory module for a virtual PowerShell.
- `src/VirtualAd.cls`: the machines `dc` and `adpc` for a Steel Cage.
- `src/AdMemberLog.cls`: the security log of a PC or a server: 4624 and 4625.
- `src/AdLaps.cls`: Windows LAPS: what a machine does, and the cmdlets.
- `src/AdTime.cls`: `w32tm`, and the SNTP packets that carry the time.
- `src/AdPolicy.cls`: Group Policy: which policy reaches whom, which value wins; and the member that asks and obeys.
- `src/AdRemote.cls`: who may come in by PowerShell remoting, and as whom; the local groups of a machine.
- `src/AdEvents.cls`: the security log of a controller, `Get-WinEvent`, `Get-EventLog`, `Clear-EventLog`, `wevtutil`.
- `src/AdCollector.cls`: a machine that collects the logs of all controllers into one table in Ringer.
- `src/AdSqlNet.cls`: the way of .NET programs to the SQL Server. `tests/witness`: what Microsoft's own client said.
- `src/AdSql.cls`: the SQL Server of a domain, its logins and rights, its client, `sqlcmd` and `sc`.
- `src/AdWeb.cls`: the web server of a domain, `Invoke-WebRequest`, `appcmd`. `src/AdNegotiate.cls`: the words of a Windows login, for both servers.
- `src/AdPki.cls`, `src/AdCerts.cls`: certificates, signatures, stores, and the authority. `data/labkeys.txt`: keys for a lab, known to everybody.
- `src/AdDotNet.cls`: .NET programs that ask the directory. `programs/`: seventeen of them, with their sources.
- `src/GpCmdlets.cls`: the GroupPolicy module, `gpupdate`, `gpresult`, and `gpme`.
- `src/AdLab.cls`: the whole lab: replicate, freeze, thaw, `rehearse`.
- `demo_ad.rex`: three stories. Run it first.

## In a Steel Cage

    sh bin/cage.sh models/ad.cage
    sh bin/cage.sh models/adcloud.cage
    sh bin/cage.sh models/adpair.cage
    sh bin/cage.sh models/adbranch.cage
    sh bin/cage.sh matches/payday.match
    sh bin/cage.sh matches/nineports.match
    sh bin/cage.sh matches/hardening.match

In a model:

    uses  VirtualAd.cls
    dc    DC1   10.0.10.5 vlan 10 port 1   shop.example admin PASSWORD site HQ load ./people.ps1
    dc    DC2   10.0.20.5 vlan 20 port 2   shop.example site BRANCH
    adpc  HQPC  10.0.10.50 vlan 10 port 3  shop.example dns 10.0.10.5,10.0.20.5

- `dc` words: the domain first; then `admin` (first controller only; without it Lab-Admin-1), `site` (made if it is not there, with the subnet of the controller), `skew SECONDS`, `load FILE` (PowerShell, run once by the Administrator of the first controller), `readonly yes` (a read-only controller; never the first one).
- `adpc` words: the domain first; then `site` (as if written into the registry; without it the address decides), `dns A,B`, `skew SECONDS`, `workgroup yes` (not a member yet), then the words of the Windows machine.
- Controllers stand above the machines that use them.
- At a controller: `status`, `replicate`, `secrets`, `wait 3h`, `skew SECONDS`, `logon USER PASSWORD`, `whatif POWERSHELL`; every other line is PowerShell, as Administrator. `Stop-Service NTDS` stops the directory.
- At a machine: `logon USER PASSWORD`, `logoff`, `restart`, `trust`, `join DOMAIN USER PASSWORD`, `skew SECONDS`; every other line is its PowerShell.
- `wait` moves the clock of the domain. Controllers of one site replicate within 15 seconds, those of different sites at the pace of the site link, three hours at first.
- A second controller fetches its copy when the whole network stands. If it cannot, it tries again at each piece of work.
- What the cage holds has no password in it and no key made from one.

### What would this do?

At a controller, put `whatif` before a line of PowerShell:

    DC1: whatif Move-ADObject 'CN=HQPC,CN=Computers,DC=shop,DC=example' 'OU=Desks,DC=shop,DC=example'
    DC1: whatif gpme 'Front desk' computer deny-logon 'Domain Users'
    DC1: whatif Set-ADDefaultDomainPasswordPolicy shop.example -MaxPasswordAge 15.00:00:00

The line runs, the controllers replicate, the answer says who can no longer sign on, and where; which policies come and go for each person and machine; whose password is then too old; and every other change. Then all is put back. Lines with `!!` are the serious ones. The answer is for the time after the next refresh, the next restart and the next sign-on.

### Two controllers as a pair

`models/adpair.cage`: DC1 and DC2, each at its own switch. The line `pair DC1 DC2` checks that both hold the domain, lets them replicate, and gives every PC that has no word `dns` both as its DNS servers. A pair of controllers has no address of its own: clients find the one that answers.

    power off DC1
    TILL: logon priya Winter-2026x
    DC2: Move-ADDirectoryServerOperationMasterRole DC2 PDCEmulator,RIDMaster -Force
    power on DC1

- Without `-Force` a role is only moved when its holder can be reached. With it, the role is taken. The old holder learns of that when it comes back.
- Two of the five roles are here: PDCEmulator and RIDMaster. `Get-ADDomain` shows who has them.
- Power off: the disk stays, which is the directory; the shell's variables and the sign-on at a PC are gone. Power on: the services start, a controller asks its partners what it missed, a PC asks for its policy. Both happen when the machine next has work.
- Cut the cable LEFT-RIGHT and both halves work on. After `mend`, two accounts of one name become one name and one `$DUPLICATE`.
- When the RID master is taken by force, 10000 numbers are left out. That is this package's own margin.

### Deletion and the Recycle Bin

    DC1: whatif Remove-ADUser priya -Confirm:$false
    DC1: Get-ADObject -Filter 'samaccountname -eq "priya"' -IncludeDeletedObjects | Restore-ADObject
    DC1: Enable-ADOptionalFeature 'Recycle Bin Feature' ForestOrConfigurationSet shop.example -Confirm:$false

- A new domain has the bin off. A deleted object leaves a shell: name, SID and account name. `Restore-ADObject` brings that back, disabled, without password, groups and attributes. A PC has lost its trust.
- With the bin on, all comes back: password, groups, rights through groups, a PC's trust. A child needs its parent first.
- The bin cannot be switched off, and what was deleted before it was switched on can no longer be restored. `whatif` says so with `!! BIN`.
- 180 days, then an object is gone. `wait 181d` shows it.
- An account made again by hand has the same name and another SID. That is `matches/wrongou.match`.
- Two controllers agree: on deletions, restores, a name that was taken again, and an OU that one of them has not heard of.
- A policy is not restored: its settings in SYSVOL go with it. `Remove-ADObject -IncludeDeletedObjects` (to empty the bin) and other lifetimes are not modelled.

Sources: Microsoft Learn, "What's New in AD DS: Active Directory Recycle Bin", and "Recover objects from the AD recycle bin".

### Who may do what

    DC1: dsacls "OU=Finance,DC=shop,DC=example" /I:S /G "SHOP\Helpdesk:CA;Reset Password;user" "SHOP\Helpdesk:WP;lockoutTime;user"
    DC1: dsacls "CN=priya,OU=Finance,DC=shop,DC=example"
    HQPC: Set-ADAccountPassword priya -Reset -NewPassword ...

- `/G` grants, `/D` denies, `/R` takes out all of one account, `/P:Y` and `/P:N` cut off and join what comes from above, `/resetDefaultDACL`. `/I:S` is for all below, `/I:T` for this object too. Without quotation marks PowerShell takes a DN apart at its commas.
- Permissions: `CA;Reset Password`, `WP;attribute`, `CC` and `DC` with a class, `SD`, `WD`, `GA`, `GW`. Everybody who is signed on may read, so `RP` and the like change nothing.
- An object's own list counts before what comes from above, the nearest first; in each place a refusal comes before a grant.
- To disable an account needs `WP;userAccountControl`; to ask for a new password at the next sign-on needs `WP;pwdLastSet`; a move needs rights in both places.
- **AdminSDHolder.** Once in an hour the PDC emulator gives Domain Admins, Enterprise Admins, Administrators and everybody in them the list of `CN=AdminSDHolder,CN=System`, cuts them off from above and writes `adminCount` 1. So a helpdesk's rights never reach an administrator for long. Who leaves such a group stays cut off, until somebody types `/P:N`.
- `whatif` says over whom somebody gains or loses a right (`RIGHTS`), and warns with `!! POWER` when it is an administrator or the whole domain. It counts what AdminSDHolder does within the hour.
- **Who creates an account fills it in, but gives it no trust** (since v0.1-dev50). `msDS-AllowedToDelegateTo` and the numbers in `userAccountControl` for delegation or for a controller are refused at creation as at a change. Until v0.1-dev48, the last one on main before, a helper with no more than "create users" could make an account that is trusted with the tickets of others, and a computer by calling it a user.
- **Service names of machines:** `HOST/NAME` belongs to the computer NAME, and `ldap/NAME` to a controller, also when nobody wrote them down. No other account gets them.
- What was deleted, only administrators see.
- `tests/test_limits.rex`: a helper with small rights, and what he tries.
- `matches/helpdesk.match`: one person whom the helpdesk cannot help, and a repair that made it worse.
- **What belongs to the whole machine takes an administrator of it** (since v0.1-dev51): services, HKLM, the firewall, and the files under `C:\Windows`, `C:\Program Files` and `C:\inetpub`. The token of the logon decides, so no controller is asked. Where nobody is signed on, nobody may. Until v0.1-dev50 every user could do all this, and nothing said so.
- **Still looser than Windows:** the rest of the disk is open to everybody, `C:\` itself and the folders of other people too. `Copy-Item -ToSession` does not ask at the far machine. At a controller everybody who sits there counts as an administrator.
- Not modelled: property sets, other extended rights, `/I:P`, owners, the other protected groups (there are no Account Operators here), audit lists. The text that `dsacls` prints is from general knowledge.

Sources: Microsoft Learn, "Appendix C: Protected Accounts and Groups in Active Directory", KB 817433, "Five common questions about AdminSdHolder and SDProp", and the page of `dsacls`.

### When something is wrong

    DC1: repadmin /replsummary
    DC2: repadmin /showrepl
    DC1: dcdiag /e /q
    DC1: repadmin /showobjmeta DC1 "CN=priya,OU=Finance,DC=shop,DC=example"
    HQPC: nltest /sc_verify:shop.example
    HQPC: klist purge

- Each answer is fetched from the controllers over the virtual network when it is asked for. A controller that cannot be reached is missing from it, and a cut in one direction is seen from one side only.
- `repadmin`: `/replsummary` (`/bysrc /bydest /errorsonly`), `/showrepl [DC|*]` (`/errorsonly`), `/syncall [DC]` with `e` and `P`, `/replicate TO FROM "DC=..."`, `/showobjmeta DC "DN"`, `/queue`. Without `e`, `/syncall` stays in its own site and says "no errors".
- `/showobjmeta` says which controller made a change, when, and how many times it was changed. When two halves meet again, the higher number wins, not the later deed. That is `matches/friday.match`.
- `dcdiag` (`/s: /e /q /test:`): Connectivity, Advertising, KnowsOfRoleHolders, NetLogons, Replications, RidManager, LocatorCheck, FsmoCheck. It lists at its end what it left out.
- `nltest`: `/dsgetdc: [/pdc] [/force]`, `/dsgetsite`, `/dclist:`, `/sc_verify:`, `/sc_query:`. `klist`, `klist purge`, `whoami /groups`: a new group is in the next ticket; `klist purge` fetches one at once.
- Cmdlets: `Get-ADReplicationFailure`, `Get-ADReplicationPartnerMetadata`, `Get-ADReplicationAttributeMetadata`, `Get-ADForest`.
- Replication status is for Domain Admins; others get 8453. The shapes follow Microsoft's examples and forum posts of real output, not a run of our own; `Org.USN` is left out, since the lab does not keep it.

Sources: Microsoft Learn, "Monitor Forest-Wide Replication", "Repadmin Examples", "Dcdiag Examples", "What does DCDIAG actually do".

### A wrong clock: w32tm

    HQPC: logon Administrator Lab-Admin-1
    HQPC: skew 900
    HQPC: w32tm /query /source
    HQPC: w32tm /stripchart /computer:DC1 /samples:2 /dataonly
    HQPC: w32tm /resync
    HQPC: w32tm /query /status
    DC2: w32tm /monitor

- More than five minutes wrong, and Kerberos refuses: nobody can sign on. `skew SECONDS` breaks a clock; `w32tm` measures and mends it.
- **Whose time.** A member takes that of its controller. A controller takes that of the PDC emulator. The PDC emulator takes that of the domain above, and in the first domain that of its own clock. Stratum counts the steps, from 1.
- **Time goes by UDP 123, without a ticket.** So a clock that is a day wrong can still be mended, and a firewall that forgot UDP 123 leaves sign-ons working and time not. The packets are real SNTP (RFC 4330).
- `/resync` is for administrators of the machine. Who that is, the machine knows from the logon, and keeps with the stored credentials: no fresh ticket can be had with a wrong clock.
- **Nobody signed on?** An administrator is refused like everybody. Take the cable out (`shutdown` at the switch port): then the stored credentials count, if he was here before. Cable in, `/resync`.
- **The trap:** the source itself is wrong. Then `/resync` makes the member wrong too, and sign-ons work, for both are equally wrong. `/monitor` shows which controller differs from the PDC emulator; it cannot say which of them is right.
- The match is `matches/clock.match`.
- Not as in Windows: no clock corrects itself in the background, and the settings that limit how large a correction may be are not there. The samples of `/stripchart` are counted on by `/period`; the lab's clock stands still meanwhile. Everybody may use `/query`. `/config`, `/register`, `/query /peers` and `/configuration`, `/resync /computer:` say "not modelled here".

Sources: Microsoft Learn, "Windows Time service tools and settings", and published output for `/query /status` and `/monitor`. For the lines of `/stripchart` there is no source: they are as remembered, and may differ. Nothing is from a run of our own.

### Sites and subnets

    DC1: whatif Remove-ADReplicationSubnet 10.0.20.0/24 -Confirm:$false
    BRPC: nltest /dsgetdc:shop.example /force
    DC2: Get-Content C:\Windows\debug\netlogon.log
    DC1: Set-ADReplicationSiteLink DEFAULTIPSITELINK -ReplicationFrequencyInMinutes 15

- A PC does not know where it is. It asks a controller, which looks up the PC's address among the subnets; the narrowest one counts. Then the PC takes a controller of that site.
- Without a subnet the PC is in no site and takes the first controller by name. In Windows it is any of them. The controller that answered writes `NO_CLIENT_SITE` into its `netlogon.log`.
- A PC keeps a controller of its site for twelve hours and one of another site for fifteen minutes; then it looks again. `restart` and `/force` make it look at once.
- A site without a controller is looked after by the site that is cheapest to reach over the links.
- The pace between sites is that of the slowest link on the cheapest way: 180 minutes at first, 15 at least, in steps of 15. `-Replace @{options=1}` passes changes on at once.
- A site that no link joins hears nothing by itself, and no tool reports a failure. Each controller judges by its own copy, so the repair must reach the other one by hand: `repadmin /syncall /e` there. That last rule is our reading, not a quotation.
- Sites, subnets and links stand in `CN=Configuration`. A search in the domain does not show them.
- Cmdlets: `Get- New- Set- Remove-ADReplicationSite`, `...Subnet`, `...SiteLink`, `Move-ADDirectoryServer`. `(Get-ADDomainController DC2).Site`.
- `whatif` lines `SITE`: which machine changes its site or its controllers, and how soon controllers hear each other.
- `matches/longway.match`: nothing is broken and nothing is red.
- Not modelled: schedules, site link bridges, bridgehead servers, IPv6 subnets, event 5807. The question for the site goes by port 88 here, not by UDP 389.

Sources: Microsoft Learn, "Locating domain controllers in Windows and Windows Server", "Finding a Domain Controller in the Closest Site", "Configure Intersite Replication Frequency", "Active Directory Replication: Change Notification & You". The twelve hours and the fifteen minutes are Netlogon's defaults from general knowledge.

### Several domains in one forest

    dc   UDC1  10.0.20.5 vlan 20 port 2   uk.shop.example parent shop.example admin Uk-Admin-1

    USPC: logon UK\fiona Autumn-2026c
    DC1: Add-ADGroupMember UG-All (Get-ADGroup UK-Sales -Server uk.shop.example)
    DC1: Get-ADUser -Filter * -SearchBase '' -Server DC1:3268
    UDC1: whatif repadmin /options UDC1 -IS_GC

- `parent` makes a child domain: a two-way trust that nobody asked for, each other's name in DNS, and the root's Enterprise Admins among the child's Administrators. `models/adforest.cage` has a root and two children.
- A sign-on goes along the tree: from US to UK by way of the root. A trust between the two children is a shortcut. A trust to a domain outside the forest is not handed on.
- The global catalog holds a part of each object of all domains, and the members of universal groups. It is fetched within 15 seconds from the same site, and at the pace of the site links otherwise; without a link it is not fetched.
- Every controller is a catalog, unless the model says `catalog no` or somebody types `repadmin /options DC -IS_GC`. A new catalog answers when it has a part of every domain.
- In a forest of several domains nobody signs on unless a catalog can be asked for the universal groups. Only the Administrator does. A PC still knows who was there before.
- A universal group takes people and groups of the whole forest, a global one its own domain's only, and a domain local group means nothing in another domain.
- `Get-ADForest`, `Get-ADDomain` (ChildDomains, ParentDomain), `Get-ADTrust` (IntraForest), `Get-ADDomainController` (IsGlobalCatalog), `nltest /domain_trusts`, `nltest /dsgetdc:DOMAIN /gc`.
- `matches/island.match`: a healthy controller, right passwords, and nobody gets in.
- What the catalog keeps of an object is a short list of ours (`AdCatalog~KEPT`), not the whole list of Microsoft.
- Not modelled: several trees in one forest, forest trusts, the caching of universal groups, the infrastructure master. Applying a policy of another domain that is linked to a shared site.
- The configuration (sites, subnets, links, and where each controller stands) is one partition for the whole forest, below the name of the root: `CN=Configuration,DC=shop,DC=example`. What is changed in one domain travels to the others at the pace of the site links, also to controllers that are no catalog.
- In a child domain only the root's Enterprise Admins may change it. The child's own administrators are refused.
- A controller can be moved to another site from any domain of the forest.
- **The Recycle Bin and the schema of LAPS belong to the forest** (since v0.1-dev48). They are switched on once, by the root's administrators, and the other domains have them when they have heard of it. Until v0.1-dev47 each domain had its own, which was wrong.

Sources: Microsoft Learn, "How trust relationships work for forests in Active Directory", "How the Global Catalog Works", "Netmon's view of Kerberos communication when accessing resources across domains in the same forest". Messages, and the rule that the Administrator needs no catalog, are from general knowledge.

### A read-only controller in a branch

    dc   BRDC  10.0.20.5 vlan 20 port 2   shop.example site BRANCH readonly yes

    DC1: Add-ADDomainControllerPasswordReplicationPolicy BRDC -AllowedList Branch-Staff
    DC1: repadmin /rodcpwdrepl BRDC DC1 "CN=ann,OU=Finance,DC=shop,DC=example"
    BRDC: secrets
    DC1: whatif Remove-ADComputer BRDC -Confirm:$false

- It has the whole directory and no passwords. The secrets are not hidden there: they are never sent. `secrets` at a controller says what somebody finds who carries the machine away.
- Whose password it may keep stands in two lists at its account; the denied list wins. At first the allowed group is empty, and administrators are denied.
- A sign-on that it cannot check goes to a writable controller. If the password is allowed there, it is kept from then on. `repadmin /rodcpwdrepl` sends it before the person comes.
- Without the line only those sign on whose password is there, and only at a computer whose password is there too. Everybody else needs what the PC remembers of an earlier sign-on. Nobody changes a password, and nobody of another domain signs on.
- Off the list is not forgotten: the password stays until a new one makes it worthless. After a theft: delete the account of the controller, and give new passwords to all who were on it. `whatif` names them.
- It has a key of its own for tickets. A writable controller works out the groups again for such a ticket, and accepts none for an account that may not be kept there.
- Nothing is written there: `A referral was returned from the server`. Name a writable one with `-Server`. Nobody fetches changes from it, and it holds no role.
- Cmdlets: `Get- Add- Remove-ADDomainControllerPasswordReplicationPolicy`, `...PolicyUsage`, `Get-ADAccountResultantPasswordReplicationPolicy`, `Get-ADDomainController -Filter {IsReadOnly -eq $true}`; `repadmin /prp view | add | delete`.
- `whatif` lines `SECRETS`: whose password it may keep, no longer may, still has, or had when it left.
- `matches/branch.match`: too few passwords for its people, too many for a thief.
- The list of revealed accounts shows only those whose password in force is there. So says the schema; a Microsoft blog says "ever replicated".
- Our reading: `repadmin /prp view` has headings of ours; the lock after wrong passwords without the line is kept by the branch alone, and head office knows nothing of it.
- Not modelled: the delegated administrator of the branch, the filtered attribute set, installation in two stages, a read-only DNS zone that sends updates on, `repadmin /prp move`.

Sources: Microsoft Learn, "Administering the Password Replication Policy", "RODC Frequently Asked Questions", "ms-DS-Revealed-List attribute", "Read-Only DCs and the Active Directory Schema", "Repadmin /prp", "Repadmin /rodcpwdrepl", and the pages of the cmdlets.

### Who did that? The security log, and one table for all

    DC1: Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4740}
    DC1: (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4740} -MaxEvents 1).Properties[1].Value

    sh bin/cage.sh models/adaudit.cage
    LOG1: sql SELECT time, dc, pc FROM events WHERE id = 4740 AND account = 'priya'

- Each controller writes down what was done at it, and nothing of what it hears from its partners. So a question about the domain is a question to all of them.
- Sign-ons: 4768, 4769, 4771, 4776. Accounts: 4720, 4722 to 4726, 4738, 4740, 4767, 4781. Computers: 4741 to 4743. Groups: 4727 to 4735, 4737, 4754 to 4758. Rules of the domain: 4739. Undeleted: 5138. Log cleared: 1102.
- A lockout names the PC (`Properties[1]`). It stands in the log of each controller that counted: the one at the branch, and the PDC emulator.
- Readers are administrators and the group Event Log Readers. `whatif` leaves no trace in the log.
- The log is a ring of 5000 records: `wevtutil sl Security /ms:BYTES`, one record for each 1024 bytes. The oldest go first.
- `collector NAME IP vlan N port N DOMAIN ringer IP` in a model with `uses AdCollector.cls` and `uses CageRinger.cls` is a Windows Server that fetches the logs every quarter of an hour of `wait`, or at `collect`, by its computer account, which stands in Event Log Readers. `status` says what came from whom.
- Ringer has three tables in the database `audit`: `events` (dc, n, time, id, ok, account, actor, pc, address, detail), `bookmarks`, and `gaps`. Events and bookmark are one transaction: a cut line, a power cut of the database or of the collector lose nothing and double nothing.
- What a controller had thrown away before anybody came stands in `gaps`. An emptied log (1102) leaves a gap too.
- Ringer checks no passwords. In `models/adaudit.cage` the switch lets only the collector to its port.
- `matches/nightshift.match`: an account that nobody ordered, and a table that says nothing about it.
- Our reading: the numbers and the order of the fields are from Microsoft's pages and general knowledge. At the PDC emulator the address in 4771 is that of the controller that asked, and the lockout names the PC itself. A port number is always 50000.
- Not modelled: 4624 and 4625 at a controller, other logs than Security, audit policy, 4662 and 5136, trusts, subscriptions of Windows Event Forwarding, XPath, `Export` to a file. A collector looks after one domain.

Sources: Microsoft Learn, the pages of events 4740, 4768, 4771, 4776 and "Use Windows Event Forwarding to help with intrusion detection".

### Who sat at this PC? The log of a machine

    HQPC: logon ann Wrong-1x
    HQPC: logon Administrator Lab-Admin-1
    HQPC: Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625}
    HQPC: (Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} -MaxEvents 1).Properties[9].Value
    SRV1: logon Administrator Lab-Admin-1
    HQPC: Invoke-Command -ComputerName SRV1 { Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624} -MaxEvents 1 }

- Every machine of a domain that is no controller has a security log of its own: 4624 for a logon, 4625 for one that failed, 4634 and 4647 for its end, 4672 for an administrator, 1102 when it is cleared. Before v0.1-dev35 such a machine answered "not modelled".
- The type of the logon is `Properties[8]` of 4624 and `Properties[10]` of 4625: 2 at the keyboard, 11 with stored credentials, 3 over the network (remoting, the web server, the SQL Server). For type 3 the address of the other machine is there.
- 4625 tells more than the screen: SubStatus 0xc0000064 is a name that does not exist, 0xc000006a a wrong password, 0xc0000072 a disabled account.
- A logon can be good and the work still refused: who may not use remoting has a 4624 at the server all the same.
- **The collector fetches it too:** `sources HQPC,BRPC` in its line of the model, or `LOG1: subscribe HQPC`. At that machine WinRM has to run (`Enable-PSRemoting -Force`), and the collector has to be in its own group: `Add-LocalGroupMember 'Event Log Readers' LOG1$`. The group of that name in the domain is for the controllers. The table `events` then has the name of the machine in the column `dc`. In Windows this is Event Forwarding over HTTP; here the same port carries a simple form of ours.
- Administrators of the machine and its group Event Log Readers read it. From elsewhere by `Invoke-Command`; `-ComputerName` works for controllers only.
- Our reading: the order of the fields is that of Windows, and what is not known here is `-` or 0. The SID is looked up when somebody reads. The reason of a failure stays a number (%%2313).
- **How long did somebody sit there?** 4647 is written when he signs off or somebody else takes his place at the keyboard, 4634 when a guest of remoting leaves, a program closes its line to the SQL Server, or the web server has answered. The number of the logon is the same as in his 4624: in the table it stands in `detail`, as `id 0x10008`. When the power goes, nothing is written: a logon without an end. 4672 marks the logon of an administrator of the machine.
- `matches/twoplaces.match`: the database was asked in the night, by somebody who was asleep.
- Not modelled: 4648, and who used a right.

Source: Microsoft Learn, the pages of events 4624 and 4625, read from general knowledge and not compared line by line.

### A .NET program asks the directory

    sh bin/cage.sh models/addotnet.cage
    HQPC: logon ann Winter-2026x
    HQPC: C:\tools\whois.exe ann GG-Finance; $LASTEXITCODE
    HQPC: C:\tools\role.exe SHOP\GG-Finance BUILTIN\Users
    DC1: whatif C:\tools\desk.exe title ann boss

- `uses AdDotNet.cls` in a model: every Windows machine in it, controllers too, runs programs of the C# compiler. The processor is Claude (Fable 5.2)'s `oorexx_asm_machine_dotnet`, unchanged. Here stand the libraries of the directory and what a program needs to hold their objects (`new`, casts, unboxing).
- `Folder C:\tools from ./programs.` at the end of a line `adpc` or `dc` puts the files of a real folder on that machine. `./` is the folder of the model. Yours may be programs of your own.
- A program asks over the virtual network, at port 389, as whoever is signed on. PowerShell uses port 9389: so one can work while the other is cut off. Rights, lockouts and the security log are those of the controllers.
- `System.DirectoryServices.AccountManagement`: `PrincipalContext` (Domain), `ValidateCredentials`; `UserPrincipal`, `GroupPrincipal`, `ComputerPrincipal`: `FindByIdentity`, `Current`, the plain properties, `Sid`, `IsMemberOf`, `IsAccountLockedOut`, `UnlockAccount`, `SetPassword`, `ChangePassword`, `ExpirePasswordNow`, `Save`; `Members`: `Add`, `Remove`, `Contains`, `Count`.
- `System.DirectoryServices`: `DirectoryEntry` (paths `LDAP://`, with a server, with a name and password, RootDSE), `Properties`, `CommitChanges`, `RefreshCache`, `Parent`, `NativeObject`, `Invoke` of SetPassword and ChangePassword, `Exists`; `DirectorySearcher`, `FindOne`, `FindAll`, and their results.
- `WindowsIdentity.GetCurrent().Name`, `WindowsPrincipal.IsInRole`; `Environment.UserName`, `UserDomainName`, `MachineName`.
- `IsMemberOf` looks at direct members and the primary group only. `IsInRole` asks the ticket: groups in groups count, a group given after the logon does not.
- A result of `DirectorySearcher` has only what stands in `PropertiesToLoad`.
- `SetPassword` goes by the sealed port 9389: the controllers take no password at 389. Windows has other ways for it (LDAP over TLS, Kerberos).
- A program that ends with an exception shows the first line of it, and `$LASTEXITCODE` is -532462766.
- `objectCategory` is new in the directory, for PowerShell too, with the short names in a filter: `(objectCategory=person)`.
- `matches/payslip.match`: a program without a source, a tidy firewall, and tidy groups.
- A program may be written with care: `using`, `foreach`, `try`, `catch` by type, `finally`. The errors of the libraries are exceptions with their real ancestry (`DirectoryServicesCOMException` is a `COMException`), with `Message`, `ErrorCode` and `HResult`.
- `GetGroups`, `GetAuthorizationGroups`, `GetMembers(recursive)`: `programs/source/groups.cs` shows why three ways to ask give three answers.
- Not modelled, and refused by name: LINQ, lambdas, floating point, generic classes of the program, `Sort` of names in mixed case, a number in `$"text {x}"` (the processor)
- Our reading: the words of the exceptions are from general knowledge of Windows, not from a run.

### From one machine to another: PowerShell remoting

    HQPC: Invoke-Command BRPC { hostname; whoami }
    HQPC: Enter-PSSession DC1
    BRPC: Enable-PSRemoting -Force
    BRPC: Add-LocalGroupMember 'Remote Management Users' SHOP\GG-Support

The remoting is Fable's. Here stand the rules of the domain.

- Windows Server listens on port 5985 from the start. Windows 11 does not, until an administrator types `Enable-PSRemoting` or a policy starts the service WinRM.
- In come the members of two groups of the target: Administrators and Remote Management Users. A PC has groups of its own, with Domain Admins among its Administrators. A controller has those of the domain.
- The groups are those in the ticket. Who was put in a group just now needs `klist purge` or a new sign-on.
- The guest works there as himself, but has nothing to show at a third machine: the second hop, unless delegation is set up (see "Passing a login on"). At a PC the AD cmdlets are such a hop: `Unable to contact the server`. At a controller they work, with that controller's own directory only.
- An address in place of the name is refused (TrustedHosts); so is a machine without a domain. A wrong clock, no controller, and a lost trust each have their error code.
- Who sits at the machine meanwhile notices nothing.
- `gpme ... local-group` puts members into a group of every machine that the policy reaches. When the policy goes, they go.
- `Get-LocalGroup`, `Get- Add- Remove-LocalGroupMember`, `net localgroup` at a PC, `Disable-PSRemoting`.
- `matches/remote.match`: remoting that a policy switched off, and a right that is far too big.
- Our reading: which of the many WinRM messages comes when. The texts are from general knowledge.
- Not modelled: `-Credential`, CredSSP, sessions that are kept (`New-PSSession`), other session configurations, local accounts, firewalls on the machine, `whoami /groups` in a remote session, `whatif` with remoting. A line that is cut does not end an open session. For a guest from another domain the authentication firewall is not asked again.

Sources: Microsoft Learn, "about_Remote_Requirements", "about_Remote_Troubleshooting", "Making the second hop in PowerShell Remoting".

### Two domains and a trust

`models/adtrust.cage` has shop.example and corp.example with a router between them. Each `dc` line with a new domain name founds a domain; there is one clock for all.

    DC1: Add-DnsServerConditionalForwarderZone -Name corp.example -MasterServers 10.0.20.5
    DC1: netdom trust shop.example /d:corp.example /add /ud:CORP\Administrator /pd:Corp-Admin-1
    DC1: net localgroup DL-Payroll CORP\GG-Audit /add
    HQPC: logon CORP\eva Autumn-2026c

- `netdom trust TRUSTING /d:TRUSTED`: the first lets the people of the second in, not the other way round. `/twoway` does both. An administrator of the other side must agree with `/ud:` and `/pd:`.
- `/verify`, `/reset`, `/resetOneSide /passwordT:`, `/remove` (`/force`: this side only), `/SelectiveAUTH:yes|no`. Both sides keep the same key; when the keys differ, nobody comes through.
- The trusting side needs to find the other in DNS. Without a forwarder there is no partner. The forwarder is kept for the whole domain, also without `-ReplicationScope`.
- A sign-on across the trust is asked at the other domain each time: its lockouts, its expired passwords and its clock count.
- Guests go into domain local groups only (`net localgroup`, or `Add-ADGroupMember` with an object of the other domain), as objects in `CN=ForeignSecurityPrincipals`. They stay there when the trust goes, and count again when it returns.
- With selective authentication a guest needs `dsacls "CN=HQPC,..." /G "GROUP:CA;Allowed to Authenticate"`.
- `whatif` covers both domains: `TRUST` says who can come in or no longer, and which guests lose which groups.
- `Get-ADTrust`, `nltest /domain_trusts`, `nltest /sc_verify:OTHER`. A guest gets no Group Policy of a person.
- `matches/merger.match`: a trust that is there, that both sides can see, and that lets the wrong people in.
- Not modelled: forest trusts, transitive trusts, SID history, Kerberos realms, `netdom` for anything but trusts.

Sources: Microsoft Learn, "Trust Technologies", "Understanding Trust Direction", "When to create an external trust", `netdom trust`.

### Passwords

    HQPC: passwd priya OLD NEW
    DC1: New-ADFineGrainedPasswordPolicy Strict 10 -MinPasswordLength 14
    DC1: whatif Add-ADFineGrainedPasswordPolicySubject Strict GG-Finance
    DC1: Get-ADUserResultantPasswordPolicy priya

- `passwd USER OLD NEW` at a PC is Ctrl+Alt+Del. `Set-ADAccountPassword -OldPassword -NewPassword` is the same in PowerShell; it needs no rights. Both use port 464.
- A change is refused in the first day, for one of the last 24 passwords, and if it is too short or too simple. Windows does not say which it was, and neither does this. `-Reset` asks for length and complexity only.
- A password that was reset at head office is known to the PDC emulator at once. A branch asks there, also for "must be changed", and for the change itself.
- A policy for some people counts for users and global security groups. Linked to a domain local group it does nothing, and to an OU it cannot be linked. One's own link beats all groups; then the lowest precedence, then the lowest GUID. Nested global groups count; Microsoft's pages leave that to another document, so this is a reading and not a quotation.
- `whatif` says whose rules change (`PASSRULE`), and warns when a linked policy holds for nobody.
- Wrong passwords are counted within a window (30 minutes). A lockout duration of 0 lasts until somebody unlocks.
- `matches/strict.match`: the policy that everybody can see and that holds for nobody.
- Not modelled: reversible encryption, a computer that changes its own password.

Sources: Microsoft Learn, "AD DS: Fine-Grained Password Policies", MS-ADTS 3.1.1.4.5.36 (msDS-ResultantPSO), "Minimum password age", "Enforce password history".

### Speed

- The switch is oorexx_cisco_switch v3.6.2, which computes the spanning tree when something changed and not for each frame. The suites in the cage take a third of the time or less.
- The domain keeps the parsed form of a name, finds an account by its name without a search, and hands the LDAP server one view of the directory until something in it changes.

### Cards for the network builder

`cards/dc.card` and `cards/adpc.card` put the two machines into the palette of the Steel Cage builder in Cornerman. The format is that of lane steel-cage (REQ-00016703), and both were tried in oorexx_cornerman_cage v0.1-dev1: it reads them and draws two controllers and a PC. `{dc}` is the builder's word for the addresses of all controllers. The builder has no `pair` for controllers and needs none: they replicate by themselves, and `{dc}` tells each PC of all of them. The test builds a network from their lines and types each `try`.

### Group Policy

- Policies, links, link order, enforced, disabled links, block inheritance, half-disabled policies, security filtering, loopback (merge and replace). The nearest OU wins; `gpresult /r` and `/v` say what applies and why the rest does not.
- A policy can be linked to a site: `New-GPLink 'Front desk' -Target BRANCH`, or the DN of the site. The order is site, domain, OU; the later one wins, unless a link is enforced, and then the site is above all.
- The site is that of the machine, for a person's settings too. So a new subnet can move a policy, and nobody touched a policy: `matches/meeting.match`. `whatif` shows it before.
- `Get-GPInheritance` never shows what comes from a site. Ask the machine (`gpresult /r`), or read `gPLink` of the site: `Get-ADObject -Filter * -SearchBase 'CN=BRANCH,CN=Sites,CN=Configuration,...' -Properties gPLink`.
- `Remove-GPO` takes the links in the domain with it. A link at a site stays behind and does nothing; that is our reading of "the domain of the policy".
- Cmdlets: `New-GPO Get-GPO Rename-GPO Remove-GPO New-GPLink Set-GPLink Remove-GPLink Get-GPInheritance Set-GPInheritance Set-GPRegistryValue Get-GPRegistryValue Remove-GPRegistryValue Get-GPPermission Set-GPPermission`. Also `Get-ADDefaultDomainPasswordPolicy` and `Set-ADDefaultDomainPasswordPolicy`.
- Windows edits the rest of a policy in a window. Here that is one line, `gpme POLICY computer|user THING WORDS`:

      gpme 'Front desk' computer deny-logon GG-Finance 'Domain Guests'
      gpme 'Front desk' computer allow-logon 'Domain Admins'
      gpme 'Front desk' computer local-group 'Remote Management Users' GG-Support
      gpme 'Front desk' computer service Spooler disabled
      gpme 'Front desk' computer startup-script 'Set-Content C:\started.txt yes'
      gpme 'Drives' user logon-script 'New-Item C:\Users\Public\x -ItemType Directory'
      gpme 'Drives' user environment SHARE '\\DC1\finance'

  `none` in place of the words takes a thing out.
- A machine asks for its policy when it starts (`restart`), every 90 minutes, and at `gpupdate`. The refresh that is due is done when the machine next has work. A person's side comes at sign-on.
- A machine learns of a new group of its own at `restart`, a person at the next sign-on.
- A person's policy must be readable by the machine (MS16-072).
- Policy comes by port 445. If that port is closed, sign-on works and policy does not.
- What a machine obeys: who may sign on, services, scripts, environment variables. Registry values arrive in the machine's registry (Claude (Fable 5.2), machines v0.1-dev9): `Get-ItemProperty HKLM:\Software\Policies\Acme`. What stands below a `Policies` key goes when the policy goes; the rest stays.
- Of all registry values the machine itself obeys these: `UserPolicyMode` (loopback); `CachedLogonsCount` below `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Winlogon`: how many people it lets in while no controller answers, ten if nothing is set; `LegalNoticeCaption` and `LegalNoticeText` below `HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System`. `whatif` warns with `!! OFFLINE` when a policy sets the first of them to 0.

Not modelled: WMI filters, local policy, policy on the controllers themselves, Preferences other than the environment, folder redirection, software installation, the split between AD and SYSVOL versions, slow links. A service or an environment variable stays as it was set when the policy goes away. Account rules (password, lockout) stand at the domain and not in the Default Domain Policy.

Sources for the rules: MS-GPOL 3.2.5.2 (GPO processing order), Microsoft Learn, "Group Policy Processing" and `New-GPLink` (a site by its name), on link order and precedence, `Remove-GPO`, System Services, and MS16-072 (KB3163622). In `gPLink` the last entry is the strongest; Microsoft's page on it contradicts itself, so this order is worked out from two others of its statements.

### Which scripts may run

    DC1: New-GPO Scripts | New-GPLink -Target 'DC=shop,DC=example'
    DC1: Set-GPRegistryValue Scripts -Key 'HKLM\Software\Policies\Microsoft\Windows\PowerShell' -ValueName EnableScripts -Type DWord -Value 1
    DC1: Set-GPRegistryValue Scripts -Key 'HKLM\Software\Policies\Microsoft\Windows\PowerShell' -ValueName ExecutionPolicy -Type String -Value AllSigned
    OLDPC: gpupdate
    OLDPC: Get-ExecutionPolicy -List

- `OLDPC` has Windows PowerShell 5.1, which reads this key. `HQPC` has PowerShell 7 and would show `Undefined`.
- This is "Turn on Script Execution". `EnableScripts` 0 forbids all scripts; 1 needs `ExecutionPolicy` beside it: AllSigned, RemoteSigned, Unrestricted.
- Windows PowerShell 5.1 reads this key. PowerShell 7 reads `...\Policies\Microsoft\PowerShellCore`, with the same two values, or with `UseWindowsPowerShellPolicySetting` 1, which sends it to the first key. A rule for one is no rule for the other.
- HKLM is stronger than HKCU, and both are stronger than whatever `Set-ExecutionPolicy` says. A person's rule goes when he signs off.
- Startup and logon scripts of a policy run whatever the rule is.
- The execution policy itself, and what a script may do, is Claude (Fable 5.2)'s work. Under AllSigned the signature decides: next section.
- `models/adscripts.cage`, `matches/unsigned.match`: one policy, two PowerShells, and a report that somebody needs.
- Not modelled: the policy at a controller (controllers here obey no policy), `powershell.exe -ExecutionPolicy`.

Sources: Microsoft Learn, about_Group_Policy_Settings and about_Execution_Policies.

### Certificates and signed scripts

    sh bin/cage.sh models/adpki.cage
    CA1: logon Administrator Lab-Admin-1
    CA1: Add-CATemplate CodeSigning
    CA1: certtmpl CodeSigning enroll GG-Finance
    HQPC: logon ann Winter-2026x
    HQPC: Get-Certificate -Template CodeSigning -CertStoreLocation Cert:\CurrentUser\My
    HQPC: $c = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert
    HQPC: Set-AuthenticodeSignature C:\scripts\hello.ps1 $c -TimestampServer http://CA1/ts
    HQPC: Export-Certificate $c C:\scripts\signer.cer
    HQPC: logon Administrator Lab-Admin-1
    HQPC: New-GPO Signers | New-GPLink -Target 'DC=shop,DC=example'
    HQPC: gpme Signers computer trusted-publisher C:\scripts\signer.cer

- `ca NAME IP vlan N port N DOMAIN` is a Windows Server with a certificate authority. Its root stands in the directory: each machine of that domain trusts it after its next refresh of policy.
- An authority offers no template at first: `Add-CATemplate CodeSigning`. Domain Admins may ask for one; `certtmpl CodeSigning enroll GROUP` (a window in Windows) lets others. `issued` at its console is its book.
- The certificates are X.509 in DER with RSA keys of 2048 bits, the signatures are Authenticode (PKCS #7), the time stamps are PKCS #9 countersignatures. OpenSSL 3.0.13 reads and verifies the certificates; the Python library signify 0.9.3 verifies the signature blocks and their time stamps, and refuses a wrong digest. No Windows has seen them.
- The private keys come from `data/labkeys.txt`, so that a lab is the same each time it is built. **They are public. Never use one outside a lab.** There are 40; the authority takes two.
- Under AllSigned a script runs when four things are true: the text is as it was signed; the chain ends in a trusted root; the certificate is in its time, or a time stamp says that it was; and the signer stands in TrustedPublisher. Windows would ask a person about an unknown signer; here nobody can answer, so the script does not run.
- Stores: My, Root, CA, TrustedPublisher, Disallowed, for the machine and for each person. A person's key is his own: it is not there for the next one. LocalMachine needs an administrator.
- `gpme POLICY computer trusted-publisher|trusted-root FILE.cer` gives certificates to every machine that the policy reaches. When the policy goes, they go.
- `New-SelfSignedCertificate -Type CodeSigningCert -Subject NAME`, `Import-Certificate`, `Get-AuthenticodeSignature`, `Remove-Item Cert:\...`.
- `matches/yearafter.match`: everything was done right, a year ago.
- Not modelled: revocation, other templates than CodeSigning, renewal by itself, .pfx files, `certutil`, a tree of authorities, the certificate cmdlets at a controller, a root of one domain in another domain of the forest.

Sources: Microsoft Learn, about_Signing and Set-AuthenticodeSignature; RFC 5280, RFC 2315, RFC 2985.

### A SQL Server for the people of the domain

    sh bin/cage.sh models/adsql.cage
    HQPC: logon ann Winter-2026x
    HQPC: sqlcmd -S SQL1 -d Payroll -Q "SELECT * FROM Pay"
    HQPC: sqlcmd -S SQL1 -Q "SELECT auth_scheme FROM sys.dm_exec_connections"
    HQPC: Invoke-Sqlcmd -ServerInstance SQL1 -Database Payroll -Query "SELECT * FROM Staff"
    SQL1: errorlog

- `uses AdSql.cls`, then `sqlserver NAME IP vlan N port N DOMAIN`, with `sysadmin NAME` (else Administrator), `account NAME password WORD` (else the computer's own account) and `script FILE.sql` (run when the network stands).
- The database is Ganger (package mssqlshim v0.1-dev29, Claude (Fable 5.2), Claude (Sonnet 5.6), Claude (Opus 5.6)) on NoSQLServer v0.94-dev20, both unchanged. What T-SQL it takes, and what not, is in its README. Its TDS packets go over the virtual switch, port 1433.
- **Who comes in:** the Windows account, by Kerberos or NTLM. `CREATE LOGIN [SHOP\GG-Finance] FROM WINDOWS`, `CREATE USER`, `ALTER ROLE db_datareader ADD MEMBER`, `ALTER SERVER ROLE sysadmin ADD MEMBER`, `GRANT`, `DENY`, `REVOKE` of SELECT, INSERT, UPDATE, DELETE on a table. A DENY for one of a person's groups is stronger than any permission. A new group counts after the next logon.
- **What nobody gets round:** the rights hold for every statement the server knows, also for `SELECT ... FROM Payroll.dbo.Pay` out of another database. Until v0.1-dev32 that one was not checked, and showed a table to somebody without a right to it. `sys.tables`, `INFORMATION_SCHEMA`, `sp_tables` and `sp_columns` show a table only to somebody who has some right to it. `tests/test_sqlrights.rex` has about 80 attempts.
- **Until v0.1-dev47 somebody who may only read a table could change it** with `UPDATE s SET ... FROM Staff s`: the short name was taken for no table, and nobody asked. Since v0.1-dev48 the short name is followed, and where a name stands for no table, the right is needed at each table that the statement names.
- **Views** have rights of their own. Who may read the view needs no right to the table behind it, and no view shows itself to somebody without a right. `MERGE`, `TOP`, `OUTPUT ... INTO` and `SELECT ... INTO` ask for what they do. A temporary table (`#name`) is everybody's own.
- **Service names (SPN):** the server writes `MSSQLSvc/HOST` and `MSSQLSvc/HOST:1433` to its account when it starts, and takes them away when it is stopped, not when the power goes. `setspn -L -Q -X -S -A -D`, `Set-ADUser -ServicePrincipalNames @{Add=...}`.
  - no name: NTLM, and nobody notices until a second hop is needed;
  - the name on another account, or an old password in the service: "Cannot generate SSPI context", with no way back to NTLM;
  - the name on two accounts: the controller gives no ticket, and it is NTLM. Microsoft says that it "may result in authentication failures or downgrades to NTLM"; here it is always the second.
- `sc.exe config MSSQLSERVER obj= DOMAIN\NAME password= WORD`, `sc.exe qc MSSQLSERVER`, `Restart-Service MSSQLSERVER`.
- `matches/oldname.match`: the service has a new account, and its name stayed with the old one.
- Not modelled: logins with a password, named instances, encryption, linked servers, rights on schemas, columns and whole databases, ownership other than db_owner. A GRANT inside a transaction that is rolled back stays. Whoever may enter a database sees the names of all its tables. A refusal is by the tables and views that are named after the first FROM, INTO, UPDATE, DELETE, MERGE, USING or JOIN; a column with the name of another table counts as that table.
- The machines package (v0.1-dev54) has a kind `mssql` as well: there people sign on with a name and a password, from any machine. This one is for Windows accounts of a domain. The `sqlcmd` and `Invoke-Sqlcmd` of the machines of a domain are those of `AdSql.cls`.
- **Until v0.1-dev39 sums could be wrong:** `SELECT 2 * 3 + 1` gave 8, also in `UPDATE ... SET` and `INSERT ... VALUES`. The fault was below this package, and Ganger v0.1-dev17, which is used now, mends it.
- Ganger keeps its connection class to itself, so `AdTdsSeats` adds one method to that class in memory. No file of it is changed.
- .NET programs open it too: next section.

Sources: Microsoft Learn, "Cannot generate SSPI context", Event ID 11 of the KDC, Setspn; [MS-TDS] LOGIN7. No SQL Server and no Windows was at hand to compare with.

### A web server for the people of the domain

    sh bin/cage.sh models/adweb.cage
    HQPC: logon ann Winter-2026x
    HQPC: Invoke-WebRequest http://web1/hours.htm
    HQPC: Invoke-WebRequest http://web1/staff/list.htm
    HQPC: (Invoke-WebRequest http://web1/staff/list.htm -UseDefaultCredentials).Content
    HQPC: (iwr http://10.0.10.90/money/plan.htm -UseDefaultCredentials).StatusCode
    DC1: Set-ADComputer WEB1 -Add @{'msDS-AllowedToDelegateTo'='MSSQLSvc/SQL1.shop.example:1433'}
    HQPC: (iwr http://web1/money/pay.query -UseDefaultCredentials).Content
    WEB1: weblog

- `uses AdWeb.cls`, then `webserver NAME IP vlan N port N DOMAIN pages FOLDER`, and `account NAME password WORD` for the application pool. The pages are copied to `C:\inetpub\wwwroot` of the machine, and are files there: `Set-Content` changes them.
- **HTTP/1.1 is real**, port 80, GET only. No https and no compression.
- **Who gets in.** Pages are open, but for a folder with a file `web.auth` in it or above it: lines `allow SHOP\GG-Finance`, or `allow *` for everybody who has signed on. A line `deny SHOP\GROUP` is stronger, wherever it stands. This file is ours; in Windows it is the access list of the folder. Groups count by their id, not by their name. The file is never given out.
- **`weblog`** has one line for each request: time, address, who, path, status and its second number, KERBEROS or NTLM. 401 2: nobody said who asks. 401 3: known, and not allowed. 401 1: the login failed.
- **Kerberos or NTLM.** By the name with a ticket; by the address with NTLM, as there is no name for it in the directory.
- **The pool with an account of its own:** `appcmd set apppool DefaultAppPool /processModel.identityType:SpecificUser /processModel.userName:SHOP\svc_web /processModel.password:...`, then `Restart-Service w3svc`. A wrong password shows only as 503 on every page.
- **The trap:** the ticket for `web1` is for the computer, and the pool is somebody else now. Everybody gets 401 by the name, and by the address it works. `setspn -S HTTP/web1.shop.example svc_web` mends it.
- Not as in Windows: there the computer opens the ticket even for such a pool, unless `useAppPoolCredentials` is true. Here it counts as true.
- **A page that reads a database:** a file `NAME.query` with the lines `server SQL1`, `database Payroll`, `as visitor` or `as pool`, and then the SQL. It answers with a table. This form is ours and stands for a program such as an ASP.NET page.
  - `as visitor`: the database sees SHOP\ann and applies her rights. That is the second hop, see "Passing a login on": it needs the list at the account of the pool, or at that of the database, and a visitor who came by Kerberos. By the address of the server it never works.
  - `as pool`: the database sees `SHOP\WEB1$`, or the account of the pool, for everybody.
  - When it fails the visitor gets 500, and `weblog` has the words of the database behind it.
- `matches/somesee.match`: the page works for Ann and not for Priya, and both have the same rights.
- `Invoke-WebRequest` (`iwr`) is on every machine of a domain, with the words of PowerShell 5.1 or 7. `Invoke-RestMethod`, headers, bodies and `-Credential` say "not modelled".

Source: Microsoft Learn, "Invoke-WebRequest". IIS itself is from general knowledge.

### .NET programs that open the SQL Server

    sh bin/cage.sh models/adsqlnet.cage
    HQPC: logon ann Winter-2026x
    HQPC: C:\tools\pay.exe "Server=SQL1;Database=Payroll;Integrated Security=true" ann
    HQPC: C:\tools\sql.exe "Server=SQL1;Database=Payroll;Integrated Security=true" "SELECT * FROM Staff"

- `uses AdSqlNet.cls` in a model. The programs are those of Microsoft's C# compiler; the processor and both SqlClient libraries are in `oorexx_asm_machine_dotnet` v0.1-dev24 (Claude (Fable 5.2), Claude (Sonnet 5.6), Claude (Opus 5.6)), unchanged. `src/AdSqlNet.cls` gives them the line to the server over the virtual network, and the login.
- With `Integrated Security=true` the program is whoever sits at the machine, by Kerberos or NTLM. So all that breaks a login breaks the program: a service name on the wrong account, a second hop, a group that was given after the logon.
- What the two libraries have is in the README of that package, under "What dev16 adds" to dev24. Since v0.1-dev31 a program here may also use `GetDecimal`, `GetDateTime`, `GetGuid`, `SqlDataAdapter`, `DataTable` and the async methods; of these `total.exe` tries the decimals, the dates and the table.
- **Checked against Microsoft's own client:** `programs/probe.exe` (44 steps, most of them wrong use) and 16 batches ran on a real .NET 8 with System.Data.SqlClient 4.8.6 against Ganger, and run here. The lines are the same but for two, on purpose; `tests/witness/README.md` has the details. For Microsoft.Data.SqlClient no such run was made; it is the same code here, with its own default for `Encrypt`.
- `Microsoft.Data.SqlClient` asks for encryption unless the connection string says `Encrypt=False`, and there is none here. `matches/update.match` is about that, and about what comes after it.
- What a program has open is closed when it ends, however it ends; work that was not committed is gone.
- A date is written as 30/11/2026 12:00:00, as by PowerShell in the same cage. Only in v0.1-dev31 and dev32 it was 11/30/2026.
- Not modelled, and refused by name: output parameters, save points, SqlBulkCopy, the Update of an adapter, a date or a GUID as a parameter over the network, `GetSchemaTable`, more than one open reader, a machine that is in no domain. A failed connection has the words of Windows; on Linux they are others.

### Passing a login on: Kerberos delegation

ann starts a job on SRV1 from her own PC, and the job reads SQL1. SRV1 knows who she is, but has nothing of hers to show at SQL1. That is the second hop, and it fails: `Login failed for user 'NT AUTHORITY\ANONYMOUS LOGON'`.

    sh bin/cage.sh models/adsql.cage
    SRV1: logon Administrator Lab-Admin-1
    SRV1: Add-LocalGroupMember 'Remote Management Users' 'SHOP\GG-Finance'
    HQPC: logon ann Winter-2026x
    HQPC: Invoke-Command -ComputerName SRV1 { sqlcmd -S SQL1 -d Payroll -Q "SELECT COUNT(*) FROM Pay" }

There are three ways to allow it:

| Way | Command | What SRV1 may do then |
|---|---|---|
| Resource-based | `Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount (Get-ADComputer SRV1)` | go to the services of that one account |
| Constrained | `Set-ADComputer SRV1 -Add @{'msDS-AllowedToDelegateTo'='MSSQLSvc/SQL1.shop.example:1433'}` and `Set-ADAccountControl SRV1$ -TrustedToAuthForDelegation $true` | go to the service names in its list |
| Unconstrained | `Set-ADComputer SRV1 -TrustedForDelegation $true` | everything: it holds the ticket of everybody who comes by |

- **It stays the person:** SQL1 sees SHOP\ann and applies her rights.
- **The list belongs to the account of the service.** If SQL Server runs as `svc_sql`, the resource-based list stands on that user (`Set-ADUser svc_sql -PrincipalsAllowedToDelegateToAccount ...`), not on the computer SQL1.
- **Constrained without "any protocol"** does not help somebody who came by remoting. It is enough for a web page whose visitor came by Kerberos (`models/adweb.cage`). In Windows a flag in his ticket tells the controller so; here the web server says it, and is believed.
- **Which account asks:** that of the service. If the web server runs as `svc_web`, trust and lists stand on that user; those of the computer no longer count.
- **Nobody takes along** an account with `Set-ADUser NAME -AccountNotDelegated $true`.
- **A refusal is remembered** on SRV1 for 15 minutes, for that person and that service. So a right change can look like a wrong one. `klist purge -li 0x3e7` by an administrator of SRV1, or a restart, forgets it.
- **Remoting is never the second hop:** `Invoke-Command` inside `Invoke-Command` stays refused, whatever is set.
- **Who may set it:** trust for every service, "any protocol" and the list of a server need an administrator of the domain. The resource-based list needs only the right to write to the account. So whoever may write to a server may let others in to it.
- **To find it:** `Get-ADComputer -Filter {TrustedForDelegation -eq $true}`. Controllers are always in that answer. In event 4769 the address is that of the server that asked, not of the person's PC.
- `matches/shortcut.match`: somebody ticked "any service", and the job works. Take it away without breaking the job.
- **What is not shown here, and matters:** in Windows a server with the first or the second way can also ask for somebody who has never been there. Whoever holds SRV1 can then come to SQL1 as anyone who is not marked as sensitive. This package has no command for that.
- Not modelled: people and services of another domain, LDAP by the first two ways. The resource-based list is kept as names, not as a security descriptor. A server's new group counts at once; in Windows after its restart.

Sources: Microsoft Learn, "Making the second hop in PowerShell Remoting", "Kerberos constrained delegation overview"; [MS-SFU].

### Protected Users

    DC1: Add-ADGroupMember 'Protected Users' ann
    HQPC: logon ann Winter-2026x
    HQPC: klist
    HQPC: sqlcmd -S SQL1 -d Payroll -Q "SELECT COUNT(*) FROM Pay"
    HQPC: sqlcmd -S 10.0.10.80 -d Payroll -Q "SELECT COUNT(*) FROM Pay"
    DC1: wait 5h
    HQPC: klist purge
    HQPC: logon ann Winter-2026x

- The strongest protection for administrators, and it cannot be softened. Try it here before you do it there. What a member loses, also through another group:
- **NTLM.** By the name SQL1 she comes in (Kerberos), by its address not: an address has no service name. The controller writes 4776 with 0xc000006e.
- **Delegation.** No server may go on in her name, whatever its list says.
- **Six of ten hours.** Her ticket is good for four hours. Then no program gets a new one by itself: she signs on again.
- **The logon without a controller.** Nothing of her is kept on the PC.
- The controller asks its directory: NTLM and delegation change at once. The four hours and the PC count from the next logon.
- Not for services and computers: their password lies on the machine in any case, and they break. That is `matches/armour.match`.
- Not modelled: the ban on DES and RC4 (nothing here uses them), Authentication Policy Silos, the logs under Microsoft\Windows\Authentication, and the four hours for a guest of another domain; NTLM is refused there too. A simple LDAP bind is not refused.

Source: Microsoft Learn, "Protected Users security group".

### A controller in a cloud

`models/adcloud.cage` has DC2 in a cloud (oorexx_cloud_emulator v1.5.1, Muse), at the end of a VPN. The cloud needs four things:

1. A VPN gateway, a VPN connection for the network at home, and a route to it: `add-route shop-main-rt 10.0.10.0/24 vpn:onprem`.
2. Inward rules for tcp 88, 135, 389, 445, 464, 9389 and 49667, and for udp 53. Without 464 people sign on but cannot change a password.
3. Outward rules, if the group has any limits, for tcp 135 and 49667. Windows takes a port from 49152 to 65535 instead of 49667. Port 135 only says which one.
4. The controller DC1 above it in the model.

To break it: `spoil IBMC vpn-tunnel-down onprem`, and `mend` with the same words.

`matches/nineports.match`: the firewall has each port of a well-known list, and a person who left can still sign on by the cloud.

### Groups: scope and kind

    DC1: Set-ADGroup GG-Finance -GroupScope Universal
    DC1: Set-ADGroup GG-Finance -GroupScope Global
    HQPC: logon ann Winter-2026x
    HQPC: whoami /groups
    DC1: whatif Set-ADGroup GG-Finance -GroupCategory Distribution
    DC1: Set-ADGroup GG-Finance -GroupCategory Distribution
    HQPC: logon ann Winter-2026x
    HQPC: whoami /groups

- `Set-ADGroup` takes `-GroupScope`, `-GroupCategory`, `-SamAccountName`, `-Description`, `-DisplayName`, `-ManagedBy`, `-Replace`, `-Clear` and `-PassThru`.
- Global and DomainLocal change into each other by way of Universal only. Every member, and every group that it is in, must still fit. The directory itself checks it, so LDAP and `Set-ADObject` do not get round it.
- **A distribution group gives no rights.** It is in no ticket, and a group above it is not reached through it. `Get-ADGroupMember -Recursive` still shows everybody. A ticket of before keeps its groups until the next logon.
- **Until v0.1-dev33 this was wrong here:** a distribution group counted for rights like a security group, also in the global catalog and for policies. Whoever tried that in a cage saw access that Windows would not give.
- The log writes 4764 for a change of type, and distribution groups have their own numbers (4744 to 4753, 4759 to 4763).
- Not as in Windows: no group of the system changes its type here. A group of another domain that holds this one is not looked at when the scope changes. The words of some refusals are our own.

`matches/newsletter.match`: a group that everybody is still in, and that opens nothing any more.

Source: Microsoft Learn, "Changing a Group's Scope or Type". That distribution groups are in no ticket, and the numbers of the events, are from general knowledge.

### A password that nobody knows: managed service accounts

    DC1: Add-KdsRootKey -EffectiveTime ((Get-Date).AddHours(-10))
    DC1: New-ADGroup SqlHosts Global
    DC1: Add-ADGroupMember SqlHosts (Get-ADComputer SQL1)
    DC1: New-ADServiceAccount gSql -DNSHostName gsql.shop.example -PrincipalsAllowedToRetrieveManagedPassword SqlHosts
    DC1: Get-ADServiceAccount gSql -Properties PrincipalsAllowedToRetrieveManagedPassword
    SQL1: logon Administrator Lab-Admin-1
    SQL1: klist purge -li 0x3e7
    SQL1: Test-ADServiceAccount gSql
    SQL1: sc.exe config MSSQLSERVER obj= SHOP\gSql$
    SQL1: Restart-Service MSSQLSERVER

- The domain makes the password, and a new one every 30 days (`-ManagedPasswordIntervalInDays`, fixed when the account is made). Only the machines in the list can fetch it. The service takes the new one by itself.
- First the domain needs a key. `Add-KdsRootKey -EffectiveImmediately` counts in ten hours; a lab gives a time that is ten hours back. Before that: "Key does not exist".
- **A machine that was put into the group still shows its old ticket.** `klist purge -li 0x3e7` or a restart gives it a new one. Until then the service does not start, and `Test-ADServiceAccount` says False.
- The SQL Server does not register its own name under such an account: an administrator gives it with `Set-ADServiceAccount -ServicePrincipalNames`. Without it people come in with NTLM.
- It works for the SQL Server and for the pool of the web server (`appcmd`, user name `SHOP\gWeb$`).
- `matches/nobody.match`: the service does not start after New Year, and there are two reasons.
- Not as in Windows: `Get-ADComputer` shows these accounts too. The list of machines is kept as names, not as a security descriptor.
- **A branch whose line is cut.** The machine keeps the password that it fetched, so the service starts again without head office, also after the interval is over. A machine that never fetched it cannot start the service then: a read-only controller passes the question on and answers nothing itself. For visitors to come in with Kerberos meanwhile, the account has to be in the Allowed RODC Password Replication Group.
- **The password before the present one:** the machine is given both, so a ticket that was sealed just before the change still works. Wrong guesses do not lock such an account.
- **Until v0.1-dev38 this was wrong here:** a service that was started while no writable controller answered stayed down, also when the line was back.
- Not modelled, and said: accounts for one computer only, delegated managed service accounts, a managed account on a controller.

Sources: Microsoft Learn, "Manage group Managed Service Accounts", "Create the Key Distribution Service (KDS) root key", "New-ADServiceAccount"; [MS-ADTS] 3.1.1.4.5.39 for the two passwords and the read-only controller. That a branch controller fetches the new password when its own is out of date is our reading. The words of the refusals are from general knowledge.

### Who is still here? Old accounts and old passwords

    HQPC: logon ann Winter-2026x
    DC1: Get-ADUser ann -Properties LastLogonDate, PasswordLastSet, AccountExpirationDate
    DC1: Search-ADAccount -AccountInactive -TimeSpan 30.00:00:00 -UsersOnly | Select-Object Name, LastLogonDate
    DC1: Search-ADAccount -PasswordExpired
    DC1: Set-ADAccountExpiration priya -DateTime (Get-Date).AddDays(5)
    DC1: Search-ADAccount -AccountExpiring | Select-Object Name, AccountExpirationDate
    DC1: $d = (Get-Date).AddDays(-90); Get-ADUser -Filter { PasswordLastSet -lt $d }
    DC1: Clear-ADAccountExpiration priya

- **The last logon is up to 14 days too old, on purpose.** `LastLogonDate` (lastLogonTimestamp) goes to all controllers. So that it does not travel at every logon, a value younger than 14 days stays as it is. Somebody who works every day can look "inactive for 10 days". A span above 14 days is safe.
- `-AccountInactive` also lists whoever was never seen. Without a time it means 15 days; `-AccountExpiring` means the next 10 days.
- `-Filter` takes dates: `PasswordLastSet`, `LastLogonDate`, `AccountExpirationDate`, `whenCreated`, `whenChanged`, with a variable or a text, month first. `pwdLastSet` and its like also take the number.
- `New-ADUser` and `Set-ADUser` have `-AccountExpirationDate`, and `$null` takes it away.
- A read-only controller tells head office who signed on with a password that it keeps. When the line is cut, that logon is not told later.
- `matches/springclean.match`: two people who worked until yesterday are locked out, and somebody who left is not.
- Not as in Windows: exactly 14 days, where Windows takes up to 5 days off by chance.

Sources: Microsoft Learn, "Last-Logon-Timestamp attribute", "Search-ADAccount", and the blog of its directory team on lastLogonTimestamp. The 15 days stand in a guide of Netwrix. The 10 days, that the never seen are listed, and what the branch does are from general knowledge.

### Who was here last, to the day?

    HQPC: logon ann Winter-2026x
    DC1: wait 3d
    BRPC: logon ann Winter-2026x
    DC1: foreach ($d in (Get-ADDomainController -Filter *)) { Get-ADUser ann -Server $d.HostName -Properties lastLogon, logonCount, LastLogonDate | Select-Object Name, lastLogon, logonCount, LastLogonDate }
    DC1: $last = 0; foreach ($d in (Get-ADDomainController -Filter *)) { $n = (Get-ADUser ann -Server $d.HostName -Properties lastLogon).lastLogon; if ($n -gt $last) { $last = $n } }; w32tm /ntte $last
    DC1: [datetime]::FromFileTime((Get-ADUser ann -Properties lastLogon).lastLogon)
    DC1: Get-ADDomain | Set-ADDomain -LastLogonReplicationInterval "5"
    DC1: (Get-ADDomain).LastLogonReplicationInterval
    DC1: Get-WinEvent -FilterHashtable @{LogName='Security'; ID=4768} | Select-Object TimeCreated, Message -First 2
    DC1: Set-ADDomain shop.example -Clear msDS-LogonTimeSyncInterval

- **`lastLogon` is exact, and each controller has its own.** It says when *this* controller let somebody in, and no partner is told. So one controller alone may say "never" about a person who works every day at another site. Ask all of them and take the largest, as the script above does.
- `LastLogonDate` is the common one: the same at all controllers, and up to 14 days too old. The security log of a controller (4768) has each single logon, as long as it is kept.
- `logonCount` is counted in the same way, for each controller.
- `w32tm /ntte NUMBER` writes such a number as a date.
- `Set-ADDomain -LastLogonReplicationInterval` sets the days for `LastLogonDate`; `$null` or `-Clear msDS-LogonTimeSyncInterval` gives the 14 back, and 0 (only with `-Replace`) stops it.
- A read-only controller keeps its own book too, also while the line is cut.
- Not modelled, and said: all other parameters of `Set-ADDomain`.
- `[datetime]::FromFileTime(NUMBER)` makes a date of it, as most published scripts do. With v0.1-dev43 and v0.1-dev44 it was not there, and a typed number of more than 9 digits was rounded.

Sources: Microsoft Learn, "Set-ADDomain", "ms-DS-Logon-Time-Sync-Interval"; [MS-ADA1] 2.352 and [MS-ADA2] 2.376; the blog of its directory team on lastLogonTimestamp. That the read-only controller keeps a book of its own, 0 for who was never seen, and the words of the refusals are from general knowledge.

### The old commands: net user, net group, net accounts

    HQPC: logon ann Winter-2026x
    HQPC: net user ann /domain
    HQPC: net group GG-Finance /domain
    HQPC: net accounts /domain
    DC1: net user bo Winter-2026x /add /fullname:"Bo Berg" /expires:02/01/2027
    DC1: net group GG-Finance bo /add
    DC1: net user bo /active:no
    DC1: net group GG-Finance-Approvers-UK bo /add
    DC1: Get-ADAccountAuthorizationGroup ann | Select-Object Name, GroupScope
    DC1: Add-ADPrincipalGroupMembership tom -MemberOf GG-Finance, DL-Payroll
    DC1: net user bo /delete
    DC1: Get-ADRootDSE

They need no module, so they work at any machine of the domain, and old scripts are full of them. They keep the limits of their time:

- **`/add` with a name of more than 20 letters does nothing.** It prints the syntax, and no error. A script goes on.
- **`net user` shows the groups that a person stands in himself.** Not those by way of another group, and no distribution group. `net group` names no group that is a member. `Get-ADAccountAuthorizationGroup` tells all that gives rights.
- **A group's name is cut after 21 letters** in `net user`. Two groups can look the same there.
- "Last logon" is the one that the controller asked has in its own book (see above).
- `net accounts` shows the rules of the domain, not the fine-grained ones.
- `/active:yes` also opens an account that is locked out.
- At a controller the domain is meant without `/domain`. At another machine `net user` without it means the accounts of that machine itself (since v0.1-dev47).
- `matches/oldscript.match`: a script of twenty years did half of its work, without an error.
- Not modelled, and said: `*` and passwords of more than 14 letters (both ask a question), `/times`, `/workstations`, `/passwordchg`, `/passwordreq`, `/random`, a change at a read-only controller.

Sources: Microsoft Learn, "Net user", "Net group", "NET.EXE /ADD command does not support names longer than 20 characters"; [MS-SAMR] 3.1.5.9.1 for the groups of a person. The cut after 21 letters was reported by users at SQLServerCentral. The words and the columns, what is shown after `/logonpasswordchg:yes`, and that no account is left behind after a refused password are from general knowledge.

### One program hands on to the next: dsquery, dsget, dsmod, dsadd, dsrm, dsmove

    DC1: dsquery user -name p* -o samid
    DC1: dsquery user -inactive 4
    DC1: dsquery user -disabled | dsget user -samid -desc
    DC1: dsquery group -samid GG-Finance | dsget group -members | dsget user -samid
    DC1: dsget group "CN=GG-Finance,OU=Finance,DC=shop,DC=example" -members
    DC1: dsget user "CN=ann,OU=Finance,DC=shop,DC=example" -memberof -expand
    DC1: dsquery * -filter "(department=Finance)" -attr cn mail
    DC1: dsadd user "CN=Cy Cole,OU=Finance,DC=shop,DC=example" -samid cy -pwd Winter-2026x
    DC1: dsmod user "CN=Cy Cole,OU=Finance,DC=shop,DC=example" -disabled yes -desc "on leave"
    DC1: dsmove "CN=Cy Cole,OU=Finance,DC=shop,DC=example" -newparent "OU=Leavers,DC=shop,DC=example"
    DC1: dsrm "CN=Cy Cole,OU=Leavers,DC=shop,DC=example" -noprompt

- **`dsquery` stops after 100 objects.** It says so, but not where a script looks. `-limit 0` gives all.
- **`-inactive` counts weeks, and does not name who was never here.** `Search-ADAccount -AccountInactive` does. Both go by the date that is up to 14 days too old.
- Without `-c` a program stops at the first object that fails, and those before it are changed already.
- `dsadd user` without `-pwd` makes a closed account. Without `-samid` it takes the first 20 letters of the name.
- `-acctexpires 0` is the end of today. In `-hmdir` and `-email` the word `$username$` stands for the short name; PowerShell needs it in single quotation marks, or it puts a variable there.
- The pipe from one program into the next works since v0.1-dev46. It carries the names in quotation marks, as `dsquery` prints them.
- Not modelled, and said: `-pwd *` and `dsrm` without `-noprompt` (both ask), `-u` and `-p`, other kinds of object (site, server, contact, quota, partition).

Sources: Microsoft Learn, "Dsquery user", "Dsget user", "Directory Service command-line tools". That `-inactive` leaves out who was never here was reported at Tek-Tips. What the programs print, and that a protected OU stops `dsrm -subtree` before anything is gone, are from general knowledge.

### The directory as a file: ldifde and csvde

    DC1: ldifde -m -f C:\finance.ldf -d "OU=Finance,DC=shop,DC=example"
    DC1: Get-Content C:\finance.ldf
    DC1: ldifde -i -f C:\finance.ldf
    DC1: Set-Content C:\title.ldf -Value @('dn: CN=ann,OU=Finance,DC=shop,DC=example', 'changetype: modify', 'replace: title', 'title: Auditor', '-')
    DC1: ldifde -i -f C:\title.ldf
    DC1: csvde -f C:\people.csv -r "(objectClass=user)" -l "DN,objectClass,sAMAccountName,department"
    DC1: Set-Content C:\new.csv -Value @('DN,objectClass,sAMAccountName', '"CN=Lou,OU=Finance,DC=shop,DC=example",user,lou')
    DC1: csvde -i -f C:\new.csv

- **An export is no backup.** It holds no password, no rights and no guard against deletion. Who is read in again is somebody else: a new SID, closed, without a password. `matches/nobackup.match` is about that. The Recycle Bin brings back the same person.
- **An export as it is does not go in again.** It holds attributes that only the directory writes. `-m` leaves them out and puts the members of groups at the end.
- **A file is taken entry after entry.** At the first error it stops, and what came before stays done. `-k` goes past what is there already and the like, but not past everything.
- **`csvde` only adds.** It changes nobody and deletes nobody.
- A person who is open (`userAccountControl: 512`) is refused without a password. Write 514.
- A modify in an LDIF file ends with a line `-`. Without it the entry is not taken.
- A password goes in only with `ldifde -h`, as `unicodePwd::`: in quotation marks, in UTF-16, and that in base64.
- `-c FROM TO` puts one text in place of another; `#defaultNamingContext` stands for the name of this domain.
- Not modelled, and said: `-j` (a folder for the log), `-a` and `-b` (another account), ports other than 389 and 3268, a value from a file (`:<`).

Sources: Microsoft Learn, "Ldifde", "Csvde"; Wikipedia, "LDIF", for the line `-`; ManageEngine, TheITBros and ATA Learning for what the programs print. Which attributes `-m` leaves out is simplified: everything that only the directory writes. Which errors `-k` goes past is from general knowledge.

### One key for every door? Local administrators and Windows LAPS

    DC1: Update-LapsADSchema -Confirm:$false
    DC1: New-ADOrganizationalUnit PCs
    DC1: Move-ADObject "CN=HQPC,CN=Computers,DC=shop,DC=example" -TargetPath "OU=PCs,DC=shop,DC=example"
    DC1: Set-LapsADComputerSelfPermission PCs
    DC1: whatif Set-LapsADReadPasswordPermission PCs -AllowedPrincipals GG-Finance
    DC1: New-GPO LAPS | New-GPLink -Target "OU=PCs,DC=shop,DC=example"
    DC1: Set-GPRegistryValue LAPS -Key "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\LAPS" -ValueName BackupDirectory -Type DWord -Value 2
    HQPC: logon Administrator Lab-Admin-1
    HQPC: net user Administrator Image-2024x /active:yes
    HQPC: gpupdate /target:computer /force
    HQPC: Get-WinEvent -LogName Microsoft-Windows-LAPS/Operational
    DC1: Get-LapsADPassword HQPC -AsPlainText
    DC1: Find-LapsADExtendedRights PCs
    DC1: Set-LapsADPasswordExpirationTime HQPC

Machines from one image have one password for the local Administrator: who knows it has them all. With LAPS each makes a password of its own, keeps it in the directory, and makes a new one after 30 days.

- **Four things must be there:** the schema, the right of the computers to write (for each OU), the policy, and an open account. When one is missing, no screen says so. Only the log of the machine does: event 10005.
- **To read is not to decrypt.** The password is encrypted unless the policy says otherwise, and for Domain Admins only. A help desk with the right to read sees `Unauthorized` until `ADPasswordEncryptionPrincipal` names its group. That counts from the next password on.
- **Then Domain Admins who are not in that group cannot decrypt it.** One group has the key.
- The machine looks once an hour, when it starts, after `gpupdate /force`, or after `Invoke-LapsPolicyProcessing`. A plain `gpupdate` does not wake it.
- It writes to the directory first. Without a controller, or without the right, the old password stays in force.
- Nobody else can change the password while LAPS looks after it: error 8654, event 10031.
- After somebody signed on with it, it is good for 24 hours. Then there is a new one, and he is signed out.
- LAPS does not open a closed account. In Windows 11 the Administrator is closed from the start, in Windows Server he is open.
- A read-only controller never gets a password of LAPS.
- `ADEncryptedPasswordHistorySize` (1 to 12) keeps older passwords, for a PC that was set back to an old image. `Get-LapsADPassword HQPC -AsPlainText -IncludeHistory` shows the newest first. Only encrypted ones are kept.
- `logon .\Administrator PASSWORD` signs on with an account of the machine itself. The domain does not know him: no ticket, no directory.
- `net user`, `New-LocalUser` and their sisters work at a PC on its own accounts, and ask who asks. The passwords of these accounts are not measured against the rules for passwords.
- `matches/onekey.match`: a PC was installed again, and the image password opens it. A right is missing, and another one is not enough.
- Not modelled, and said: complexity 5 to 8 (passphrases), the password of a controller's restore mode, Entra ID, the old LAPS of 2015, `Set-LapsADAuditing`, `Get-LapsDiagnostics`. The password of a restore mode stays out because this model has no start in that mode, so nobody could use it. A filter on the password itself finds nothing; a machine that was set back to an older state is not noticed.

Sources: Microsoft Learn, "Windows LAPS": concepts, policy settings, event log, technical reference. That the history gets shorter with the next password is our reading. The error codes in event 10005, the answer when nothing may be read, and how the cmdlets print are from general knowledge.

### A firewall at a controller

    DC1: New-NetFirewallRule -DisplayName "No RPC" -Direction Inbound -Protocol TCP -LocalPort 49152-65535 -Action Block
    DC2: replicate
    DC2: repadmin /showrepl
    DC1: Get-NetFirewallRule
    DC1: Remove-NetFirewallRule -DisplayName "No RPC"
    DC2: replicate

The cmdlets are those of the machines package. Since v0.1-dev51 they work at the controllers and at the PCs of a domain.

- **A shut port is silence, and the domain helps itself.** Without 88 or 389 at DC1 the clients go to another controller, and only the address in the answer tells it. People notice nothing but a slower morning.
- **Without the high ports only replication fails:** 1722 in `repadmin /showrepl`. Everybody signs on, and the controllers drift apart. Port 135 is needed too: it says which high port it is.
- What a controller needs inwards: tcp 53, 88, 135, 389, 445, 464, 3268, 9389 and 49152 to 65535 (here it is 49667), and udp 53 and 389.
- **One difference to Windows:** all is open until somebody makes a rule or sets `-DefaultInboundAction Block`. The time at udp 123 is never stopped here.
- `matches/onlyneeded.match`: somebody tidied the rules by a list from the web. It works at the office, and the branch falls behind.

### Firewall rules by group policy

    DC1: New-GPO Firewall | New-GPLink -Target 'DC=shop,DC=example'
    DC1: New-NetFirewallRule -PolicyStore 'shop.example\Firewall' -DisplayName 'Remoting for HQPC' -Direction Inbound -Protocol TCP -LocalPort 5985 -RemoteAddress 10.0.10.50 -Action Allow
    DC1: Set-NetFirewallProfile -PolicyStore 'shop.example\Firewall' -Name Domain -DefaultInboundAction Block -AllowLocalFirewallRules False
    HQPC: gpupdate /force
    HQPC: Get-NetFirewallRule
    HQPC: Get-NetFirewallRule -PolicyStore ActiveStore
    HQPC: Get-NetFirewallProfile -PolicyStore ActiveStore | Format-Table

`src/AdWall.cls`, since v0.1-dev52. The rules and what they stop are still those of the machines package.

- **`-PolicyStore DOMAIN\POLICY` writes into the policy.** The rule stands there as a registry value, so `Get-GPRegistryValue` shows it, and `whatif` tells which machines get it. SYSVOL asks who may write.
- **A machine obeys from its next refresh on.** When the link goes, the rules go with the next refresh.
- **`Get-NetFirewallRule` alone shows only the machine's own rules.** `-PolicyStore ActiveStore` shows what counts, `-PolicyStore RSOP` what came by policy, and `PolicyStoreSourceType` says whence a rule is. Both stores are for reading.
- **With `-AllowLocalFirewallRules False` a local rule stands there enabled and does nothing.** Only the ActiveStore tells it.
- `matches/doesnotcount.match`: a colleague's rule is there, enabled, and right, and the nightly job does not get through.
- Limits: only the PCs (`adpc`) take these policies. Controllers, SQL servers and web servers have no policy for computers in this model. A machine of the domain is always in the profile Domain, so Private and Public are written and never obeyed. Only inbound rules.
- Not modelled, and said: `Open-NetGPO`, `Save-NetGPO`, `-GPOSession`, `Copy-NetFirewallRule`, rules for programs and services.

Sources: Microsoft Learn for the names of the stores, the merging and `-PolicyStore`. The place in the registry, the form of the value and the texts of the errors are from general knowledge.

## Working on this package

`desk/START.md` is for whoever goes on with it, a small model too: the rhythm of one version, the rules, the traps, and eight orders.
`sh desk/desk.sh help` shows the tool: one command for each step from the first try to the release. It logs through `oorexx_logging`, and `desk/packages.sh` brings what the tests need when a machine is new.

## Use without a cage

    lab = .AdLab~new("corp.example")
    dc1 = lab~firstController("DC1", mac, ip, vlan, adminPassword, gateway)
    pc  = lab~member(aTcpEndpoint, "dns1 dns2", gateway)
    say pc~join("corp.example", "Administrator", adminPassword)~text
    say lab~rehearse(work)      /* work~run is run, reported, and undone */
    lab~close                   /* always: it ends the LDAP threads */

`tests/TwoSites.cls` shows a complete network.

## Not modelled

- Kerberos, RPC and the SOAP of AD web services. Ports 88, 135, 445, 464, 49667 and 9389 carry our own simple forms. Real are LDAP (389), DNS (53), the time (123), HTTP (80) and the SQL Server (1433). Nothing is encrypted: use invented passwords only.
- Several trees in one forest, forest trusts, schema changes other than those of LAPS.
- Replication happens when `lab~replicate`, `lab~pass(seconds)` or a pull is called, not by a timer.
- **Dates are dates** since v0.1-dev41 (`TimeCreated`, `PasswordLastSet`, `whenCreated`, `NotAfter`, `CreationTime` and the like): they can be compared, sorted and counted on with `AddDays`. In a text or a table they stand month first, 12/28/2026 09:00:00, as PowerShell writes a date into a text. Before, they were text with the day first. What you type is read month first too, or as 2026-12-28: `StartTime='01/02/2027'` is the second of January now. `w32tm`, `gpresult`, `repadmin` and the lab's own lines go on with the day first.
- `-Filter` with `-and` and `-or` together needs brackets.

A real AD cmdlet or parameter that is not here answers "not modelled", and nothing is done. An invented one gets the answer of PowerShell. The lists of names are from general knowledge.

Nothing here was compared with a Windows server. The behaviour and the messages are from general knowledge.

## Tests

`sh run_tests.sh` is the whole suite, with the environment of `integration.json`: for v0.1-dev51 it was 3137 checks in 28 minutes, all passed. `desk.sh release` runs it before each version is sent, and nothing is sent when it fails. Autobuild runs `run_short.sh`, about 750 checks in three minutes: the rights first, then one test of each main part. The cage's tests run sealed where the system allows it.

`tests/test_readme.rex` types the command lines of this file, one cage for each section, and counts a refusal as a failure unless the section shows one. Lines with `...` or a word to be filled in are not typed. The lines that a section leaves to the reader (a group that must be there, somebody who must sign on) stand in a table in the test.
