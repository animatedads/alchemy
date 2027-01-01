# Order 5: a web server that knows who is asking (dev31)

**Why:** the most common server in a Windows domain is IIS with Windows authentication. Order 6 lets its pages read the database as the visitor. This order builds the server alone.

**Kit:** `src/AdSql.cls` is the pattern for everything here. Read it from the top to `::class AdSqlRights`, then `AdSqlLink`, `AdScTool` and `CageSqlServer`. Read `PsShell.cls` of the machines package only for the names `invoke-webrequest` and `addModule`.

## What stands at the end

A new file `src/AdWeb.cls`, and one shared file `src/AdNegotiate.cls`.

    uses       AdWeb.cls
    webserver  WEB1 10.0.10.90 vlan 10 port 8 shop.example pages ./site

- `HQPC: Invoke-WebRequest http://web1/hours.htm` : a page for everybody
- `HQPC: Invoke-WebRequest http://web1/staff/list.htm -UseDefaultCredentials` : a page for people of the domain

## Step A: take the login words out of AdSql (no change of behaviour)

`AdSqlLink~token` makes the words of a Windows login, and `AdSqlService~admit` reads them. Both are needed for the web as well. New class `AdNegotiate` in `src/AdNegotiate.cls`, two class methods:

1. `token(client, names, dns, ip)`. `names` is an Array of service names, tried one after the other. It is the body of `AdSqlLink~token`, with this loop round `serviceFor`: an Array comes back: use it. The word `NAME` comes back: try the next name. Another word: as today.
   AdSql calls it with one name, `MSSQLSvc/HOST:PORT`.
2. `who(client, key, token, flat)`. It answers a Directory (`name`, `ids`, `scheme`, and new: `when`, `seal`), or a word: `SPN`, `UNTRUSTED`, `ANON`, or `NO CODE NAME` for a refused NTLM login. It is the `select` in `admit`, without the lines that write to the log and without the question for a login of SQL Server. `admit` calls it and writes its log lines from the answer.

Then `desk.sh test sql` (118 checks), `test sqlnet`, `test deleg`. All three must pass before step B. Do not change a check.

## Step B: the server

Class by class, from the pattern:

| Pattern in AdSql.cls | New in AdWeb.cls | What changes |
|---|---|---|
| `AdTdsPort` | `AdWebPort` | collects bytes until a line that is empty (`0d0a0d0a`x); then one answer, then the line is closed |
| `AdSqlService` | `AdWebService` | port 80, no names are registered, `runsAs` is `IIS APPPOOL\DefaultAppPool` when there is no account |
| `AdScTool` | `AdIisTool` | see step D |
| `CageSqlServer` | `CageWebServer` | words `pages FOLDER`, `account NAME`, `password WORD`; the service is `w3svc`; what is typed there: `weblog` in place of `errorlog` |

HTTP is the real one, version 1.1, as text:

- in: `GET /staff/list.htm HTTP/1.1`, `Host: web1`, and perhaps `Authorization: Negotiate WORDS`. WORDS is the token in Base64 (`x~encodeBase64`, `x~decodeBase64`)
- out: `HTTP/1.1 200 OK`, `Content-Type: text/html`, `Content-Length: N`, `Connection: close`, an empty line, the page
- another method than GET: 405. A page that is not there: 404. A path with `..`: 404

Who gets a page:
- everything is open, but for a folder in which a file `web.auth` stands. Its lines: `allow SHOP\GG-Finance` or `allow *` (everybody who has signed on). The file itself is never given out: 404
- nobody signed on, and the folder wants it: 401 with the two lines `WWW-Authenticate: Negotiate` and `WWW-Authenticate: NTLM`
- signed on, and not allowed: 401 without these lines. (IIS says 401.2 and 401.3; put this number in the log only)
- the ticket is for another account (`SPN`): 401 with the two lines again. That is the endless question for a password that people know from real life

The ids of the groups in `web.auth` come from `client~local~idOf(name)`, as in `CREATE LOGIN`. Compare ids and not names.

