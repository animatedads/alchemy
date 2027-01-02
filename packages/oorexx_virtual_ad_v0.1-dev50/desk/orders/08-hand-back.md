# Order 8: the report for the next model

No version. One hour.

1. `sh desk/desk.sh state`, and look with `desk.sh receipt ID` that every version you sent has its PASS.
2. Write `desk/HANDBACK.md`, one page:
   - a table: order, version, checks before and after, PASS or not
   - what was left out, and why
   - each decision in which you did it in another way than the order says, with the reason
   - your own errors that cost more than half an hour, one line each
   - faults in packages of other lanes, and the number of the request that you sent
   - what you would do next
3. It goes to main with the next version. If there is none, begin one with `next`, put only this file in, and send it.
4. Report to Tom: result, limits, own errors, score, next. Architecture, coding and update are named.

## Found by order 1

- The parameter binder (PsShell, lane steel-cage-machines) takes more positional arguments than a cmdlet has and says nothing. Real PowerShell refuses. Not repaired: not this package's file.
- msqlshim 0.22-dev3: WHERE with AND on a missing table drops the connection (REQ-00017907).
- The first planted fault of order 1 could not show (no README line uses that parameter). Replaced by -ReplicationFrequencyInMinutes of set-adreplicationsitelink.
- The README was wrong in three places: the scripts example asked a PowerShell 7 machine about a 5.1 rule; the certificate example left out the sign-on, the template right and the policy; netlogon.log lies on the controller that answered.

## Found by order 3

- The order asked for the rights with `client~local~rules`. That fetches a ticket, and a wrong clock gets none: `/resync` would have been refused exactly when it is needed. Now the token of the logon is asked (`elevated`), and stored credentials keep it.
- The order let time go over port 88. Microsoft's page says UDP 123; so it does now, with SNTP packets.
- `klist purge -li`, the certificate stores and `sc` still ask with `rules`: with a wrong clock they refuse an administrator. In Windows they would not.
- `desk.sh submit` can say "not submitted" after 300 seconds although the branch arrived. Look first: `git ls-remote origin 'refs/heads/autobuild-submit/*virtual_ad*'`. A second submit would be a double.

## Found by order 4

- `&` and `|` of ooRexx ask both sides. `remembered` in AdClient fell over a person who has a key but no place in the list. No order asked for that; nobody could reach it before Protected Users.
- An NTLM logon at SQL Server was written as 4768 (Kerberos). It is 4776 now.
- The first test did not catch the read-only controller letting NTLM in, because head office answered for it. It needs a branch that knows the password.

## Found by order 5

- The pages are files on the disk of the virtual machine, not on the disk of the host as the order had it. So `..` can never leave the cage, and an administrator can mend `web.auth`.
- `desk.sh faults` said "caught" for a test that failed without any fault. It looks first now.
- `Set-ADGroup` was not modelled (it is since dev34). A check that used it proved nothing until a planted fault showed it.
- A new .cls file that uses a class of the LDAP package needs its own `::requires`; the server takes the error for a broken line.

## Order 2, done in another way (dev31)

- The SqlClient classes of this package are gone (399 lines); those of rexxmas-dotnet are used (rulings REQ-00018099 and REQ-00018101, seam REQ-00018109 and REQ-00018129, pin dev23). What is left here is the line and the login, 82 lines.
- All 101 lines of tests/test_sqlnet.rex came out the same, but for one: a date is written month first now.
- The hooks for libraries of another file (AdNetLibrary~teach) are gone with them: nothing else used them.

## Found by orders 6 and 7

- Order 6 and the match of order 7 are in one version (dev32): the match is the best test of it. The pins are dev33.
- A test that replaces a method of a class to make it fail must put the original back with `define`. `delete` takes both away.
- `Invoke-WebRequest` shows only the status. In Windows the record of the error also holds the text of the page; that is not modelled.

## The pins (order 7), and a hole

- All pins are new: mssqlshim dev16, machines dev54, dotnet dev24, msqlshim v0.22-dev5, steel_cage dev8. asm_machine stays at dev76: dotnet dev24 is tested with that one. `nosqlserver_v0.94-dev13` stays.
- **A hole of this package, from v0.1-dev25 to dev32:** `USE master; SELECT * FROM Payroll.dbo.Pay` was not checked against the rights. The check looked for the table in the database of the line. Mended in dev33 at `selectIn`. Found because lane mssql-front warned of another hole of the same kind.
- Before a new mssqlshim is pinned: `desk.sh test sqlrights`. Add each new statement to its list.
- `desk.sh next` changed "since v0.1-dev31" too. It leaves since, until and before alone now.
