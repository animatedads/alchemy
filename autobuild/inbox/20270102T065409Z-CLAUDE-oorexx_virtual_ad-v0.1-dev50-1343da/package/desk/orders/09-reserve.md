# Reserve: only when orders 1 to 7 have their PASS

## R1: signed scripts really decide (small, IF the lane answers)

Request REQ-00017457 asked the lane `steel-cage-machines` for two doors in `PsShell.cls`: who judges a signed script under AllSigned, and a drive `Cert:` of a module. Read with `project.request.get` whether there is an answer, and look in the newest machines package for `signatures` in `WinPC` and `driveCmd` in `PsShell`. If both are there: move the pin, and use them in `src/AdCerts.cls`. If not: nothing to do.

## R2: event 4624 at the member (middle)

A logon at a PC writes 4624 at the PC in Windows. Here only controllers have a log. `src/AdEvents.cls` is written for a domain. Look whether an instance without a domain is possible in under 150 lines: `Get-WinEvent` at HQPC, events 4624 (logon, type 2 or 3) and 4625. If more is needed, leave it.

## R3: group managed service accounts, a study and no code (middle)

`New-ADServiceAccount` needs a new kind of account that is a person and a computer in one. Write no code. Write `desk/orders/10-gmsa.md`:
- `grep -n '"USER COMPUTER\|USER COMPUTER GROUP\|= "COMPUTER"\|= "USER"' src/*.cls`: each place, and what a third kind means there
- which cmdlets with which parameters: `Add-KdsRootKey`, `New-ADServiceAccount`, `Set-ADServiceAccount`, `Get-ADServiceAccount`, `Install-ADServiceAccount`, `Test-ADServiceAccount` (Microsoft Learn)
- how `sc.exe config MSSQLSERVER obj= SHOP\gSql$` would find the password
- a match: the service does not start on SQL1, because only WEB1 may read the password
An order of this quality is a good result. A larger model builds it.
