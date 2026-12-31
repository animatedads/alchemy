/* test_desk.rex MODEL FOLDER - a helpdesk with rights over one OU: dsacls,
   what whatif says, and the match "The helpdesk".
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("desk"); c = .SteelCage~fromFile(model, root); base = "DC=shop,DC=example"; ou = '"OU=Finance,'base'"'; new = "-Reset -NewPassword (ConvertTo-SecureString 'Given-2027a' -AsPlainText -Force)"; no = "Insufficient access"
c~do("DC1: New-ADGroup Helpdesk Global; Add-ADGroupMember Helpdesk tom; Enable-ADAccount tom"); t~has(c~do("DC1: dsacls" ou), "SHOP\Domain Admins       FULL CONTROL", "an access list")
g = 'dsacls' ou '/I:S /G "SHOP\Helpdesk:CA;Reset Password;user" "SHOP\Helpdesk:WP;lockoutTime;user"'
w = c~do("DC1: whatif" g); t~has(w, "RIGHTS   Helpdesk can now reset the password of: ann, priya", "whatif: over whom"); t~has(w, "can now unlock: ann, priya", "and unlock"); t~is(w~pos("!!"), 0, "no alarm")
c~do("HQPC: logon tom Winter-2026x"); t~has(c~do("HQPC: Set-ADAccountPassword priya" new), no, "nothing was granted yet"); t~has(c~do("DC1:" g), "completed successfully", "granted")
t~is(c~do("HQPC: Set-ADAccountPassword priya" new), "", "tom resets priya's password"); t~has(c~do("BRPC: logon priya Given-2027a"), "Signed in", "it is good, in the branch too"); t~is(c~do("HQPC: Unlock-ADAccount ann"), "", "he unlocks")
t~has(c~do("HQPC: Set-ADUser priya -ChangePasswordAtLogon $true"), no, "but this needs pwdLastSet"); t~has(c~do("HQPC: Disable-ADAccount priya"), no, "and this userAccountControl"); t~has(c~do("HQPC: Remove-ADUser priya -Confirm:$false"), no, "he deletes nobody"); t~has(c~do("HQPC: New-ADUser x"), no, "makes nobody"); t~has(c~do("HQPC: Move-ADObject 'CN=priya,OU=Finance,"base"' 'OU=Leavers,"base"'"), no, "moves nobody")
t~has(c~do("HQPC: Set-ADAccountPassword Administrator" new), no, "and leaves the administrator alone"); t~has(c~do("HQPC: dsacls" ou '/I:S /G "tom:GA"'), no, "he grants himself nothing"); t~has(c~do("HQPC: Add-ADGroupMember 'Domain Admins' tom"), no, "nor joins them")
t~has(c~do("HQPC: Rename-ADObject 'CN=priya,OU=Finance,"base"' -NewName Pia"), no, "he renames nobody"); t~has(c~do('HQPC: dsacls "CN=priya,OU=Finance,'base'" /G "tom:GA"'), no, "a right to reset is no right to grant")
/* accounts in one OU */
c~do('DC1: dsacls "OU=Leavers,'base'" /I:T /G "Helpdesk:CCDC;user"'); c~do('DC1: dsacls "OU=Leavers,'base'" /I:S /G "Helpdesk:GA;;user"')
t~is(c~do("HQPC: New-ADUser eva -Path 'OU=Leavers,"base"' -AccountPassword (ConvertTo-SecureString 'Given-2027a' -AsPlainText -Force) -Enabled $true; (Get-ADUser eva).Enabled"), "True", "he makes an account there"); t~has(c~do("HQPC: New-ADUser eve -Path 'OU=Finance,"base"'"), no, "and only there"); t~is(c~do("HQPC: Remove-ADUser eva -Confirm:$false"), "", "and removes it")
/* messages */
t~has(c~do("DC1: dsacls" ou '/G "nobody:GA"'), "No Sid Found for nobody", "an unknown account"); t~has(c~do("DC1: dsacls" ou '/G "tom:WP;nonsense"'), "No GUID Found for nonsense", "an unknown attribute"); t~has(c~do("DC1: dsacls" ou '/G "tom:XX"'), "Invalid permissions", "an unknown permission"); t~has(c~do('DC1: dsacls "OU=None,'base'"'), "could not be found", "an unknown object"); t~has(c~do("DC1: dsacls" ou "/I:P"), "not modelled", "what is not here says so")
t~has(c~do('DC1: whatif dsacls "DC=shop,DC=example" /I:T /G "Helpdesk:GA"'), "!! POWER    Helpdesk can now do anything with the whole domain", "whatif: too much"); w = c~do('DC1: whatif dsacls "CN=AdminSDHolder,CN=System,'base'" /G "Helpdesk:CA;Reset Password"'); t~has(w, "!! POWER    Helpdesk can now reset the password of Administrator, a Domain Admin", "whatif: by way of AdminSDHolder")
w = c~do("DC1: whatif Add-ADGroupMember 'Domain Admins' ann"); t~has(w, "RIGHTS   Helpdesk can no longer reset the password of: ann", "whatif: she goes out of reach"); t~has(w, "!! POWER", "and gains power"); t~has(c~do("DC1: dsacls" ou '/R Helpdesk'), "completed successfully", "taken back"); t~has(c~do("HQPC: Set-ADAccountPassword priya" new), no, "tom may no more")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/helpdesk.match", root"/m"); was = m~judge; t~is(was~word(1) < was~word(3), 1, "helpdesk: broken" was)
m~do('DC1: dsacls "CN=priya,OU=Finance,'base'" /P:N'); now = m~judge; t~is(now~word(1) > was~word(1) & now~word(1) < was~word(3), 1, "helpdesk: priya opened, and the colleague's right still there" now)
m~do('DC1: dsacls "CN=AdminSDHolder,CN=System,'base'" /R Helpdesk'); t~is(m~judge, was~word(3) "of" was~word(3), "helpdesk: mended, once the hour has passed")
do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300)~strip; end
exit t~finish
::requires "Match.cls"
::requires "AdTest.cls"
