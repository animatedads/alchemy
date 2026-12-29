/* test_secret.rex MODEL FOLDER - people change their passwords at a PC, the
   policies for some of them, and the match "The strict policy".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("secret"); c = .SteelCage~fromFile(model, root); base = "DC=shop,DC=example"; no = "Unable to update the password"; p = "New-ADFineGrainedPasswordPolicy"
t~has(c~do("DC1: (Get-ADDefaultDomainPasswordPolicy).PasswordHistoryCount"), "24", "the domain's rules are shown"); t~has(c~do("HQPC: passwd priya Winter-2026x Summer-2027y"), no, "a new password must stand a day")
c~do("DC1: wait 2d"); t~has(c~do("HQPC: passwd priya wrong Summer-2027y"), "incorrect", "the old one is wrong"); t~has(c~do("HQPC: logon priya Winter-2026x"), "Signed in", "signed in")
t~has(c~do("HQPC: passwd priya Winter-2026x Summer-2027y"), "has been changed", "changed"); t~has(c~do("BRPC: logon priya Summer-2027y"), "by DC2", "the branch hears of it by the PDC emulator"); t~is(c~digest~pos("Summer-2027y"), 0, "no password in what is held")
c~do("HQPC: logoff");
/* must be changed; the branch does not know it yet */
c~do("DC2: replicate"); c~do("DC1: Set-ADAccountPassword ann -Reset -NewPassword (ConvertTo-SecureString 'Given-2027a' -AsPlainText -Force); Set-ADUser ann -ChangePasswordAtLogon $true")
t~has(c~do("BRPC: logon ann Given-2027a"), "must be changed", "the PDC emulator knows, and the branch is told"); t~has(c~do("BRPC: passwd ann Given-2027a My-Own-2027b"), "has been changed", "and changes it at the PDC emulator")
t~has(c~do("BRPC: logon ann My-Own-2027b"), "Signed in as ann by DC2", "at once good in the branch"); t~has(c~do("HQPC: logon ann My-Own-2027b"), "by DC1", "and at head office")
/* in PowerShell: with the old one, and without rights */
c~do("DC1: wait 2d"); own = "Set-ADAccountPassword ann -OldPassword (ConvertTo-SecureString 'OLD' -AsPlainText -Force) -NewPassword (ConvertTo-SecureString 'NEW' -AsPlainText -Force)"
c~do("HQPC: logon ann My-Own-2027b"); t~has(c~do("HQPC:" own~changeStr("OLD", "My-Own-2027b")~changeStr("NEW", "Given-2027a")), "history requirement", "an earlier one is refused"); t~is(c~do("HQPC:" own~changeStr("OLD", "My-Own-2027b")~changeStr("NEW", "Next-2027c")), "", "changed by the cmdlet")
t~has(c~do("HQPC: logon ann Next-2027c"), "Signed in", "it holds"); t~has(c~do("HQPC: Set-ADAccountPassword priya -Reset -NewPassword (ConvertTo-SecureString 'Next-2027c' -AsPlainText -Force)"), "Insufficient access", "but she resets nobody"); t~has(c~do("DC1:" own~changeStr("OLD", "nonsense")~changeStr("NEW", "Next-2027d")), "not correct", "a wrong old one")
/* policies for some */
t~has(c~do("DC1:" p "Strict 10 -MinPasswordLength 14 -MaxPasswordAge 30.00:00:00 -PassThru"), "Precedence                  : 10", "a policy"); t~has(c~do("DC1:" p "Bad 0"), "acceptable range", "precedence 0"); t~has(c~do("DC1:" p "Bad 5 -ReversibleEncryptionEnabled $true"), "not modelled", "what is not here says so"); t~has(c~do("DC1:" p "Strict 11"), "already in use", "the name twice")
w = c~do("DC1: whatif Add-ADFineGrainedPasswordPolicySubject Strict GG-Finance"); t~has(w, "PASSRULE priya now has Strict (was: the domain's own rules)", "whatif: for whom"); t~is(w~pos("!!"), 0, "and no alarm")
t~has(c~do("DC1: whatif Add-ADFineGrainedPasswordPolicySubject Strict DL-Payroll"), "!! PASSRULE Strict holds for nobody", "whatif: a group that does not count"); t~has(c~do("DC1: Add-ADFineGrainedPasswordPolicySubject Strict 'OU=Finance,"base"'"), "only a user or a group", "not an OU")
t~is(c~do("DC1: Add-ADFineGrainedPasswordPolicySubject Strict GG-Finance"), "", "linked"); t~is(c~do("DC1: (Get-ADUserResultantPasswordPolicy priya).Name"), "Strict", "it is hers"); t~is(c~do("DC1: Get-ADUserResultantPasswordPolicy tom"), "", "and not tom's"); t~is(c~do("DC1: (Get-ADFineGrainedPasswordPolicySubject Strict).Name"), "GG-Finance", "its subject")
c~do("DC1: wait 2d"); t~has(c~do("HQPC: passwd priya Summer-2027y Autumn-2027z"), no, "twelve characters are too few now"); t~has(c~do("HQPC: passwd priya Summer-2027y Long-Autumn-2027z"), "has been changed", "seventeen are enough")
t~has(c~do("DC1: Set-ADFineGrainedPasswordPolicy Strict -MinPasswordAge 40.00:00:00"), "acceptable range", "ages that do not fit"); t~is(c~do("DC1: Set-ADFineGrainedPasswordPolicy Strict -MinPasswordLength 16 -Precedence 7; (Get-ADFineGrainedPasswordPolicy -Filter 'Name -eq ""Strict""').MinPasswordLength"), "16", "changed")
t~has(c~do("DC1: whatif Remove-ADFineGrainedPasswordPolicy Strict -Confirm:$false"), "now has the domain's own rules (was: Strict)", "whatif: without it"); c~do("DC1: Remove-ADFineGrainedPasswordPolicySubject Strict GG-Finance -Confirm:$false"); t~is(c~do("DC1: (Get-ADUserResultantPasswordPolicy priya).Name"), "", "taken off")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/strict.match", root"/m"); was = m~judge; t~is(was, "4 of 6", "strict: broken")
m~do("DC1: Add-ADFineGrainedPasswordPolicySubject Strict GG-Finance"); m~do("DC2: replicate"); t~is(m~judge, "4 of 6", "strict: linked rightly, and Relaxed still wins"); m~do("DC1: Set-ADFineGrainedPasswordPolicy Relaxed -Precedence 50"); t~is(m~judge, "5 of 6", "strict: good at head office"); m~do("DC2: replicate"); t~is(m~judge, "6 of 6", "strict: and at the branch")
do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
::requires "Match.cls"
::requires "AdTest.cls"
