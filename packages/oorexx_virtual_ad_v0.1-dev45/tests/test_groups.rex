/* test_groups.rex MODEL FOLDER - Set-ADGroup: which scope may become which,
   and a distribution group gives no rights: not at the machine, not in the
   catalog, not at the database. Architecture: Tom Dyer.
   Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg model root .
t = .AdTest~new("groups"); call SysMkDir root; call SysMkDir root"/forest"; call SysMkDir root"/sql"
c = .SteelCage~fromFile(model, root"/forest"); .local~cageOf = c; nl = "0a"x; nest = "A group of this scope cannot have"; no = "unwilling to process"
call ad "New-ADGroup G1 Global; New-ADGroup G2 Global; New-ADGroup U1 Universal; New-ADGroup U2 Universal; New-ADGroup L1 DomainLocal; New-ADGroup L2 DomainLocal"
t~is(ad("New-ADGroup D1 Global -GroupCategory Distribution; (Get-ADGroup D1 -Properties groupType).groupType"), "2", "made as a distribution group"); t~has(ad("New-ADGroup X1 Wide"), "Cannot bind parameter 'GroupScope'", "no such scope")
/* the ways between the scopes */
t~is(ad("Set-ADGroup G1 -GroupScope Universal; (Get-ADGroup G1).GroupScope"), "Universal", "Global to Universal"); t~is(ad("Set-ADGroup G1 -GroupScope DomainLocal; (Get-ADGroup G1).GroupScope"), "DomainLocal", "Universal to DomainLocal")
t~has(ad("Set-ADGroup G1 -GroupScope Global"), no, "not straight back"); t~is(ad("(Get-ADGroup G1).GroupScope"), "DomainLocal", "and nothing was changed")
t~is(ad("Set-ADGroup G1 -GroupScope Universal; Set-ADGroup G1 -GroupScope Global; (Get-ADGroup G1).GroupScope"), "Global", "by way of Universal"); t~has(ad("Set-ADGroup G1 -GroupScope DomainLocal"), no, "nor straight there")
/* who is in it, and what it is in */
call ad "Add-ADGroupMember G2 G1"; t~has(ad("Set-ADGroup G1 -GroupScope Universal"), nest, "it is in a global group"); t~is(ad("Set-ADGroup G2 -GroupScope Universal; Set-ADGroup G1 -GroupScope Universal; (Get-ADGroup G1).GroupScope"), "Universal", "the outer one first")
t~has(ad("Set-ADGroup G2 -GroupScope Global"), nest, "a universal group is in it"); t~has(ad("Set-ADGroup G1 -GroupScope DomainLocal"), nest, "it is in a universal group")
call ad "Add-ADGroupMember L1 L2"; t~has(ad("Set-ADGroup L1 -GroupScope Universal"), nest, "a domain local group is in it"); t~is(ad("Set-ADGroup L2 -GroupScope Universal; (Get-ADGroup L2).GroupScope"), "Universal", "the inner one may")
call ad "Add-ADGroupMember U1 (Get-ADUser fiona -Server uk.shop.example)"; t~has(ad("Set-ADGroup U1 -GroupScope Global"), nest, "somebody of another domain is in it"); t~is(ad("Set-ADGroup U1 -GroupScope DomainLocal; (Get-ADGroup U1).GroupScope"), "DomainLocal", "a domain local group takes her")
t~is(ad("Set-ADGroup U1 -GroupScope Universal; (Get-ADGroup U1).GroupScope"), "Universal", "she is of the forest: back again")
/* what the directory refuses, whoever asks */
t~has(ad("Set-ADGroup 'Domain Users' -GroupScope Universal"), "built-in accounts", "a group of the system"); t~has(ad("Set-ADObject (Get-ADGroup U2) -Replace @{groupType=14}"), no, "two scopes at once"); t~has(ad("Set-ADObject (Get-ADUser ann) -Replace @{groupType=2}"), "OBJECT_CLASS", "a person has no scope"); t~is(ad("(Get-ADGroup U2).GroupScope"), "Universal", "all as before")
t~is(ad("Set-ADGroup U2 -Description 'For all' -ManagedBy ann; $g = Get-ADGroup U2 -Properties Description, ManagedBy; $g.Description + ' ' + $g.ManagedBy")~left(14), "For all CN=ann", "the plain attributes"); t~is(ad("Set-ADGroup U2 -ManagedBy $null; @((Get-ADGroup U2 -Properties ManagedBy).ManagedBy).Count"), ad("Set-ADGroup U2 -Clear managedBy; @((Get-ADGroup U2 -Properties ManagedBy).ManagedBy).Count"), "taken away in both ways")
t~is(ad("(Set-ADGroup U2 -GroupCategory Distribution -PassThru).GroupCategory"), "Distribution", "PassThru"); t~has(ad("Set-ADGroup U2 -HomePage x"), "not modelled", "what is not here is said")
/* the security log */
r = ad("Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4764} | ForEach-Object Message"); t~has(r, "Security Enabled Universal Group Changed to Security Disabled Universal Group.", "4764 tells from what to what"); t~has(r, "Security Enabled Global Group Changed to Security Enabled Universal Group.", "and the scope")
t~is(ad("Add-ADGroupMember D1 ann; @(Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4751}).Count"), "1", "a member of a distribution group has a number of its own"); t~is(ad("@(Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4749}).Count"), "1", "4749 for the making of it")
/* the ticket */
call ad "New-ADGroup Inner Global; New-ADGroup Outer DomainLocal; Add-ADGroupMember Outer Inner; Add-ADGroupMember Inner ann"; t~is(groups("Inner Outer"), "1 1", "two security groups")
call ad "Set-ADGroup Inner -GroupCategory Distribution"; t~is(groups("Inner Outer"), "0 0", "a distribution group is in no ticket, and is no way to the one above it"); t~is(ad("(Get-ADGroupMember Outer -Recursive).Name"), "ann", "in the directory she is still a member")
call ad "Set-ADGroup Inner -GroupCategory Security"; t~is(groups("Inner Outer"), "1 1", "and back")
/* the catalog of the forest */
call ad "New-ADGroup UG-Far Universal; Add-ADGroupMember UG-Far (Get-ADUser fiona -Server uk.shop.example)"; c~do("DC1: wait 3h"); t~is(far(), 1, "a universal group of the root, for somebody of the UK"); call ad "Set-ADGroup UG-Far -GroupCategory Distribution"; c~do("DC1: wait 3h"); t~is(far(), 0, "no more")
/* the database */
c = .SteelCage~fromFile(model~changeStr("adforest", "adsql"), root"/sql"); .local~cageOf = c; q = 'HQPC: sqlcmd -S SQL1 -d Payroll -W -h -1 -Q "SELECT MAX(Amount) FROM Pay"'
c~do("HQPC: logon ann Winter-2026x"); t~has(c~do(q), "2400.00", "ann reads the payroll by her group"); call ad "Set-ADGroup GG-Finance -GroupCategory Distribution"; t~has(c~do(q), "2400.00", "the ticket of before"); c~do("HQPC: logon ann Winter-2026x"); t~has(c~do(q), "Msg 229", "a new one does not open it")
/* the match "The newsletter" */
m = .Match~new(filespec("L", model) || "../matches/newsletter.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "newsletter: broken" was); t~has(m~do("DC1: (Get-ADGroupMember GG-Finance).Name"), "ann", "she is in it, as always")
m~do("DC1: Set-ADGroup GG-Finance -GroupCategory Security"); t~has(m~do("DC1: Set-ADGroup GG-Finance -GroupScope Global"), no, "not in one step"); m~do("DC1: Set-ADGroup GG-Finance -GroupScope Universal; Set-ADGroup GG-Finance -GroupScope Global"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "her ticket is of before" was); m~do("HQPC: logon ann Winter-2026x"); was = m~judge; t~is(was~word(1), was~word(3), "newsletter: mended" was)
exit t~finish
::routine ad; use strict arg x; return .cageOf~do("DC1:" x)
::routine groups; use strict arg names; .cageOf~do("HQPC: logon ann Winter-2026x"); r = .cageOf~do("HQPC: whoami /groups"); out = ""; do n over names~makeArray(" "); out = out (r~pos("\"n) > 0); end; return out~strip
::routine far; .cageOf~do("USPC: logon UK\fiona Autumn-2026c"); return .cageOf~do("USPC: whoami /groups")~pos("UG-Far") > 0
::requires "Match.cls"
::requires "AdTest.cls"
