# Order 4: the group Protected Users (dev30)

**Why:** it is the strongest protection for administrators, and it breaks things. People put the administrators in it and then something stops. An experiment in a cage shows beforehand what stops.

**Kit:** `src/AdDomain.cls` (`found`, `sealTicket`, `ancestors`), `src/AdController.cls` (`answered`, verb `AS`; `shown`; `branchLogon`), `src/AdClient.cls` (`passThrough`, `logon`, `purge`, `remembered`), `src/AdSql.cls` (`admit`), `tests/test_deleg.rex`, `tests/test_sql.rex`.
Read first: Microsoft Learn, "Protected Users Security Group". If it contradicts a rule below, the page is right; say so in the report.

## The rules, and where each one goes

1. **The group exists.** `found`: a global group `Protected Users`, RID 525, in CN=Users, made like "Domain Admins" in the list with 512, 513. In a child domain too. A test that counts groups or objects may now be wrong by one: correct the number, and only if the difference is exactly this group.
2. **Who is in it:** a new method `protects(id)` in AdDomain: the group is among `self~ancestors(id)`. Also through another group. Write it once and use it everywhere.
3. **No NTLM.** The controller cannot see today whether a logon is NTLM: both use the verb `AS`. So `passThrough` in AdClient sends one more word at the end of the line: `NTLM`. In `answered`, verb AS: take it off after `computer` (`parse var rest hexName when proof computer how .`). After the password was found right: if `how = "NTLM"` and the person is protected, answer `END NO 52f`.
   `branchLogon` (read-only controller) gets the same line and passes it on: test it with `tests/test_branch.rex`.
   In `AdSql.cls`, `admit`: 52f goes to the words `NO-DC SKEW TRUST`, so the answer is "The login is from an untrusted domain".
4. **Nobody passes such a login on.** `shown` in AdController answers `SENSITIVE` for `notdelegated`. The same for a protected person.
5. **The ticket lives four hours.** `sealTicket`: 36000 becomes 14400 for a protected person. The third word of a ticket is its end: find with grep who looks at it (`accept`, `acceptHere`).
6. **After four hours: sign on again.** `purge` in AdClient makes a new ticket from the stored key without a word. For a protected person it must not. The client knows it by the ticket: end minus beginning is 14400. Then `purge` leaves a session with no ticket. What the person sees then is what somebody with a cached logon sees.
7. **No logon without a controller.** `logon` in AdClient: such an account does not go into `recent`. So `remembered` says no, and the logon without a controller fails.

## Try this first (`desk.sh try adsql FILE`)

    DC1: Add-ADGroupMember 'Protected Users' ann
    HQPC: logon ann Winter-2026x
    HQPC: sqlcmd -S SQL1 -d Payroll -Q "SELECT COUNT(*) FROM Pay"
    HQPC: sqlcmd -S 10.0.10.80 -d Payroll -Q "SELECT COUNT(*) FROM Pay"

The third line works (Kerberos). The fourth fails (an address has no service name, so it is NTLM).

## Test: tests/test_protect.rex, model adsql.cage

- the four lines above; before the group, line four works
- through a nested group too
- delegation: `Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount (Get-ADComputer SRV1)`; the job of ann on SRV1 works before, and is ANONYMOUS LOGON after (set up SRV1 as in the first lines of test_deleg.rex; `klist purge -li 0x3e7`)
- unconstrained too
- `DC1: wait 3h`: works still. `DC1: wait 2h` more: no ticket; a new logon helps. Somebody who is not in the group works on
- all controllers off: ann cannot sign on at HQPC, ben can (let him sign on there once before)
- she is taken out of the group: NTLM works again at once, because the controller asks its directory and not the ticket

## Match: matches/armour.match

"Security put the administrators in Protected Users last night. Since then the backup job stops." The job runs as `SHOP\svc_backup`, somebody put this account in as well, and it reads SQL1 by the address 10.0.10.80. Musts: Administrator is in the group; svc_backup is not (services do not belong there); the job reads the database; the job uses the name SQL1 is not asked for. Look at `matches/oldname.match` for the form.

## Planted faults, five

1. nested groups do not count
2. the word NTLM is not sent
3. `shown` does not ask
4. the ticket lives ten hours
5. the account goes into `recent`

## Finished when

Section "### Protected Users" in the README. In the section "Passing a login on" take "the group Protected Users" out of "Not modelled". Article `desk/articles/ad.protected.txt`; in `ad.delegation` the same words go. Not modelled, write it: DES and RC4, Authentication Policy Silos. PASS and sphere.

ben has no account in the model. The test makes him first: `DC1: New-ADUser ben -Path 'CN=Users,DC=shop,DC=example' -AccountPassword (ConvertTo-SecureString Winter-2026x -AsPlainText -Force) -Enabled $true`