One line in the log for each request, `weblog` shows it: time, address, name or `-`, method, path, status.

Which key opens the ticket: `client~machineKey` without an account, else `.AdDomain~keyOf(client~dnsName, password)`, exactly as `AdSqlService~start` does it.

## Step C: the visitor

`AdWebTools`, a module for every machine of a domain (`.CageAdPc~extra(.AdWebTools)`, as AdSql does it). Cmdlet `invoke-webrequest` with `uri usedefaultcredentials! usebasicparsing! outfile`. The alias `iwr` exists.

- the host: a name goes through `net~lookup`, as in `AdSqlLink~open`; an address is used as it is
- first without a login. The answer is 401 with `Negotiate`, and `-UseDefaultCredentials` was given: once more, with the token
- service names for `AdNegotiate~token`: first `HTTP/web1.shop.example`, then `web1` (the machine itself: HOST covers HTTP). With an address: no name, so it is NTLM
- an answer with `StatusCode`, `StatusDescription`, `Content`. How a module makes an object: look at how `Invoke-Sqlcmd` answers in `AdSqlTools`
- 401, 403, 404, 405 are errors. PowerShell 5.1: `The remote server returned an error: (401) Unauthorized.` PowerShell 7: `Response status code does not indicate success: 401 (Unauthorized).` The machine's text says which it has
- no answer on port 80: `Unable to connect to the remote server`. No such name: `The remote name could not be resolved: 'web1'`

`Invoke-RestMethod` and `curl.exe` stay "not modelled".

## Step D: the account of the pool

At the web server: `Set-WebPool -Account SHOP\svc_web -Password WORD`. This cmdlet does NOT exist in Windows. The real one is long (`Set-ItemProperty IIS:\AppPools\...`). So do not make a false one: use `appcmd set apppool DefaultAppPool /processModel.identityType:SpecificUser /processModel.userName:SHOP\svc_web /processModel.password:WORD`, a real command, and `appcmd list apppool`. Everything else of appcmd: not modelled. After it `Restart-Service w3svc`. A wrong password: the service starts, and each page gives 503.

In Windows the kernel opens the ticket with the key of the MACHINE, even when the pool has an account, unless `useAppPoolCredentials` is true. Here it counts as true. Write this in the README.

## Test: tests/test_web.rex, a new model models/adweb.cage

The model is `models/adsql.cage` with WEB1 added, and a folder `models/site` with `hours.htm`, `staff/web.auth` (`allow *`), `staff/list.htm`, `money/web.auth` (`allow SHOP\GG-Finance`), `money/plan.htm`.

- open page: 200, no login, name `-` in the log
- staff without `-UseDefaultCredentials`: 401
- staff with it: 200, `SHOP\ann` in the log, KERBEROS in the log
- the same by the address 10.0.10.90: 200 and NTLM
- money: ann yes, ben (Sales) no
- `money/web.auth`: 404; `../models`: 404; no page: 404
- pool as svc_web and no SPN: 401 for a name, 200 for the address. Then `DC1: setspn -S HTTP/web1.shop.example svc_web`: 200 for the name
- a forged token: name of Administrator with the ids of ann: 401
- a token of 20 minutes ago: 401
- service stopped: cannot connect. Power off and on: works again
- both versions of PowerShell: HQPC has 7.4, SRV1 has 5.1

## Planted faults, six

1. `web.auth` compares names in place of ids
2. the seal is not looked at
3. the time of the ticket is not looked at
4. `web.auth` is given out
5. `..` in a path works
6. the pool's key is always that of the machine

## Finished when

Section "### A web server for the people of the domain" in the README, article `desk/articles/ad.web.txt`, PASS and sphere. Send one INFO request to the lane `steel-cage-machines`: "Invoke-WebRequest exists in the virtual AD v0.1-dev34, for machines of a domain; please do not build a second one, or tell me".

ben has no account in the model. The test makes him first: `DC1: New-ADUser ben -Path 'CN=Users,DC=shop,DC=example' -AccountPassword (ConvertTo-SecureString Winter-2026x -AsPlainText -Force) -Enabled $true`
