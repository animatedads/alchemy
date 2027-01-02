# Hand-back: orders 1 to 8

Architecture: Tom Dyer. Code: order 1 Claude (Sonnet 5.6), orders 2 to 8 Claude (Opus 5.6). Written by Claude (Opus 5.6), 1 January 2027.

| Order | What | Version | Checks in the full run | Autobuild |
|---|---|---|---|---|
| 1 | the README is played | dev27 | 1802 | PASS |
| 3 | time: w32tm, SNTP | dev28 | 1891 | PASS |
| 4 | Protected Users | dev29 | 1945 | PASS |
| 5 | web server with Kerberos | dev30 | 2031 | PASS |
| 2 | SqlClient from rexxmas-dotnet | dev31 | 2034 | PASS |
| 6, and the match of 7 | the web page asks the database | dev32 | 2075 | PASS |
| 7 | new pins, and a hole mended | dev33 | 2138 | PASS |
| 8 | this page, and Set-ADGroup | dev34 | 2184 | PASS |
| R2, R3 | the log of a machine; the study of managed accounts | dev35 | 2209 | PASS |
| 10 | group managed service accounts | dev36 | 2274 | PASS |
| after the orders | the collector fetches the logs of machines; a match about a group | dev37 | 2306 | PASS |
| after the orders | signing off (4634, 4647, 4672); a short suite for Autobuild | dev38 | 2314 (short suite 766) | PASS |
| after the orders | managed accounts in a branch whose line is cut | dev39 | 2329 | PASS |
| after the orders | Get-Date and the two doors of the machines lane; the end of a visit at SQL Server and web server | dev40 | 2345 | PASS |
| after the orders | dates are dates; the match "Two places at once" | dev41 | 2354 | PASS |
| after the orders | last logon, accounts that end, old passwords, filters on dates | dev42 | 2414 | PASS |
| after the orders | each controller's own lastLogon; the 14 days as a setting; new pins | dev43 | 2478 | PASS |
| after the orders | net user, net group, net accounts; four more cmdlets; the match "The old script" | dev44 | 2609 | PASS |
| after the orders | dsquery, dsget, dsmod, dsadd, dsrm, dsmove; new pins; programs find themselves on Windows | dev45 | 2712 | PASS |
| after the orders | ldifde, csvde; pipes between the old programs; the match "The file was no backup" | dev46 | 2790 | PASS |
| after the orders | accounts of a machine itself; Windows LAPS; the match "One key for every door" | dev47 | 2909 | PASS |
| after the orders | rights of the SQL Server: short names, TOP, MERGE, OUTPUT INTO, views; the bin and the LAPS schema for the whole forest; the history of LAPS | dev48 | 2980 | PASS |
| after the orders | small rights: creation, service names, deleted objects, local groups, deny at the web server; check_clash.rex | dev49 | 3074 | FAIL: check_clash.rex knew our files by the name of the folder; never on main |
| after the orders | the same work with that check mended; the desk tests in a folder with a neutral name | dev50 | 3074 | PASS |
| after the orders | the machine asks who may change it (mayChange); firewalls at controllers and PCs; the match "Only the ports we need" | dev51 | 3137 | PASS |
| after the orders | firewall rules by group policy; the stores ActiveStore and RSOP; the match "The rule that does not count" | dev52 | see its release | see its receipt |

Every version from dev27 to dev52 had its planted faults, 189 in all. Each was caught before it was sent.

## Done in another way than ordered

- Order 2 first looked like our own work twice. Clarify ruled: use the classes of rexxmas-dotnet. 399 lines became 82.
- Order 3: time goes over UDP 123, not port 88, as Microsoft's page says. The right to set the clock comes from the token of the logon, because a wrong clock gets no ticket.
- Order 5: the pages are on the disk of the virtual machine, so `..` cannot leave the cage.
- Order 7 was split: the match went with order 6, as the best test of it.

## Left out

- asm_machine stays at dev76: dotnet dev33 is tested with that one. `nosqlserver_v0.94-dev13` stays.
- `Invoke-WebRequest` shows the status of an error, not the text of the page.
- `klist purge -li`, certificate stores and `sc` refuse an administrator whose clock is wrong. Windows would not.
- Reserve R1 (signed scripts): done in dev40. The machines lane built both doors in its dev55, and our patch from outside is gone.

## Two faults of ours that showed too much

- **dev25 to dev32:** `SELECT` from another database, by the full name, was not checked against the rights. Mended in dev33.
- **Until dev33:** a distribution group gave rights. Mended in dev34.

Both showed access that Windows would refuse. Results from a cage of before on these two points are worth a second look.

## My errors that cost more than half an hour

- A call to the scheduler waited 19 minutes for the PC. The machine stopped, and a release was lost.
- dev29: the first release failed. A new built-in group changed an order that a test relied on.
- dev32: the first release stopped. A class in a test had no module_version.
- dev35 went to Autobuild twice: I began a second submit while the first still ran. Since dev36 the tool refuses that.
- dev40: a replacement over the folder `tests` changed a recording of Microsoft's client. Seen before it was sent, and restored; a rule in START.md now. It cost a second full run.
- A message named the wrong first version of the SQL hole (dev23). Corrected in REQ-00018353.

## Faults and wishes in other lanes

| Lane | What | Request |
|---|---|---|
| msqlshim | WHERE with AND on a missing table drops the line | REQ-00017907 |
| rexxmas-dotnet | culture en-GB, HResult: both done in dev24 | REQ-00018313 |
| mssql-front | thanks for the warning that led to our hole | REQ-00018349 |
| steel-cage-machines | the pipe into a program of a module (runPiped): done in dev62 | REQ-00018861 |
| steel-cage-machines | quotation marks inside a bare word: done in dev58 | REQ-00018795 |
| steel-cage-machines | typed numbers of more than 9 digits are rounded; wish: FromFileTime: both done in dev57 | REQ-00018689 |
| steel-cage-machines | two doors in PsShell, argument counts, Get-Date: all done in dev55 | REQ-00018359, REQ-00018405 |

## Next

Nothing that was ordered is left. What could follow:

1. The time at udp 123 behind a firewall; policies for computers at controllers, SQL servers and web servers.
2. INSERT, UPDATE, DELETE and MERGE at a table of another database, when Ganger takes them: the rights must be asked there too.
3. A new subject is Tom's to name.

Answers of the machines lane stand in ITS lane (steel-cage-machines), not in ours: list that one too.
