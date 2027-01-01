/* demo_ad.rex - "what is going to happen to my Active Directory?"
   Two sites, two controllers, one careless script.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
s = .TwoSites~new; lab = s~lab; base = "DC=corp,DC=example"
lab~replicate; s~pc1~join("corp.example", "Administrator", "Lab-Admin-1")
s~pc2~join("corp.example", "Administrator", "Lab-Admin-1"); lab~replicate
sh = .PsShell~new(.WinPC~new); sh~addModule(.AdCmdlets~new(s~pc1))
sh~run("$p = ConvertTo-SecureString 'Winter-2026x' -AsPlainText -Force; New-ADOrganizationalUnit Finance;" -
  "New-ADGroup GG-Finance Global; New-ADGroup DL-Payroll DomainLocal; Add-ADGroupMember DL-Payroll GG-Finance;" -
  "foreach ($n in 'priya','tom','ann') { New-ADUser $n -Path 'OU=Finance,"base"' -AccountPassword $p -Enabled $true -Department Finance; Add-ADGroupMember GG-Finance $n }")
lab~replicate
say "1. THE CLEAN-UP SCRIPT, REHEARSED"
script = "Remove-ADGroup GG-Finance -Confirm:$false; Get-ADUser -Filter 'Department -like ""F*""' | Disable-ADAccount; Remove-ADComputer PC2 -Confirm:$false"
say "   PS>" script
i = lab~rehearse(.Rehearsal~new(sh, script))
if i~output <> "" then say "   printed:" i~output
do l over i~lines; say "  " l; end
say "   and now, after the rewind: tom logs on:" s~pc1~logon("tom", "Winter-2026x")~text
s~pc1~logon("Administrator", "Lab-Admin-1")
say; say "2. TOM IS DISMISSED WHILE THE LINE TO THE BRANCH IS DOWN"
s~cut("br-router")
r = sh~run("Disable-ADAccount tom; (Get-ADUser tom).Enabled"); say "   head office disables him. Enabled =" r~out~strip("T", "0a"x)
say "   tom, head office:" s~pc1~logon("tom", "Winter-2026x")~text
say "   replication:     " lab~replicate~makeString("L", ", ")
say "   tom, branch:     " s~pc2~logon("tom", "Winter-2026x")~text
s~mend("br-router"); lab~replicate
say "   the line is mended, the controllers replicate"
say "   tom, branch:     " s~pc2~logon("tom", "Winter-2026x")~text
s~pc1~logon("Administrator", "Lab-Admin-1")
say; say "3. A FIREWALL RULE THAT ALLOWS 'LDAP' AND NOTHING ELSE"
s~cut("dc1"); s~router~addAcl("Gi0/0", "in", "deny", "tcp", "any", "10.0.20.21", 9389)
s~pc1~net~dnsServer = "10.0.10.11 10.0.20.21"
say "   DC1 is down. Logon through the other site:" s~pc1~logon("Administrator", "Lab-Admin-1")~text
l = s~pc1~directory(389); say "   LDAP on 389:" l~search(base, "SUB", "(sAMAccountName=ann)")~value~items "entry found"; l~unbind
r = sh~run("Get-ADUser ann"); say "   PS> Get-ADUser ann" || "0a"x || "  " r~err~strip("T", "0a"x)
lab~close
::class Rehearsal
::constant module_version "0.1-dev40"
::constant module_lastChanged "2026-12-28"
::method init; expose sh script; use strict arg sh, script
::method run; expose sh script; r = sh~run(script); return (r~out || r~err)~strip("T", "0a"x)
::requires "AdCmdlets.cls"
::requires "TwoSites.cls"
