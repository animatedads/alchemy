/* test_place.rex MODEL FOLDER - Group Policy that is linked to a site, and the
   match "The meeting room".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("place"); c = .SteelCage~fromFile(model, root); base = "DC=shop,DC=example"; key = "HKLM\Software\Policies\Lab"
make = "-Key" key "-ValueName Colour -Type String -Value"; see = "gpresult /v /scope computer"
/* the site gives, the domain wins */
r = c~do("DC1: New-GPO Site; Set-GPRegistryValue Site" make "site"); r = c~do("DC1: whatif New-GPLink Site -Target BRANCH"); t~has(r, "POLICY   BRPC gets", "whatif: the PC in the branch"); t~is(r~pos("HQPC"), 0, "and not the one at head office")
r = c~do("DC1: (New-GPLink Site -Target BRANCH).Target"); t~is(r, "CN=BRANCH,CN=Sites,CN=Configuration,"base, "a site by its name"); c~do("DC2: replicate"); c~do("BRPC: gpupdate"); c~do("HQPC: gpupdate")
t~is(colour("BRPC"), "site", "it arrives in the branch"); t~is(colour("HQPC"), "", "and only there"); t~has(c~do("BRPC: gpresult /r"), "Site Name:            BRANCH", "gpresult says the site")
t~is(c~do("BRPC: (Get-ItemProperty HKLM:\Software\Policies\Lab).Colour"), "site", "it stands in the registry")
c~do("DC1: New-GPO Dom; Set-GPRegistryValue Dom" make "domain; New-GPLink Dom -Target '"base"'"); call fresh; t~is(colour("BRPC"), "domain", "the domain comes after the site and wins"); t~is(colour("HQPC"), "domain", "as everywhere")
/* enforced, the site is above all; disabled, it is nothing */
c~do("DC1: Set-GPLink Site -Target BRANCH -Enforced Yes"); call fresh; t~is(colour("BRPC"), "site", "enforced at the site beats the domain"); c~do("DC1: Set-GPLink Dom -Target '"base"' -Enforced Yes"); call fresh; t~is(colour("BRPC"), "site", "and also what is enforced at the domain")
c~do("DC1: Set-GPLink Dom -Target '"base"' -Enforced No"); c~do("DC1: Set-GPLink Site -Target BRANCH -LinkEnabled No"); call fresh; t~is(colour("BRPC"), "domain", "a disabled link"); t~has(c~do("BRPC: gpresult /r"), "Disabled (Link)", "gpresult says so"); c~do("DC1: Set-GPLink Site -Target BRANCH -LinkEnabled Yes -Enforced No")
/* an OU that blocks inheritance blocks the site too, unless it is enforced */
c~do("DC1: New-ADOrganizationalUnit Desk; Move-ADObject 'CN=BRPC,CN=Computers,"base"' 'OU=Desk,"base"'; Set-GPInheritance 'OU=Desk,"base"' -IsBlocked Yes"); call fresh; t~is(colour("BRPC"), "", "blocked"); t~has(c~do("BRPC: gpresult /r"), "Blocked (SOM)", "and named")
r = c~do("DC1: (Get-GPInheritance 'OU=Desk,"base"').InheritedGpoLinks.DisplayName"); t~is(r~pos("Site"), 0, "Get-GPInheritance never shows a site")
c~do("DC1: Set-GPLink Site -Target BRANCH -Enforced Yes"); call fresh; t~is(colour("BRPC"), "site", "enforced goes through the block"); t~is(c~do("DC1: (Get-GPInheritance 'OU=Desk,"base"').InheritedGpoLinks.DisplayName")~pos("Site"), 0, "and still it does not show"); c~do("DC1: Set-GPInheritance 'OU=Desk,"base"' -IsBlocked No")
t~has(c~do("DC1: Get-GPInheritance BRANCH"), "not a domain", "a site has no inheritance"); t~has(c~do("DC1: Set-GPInheritance 'CN=BRANCH,CN=Sites,CN=Configuration,"base"' -IsBlocked Yes"), "is a site", "and cannot block"); t~has(c~do("DC1: New-GPLink Site -Target NOWHERE"), "no such object", "an unknown site"); t~has(c~do("DC1: New-GPLink Site -Target 'CN=Users,"base"'"), "cannot be linked", "a container is no place for a link")
/* a person's side goes by the machine */
r = c~do("DC1: New-GPO Person; gpme Person user environment WHERE branch"); r = c~do("DC1: whatif New-GPLink Person -Target BRANCH"); t~has(r, "whoever signs on in the site BRANCH gets environment WHERE = branch", "whatif: people by where they sit"); c~do("DC1: New-GPLink Person -Target BRANCH"); c~do("DC2: replicate")
c~do("BRPC: logon ann Winter-2026x"); c~do("HQPC: logon ann Winter-2026x"); t~is(c~do("BRPC: $env:WHERE"), "branch", "ann in the branch"); t~is(c~do("HQPC: $env:WHERE"), "", "the same ann at head office")
/* a subnet moves a policy, and nobody touched a policy */
r = c~do("DC1: whatif New-ADReplicationSubnet 10.0.10.48/28 BRANCH"); t~has(r, "HQPC is now in BRANCH", "whatif: the site"); t~has(r, "POLICY   HQPC gets", "whatif: and the policy with it"); c~do("DC1: New-ADReplicationSubnet 10.0.10.48/28 BRANCH"); c~do("HQPC: gpupdate"); t~is(colour("HQPC"), "domain", "not at once: the PC knows its site"); c~do("DC1: wait 13h"); c~do("HQPC: gpupdate"); t~is(colour("HQPC"), "site", "at the latest after half a day")
c~do("DC1: Remove-ADReplicationSubnet 10.0.10.48/28 -Confirm:$false"); c~do("DC2: replicate"); c~do("HQPC: restart"); t~is(colour("HQPC"), "domain", "and back")
c~do("DC1: Remove-ADReplicationSubnet 10.0.20.0/24 -Confirm:$false"); c~do("DC2: replicate"); c~do("BRPC: restart"); t~is(colour("BRPC"), "domain", "without a subnet no policy of a site"); c~do("DC1: New-ADReplicationSubnet 10.0.20.0/24 BRANCH"); c~do("DC2: replicate"); c~do("DC1: wait 16m"); c~do("BRPC: gpupdate"); t~is(colour("BRPC"), "site", "the first refresh after a quarter of an hour knows the site again")
/* a deleted policy leaves its link at the site, and that does nothing */
c~do("DC1: Remove-GPO Site"); call fresh; t~is(colour("BRPC"), "domain", "the policy is gone"); t~has(c~do("DC1: (Get-ADObject -Filter * -SearchBase 'CN=BRANCH,CN=Sites,CN=Configuration,"base"' -Properties gPLink).gPLink"), "LDAP://", "links are still there"); c~do("DC1: Remove-GPLink Person -Target BRANCH"); call fresh; c~do("BRPC: logon ann Winter-2026x"); t~is(c~do("BRPC: gpresult /r /scope user")~pos("Person"), 0, "a link that is taken out")
c~do("HQPC: logon priya Winter-2026x"); t~has(c~do("HQPC: New-GPLink Dom -Target HQ"), "Insufficient access", "priya may not")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/meeting.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "meeting: broken" was)
m~do("DC1: Set-ADReplicationSubnet 10.0.10.48/28 -Site HQ"); m~do("DC2: replicate"); m~do("HQPC: restart"); t~is(m~judge, was~word(3) "of" was~word(3), "meeting: mended"); do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
fresh:
  c~do("DC2: replicate"); c~do("BRPC: gpupdate"); c~do("HQPC: gpupdate"); return
colour: procedure expose c see
  use arg pc
  x = c~do(pc":" see); if x~pos("Colour = ") = 0 then return ""
  parse var x "Colour = " x "("; return x~strip
::requires "Match.cls"
::requires "AdTest.cls"
