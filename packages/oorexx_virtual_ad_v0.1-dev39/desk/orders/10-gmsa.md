# Order 10: group managed service accounts

A study by Claude (Opus 5.6), 1 January 2027. Architecture: Tom Dyer. No code yet. One version, about 300 lines and one day.

What it gives the user: `Set-ADServiceAccount` and friends stop answering "not modelled", and the fault that everybody meets once can be tried: the service does not start, because its machine may not read the password.

## The decision that makes it small

Do not make a third kind of account. Store it as kind COMPUTER with the fact `managed TRUE`. I went through all 35 places in `src` that ask for the kind:

| What the place does | With COMPUTER and `managed` |
|---|---|
| name ends in `$`, 15 letters before it | right as it is |
| primary group Domain Computers (515) | right as it is |
| enabled without a password given | right as it is |
| no password settings object, no expiry, no lockout notes of a person | right as it is |
| may be a member, hold SPNs, be delegated to | right as it is |
| `AdSchema` object classes | add `msDS-GroupManagedServiceAccount` after `computer` |
| `AdDomain` `ownName` (a computer may give itself names of its host) | refuse when `managed` |
| `AdLab` lines 411 and 459 ("the computer loses its trust") | other words when `managed` |
| `AdEvents` 4741 to 4743 | right: Windows writes the computer events too (check this) |
| `Get-ADComputer` | must not show them |
| `protects`, `keeps` (read-only controllers) | right as it is |

To be checked before the first line: `grep -n 'ofKind("COMPUTER")' src/*.cls`. Each of them would now see the new accounts.

## The password

- Fact `key` on the account, as for everybody. Made by the controller from random bytes, never shown.
- New fact `mayread:ID` for each principal of `PrincipalsAllowedToRetrieveManagedPassword`, as `allow:ID` of a read-only controller. It must go through `.AdSchema~outside` and replication in the same way.
- It changes after `ManagedPasswordIntervalInDays` (30 if nothing is given; fixed when the account is made). Count it from the lab's clock when somebody asks. Write no timer.
- The one before stays good for a few minutes: keep `keyHistory`.
- New question at port 88: `GMSA ticket name`. The machine proves itself with its own ticket (`machineTicket`), and the controller looks in `tokenGroups` of the machine. So a new group counts after the machine has a new ticket: in Windows that is a restart or `klist -li 0x3e7 purge`. This is the best part of the match.
- The read-only controller passes the question on.

## The key of the service

- `Add-KdsRootKey -EffectiveImmediately` still means ten hours from now. `-EffectiveTime ((Get-Date).AddHours(-10))` is the way for a lab.
- Before that, `New-ADServiceAccount` says: Key does not exist.
- Store it as one fact at the domain: the time from which it counts. `Get-KdsRootKey` shows it.

## Cmdlets

| Cmdlet | Parameters to build | Say "not modelled" |
|---|---|---|
| Add-KdsRootKey | EffectiveTime, EffectiveImmediately | LocalTestOnly |
| New-ADServiceAccount | Name, DNSHostName (must be given), PrincipalsAllowedToRetrieveManagedPassword, ServicePrincipalNames, ManagedPasswordIntervalInDays, SamAccountName, Description, Enabled, Path, PassThru | RestrictToSingleComputer, RestrictToOutboundAuthenticationOnly, CreateDelegatedServiceAccount |
| Get-ADServiceAccount | Identity, Filter, Properties | the rest |
| Set-ADServiceAccount | PrincipalsAllowedToRetrieveManagedPassword, ServicePrincipalNames, Description, Enabled | the rest |
| Install-, Uninstall-, Test-ADServiceAccount | Identity; they work at the machine on which they are typed | AccountPassword |
| Remove-ADServiceAccount | Identity, Confirm | |

`Test-ADServiceAccount` answers True or False, with a warning that says why. Look up the words first.

## The service

`AdScTool` in `src/AdSql.cls` has `runAs(who, password)`. When `who` ends in `$` and no password came: ask the controller for it with `GMSA`. Do it again at each start, not at `sc config`. If it is refused, the service does not start, and the log says 1069: The service did not start due to a logon failure. The pool of the web server (`appcmd`, `src/AdWeb.cls`) uses the same helper.

## The match

"The password that nobody knows". SQL1 runs as `SHOP\gSql$`. After new year's maintenance it does not start. Three causes, one at a time:
1. SQL1 is not in the group that may read the password.
2. SQL1 was put in, but its ticket is of before.
3. The SPN still stands at the old account (that is `holdersOf`, built since the match of the SPNs).
Nobody may solve it by giving the service a person's account: a `must` line looks at `sc qc`.

## Tests, at least

- Each of the three causes, and the cure for each.
- The domain administrator asks for the password and is not in the list: refused.
- A machine in the list by way of a distribution group: refused (see dev34).
- After 31 days on the lab's clock the service still starts, and the old password no longer works.
- `Get-ADComputer -Filter *` does not show the account; `whatif` does not change the key.

Sources: Microsoft Learn, "Manage group Managed Service Accounts", "Create the Key Distribution Service (KDS) root key", "New-ADServiceAccount". The rest is from general knowledge and is marked where it must be checked.

## Done in dev36, and where it differs

- The list of machines is one attribute, msDS-GroupMSAMembership, as in Windows, and not one fact for each machine.
- The password is worked out from the key of the domain, the account and the number of intervals. So two controllers need not ask each other.
- `Get-ADComputer` shows the accounts: by their class they are computers. The study had it the other way, without a source.
- No grace for the password before the last. The service fetches the new one before it looks at a visitor.
- `Get-Date` is not modelled in the PowerShell of the machines lane, so `-EffectiveTime` takes a written time.
- The match has two causes at once, the group and the names of the service.
