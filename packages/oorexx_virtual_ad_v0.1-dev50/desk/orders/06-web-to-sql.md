# Order 6: a page reads the database as the visitor (dev32)

**Why:** this is what Kerberos delegation is for. ann opens a page on WEB1, and WEB1 reads SQL1 as ann. It also needs the last kind of delegation that is missing: "Kerberos only".

**Kit:** order 5 is done. `src/AdClient.cls` (`onBehalf`, `forHim`, `forwarded`), `src/AdController.cls` (`shown`, `onBehalf`, `handOver`), `src/AdRemote.cls` (`mayRemote`, `arrive`, `depart`: how somebody else sits at a machine for a moment), README "Passing a login on", `tests/test_deleg.rex`.

## Step A: a page with a question

A file with the ending `.query` in the pages. Three lines and the rest:

    server SQL1
    database Payroll
    as visitor
    SELECT Id, Amount FROM Pay

- third line `as visitor` or `as pool`
- the answer is a small HTML table (`<table><tr><th>...`), with `&`, `<` and `>` of the values replaced
- an error of the database: status 500, and the message in the page
- this form of page is ours. It stands for an ASP.NET page. Say so in the README

It asks with `.AdSqlLink~new(client)`, `open("SQL1", "Payroll")` and the query, as `sqlcmd` does.

## Step B: who asks

- `as pool`: the account of the pool, or the computer `WEB1$`. For this the client sits down with a logon of that account: `client~vouch(user, key)` gives its ticket; make `.AdLogon~new("OK", user, ticket, "")`.
- `as visitor`: the client sits down with the visitor, as the gate of remoting does it: an `AdLogon` with `network = .true`, `ids` and `evidence`. `evidence` is the text `HEX-OF-IDS WHEN SEAL` of the ticket he brought (order 5, step A keeps `when` and `seal`). Somebody who came by NTLM has no evidence: it stays `""`.
- After the page the one who sat there before sits there again. Also when an error happened: use `signal on syntax` and put him back in both ways. Test this.

## Step C: the server asks as its own account

`forHim` in AdClient shows the ticket of the machine. If the pool runs as `svc_web`, the ticket of the visitor is sealed for `svc_web`, and `svc_web` must ask. New attribute of `AdLogon`: `agentName` and `agentKey`, both `""` at first. If they are set, `forHim` uses `self~vouch(agentName, agentKey)` in place of `self~machineTicket`.
On the controller nothing changes: `shown` takes the account from the ticket. So the trust and the lists stand at `svc_web` then, and no longer at the computer. That is right, and it is a trap in real life.

## Step D: Kerberos only

The list `msDS-AllowedToDelegateTo` counts today only with "use any authentication protocol". That was right for remoting. A visitor who came by Kerberos to a web server needs only the list.

1. `AdLogon` gets the attribute `direct` (`.false`). The web server sets it to `.true` for a visitor by Kerberos.
2. `forHim` adds the word `KERBEROS` at the end of the line when it is set.
3. `onBehalf` in AdController: `parse var rest hex when service ids at seal how .`, and the condition becomes: `trustedtoauth` is TRUE, or `how = "KERBEROS"`.
4. Remoting does not set it. `desk.sh test deleg` must pass without a changed check.
5. The controller believes the server here. In Windows a flag in the ticket shows it. Write that in the README under limits.

## Test: tests/test_webhop.rex, model models/adweb.cage

Pages: `site/money/pay.query` as visitor, `site/money/sum.query` as pool.

- as it is: the visitor page gives 500 with ANONYMOUS LOGON
- the list at WEB1 with `MSSQLSvc/SQL1.shop.example:1433`, after `WEB1: klist purge -li 0x3e7`: ann sees rows; the log of SQL1 (`SQL1: errorlog`, or `SELECT SUSER_SNAME()`) names SHOP\ann
- without the list, `Set-ADComputer SQL1 -PrincipalsAllowedToDelegateToAccount (Get-ADComputer WEB1)`: the same
- remoting to WEB1 with the list alone still fails: only Kerberos direct counts
- ann by the address (NTLM): 500, ANONYMOUS LOGON, although all is set
- Administrator with `-AccountNotDelegated $true`: 500
- pool as svc_web with its SPN: the list at the computer does not count; at svc_web it does
- `as pool`: works with a login for `SHOP\WEB1$` in the database, and fails without one
- after an error page the person who sits at WEB1 is still the same (`WEB1: whoami`)

## Planted faults, six

1. `direct` is set for NTLM as well (and evidence made up)
2. `how` is not asked: the list always counts
3. `forHim` always shows the ticket of the machine
4. nobody is put back after an error
5. `<` in a value is not replaced
6. `as visitor` asks as the pool

## Finished when

README: the section of order 5 goes on with the pages; in "Passing a login on" the limit "delegation without any protocol for a service that is reached by Kerberos (a web server)" goes. Articles ad.web and ad.delegation again. PASS and sphere.
