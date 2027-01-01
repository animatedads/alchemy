/* test_hygiene.rex MODEL FOLDER - who is still here? The last logon as the
   directory keeps it, accounts that end, old passwords, and filters on dates.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg model root .
t = .AdTest~new("hygiene"); call SysMkDir root; call SysMkDir root"/b"; c = .SteelCage~fromFile(model, root); .local~cageOf = c; boss = "logon Administrator Lab-Admin-1"; nl = "0a"x; none = ""
/* the last logon: up to 14 days behind, on purpose */
t~is(ad("$null -eq (Get-ADUser ann -Properties LastLogonDate).LastLogonDate"), "True", "never seen"); c~do("HQPC: logon ann Wrong-1x"); t~is(ad("$null -eq (Get-ADUser ann -Properties LastLogonDate).LastLogonDate"), "True", "a wrong password is no logon")
c~do("HQPC: logon ann Winter-2026x"); t~is(seen("ann"), "12/28/2026 09:00:00", "the first time"); c~do("DC1: wait 13d"); c~do("HQPC: logon ann Winter-2026x"); t~is(seen("ann"), "12/28/2026 09:00:00", "13 days later the old date still stands")
c~do("DC1: wait 2d"); c~do("HQPC: logon ann Winter-2026x"); t~is(seen("ann"), "01/12/2027 09:00:00", "after 14 days it moves"); c~do("DC2: replicate"); t~is(c~do("DC2: ""$((Get-ADUser ann -Properties LastLogonDate).LastLogonDate)"""), "01/12/2027 09:00:00", "and travels to the other controller")
/* who is inactive: without a time, for 15 days */
t~has(names("-AccountInactive -UsersOnly"), "priya", "never seen is inactive"); t~is(names("-AccountInactive -UsersOnly")~pos("ann"), 0, "ann is not"); c~do("DC1: wait 11d"); c~do("HQPC: logon ann Winter-2026x")
t~has(names("-AccountInactive -TimeSpan 10.00:00:00 -UsersOnly"), "ann", "the trap: here today, and inactive for 10 days"); t~is(names("-AccountInactive -TimeSpan 20.00:00:00 -UsersOnly")~pos("ann"), 0, "a span above 14 days does not fall into it")
t~is((names("-AccountInactive -DateTime '01/13/2027' -UsersOnly")~pos("ann") > 0) (names("-AccountInactive -DateTime '01/12/2027' -UsersOnly")~pos("ann") > 0), "1 0", "the same by a date"); t~has(ad("Search-ADAccount -AccountInactive -DateTime '13/01/2027'"), "not recognized as a valid DateTime", "day first")
t~has(ad("Search-ADAccount -AccountInactive -AccountExpired"), "Parameter set", "one question at a time"); t~has(ad("Search-ADAccount -AccountInactive -TimeSpan 20 -DateTime '01/01/2027'"), "Parameter set", "one time at a time")
/* accounts that end: it is the 23rd of January */
t~is(ad("$null -eq (Get-ADUser ann -Properties AccountExpirationDate).AccountExpirationDate"), "True", "ann does not end"); t~is(names("-AccountExpired") names("-AccountExpiring"), " ", "nobody ends"); ad2 = ad("Set-ADUser priya -AccountExpirationDate '01/30/2027'"); t~is(ends("priya"), "01/30/2027 00:00:00", "an end")
t~is(names("-AccountExpiring"), "priya", "within ten days"); t~is(names("-AccountExpiring -TimeSpan 3.00:00:00"), "", "not within three"); t~is(names("-AccountExpired"), "", "not yet"); c~do("DC1: wait 8d"); t~is(names("-AccountExpired") "/" names("-AccountExpiring"), "priya / ", "now she has ended"); t~has(c~do("HQPC: logon priya Winter-2026x"), "account has expired", "and cannot sign on")
t~is(ad("Set-ADAccountExpiration priya -TimeSpan 20.00:00:00; (Get-ADUser priya -Properties AccountExpirationDate).AccountExpirationDate -gt (Get-Date).AddDays(19)"), "True", "twenty days more"); t~has(c~do("HQPC: logon priya Winter-2026x"), "Signed in", "she can"); t~is(ad("Clear-ADAccountExpiration priya; $null -eq (Get-ADUser priya -Properties AccountExpirationDate).AccountExpirationDate"), "True", "no end any more"); t~is(names("-AccountExpired"), "", "and nobody takes that for an end long ago"); t~is(ad("Set-ADUser ann -AccountExpirationDate (Get-Date).AddDays(3); Set-ADUser ann -AccountExpirationDate $null; $null -eq (Get-ADUser ann -Properties AccountExpirationDate).AccountExpirationDate"), "True", "nor for ann")
/* old passwords: 42 days */
t~is(names("-PasswordExpired")~pos("ann"), 0, "34 days old"); c~do("DC1: wait 9d"); t~has(names("-PasswordExpired"), "ann", "43 days old"); t~has(c~do("HQPC: logon ann Winter-2026x"), "has expired", "and it does not open any more"); t~is(ad("(Get-ADUser Administrator -Properties PasswordExpired).PasswordExpired"), "False", "his never does")
call ad "Set-ADAccountPassword ann -Reset -NewPassword (ConvertTo-SecureString Fjord-2027-n -AsPlainText -Force)"; t~is(names("-PasswordExpired")~pos("ann"), 0, "a new one")
/* filters on dates */
t~is(find("PasswordLastSet -gt '02/01/2027'"), "ann", "who has a young password"); t~is(find("PasswordLastSet -lt '02/01/2027'")~pos("ann") (find("PasswordLastSet -lt '02/01/2027'")~pos("priya") > 0), "0 1", "and who an old one"); t~is(ad("$d = (Get-Date).AddDays(-1); (Get-ADUser -Filter { PasswordLastSet -ge $d }).Name"), "ann", "a script block with a variable")
call ad "New-ADUser newt"; t~is(find("whenCreated -ge '02/01/2027'"), "newt", "who is new"); t~is(find("Created -lt '02/01/2027'")~pos("newt"), 0, "the others are not"); t~is(find("whenChanged -ge '02/09/2027'")~pos("priya"), 0, "priya was not touched today")
t~is(find("LastLogonDate -ge '01/20/2027'"), "Administrator priya", "seen since the 20th; the administrator sits at DC1"); t~is(find("AccountExpirationDate -lt '01/01/2030'"), "", "nobody ends"); call ad "Set-ADAccountExpiration newt '03/01/2027'"; t~is(find("AccountExpirationDate -lt '01/01/2030'"), "newt", "whoever never ends is not in it"); t~is(find("pwdLastSet -eq 0"), "newt", "the number as it is"); t~has(ad("Get-ADUser -Filter ""PasswordLastSet -like '2027*'"""), "not modelled", "a date has no stars")
t~is(ad("$w = Get-ADUser ann; whatif Get-ADUser ann")~pos("lastLogon"), 0, "a rehearsal says nothing of logons")
/* a branch with a read-only controller: it tells head office who was there */
c = .SteelCage~fromFile(model~changeStr("ad.cage", "adbranch.cage"), root"/b"); .local~cageOf = c; c~do("DC1: Add-ADGroupMember 'Allowed RODC Password Replication Group' ann,(Get-ADComputer BRPC)"); c~do("BRDC: replicate"); c~do("BRPC: logon ann Winter-2026x"); c~do("DC1: wait 15d"); c~do("BRPC: logon ann Winter-2026x"); t~is(seen("ann"), "01/12/2027 09:00:00", "seen in the branch, written at head office")
c~do("cut DC1"); c~do("BRDC: wait 15d"); t~has(c~do("BRPC: logon ann Winter-2026x"), "Signed in as ann by BRDC", "the line is cut"); c~do("mend DC1"); t~is(seen("ann"), "01/12/2027 09:00:00", "nobody heard of it"); c~do("BRPC: logon ann Winter-2026x"); t~is(seen("ann"), "01/27/2027 09:00:00", "the next logon tells it")
/* the match "The spring clean" */
m = .Match~new(filespec("L", model) || "../matches/springclean.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "springclean: broken" was); t~has(m~do("HQPC: logon ann Winter-2026x"), "disabled", "ann stands outside"); m~do("HQPC: logon Administrator Lab-Admin-1")
m~do("DC1: Enable-ADAccount ann; Enable-ADAccount priya"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "lou is still open" was); m~do("DC1: Search-ADAccount -AccountInactive -TimeSpan 30.00:00:00 -UsersOnly | Where-Object { $_.Enabled } | Disable-ADAccount"); was = m~judge; t~is(was~word(1), was~word(3), "springclean: mended" was); if was~word(1) <> was~word(3) then do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
::routine ad; use strict arg x; return .cageOf~do("DC1:" x)
::routine seen; use strict arg n; return ad("""$((Get-ADUser" n "-Properties LastLogonDate).LastLogonDate)""")
::routine ends; use strict arg n; return ad("""$((Get-ADUser" n "-Properties AccountExpirationDate).AccountExpirationDate)""")
::routine names; use strict arg q; return ad("Search-ADAccount" q "| Sort-Object Name | ForEach-Object Name")~translate(" ", "0a"x)~strip
::routine find; use strict arg f; return ad("Get-ADUser -Filter """f""" | Sort-Object Name | ForEach-Object Name")~translate(" ", "0a"x)~strip
::requires "Match.cls"
::requires "AdTest.cls"
