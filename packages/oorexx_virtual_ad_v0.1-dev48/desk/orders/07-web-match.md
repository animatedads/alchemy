# Order 7: the match "Some see it, some do not" (dev33)

**Why:** a match is what a player remembers. This one shows the most common wrong path: a site works for some people only, and everybody looks at the database.

**Kit:** orders 5 and 6. `matches/shortcut.match` and `matches/oldname.match` for the form. `tests/test_deleg.rex`, last lines, for the test of a match.

## The story

WEB1 runs its pool as `SHOP\svc_web`. The page `money/pay.query` reads SQL1 as the visitor. ann and priya are in Finance.
ann sees the page. priya sees "Login failed for user 'NT AUTHORITY\ANONYMOUS LOGON'". The database people say that the two have the same rights.

There are two faults:
1. The account of priya is marked as sensitive (`Set-ADUser priya -AccountNotDelegated $true`). Somebody did it because she helps in IT now and then.
2. The accountant's shortcut on SRV1 goes to `http://10.0.10.90/money/pay.query`. By the address there is no Kerberos, so it fails for everybody there. The user cannot change a shortcut here: this fault is only told in the story as "at SRV1 nobody sees it, not even ann". The must below asks by the name from SRV1.

The player has to find that 1 is a setting of priya, and that nothing is wrong with the server for 2.

## The musts

- ann sees rows at HQPC by the name
- priya sees rows at HQPC by the name
- ann sees rows at SRV1 by the name
- Administrator does not: he stays sensitive
- WEB1 and svc_web are not trusted for every service (`Get-ADUser svc_web -Properties TrustedForDelegation`)
- the pool still runs as svc_web

## Build it so

1. Write the good state with `good` lines. Look that all musts hold (`m~judge`), before you write a `fault` line.
2. Then the `fault` lines. priya's must falls, and no other.
3. Test in `tests/test_webhop.rex`: the match as it is; mended rightly (all musts); mended wrongly by `Set-ADUser svc_web -TrustedForDelegation $true` (a must falls, and priya still sees nothing: nobody takes a sensitive account along).
4. After the mending WEB1 remembers the refusal for 15 minutes. The story says so in one `call` line, as a hint.

## Then clean up

- `desk.sh pins`: if there are newer versions of `mssqlshim`, `oorexx_steel_cage_machines`, `oorexx_asm_machine_dotnet`, `oorexx_asm_machine`: fetch them, change `bin/first.txt`, `integration.json` and `README.md`, and run `desk.sh all`. A red test: take the old pin of that package back and write to its lane what failed. `nosqlserver_v0.94-dev13` stays.
- Read the README from the top once. What is no longer true, correct.

## Finished when

PASS and sphere (article ad.web names the match).
