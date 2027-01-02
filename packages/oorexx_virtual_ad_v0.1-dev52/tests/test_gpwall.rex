/* test_gpwall.rex MODEL FOLDER - firewall rules by group policy: made in a
   policy, obeyed at the machines; and the match "The rule that does not count".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2 Jan 2027. */
parse arg model root .
t = .AdTest~new("gpwall"); call SysMkDir root; c = .SteelCage~fromFile(model, root); .local~cageOf = c; .local~store = "-PolicyStore 'shop.example\Wall'"
to = "(Test-NetConnection SRV1 -Port 5985).TcpTestSucceeded"; up = "gpupdate /force"; new = "New-NetFirewallRule" .store "-DisplayName"; key = "'HKLM\Software\Policies\Microsoft\WindowsFirewall\FirewallRules'"
call ad "New-GPO Wall | New-GPLink -Target 'DC=shop,DC=example'"; call s1 "logon Administrator Lab-Admin-1"; call hq "logon ann Winter-2026x"
/* written into the policy */
t~is(ad("Get-NetFirewallRule" .store), "", "a new policy has no rule")
r = ad(new "'No remoting' -Direction Inbound -Protocol TCP -LocalPort 5985,6000-6010 -RemoteAddress 10.0.10.0/24 -Description 'For now' -Action Block"); t~has(r, "{policy-rule-1}", "made"); t~has(r, "Block", "with its action")
v = ad("(Get-GPRegistryValue Wall -Key" key").Value"); t~is(v, "v2.31|Action=Block|Active=TRUE|Dir=In|Protocol=6|LPort=5985|LPort2_10=6000-6010|RA4=10.0.10.0/24|Name=No remoting|Desc=For now|", "the form in the registry")
t~is(ad("Get-NetFirewallRule"), "", "the controller itself has no rule"); t~has(ad("Get-NetFirewallRule" .store), "No remoting", "read again"); t~has(ad("Get-NetFirewallRule" .store "| Get-NetFirewallPortFilter"), "6000-6010", "with its ports")
t~has(ad(new "'No remoting' -Name '{policy-rule-1}' -Action Allow"), "already exists", "one name, one rule"); t~has(ad(new "'a|b' -Action Allow"), "cannot contain |", "no bar in a name"); t~has(ad("New-NetFirewallRule -PolicyStore 'shop.example\None' -DisplayName x -Action Allow"), "None", "no such policy"); t~has(ad("New-NetFirewallRule -PolicyStore 'else.example\Wall' -DisplayName x -Action Allow"), "cannot find the domain", "no such domain")
t~has(ad("whatif" new "'Second' -Action Block"), "POLICY   HQPC gets", "a rehearsal tells who gets it"); t~is(ad("@(Get-NetFirewallRule" .store").Count"), 1, "and writes nothing")
t~has(hq(new "x -Action Allow"), "Access is denied", "an ordinary user cannot write it"); t~has(hq("New-NetFirewallRule -DisplayName x -Action Allow"), "denied", "nor his own machine"); t~has(hq("Get-NetFirewallRule" .store), "No remoting", "but read"); t~has(s1("New-NetFirewallRule -DisplayName x -GPOSession y"), "not modelled", "-GPOSession is not here"); t~has(s1("Open-NetGPO" .store), "not modelled", "nor Open-NetGPO")
/* obeyed at the machine */
t~is(hq(to)~makeArray~firstItem, "True", "not before the next refresh"); call s1 up; t~is(hq(to)~makeArray~firstItem, "False", "after it the port is shut")
t~is(s1("Get-NetFirewallRule"), "", "the machine's own store has none"); t~has(s1("Get-NetFirewallRule -PolicyStore ActiveStore"), "GroupPolicy", "the sum has it"); t~has(s1("Get-NetFirewallRule -PolicyStore RSOP"), "No remoting", "and the sum of the policies")
t~has(s1("Remove-NetFirewallRule -PolicyStore ActiveStore -DisplayName 'No remoting'"), "cannot be changed", "that store is to be read"); t~has(s1("Get-NetFirewallRule -PolicyStore Else"), "not modelled", "another word is no store")
call ad "Get-NetFirewallRule" .store "| Disable-NetFirewallRule"; t~has(ad("(Get-GPRegistryValue Wall -Key" key").Value"), "Active=FALSE", "a rule from the pipe knows its policy"); call s1 up; t~is(hq(to)~makeArray~firstItem, "True", "a rule that is off does nothing")
call ad "Enable-NetFirewallRule" .store "-DisplayName 'No remoting'"; call ad "Set-NetFirewallRule" .store "-DisplayName 'No remoting' -RemoteAddress 10.0.99.0/24"; call s1 up; t~is(hq(to)~makeArray~firstItem, "True", "changed: another sender")
/* the machine's own rules beside them */
call s1 "New-NetFirewallRule -DisplayName 'Mine' -Protocol TCP -LocalPort 5985 -Action Block"; t~is(hq(to)~makeArray~firstItem, "False", "its own rule counts too"); t~is(s1("@(Get-NetFirewallRule -PolicyStore ActiveStore).Count"), 2, "two kinds in force"); t~has(s1("Get-NetFirewallRule -PolicyStore ActiveStore"), ": Local", "and whence")
call ad "Set-NetFirewallProfile" .store "-Name Domain -AllowLocalFirewallRules False"; call s1 up; t~is(hq(to)~makeArray~firstItem, "True", "own rules do not count"); t~is(s1("(Get-NetFirewallRule -DisplayName Mine).Enabled"), "True", "though they stand there enabled"); t~is(s1("@(Get-NetFirewallRule -PolicyStore ActiveStore).Count"), 1, "only the sum tells it")
/* what is done without a rule */
call ad "Set-NetFirewallProfile" .store "-Name Domain -DefaultInboundAction Block"; call s1 up; t~is(hq(to)~makeArray~firstItem, "False", "shut without a rule"); t~is(hq("ping SRV1")~pos("TTL="), 0, "the ping too"); t~is(s1("(Get-NetFirewallProfile -Name Domain).DefaultInboundAction"), "Allow", "its own profile says another thing"); t~is(s1("(Get-NetFirewallProfile -Name Domain -PolicyStore ActiveStore).DefaultInboundAction"), "Block", "the sum says what counts")
call s1 "Set-NetFirewallProfile -All -Enabled False"; t~is(hq(to)~makeArray~firstItem, "True", "its own switch counts while the policy says nothing of it"); call s1 "Set-NetFirewallProfile -All -Enabled True"
call ad "Set-NetFirewallProfile" .store "-Name Domain -Enabled True"; call s1 up; call s1 "Set-NetFirewallProfile -All -Enabled False"; t~is(hq(to)~makeArray~firstItem, "False", "the policy keeps it on"); call ad "Set-NetFirewallProfile" .store "-Name Domain -Enabled False"; call s1 up; call s1 "Set-NetFirewallProfile -All -Enabled True"; t~is(hq(to)~makeArray~firstItem, "True", "the policy switches it off")
call ad "Set-NetFirewallProfile" .store "-Name Domain -Enabled NotConfigured"; call s1 up; t~is(hq(to)~makeArray~firstItem, "False", "not configured: the word of the machine"); t~has(ad("Get-NetFirewallProfile" .store "| Format-Table"), "NotConfigured", "and it shows"); t~has(ad("Set-NetFirewallProfile" .store "-Name Domain -Enabled maybe"), "Cannot convert", "a wrong word")
call ad "Set-NetFirewallProfile" .store "-Name Public -DefaultInboundAction Allow"; call s1 up; t~is(hq(to)~makeArray~firstItem, "False", "another profile does not touch a machine of the domain")
/* without the controller, and without the policy */
c~do("SRV1: restart"); t~is(hq(to)~makeArray~firstItem, "False", "after a start too"); call s1 "logon Administrator Lab-Admin-1"
t~has(ad("Invoke-Command HQPC { Get-NetFirewallProfile -Name Domain -PolicyStore ActiveStore }"), "Allow", "HQPC has not asked yet"); call ad "Remove-NetFirewallRule" .store "-DisplayName 'No remoting'"; t~is(ad("Get-NetFirewallRule" .store), "", "taken out")
call ad "Remove-GPLink Wall -Target 'DC=shop,DC=example'"; call s1 up; t~is(s1("Get-NetFirewallRule -PolicyStore RSOP"), "", "with the link all goes"); t~is(hq(to)~makeArray~firstItem, "False", "and its own rule counts again"); call s1 "Remove-NetFirewallRule -DisplayName Mine"; t~is(hq(to)~makeArray~firstItem, "True", "as at the beginning")
/* the match */
m = .Match~new(filespec("L", model) || "../matches/doesnotcount.match", root"/m"); t~is(m~judge, "5 of 6", "doesnotcount: broken"); t~is(m~do("SRV1: (Get-NetFirewallRule -DisplayName 'Remoting for the job').Enabled"), "True", "as the colleague says")
m~do("DC1: Set-NetFirewallProfile -PolicyStore 'shop.example\Firewall' -Name Domain -AllowLocalFirewallRules True"); t~is(m~judge, "4 of 6", "the easy way opens too much"); m~do("DC1: Set-NetFirewallProfile -PolicyStore 'shop.example\Firewall' -Name Domain -AllowLocalFirewallRules False")
m~do("DC1: New-NetFirewallRule -PolicyStore 'shop.example\Firewall' -DisplayName 'Remoting for the job' -Direction Inbound -Protocol TCP -LocalPort 5985 -RemoteAddress 10.0.10.50 -Action Allow"); t~is(m~judge, "6 of 6", "mended")
exit t~finish
::routine ad; use strict arg x; return .cageOf~do("DC1:" x)~strip("B", "0a"x)
::routine s1; use strict arg x; return .cageOf~do("SRV1:" x)~strip("B", "0a"x)
::routine hq; use strict arg x; return .cageOf~do("HQPC:" x)~strip("B", "0a"x)
::requires "Match.cls"
::requires "AdTest.cls"
