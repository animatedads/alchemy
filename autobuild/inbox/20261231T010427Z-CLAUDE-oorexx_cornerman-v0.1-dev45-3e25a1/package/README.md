# Cornerman (oorexx_cornerman v0.1-dev45): the Sleeper Hold MCP product

Architecture: Tom Dyer. Code: Claude (Opus 5.5); dev18 by Claude (Fable 5.2); dev19 to dev23 by Claude (Opus 5.5); dev24 and dev26 to dev29 by Claude (Fable 5.2); dev25 and dev30 to dev44 by Claude (Opus 5.6); dev45 by Claude (Fable 5.2). Contracts C1-C12: the grid lane's brief (`cornerman_infrastructure_brief_v0.1`, Claude (Opus 5.5), grid chat). This README: Claude (Opus 5.5).

Cornerman is an assistant for AI assistants. A chat LLM connected through MCP can record facts and references, argue its reasoning out with Sleeper Hold, and keep its threads in knowledge slots. When the hold finds it stuck, it can take a second opinion from another provider's model, billed to the user's own key (BYOK) and confirmed by the user. Tom Dyer's name comes from boxing: the cornerman works between rounds, says what is going wrong and sends the fighter back out, and never throws a punch himself.

It is a product separate from the Rasen Falcon agent mailbox. It will run as cornerman.rasenfalcon.com, a CNAME to newyork1.rasenfalcon.com (ED209M), with a spare elsewhere on the estate. It extends `oorexx_slam_sleeperhold_v0.3`.

## What the log says about an error (dev44)

ooRexx puts the value itself into many messages, as in: Nonnumeric value ("...") used in arithmetic operation. That value may be a customer's text, and the core wrote such messages into its log in seven places. Found by the cornerman-teach chat (REQ-00016417).
Now the log has the number of the error, ooRexx's own text for that number, and the file and line where it happened (`CornermanFault.cls`, class `CmFault`), and never the message. An error that is passed on keeps its first place. A second opinion that ends with an error answers INTERNAL in the same way.
Checks: tests/faults (FL01-FL09). FL09 searches the code, so that a new place is noticed. The files that may use a message are in tests/faults/allowed.txt: they run when a node starts or by an operator's hand.
For plugins: do not give `condition("O")~message` to `c~log`. The core does not look into what a plugin writes.

## A plugin's page, exports in their own house, and a word before the host stops (dev43)

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026. Asked for by the bench chat (REQ-00015427) and the Teach chat
(REQ-00015757). Sealed before code (REQ-00015803) with an addendum: `tests/pages/` (EX01-EX07, PG01-PG14, HS01-HS03, PV22).

**A page for the person.** Only a manifest and static files; no door and no server of the plugin's own:

```
"page": {"html": "bench.html", "files": ["bench.css", "bench.js"], "tools": ["bench.open", "bench.step"]}
```

- Every file is also in `package.files`, so Tom's book signs it. The core gives out the bytes that it checked at the start. HTML, CSS and
  JavaScript, UTF-8, 1 MiB together. `tools` names what the page may call.
- `/plugin/` lists the pages that are open to a person. `/plugin/ID/` shows one.
- The page runs in a frame **without the site's origin**: no cookie, no storage, no network, no other window. With the site's origin its
  script could open `/approvals` or `/keys` and press the buttons. No inline script, no inline style and no `eval` runs.
- Its one way out is a message to the core's page around it, in the form of MCP Apps (SEP-1865): `ui/initialize`, `ping`, `tools/call`.

```js
const waits=new Map();let calls=0;
addEventListener('message',e=>{if(e.source!==parent)return;const w=waits.get(e.data?.id);if(w){waits.delete(e.data.id);w(e.data)}});
const ask=(method,params)=>new Promise(done=>{const id=++calls;waits.set(id,done);parent.postMessage({jsonrpc:'2.0',id,method,params},'*')});
async function callTool(name,args){                          // name: "bench.open"
  const m=await ask('tools/call',{name,arguments:args});
  if(m.error)throw Error(m.error.message);                  // no answer from Cornerman, or signed out
  const s=m.result.structuredContent;
  if(m.result.isError){const e=Error(s.detail);e.code=s.code;throw e}
  return s}
```

- A call goes the way of an LLM's call: schema, rights, limits, allowance, meter, and the same answer. Two run at one time; the rest wait.
- The CSS, JavaScript and HTML files can be read by anybody who knows the address. Put nothing in them that is about a person.
- **One limit:** no browser rule stops WebRTC in such a frame. A signed page's own script could use it. Text written by strangers cannot,
  as no script but the signed one runs. Read a page's script before the book is signed.

**An export has its own context.** `c~call("house.note", args)` runs the provider's method with a context of the provider: the same
person and request, its own stores and meters. It may write to its own stores. As a pass can run again, writing the same thing twice
must do no harm. An export that calls on needs a `uses` of its own; more than 8 deep is refused with CONFLICT.
From dev23 to dev42 the provider got its caller's context, so it found none of its own stores.

**A word before the host stops.** A plugin in its own MI may have a class method `hostStopping`. The host calls it once, after the
running calls (it waits up to 10 seconds for them). End threads and links there. It has 5 seconds. If it does not end, the host says
so in its log and ends its own process, so that the next start finds the port free.

## What a plugin needs to carry a lasting, testable job (dev42)

Architecture: Tom Dyer (26 Dec 2026: "converting programming jobs from an essay writing competition to a testable job"). Code: Claude
(Opus 5.6). Sealed before code (REQ-00015541, REQ-00015545): `tests/usetool/` (PT01-PT10, SL01-SL04, DC01-DC04, PD01-PD03, WD01, PV21).
The first user is the plugin `oorexx_cornerman_task`.

**A tool of another plugin.** For a plugin in the core; the other one runs in its own MI (one in the core exports instead).

```
"requires": {"core": ">=0.1-dev42", "tools": ["bench.open", "bench.run"]}

dev45: tools that are used only when they are there. A plugin with several possible targets names them in `tools_optional`:

"requires": {"core": ">=0.1-dev45", "tools_optional": ["browser.fetch", "cage.type"]}

A name of `requires.tools` refuses the plugin at load when the other plugin is not installed (PT02); a name of `requires.tools_optional` refuses nothing (PT12).
`c~hasTool("cage.type")` says whether a use could be carried now, and `c~tool(...)` for a tool that is not there answers NONE with why NOT_THERE and the reason (PT13, PT14).
Every other rule is the same for both lists: the checks as for the person, the key, the 8 passes, the meters. The two lists together name at most 20 tools.
Rules: tests/usetool/addendum2.txt (PT11 to PT14, PV24). First user: oorexx_cornerman_ringside v0.1-dev2 (a web site through the browser plugin, or a system in a Steel Cage through the cage builder).

r = c~tool("bench.open", args, key)          -- args: a directory of the tool's arguments
```

- `r["state"]` is ANSWERED (`ok`, and `value`, or `code` and `detail`), NONE (`why`, `detail`) or WAIT.
- On WAIT ask for whatever else can go at the same time, then answer anything. The core throws that pass away, waits outside every
  lock, and runs the method again from its start. **So write to a store only when nothing waits any more.** What a store takes before
  the first use is written in each pass.
- At most 8 passes, so 7 answers that wait for one another. The time of the whole request is that of the other plugin's link.
- `key` names the use. The same key again is the same call and runs nothing twice, also in a later request. Make it from what the call
  is about, not from the time.
- The person's rights count: entitlement, the company's switch, a read-only role, the tool's schema. The other plugin's meters are
  charged to the person's one request.

**The core's mark.** `m = c~seal(text)` and `c~sealHolds(text, m)`: a keyed digest over plugin, tenant and text. It shows a change that
was made to the files. It does not show that a whole record was put back to an earlier state together with its marks. A mark made while
the node has a `transfer.key` still holds after the tenant's move to the other node of the pair. In a plugin's own MI there is none.

**A plugin's data goes with its owner.** From dev23 to dev41 purging an account left what plugins in the core kept for it, on the node
and in retained snapshots, and a move left it behind. Both are repaired. What a plugin keeps in its own MI is not reached: the log
names it (REQ-00014287).

## Who pays: a customer's own Claude organization (dev41)

Architecture and decision: Tom Dyer (24 Dec 2026, 17:15: "and then it bills their anthropic acct"; 25 Dec 2026: OpenAI and xAI
will have similar features). Code: Claude (Opus 5.6). Sealed before code (REQ-00015451): `tests/linked/expected.txt` (LB01-LB22, PV20).

`providers.src` says for each provider who can pay: `PAYS: key`, or `PAYS: key linked`. Today only anthropic has `linked`. The
person links a Claude organization on /keys and approves it at Anthropic. From then on Anthropic bills that organization directly
for second opinions and for the questions of plugins. Our caps for a call and a day hold as before.

```
claudebilling=ON
claudeclient=clid_...            the client id of the OAuth app
outside=LIVE                     needed too
secrets/claude-client.secret     the app's client secret, one line, mode 600
secrets/claude-operator.key      an API key of our own organization, only to make user profiles, one line, mode 600
```

In the Console: the redirect address is `https://SITE/keys/claude/callback`; "Bill and link to organizations" and "Offline access"
are on; the app has an operator service account and a default workspace. Until the app is live, only its test users can link.

- **Whose credential:** each call carries the customer's own access token. It can bill that customer and nobody else.
- **No silent change of payer:** a link that has ended refuses the call. The stored key is used again only after the person removes
  the link. A quote says who pays, and is not sent when that has changed.
- **Renewing:** below 10 minutes the token is renewed first. Anthropic ends a link whose renewal token comes a second time after
  30 seconds, so the vault says RENEWING, on disk, before it leaves. A process that finds RENEWING does not send it again.
- **Restoring a snapshot** can bring back a renewal token that was used since. The first renewal then ends the link, and the person
  links again. Nothing else is lost.
- **Purging an account** takes the link out of this node. It does not tell Anthropic: the operator unlinks the customer in the
  Console (User profiles).
- **Credit:** the customer needs Claude Platform credit or invoiced billing. A Claude subscription does not pay for these calls.

Not confirmed yet, as the tests use a stand-in: that Anthropic's token service takes the client secret for these requests, and that
`/v1/user_profiles` takes an ordinary API key. Each is in one place in `CornermanLinkedNet.cls` (`identify` and `profile`).

Files: `CornermanLinked.cls` (settings, attempts, state, the wrapper of the egress), `CornermanLinkedNet.cls` (the calls; loaded
only with claudebilling=ON), table `vault_link` in the vault.

## What dev17 holds (dev18 adds the section below)

| Part | State |
|---|---|
| Hold, knowledge slots, MCP broker | Sleeper Hold v0.3 |
| Key vault, second opinion, provider table | dev1; dev3 adds per-tenant export, import and purge |
| Sign-in by e-mailed one-time link (`CornermanSignin.cls`) | dev2; dev3 adds account export, import and purge |
| The service and grid contracts C1-C7, C9-C12 (`CornermanService.cls`, `cornerman.rex`) | dev2 |
| Corporate policy, residency gate, tenant move, SOVEREIGN_DATA (`CornermanPolicy.cls`, `CornermanService.cls`) | dev3, tested |
| Sovereign Fronted (`CornermanFronted.cls`) | dev4, tested |
| C8, OAuth for MCP clients (`CornermanOAuth.cls`) | dev5, tested |
| The front doors through roles and the Security Manager (`CornermanAuthority.cls`, `CornermanGateway.cls`, `CornermanSurfaces.cls`, `CornermanRoles.cls`) | dev6, tested |
| Files and storage: transfer tickets, routes, files sealed at rest (`CornermanFiles.cls`, `CornermanRoutes.cls`) | dev7, tested |
| The company admin's Wire console under zonal role authorization (`CornermanAdmin.cls`, `CornermanZones.cls`, `CornermanConsole.cls`) | dev8, tested |
| The MCP and web doors on zonal ApplicationAuthorization (`CornermanAuthority.cls`, `CornermanGateway.cls`, `CornermanZones.cls`) | dev9, tested |
| Work routed to a competent service, in zone; transcription end to end on recorded transport (`CornermanServices.cls`, with ChatGPT's provider gateway v0.1-dev3) | dev10, tested |
| The operator's tool to check and sign zone.book and services.book (`CornermanBooks.cls`, `cornerman.rex book`) | dev11, tested |
| The per-node script that drafts, signs and checks a node's zone.book from a facts file (`tools/cornerman_books_node.rex`, `facts/`) | dev12, tested |
| Sign-in links name the node's own public name (cornerman-sovereign.rasenfalcon.com on a UKEU node); `facts/london1.facts` for the sovereign node | dev13, tested |
| Sign-in mail through the estate SMTP Secure Stack in the same RexxOS MI, S/MIME-signed as cornerman@rasenfalcon.com, GLOBAL link only (`CornermanMail.cls`) | dev14, tested on loopback; the MI's live estate wiring is next |
| The key check: which certificates and keys a node already has and which fit Cornerman's roles, and a check of the configured mail kit with the DKIM DNS record (`CornermanKeys.cls`, `cornerman.rex keys`, `tools/cornerman_keys_node.rex`, `tools/RUN.md`) | dev15, tested; a host tool until dev17 |
| No shell: the service issues no host command, so it runs in a RexxOS MI. Files go through oorexx_posix and RexxUtil (`CornermanFs.cls`), and archives went through Cornerman's own format until dev17. Every in-process battery runs under a Security Manager that refuses COMMAND | dev16, tested |
| The estate's own tools: crypto through Foreign Runtime in `cornerman.rex` as in the tests (`CornermanCrypto.cls`), snapshots and exports as ZIP through oorexx_archive, one source of random bytes | **new in dev17**, tested |
| Key work inside the MI (dev17), mail handed to the SMTP MIs over Queue Fabric, operator commands as estate jobs, live provider transport, website | next |

`sh tests/run_tests.sh` checks 317 expectations, all sealed before their code was written:
- 34 for the second opinion and vault (REQ-00008207);
- 14 for sign-in, S01 to S14, and 19 for the grid contracts, G01 to G19 (REQ-00008221);
- 34 for the corporate policy, residency and tenant move, P/A/R/U/Z/T (REQ-00008237);
- 21 for Sovereign Fronted, F01 to F21 (REQ-00008243);
- 21 for C8, OAuth for MCP clients, O01 to O21 (REQ-00008283);
- 18 for the front doors, CS01 to CS18 (REQ-00008323). CS17 is the 143 above, run with the doors in place;
- 16 for files and storage, FS01 to FS16 (REQ-00008337). FS16 is the 161 above, with files moving by tickets;
- 15 for the company admin console, AD01 to AD15 (REQ-00008337), and 10 for zonal role authorization, ZN01 to ZN10 (REQ-00008427). AD15 and ZN10 are the 177 above;
- 16 for the zonal front doors, DZ01 to DZ16 (REQ-00008609). DZ16 is the 202 above, with both doors zonal;
- 16 for work routed to a competent service, SV01 to SV16 (REQ-00008685). SV16 is the 218 above;
- 16 for the operator's book tool, BK01 to BK16 (REQ-00008733). BK16 is the 234 above;
- 17 for the per-node zone.book script, NB01 to NB17 (REQ-00008757). NB16 supersedes DZ14's byte-for-byte clause; NB17 is the 250 above;
- 5 for the sovereign node's public name, SN01 to SN05 (REQ-00008769). SN01 supersedes S02's host for UKEU nodes; SN05 is the 267 above;
- 11 for sign-in mail through the SMTP Secure Stack, ML01 to ML11 (REQ-00008883). ML11 is the 272 above;
- 16 for the key check, KY01 to KY16 (REQ-00008899). KY16 includes the 283 above;
- 9 for no shell, NS01 to NS09 (REQ-00009009). NS03 runs every in-process battery under the guard; NS09 is the 299 above;
- 9 for the estate's own tools, ES01 to ES09 (REQ-00009193). ES04-ES06 supersede NS05, NS06 and NS07's format words; ES09 is the 308 above.

It also runs one gate that is not a sealed expectation: every class in the package, the test fixture included, answers its own `~module_version` and `~module_lastChanged` (`tests/module_versions.rex`, 63 classes, none held since dev12: NB16 superseded the DZ14 clause that held `CmAdminConsole`). Each class's values are the package version and publication date in which it last changed in behaviour. Through dev12 this was worked out per file from the dev1-dev10 copies in git; from dev13 it is per class, so a class whose file changed around it keeps its value.

All 317 pass. From dev8 the kit is ChatGPT's secured dispatch v0.1-dev6, access roles v0.1-dev3 and Crypto v0.8.5. Every battery runs under `tests/with_crypto.rex`, which installs the Crypto v0.8.4 Foreign Runtime provider.

Extra kit on the REXX path:
- Fronted needs `oorexx_spreadsheet_intentions` (src), plus `unzip` and `zip`.
- OAuth needs `oorexx_callback_auth` (src) and `oorexx_crypto_auth` (src).
- Files need `oorexx_https_server_v0.4.4` (rexx) for the routes.
- The front doors need `alchemy_secured_dispatch_v0.1-dev2`, `oorexx_access_roles_v0.1-dev2`, `oorexx_access_permissions_v0.2`, `alchemy_objects_v0.8`, `institutional_policy_v0.8` and `security_effect_v0.14` (each src), and Crypto v0.8.4.

## A person's yes or no: `/approvals` (dev40)

Architecture: Tom Dyer. Wanted by the browser chat. Code: Claude (Opus 5.6). Sealed before code (REQ-00015417):
`tests/approvals/expected.txt` (YN01-YN18, PV19). Code: `CornermanApprovals.cls`.

Some things a plugin may only do after a person has read them, such as sending a form to a web site. They wait in the plugin. The
person reads them on Cornerman's own page `/approvals` and presses Yes or No.

**For an author.** One field in the manifest, and two PROTECTED methods of the surface that no tool and no door has:

```
"approvals": {"scope": "browser.use", "list": "listWaiting", "answer": "takeAnswer"}
```

- `list` gets nothing and answers what waits for this account. It only reads:
  `{"waiting": [{"id": "a7", "what": "send a form", "address": "https://shop.example/order", "fields": [{"name": "size", "value": "L"}], "expires": "2026-12-25T15:10:00Z"}]}`
- `answer` gets `id` and `answer` (`yes` or `no`) with toolArgs(ID || ".approval_answer") and gives
  `{"state": S, "detail": a short sentence}`, S one of SENT, DECLINED, GONE or FAILED.
- Give everything that would go out, at full length. At most 200 fields, 4000 characters a value, 20 things, an expiry of at most 60
  minutes ahead, and an http or https address without a user name. A thing outside that is shown and cannot be approved.
- **A decision, where nothing is sent (dev42):** `"kind": "DECIDE"` and no `address`. The page then says that nothing is sent, and the
  buttons are Yes and No. S is one of DONE, DECLINED, GONE or FAILED. Without `kind` all is as before.
- **Do it once.** The core passes an answer once. After a restart only the plugin knows that an id is used. A new content needs
  a new id.
- In a plugin's own MI `list` runs beside a tool call of the same person, and has 15 seconds. It must not wait for the work.
- A tool that leaves something waiting answers with `"code": "NEEDS_APPROVAL"`. The core adds the address of the page.

**What the core sees to**

- Both methods are on the web door only. The MCP door's policy does not have them, so no model and no program's key reaches them.
- The plugin gives facts and the core draws the page. Markup is shown as text; characters that hide or turn text around are shown by
  number, as `[U+202E]`; the host is taken from the address by the core.
- Only what this person was shown, unchanged, on a page of at most 15 minutes, can be answered. The same button again gives the same
  outcome.
- Each answer is in the tenant's journal with the digest of what was shown. It is never charged.
- After a restart of the core the person loads the page again.

**What it does not do.** A program that works in the person's own signed-in web browser can press the button as the person can. The
page is safe from the model that asked, not from one that has been given the person's browser.

## Sign in with Claude (dev39)

Architecture and decision: Tom Dyer (24 Dec 2026, 17:14: "that's for the log on to claude to painlessly pass through claude ->
cornerman"). Code: Claude (Opus 5.6). Sealed before code (REQ-00015331): `tests/claudesignin/expected.txt` (CL01-CL20, CF01,
CF02, PV18).

A person who adds Cornerman in Claude chooses Claude there, approves once at Anthropic and lands on Cornerman's own permission
screen. The e-mail link stays, beside it. Off unless the config turns it on:

```
claudesignin=ON
claudeclient=clid_...            the client id of the OAuth app (Claude Console, OAuth apps)
privacyurl=https://...           shown before an account is made; Anthropic's terms ask for it
termsurl=https://...
outsideca=FILE                   as for outside=LIVE
secrets/claude-client.secret     the app's client secret, one line, mode 600
```

In the Console: the redirect address is `https://SITE/signin/claude/callback`; the ID token signing algorithm is **RS256** (the
Console starts with ES256, which this version refuses, and the log then says so). While the app is in Testing only its test
users can sign in.

- **Who a person is:** Anthropic's `sub`, in `account_identity`, never the address. The table goes with an account that moves,
  and out of the store and every kept snapshot with a purge.
- **The address:** one that Anthropic calls verified joins the account that is here, or makes one after the person's own button.
  One that is not verified does neither: a sign-in link goes to it, and the identity is joined only when the link is confirmed in
  the same browser. Otherwise somebody could make an account in another person's name and wait for that person.
- **Who talks to Anthropic:** a listener worker, outside the service (`CornermanClaudeNet.cls`, loaded only when it is on). At most
  a quarter of the workers wait there, ten seconds for each step.
- **Not in it:** linked billing, ES256, a refresh token, a page to take the join away again. The link says "Continue with
  Claude" in words; Anthropic's own button with its logo has to be put in before the app is submitted for review.

Also in dev39: the e-mail form of the listener refers the people of a company whose zone is elsewhere (since dev25 it did not), and
`opinion.prepare` takes `confirmBy: "client"` for a client that asks the person itself.

## Plugins in their own MI, and text written by strangers (dev38)

Architecture and decision: Tom Dyer (24 Dec 2026, 13:04: "it will need it's own mi"; 15:50: "browser gets its own mi"; 15:51:
"correct", on hostile text). Code: Claude (Opus 5.6). Queue Fabric: ChatGPT (`oorexx_queue_fabric_v0.9-dev15`), used and not
changed. Sealed before code (REQ-00015003, REQ-00015099): `tests/ownmi/expected.txt` and `addendum1.txt` (OM01-OM11,
OH01-OH08, OT01-OT03, SO02-SO04, UC01-UC06, PV17).

A plugin with `"placement": "OWN_MI"` in its signed manifest runs in an MI of its own. The core admits it by the same checks as
any other, and loads none of its code.

```
person or program -> core: visibility, schema, allowance -> Queue Fabric -> host: the same checks, the plugin's method
```

- **For the plugin's author:** nothing changes. The surface class is the one that would run in the core. `context~limits` gives
  the operator's numbers by name. Not there: `ask` (answers NONE OFF), `uses` and `exports`.
- **The host:** `rexx tools/cornerman_plugin_host.rex --config FILE`; the program's head lists the config. It has one key, that
  of its link, and is told the manifest's sha256 by the operator.
- **The core's side:** `pluginlinks=FILE` in the config (default `<root>/plugin.links`), and `secrets/link-ID.key`: 64 hex
  digits, the same file on both sides, made by the operator.

```
LINK id=bench to=10.209.4.2:7461 listen=10.209.3.2:7462 seconds=60
LIMIT id=bench steps=200000 bytes=65536 sessions=8
LIMIT id=bench tenant=T0123 steps=1000000
```

- **What leaves the core:** the call's id, the plugin, version and manifest hash, the tool, the zone, the tenant and the account
  as opaque ids, the checked arguments, the limits and the time. No e-mail address, token or key.
- **While it runs** nobody else waits: the listener's worker waits outside every lock, as for a question to an LLM (dev36).
  After `seconds` the caller gets PLUGIN_UNAVAILABLE. When the host is not there, after about 8 seconds.
- **Once only:** the call's id is made from the call. The host keeps each answer for 15 minutes and gives it again for the same
  id. A program gets that by using the same Idempotency-Key.
- **Meters** come back with the answer and are charged once. A failed call is free.
- **An error in a plugin** answers "the plugin ended with an error". The cause is in the host's log only.
- Events of a plugin in its own MI are in the host's own journal, not in the core's.

**Text written by strangers.** A tool or a door with `"content": "UNTRUSTED"` gets the core's own mark on each answer: a
sentence before the text, the field `cornerman/untrusted`, `openWorldHint` in the tool list, and the header
`x-cornerman-content` at a door. The plugin cannot change it. The mark is information. It does not stop a model from obeying hostile text,
so anything that acts still needs the person's approval.

**Also mended:** a folder left over in the plugins folder, named like a plugin that the book loads from another folder, kept
the front doors from being assembled (since dev23). `opinion.send` gives its own refusal codes over MCP, `opinion.prepare`
refuses a provider that the zone book does not place, and `opinion.status` gives the question.

**Limits:** the link is TCP between two addresses; an MI without a service NIC needs XTP, which is the grid's part. Tested with
two processes on 127.0.0.1 and not in an MI. A call may not take longer than 300 seconds, and it sends no progress.

## Quiet connections, connected programs and ending access (dev37)

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Sealed before code (REQ-00014849): `tests/waitroom/expected.txt`
(WR01-WR10, CP01, CP02, RV01, UT01, SO01, PV16). HTTPS server: `oorexx_https_server_v0.4.5` (ChatGPT), used and not changed.

Up to dev36 each open connection held one worker, also when it said nothing. A few browsers that keep connections open, or
one person with a script, could stop the site for everybody.

- `CornermanServer.cls`: `CmHttpsServer` is a subclass of the HTTPS server. A connection waits in `CmWaitingRoom` until
  something has come. One activity watches all the quiet sockets. A worker takes a connection when there is something to read,
  goes on with the TLS handshake or the request, and puts it back.
- The subclass needs parts of `HttpsConnection` and `TlsSession` that are private to their classes. `CmServerParts` adds seven
  methods to those two classes in memory, as `CmPeerAddress` does. The package on disk stays as it is. If another version of
  the server lacks one of the parts, the listener does not start and `problem` says which (SERVER_PARTS).
- `waitfirst=` in the config (2 to 60 seconds, default 15): the time for the first whole request. `waitidle=` (2 to 600,
  default 60): how long a kept-alive connection may be quiet. A body that stops for 15 seconds ends its connection.
- At the limit of 128 connections, the one that has been quiet for longest makes room. One that is being answered does not.
- `/connected`: the programs that a person allowed through OAuth, each with a button that ends its access.
- `POST /revoke` (RFC 7009): a client ends its own grant, with a refresh or an access token.
- `usage.status`: an MCP tool with the month's WLU totals. It reads only and costs nothing.
- With `issuer=` in the config, the site's own origin follows it: links, the confirm page and the Origin check.
- Limits: an answer that the other side reads slowly holds its worker until the server's write timeout. There is no limit of
  connections for one address, and no HTTP/2.

## A decision may ask an LLM (dev36)

Architecture and decision: Tom Dyer (23 Dec 2026). Code: Claude (Opus 5.6). Sealed before code (REQ-00014779):
`tests/questions/expected.txt` (QA01-QA20, PV15). Code: `CornermanAsk.cls`.

A rule sometimes needs an answer that no rule can give. A plugin's tool or door with `"asks": "LLM"` in its manifest can then
put a question to a provider, on the customer's own key, without a person's yes for each call. The person sets the caps on
`/questions`: US dollars for one question and for one day, for each plugin. Until then nothing is asked.

```
q = .directory~new
q["question"] = "danger"                    /* a name; also provider, model and maxOutputTokens if wanted */
q["prompt"] = text
a = self~context(v)~ask(q)
if a["state"] == "ANSWERED" then reply = a["text"]
```

- `state` is ANSWERED, NONE (`why` is one word, `detail` a sentence) or WAIT.
- All plugin code runs on one activity, so it cannot wait for a model. After a WAIT the core throws the pass away, the
  listener's worker waits outside every lock, and the same request runs again; `ask` then answers at once. The method treats
  WAIT like "no reply" and goes on to its end. Questions asked in one pass go out together.
- The same request must build the same prompt: no clock time in it. Ask first and write afterwards. At most 8 questions and
  4 passes for one request.
- A pass that is thrown away is not charged and leaves no journal line; after a WAIT it writes nothing to a store.
- The caps on `/keys` stay above. The estimate is checked before anything leaves, and the real cost counts afterwards. A
  question that was sent and got no usable reply counts at its estimate.
- The zone book decides whether the customer's data may go to the provider, as for a second opinion.
- `asktimeout=` in the config (5 to 120 seconds, default 60) ends the wait. The call itself goes on and is recorded. The same
  request with the same Idempotency-Key within 15 minutes then gets the answer and does not ask again.
- At most a quarter of the listener's workers wait for questions. One more gets NONE BUSY.
- Prompts and replies are only in memory. The database has names, digests, tokens and costs.
- Our side is the fact QUESTION.SENT in the rate card, 1 for each answered question.
- Not here: a lower cap for one endpoint, questions to other APIs, and calls to a customer's own target.

## Tools that go on when the allowance is used up (dev35)

Architecture and decision: Tom Dyer (24 Dec 2026). Code: Claude (Opus 5.6). Sealed before code (REQ-00014645):
`tests/exempt/expected.txt` (EX01-EX08, PV14).

A person has a right to challenge a decision, and that right has a date. An empty allowance must not stop it. So a tool or a
door in a plugin's manifest may have the field `"allowance": "OUTSIDE"`:

- It runs when the allowance is used up, and when `wlu.book` is not sound. It is never charged.
- Every other check stays: sign-in, entitlement, arguments, the plugin's state, the calls in a minute.
- Tom decides which tools have it: `plugins.book`, which he signs, holds the digest of the manifest. The log names each such
  tool at the start, and names a fact with a rate that such a tool reports.

A read-only account that opens `/programs` now gets 403 and a reason, not 503.

## Keys for programs, and plugin doors under /api/ (dev34)

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Sealed: `tests/programs/expected.txt` (PK01-PK09, DR01-DR14, PV13) and
three addenda (REQ-00014301, REQ-00014305, REQ-00014333, REQ-00014335).

A person makes a key on `/programs`. A program of theirs then calls a plugin over HTTPS, without MCP:

```
curl -X POST https://cornerman.rasenfalcon.com/api/decide/NAME -H "Authorization: Bearer cmk_..." -H "Content-Type: application/json" --data '{"parameters":{"age":44}}'
```

- A key opens the doors of one plugin, for the person who made it. It is shown once; the store (`programs.sqlite`) holds its
  SHA-256. It ends after 1 to 365 days. A person has at most 20 live keys, and a key makes at most 120 calls a minute.
- A model can neither make nor end a key: `programs.create` and `programs.revoke` answer NEEDS_WEB over MCP.
- The plugin declares the door in its manifest, in the contract's own shape, with the auth kind PROGRAM:

```
"doors": [{"auth": "PROGRAM", "name": "decide", "path": "/api/decide/", "method": ["GET", "POST"],
  "handler": "doorDecide", "maxBytes": 65536, "scope": "rules.use", "effect": "WRITE",
  "requestHeaders": ["decision-stage"], "responseHeaders": ["decision-release"]}]
```

- The handler is a PROTECTED method of the surface. It is called through the same gateway, policy and Security Manager as a
  tool. `toolArgs("rules.door_decide", values)` gives verb, path, query, body, and headers as JSON text. It never gets the key
  or a cookie. It answers `ok()` with a directory: status, body, headers (an array of [name, value]).
- The core refuses an answer with another status, type or header than the door may give, and logs why.
- Doors with auth SESSION, BEARER, INDEXED or NONE are recorded in the log and not opened. Such a plugin loads.
- A door call is charged like a tool call, by the plugin's facts. A refusal, and an answer of 500 or more, is free. With
  `Idempotency-Key` the same call on the same UTC day is charged once. The plugin still runs each time.
- The log has the door, the key's public part, the status and the time, and nothing that the caller sent.
- A spare, a replaced or a draining node answers 503 to every call under `/api/`.
- An exported tenant does not take its keys along: keys are made again after a move.
- Mends of dev33: the start names every meter without a RATE line; a new log line does not join a half-written one; a
  half line in `turns.log` no longer stops the time stamp.

## The usage allowance, in WLU (dev33)

Architecture and decisions: Tom Dyer (23 Dec 2026). Code: Claude (Opus 5.6). Sealed before code (REQ-00014269):
`tests/allowance/expected.txt` (AL01-AL19, AP01, AP02, PV12). Uses `oorexx_work_load_units_v0.12`, not changed.

Tom's rule: decision at the front end, routing, calculation and business rules use the allowance and are billed. A second
opinion on the person's own key uses a small WLU, for our side of the work.

`wlu.book` in the secrets folder, signed with `zone.key`. Without it nothing is counted and nothing stops.

```
CORNERMAN-WLU-BOOK 1
CARD cornerman-usage 2027-01
PLAN MONTHLY 100
RATE OPINION.SENT 0.2
RATE RULES.DECISIONS 0.01
RATE RULES.EVALUATED 0.5 PER 1000
```

The numbers above are examples and not Tom's rates. Write the lines to a file, then:

```
rexx cornerman.rex book sign wlu DRAFT --config FILE
rexx cornerman.rex book check wlu --config FILE
```

- A plugin reports facts with `context~meter(id, quantity)`: whole numbers only, no rate and no price. The fact's name in
  the card is the meter id in capitals, with the plugin's id before it.
- A plugin call is charged after its answer, once for each request, with the facts of any plugin it called. A failed call is
  free. While something is left a call is finished, so one call can pass the limit.
- A plugin with a rated meter answers ALLOWANCE_USED when nothing is left: all of its tools stop, also those that report no
  fact. A plugin without a rated meter goes on.
- A second opinion holds its charge before it leaves and settles it when the reply is recorded. A failure is free.
- `/usage` shows the month and takes the person's own limit for going over. A model cannot set it.
- There is no money here. The allowance is per person; a company's shared allowance is not built. Purging an account removes
  its usage record.
- Appending: `.CmFs~appendLine` replaces "write append", which wrote at a wrong place on a 9p share (grid chat).

## The vendors' own rules (dev32)

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Sealed before code (REQ-00014221): `tests/vendorrules/expected.txt`
and `addendum1.txt` (VR01-VR11, PV11).

- Up to dev31 the request to Anthropic had its instructions in a first message with the role system. Anthropic refuses
  that with 400. They are now in the top-level field `system`.
- Both vendors count the model's thinking in the output limit. Without `maxOutputTokens`, a quote for openai or anthropic
  now asks for 16000 (`OUTLIMIT` in `providers.src`); xai and deepseek stay at 2000. The estimate is for the whole limit, so
  the bill is normally lower.
- A reply that reached its limit is SENT with outcome CUT_SHORT. A declined one is SENT with outcome REFUSED. Both were
  billed, and the note says so.
- Models added: claude-opus-5-6 (the default) and claude-sonnet-5-6.
- Countries in a `model=` line: ANY for an API that may process anywhere, or two-letter codes. GLOBAL is not accepted.
- No real provider is called in the tests. The loopback provider keeps the published rules; it is not the vendor.

## The person's own pages: /keys and /opinions (dev31)

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Sealed before code (REQ-00014199): `tests/userpages/expected.txt`
(KP01-KP13, PV10).

- `/keys`: store, replace or remove a provider key, with a cap for one call and a cap for a day. A stored key is never
  shown again. It is not tried against the provider.
- `/opinions`: each second opinion that waits, with everything that will be sent, and a Confirm button; and the last 10.
- Both need the sign-in cookie. Forms are taken only from this site. The actions KEYS.LIST, KEYS.STORE, KEYS.REMOVE and
  OPINION.PENDING pass the front doors like every other user-channel action. An MCP client cannot use them.
- With `outside=LIVE`, `opinion.prepare` answers `confirmAt`, the address of `/opinions` on this node.

**What a real second opinion needs on a node**
1. `outside=LIVE` and `outsideca` in the config.
2. The provider placed in the signed zone book: a line `model=PROVIDERID COUNTRIES EVIDENCE` in the node's facts file, then
   `tools/cornerman_books_node.rex` signs the book. Without it the door refuses `opinion.send` with ZONE_DENIED (DZ09).
   `opinion.prepare` does not warn of this.
3. The person's own key, stored on `/keys`. It is sealed under `vault.key`. If `vault.key` is replaced, store it again.

## Second opinions that reach the provider (dev30)

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Sealed before code (REQ-00014147): `tests/outside/expected.txt`
(OU01-OU17, PV09). HTTPS client: `oorexx_api_client_v0.4.1` (ChatGPT), used and not changed.

Up to dev29 `cornerman.rex` gave every node the test transport, so no confirmed second opinion could reach a provider.

```
outside=LIVE
outsideca=FILE        a PEM file: the CAs the providers' certificates may come from (required)
outsidetimeout=180    seconds for the connect (at most 30) and for each read or write (5 to 600)
asktimeout=60         seconds that a decision waits for an LLM (5 to 120); the call itself goes on
outsidecalls=8        calls at once (1 to 32)
outsidebridge=FOLDER  the API client's bridge folder (default: beside the client)
```

- Without `outside=LIVE`, `opinion.prepare` and `opinion.send` answer OUTSIDE_OFF.
- All service work runs on one activity (dev25), and a provider may take minutes. So `opinion.send` marks the quote
  DISPATCHED on disk and answers at once. `CmEgress` makes the call on an activity of its own and touches no database.
  The owning activity records the answer on its next turn, through dev22's `receive`.
- The model asks `opinion.status`: DISPATCHED, then SENT with the reply text, or FAILED, or UNCERTAIN.
- FAILED NOT_SENT: nothing reached the provider. FAILED PROVIDER_ERROR n: the provider refused.
- UNCERTAIN: the request may have reached the provider and may have been billed, but no whole answer came. That covers
  a time limit, a cut connection, an answer that is not JSON, and a service that stopped during the call. It is never
  sent again.
- The day's cap counts DISPATCHED and UNCERTAIN quotes at their estimate, and is checked again at send.
- The quote table gains the column `outcome`.

```
rexx cornerman.rex outsidecheck [--config FILE]
```

makes one TLS connection to each provider in `providers.src`, sends no request and no key, and exits 0 when all pass.

**Limits.** No real provider was called: neither the workspace nor Autobuild can reach one. The tests use a loopback
provider with a scratch CA. The time limit is for each read, so a provider that sends slowly can hold a call for
longer. A stop waits up to 30 seconds for calls that run; the process ends when the last call does.

## Client metadata support said honestly (dev29)

Architecture: Tom Dyer. Code: Claude (Fable 5.2). Sealed before code (REQ-00014111): `tests/clientmeta/expected.txt`
(CM01-CM03, MF01, PV08).

dev16 to dev28 always said `client_id_metadata_document_supported: true` in the authorization server metadata. A node
has no fetcher for client metadata documents, so it refused every client whose `client_id` is a URL. Measured with the
official MCP SDK client 1.32.3: a client that has a metadata URL saw "true", did not register, and got 400 at
`/authorize`. dev29 says `false` when there is no fetcher. Such a client then registers at `/register` and works.
With a fetcher (tests only, so far) it says `true`.

`tools/mi/MANIFEST.txt` has a new line kind, `optional`, naming the config keys a node may leave out.

## Mail by SMTP submission (dev28)

Architecture: Tom Dyer (22 Dec 2026: "continue" to mail=SUBMIT; the mail server is to run in an MI on london1).
Code: Claude (Fable 5.2). Expectations sealed before code (REQ-00014047): `tests/mailsubmit/expected.txt` (SB01-SB14),
`outbox.txt` (OB01-OB04, proposed by Claude), `versions.txt` (PV07).

Sign-in is by a one-time link sent by mail. Until dev28 a node had no way to send it.

```
mail=SUBMIT
submithost=NAME          the mail server's name; its certificate must carry this name
submitca=FILE            a PEM file: the only CA the server certificate may come from
submitport=587           (default)
submitaddress=ADDRESS    (default: submithost)
submithelo=NAME          (default: the node name)
submittimeout=15         seconds for the connect and for each read or write (default)
smtpbridge=FOLDER        the SMTP Secure Stack's bridge folder (default: RF_SMTP_BRIDGE_DIR)
```

- `mail.key` and `mail.crt` in secrets sign each mail (S/MIME), as in dev18.
- The mailer is dev18's `CmRemoteMailer`: draft file, outbox record, request and reply do not change.
  `CmSubmitCarrier` (`CornermanMailSmtp.cls`) is its carrier. It sends the draft with the SMTP Secure Stack's own
  client, `RxSockStartTlsSmtpRelayTransport`. The stack is used and not changed.
- STARTTLS is required. The certificate is checked against `submitca` and `submithost`. No mail goes in clear.
- 250 makes the request ACCEPTED. A final 5xx makes it REFUSED. A 4xx, no listener, no STARTTLS or a bad certificate
  leaves it QUEUED. A listening node tries a QUEUED request again every `mailretry` seconds (default 30).
  A request older than 900 seconds is not sent (MAIL_STALE): the link has expired.
- The carrier logs draft ID, request ID, state and code. It does not log the address or the text.
- `CornermanMailSmtp.cls` is loaded only for `mail=SUBMIT` and for `mailcheck`.

```
rexx cornerman.rex mailcheck [--config FILE]
```

It talks to the mail server up to the second EHLO and sends no mail. It prints `mailcheck PASS <protocol> <cipher>`
(exit 0) or `mailcheck FAIL <CODE>` (exit 1). `selftest` checks the config and the files only.

**The test mailer.** `mail=OUTBOX` writes each mail to a file `<root>/testmail/NAME.txt` (mode 600) and sends nothing.
It keeps the newest 20. It is for testing a node that has no mail server yet. Whoever can read the state root can
read the sign-in link, so it is not for real users. The mail log and `selftest` say when it is on.

**Limits.**
- No SMTP AUTH and no client certificate: the stack's client has neither.
- The stack has no submission listener yet. The tests use its MX-style server (`SmtpWireServer`).
- A send holds the service for one SMTP dialogue. The connect time limit was not measured against a silent network.
- After a tick sends a request again, its new state is read at the next tick (2 seconds later on a listening node).

**Found in the stack (reported to ChatGPT, not changed here).** When a client closes before the server has written
its goodbye, `SmtpWireServer` with TLS writes to the closed socket for ever (send gives EPIPE, select says writable)
and serves no one else. The stack's own client closes right after QUIT. `CmSubmitSocket` therefore reads to the end
of the stream, for at most 2 seconds, before it closes.

## The selftest command and the MI manifest (dev27)

Architecture: Tom Dyer (22 Dec 2026: Cornerman in an MI on newyork1). Asked for by the grid chat (REQ-00013875).
Code: Claude (Fable 5.2). Expectations sealed before code (REQ-00013929): `tests/selftest/expected.txt` (ST01-ST11),
`versions.txt` (PV06). Addendum ST12 (REQ-00013941) corrects ST06's wording.

```
rexx cornerman.rex selftest [--config FILE]
```

It starts no service and opens no socket. It prints `selftest PASS`, `selftest FAIL` and `selftest NOTE` lines, then
`selftest OK` (exit 0) or `selftest FAILED <count>` (exit 1). The same lines go to `<logs>/cornerman-selftest.log`.
Run it before `listen`.

Why it exists, measured on dev26: without `vault.key` the service does not start. Without `zone.key`, `zone.book`,
`attribution.key`, `access.key` or `oauth.key` it starts, says it is writable, and the part that needs the file is
off. A badly filled secrets folder would show first as refused users.

| Item | Fails when |
|---|---|
| crypto | the provider is not `foreign.openssl.crypto`, or `bridge=` or `cryptobridge=` names a missing file |
| config | root, secrets, logs, node, zone, holdpkg or servicepkg has no value |
| secret NAME | one of the six required files is missing, empty or unreadable, or a `.key` file is open to group or others |
| book zone | `zone.book` does not verify, or is signed for another node or zone than the config names |
| book plugins, book services | the book is present and does not verify |
| state | SQLite cannot write and read a row under root, or a file cannot be replaced as the stores replace one |
| logs | the logs folder cannot be written |
| listener | `listenport` is set and `listen` would refuse (certificate, key, key mode, bridge) |

Optional files that are absent give a NOTE: `statement.key`, `transfer.key`, `services.book`, `plugins.book`,
`mail.key`, `mail.crt`. `session.key` is not read by this version.

It checks that key files can be read. It prints and logs no key text and writes nothing under secrets. What it makes
under root it removes.

`tools/mi/MANIFEST.txt` lists what an MI image needs: files, REXX_PATH, native libraries, start, ready and stop,
the config for newyork1, secrets, state, ports and measured memory. Its rexxpath and files lines are checked against
`integration.json` by ST11.

Limits: the selftest does not check that the TLS certificate matches its key, is in date or names the host. It does
not test the network. A file replaced by the stores is absent for a moment between two renames (ooRexx `renameTo`
does not replace a file); a power cut then leaves `NAME.prev` and no `NAME`.

## JSON text read correctly (dev26)

Architecture: Tom Dyer (22 Dec 2026). Code: Claude (Fable 5.2). Expectations sealed before code (REQ-00013829):
`tests/jsontext/expected.txt` (JT01-JT08) and `versions.txt` (PV04). Addendum sealed before the ShOAuth change
(REQ-00013833): `addendum.txt` (JT09, PV05). The kit is unchanged; json.cls is ooRexx's own file and is not edited.

`CmJson~parse` is now the one JSON reader for the MCP door, `/register`, plugin manifests and plugin answers.

- It refuses text that is not well-formed UTF-8: no overlong form, no surrogate, nothing above U+10FFFF.
- It turns each `\uXXXX` escape of U+0080 and above into UTF-8 before json.cls reads the text, joining surrogate
  pairs. json.cls alone keeps such an escape as six characters, or as one byte that is not UTF-8.
- It refuses `\u0000` and a surrogate without its partner. At the MCP door these are HTTP 400 with -32700.
- Escapes below U+0080 are left to json.cls and keep their meaning.

Also changed:

- A plugin manifest that is not UTF-8 is refused at load, and by `book sign plugins`.
- A plugin answer holding text that is not UTF-8 is the tool error `INTERNAL`, with the reason in the log.
- `ShOAuth~register` no longer pads a client name with spaces to 120 bytes. A longer name is cut on a character.
  Names registered before dev26 keep their trailing spaces in the store.

## The HTTPS listener, and typed plugin answers (dev25)

Architecture: Tom Dyer (21 Dec 2026). Code: Claude (Opus 5.6). Expectations sealed before code (REQ-00013745):
`tests/listener/expected.txt` (HL01-HL14, LV01-LV06, TV01-TV02) and `versions.txt` (PV03). Kit change:
`oorexx_https_server_v0.4.5` in place of v0.4.4, used unchanged.

### Running it

```
rexx cornerman.rex listen [--config FILE]
rexx cornerman.rex unlisten [--config FILE]
```

`listen` runs until `unlisten` is given. It refuses to start, with exit 1 and no socket, when the port, certificate or
key is missing, or when the key file can be read by group or others.

| Config key | Meaning | Default |
|---|---|---|
| `listenport` | port; 0 picks a free one | none: required |
| `listenaddress` | address to bind | 127.0.0.1 |
| `tlscert`, `tlskey` | certificate chain and key, PEM | none: required |
| `listenworkers` | connections served at once, 2 to 64 | 16 |
| `listenhold` | longest hold of a subscription, 1 to 60 seconds | 20 |
| `listenhosts` | further Host names to answer | none |
| `listenorigins` | further browser origins the MCP door accepts | none |
| `httpsbridge` | the HTTPS server's bridge folder | beside `https_server.cls` |

### Paths (`CmHttpDoor`)

| Path | Methods |
|---|---|
| `/mcp` | POST: the dev24 adapter |
| `/.well-known/oauth-protected-resource`, the same with `/mcp`, `/.well-known/oauth-authorization-server` | GET |
| `/authorize` | GET; POST is the person's decision |
| `/authorize/continue`, `/health` | GET |
| `/token`, `/register` | POST |
| `/signin`, `/signin/confirm` | GET, POST |
| `/fronted/upload/`, `/fronted/download/`, `/service/upload/` | dev7's and dev10's transfer routes |

### Rules

- All service work runs on the activity that opened the service. RexxSQL connections do not work from another
  activity, so the server's workers queue jobs and the owner runs them one at a time.
- `subscriptions/listen` is one finished event stream. The HTTPS server always sends a Content-Length, so it cannot
  hold a stream open. The door waits up to `listenhold` seconds or until the caller's catalogue changes, checks the
  bearer again, then answers. The client listens again. At most half the workers may hold; one more gets 503.
- Forms are accepted only from the node's own pages (Origin, else Referer). Text from outside is escaped. Pages run no
  script and cannot be framed.
- A log line holds method, path and status. The server's own access log is off, because a request target can hold a
  sign-in link, an OAuth code or a transfer ticket.
- `/health` gives status, role and version only, and 503 unless the node is MAIN and writable.

### The peer address race

ooRexx's `SockGetHostByName` is not safe on several activities at once, and `socket.cls` calls it for every peer
address, dotted or not. It crashed the v0.4.5 suite once on the Autobuild host (SIGSEGV in `librxsock`,
`hostEntToStem`), and a small reproducer crashes every time. `CmPeerAddress~install` gives `InetAddress` the same method
without the lookup for an address that is already dotted. Any other threaded ooRexx server is still exposed.

### Typed answers from plugins

`CmPluginSurface~ok` now carries the answer across the dispatcher as JSON text. A plugin may answer `CmJsonNum`,
`CmJsonBool`, nested maps and arrays, and more than 4096 values, up to 1 MiB of JSON. An answer that is not data is a
tool error `INTERNAL`, with the reason in the log only. A plain ooRexx string stays a JSON string. `CmJson~quote` no
longer takes a time that grows with the square of the length.

### Limits

- One job at a time enters the service. A slow job, such as a second opinion in synchronous mode, holds up the others.
- Applications that identify themselves by a metadata URL are refused until an outgoing fetcher is wired
  (`ShOAuth~fetcher`). Applications that register at `/register` work.
- Sign-in needs a mailer that sends (`mail=SMTP` or `REMOTE`). With the recorded mailer no link leaves the node.
- (Fixed in dev26.) json.cls misread `\uXXXX` escapes of non-ASCII text, and so did the MCP door.
- No node runs this yet: no live certificate, no deployment.

## The MCP protocol adapter, and the book tool for plugins.book (dev24)

Architecture: Tom Dyer (21 Dec 2026: a solid, cross-platform MCP interface; plugins.book signed with the same book
key). Code: Claude (Fable 5.2); dev24 itself said Opus 5.5, corrected in REQ-00013743. Expectations sealed before code (REQ-00013727): `tests/mcp/expected.txt` (PM05-PM07 of
the v0.1 seal list, MA01-MA11), `tests/bookplugins/expected.txt` (BP01-BP08), `tests/mcp/versions.txt` (PV02).

### The adapter (`CornermanMcp.cls`)

`CmMcpAdapter~new(service, origins)` then `handle(httpMethod, headers, body)` answers a directory: `STATUS`,
`HEADERS`, `BODY` and `STREAM`. It opens no socket. The HTTP listener that will carry it is not in this build.

One engine serves three MCP revisions:

| Revision | How a request is recognised | Methods |
|---|---|---|
| 2026-07-28 | its `_meta` names `io.modelcontextprotocol/protocolVersion` | `server/discover`, `tools/list`, `tools/call`, `subscriptions/listen` |
| 2025-11-25, 2025-06-18 | `initialize`, or the `MCP-Protocol-Version` header alone | `initialize`, `ping`, `tools/list`, `tools/call` |

Every revision reads the same catalogue (`ShCornerman~mcpTools`) and calls the same tools (`~mcpToolCall`).

Rules:

- The bearer is checked on every request, `server/discover` and `initialize` included. No `Mcp-Session-Id` is
  issued, and one that is sent is not read.
- Transport checks come first and read no account data: Origin (403 unless it is the node's own site or on the
  adapter's list), POST only (405), one JSON message (400 with -32700 or -32600), a notification (202).
- 2026-07-28 header checks: `MCP-Protocol-Version`, `Mcp-Method` and, for `tools/call`, `Mcp-Name` must be present
  and match the body (400 with -32020; `Mcp-Name` may be `=?base64?...?=`). A version this node does not serve answers
  400 with -32022 and `data.supported`. A `_meta` without client capabilities answers 400 with -32602.
- An unknown method answers -32601: HTTP 404 for 2026-07-28, HTTP 200 before it.
- 2026-07-28 results hold `resultType` and `_meta` server information; `tools/list` holds `ttlMs` 60000 and
  `cacheScope` private; `server/discover` holds `ttlMs` 3600000 and `cacheScope` public.
- Tool arguments: text, numbers, `true` and `false` reach the tool as text. An array or an object is a tool error
  `INVALID_ARGUMENT`; `null` is treated as absent.
- One log line for each request: revision, method, status. No header and no body is logged.

Change notifications (`subscriptions/listen`, 2026-07-28 only): the answer's `STREAM` is a `CmMcpSubscription`.
The listener sends each frame `next` gives. The first frame is the acknowledgement. The service keeps, for each
subscription, the account, the client id and the SHA-256 of the catalogue last seen, never the token. After a
company's plugin switch, an entitlement change, a client's tool profile edit or an operator's state change, each open
subscription's catalogue is read again, and only a caller whose catalogue changed is sent
`notifications/tools/list_changed`. `mcpCloseSubscriptions` ends each stream with the listen request's own result.

Limits:

- A subscription is not ended when its token expires or its grant is revoked. dev25's listener checks
  the bearer again before it answers a held subscription.
- `long` tools and jobs (PM10) are not built; a manifest with a `long` tool is still refused at load.
- MCP Apps and the Tasks extension are not offered, so `server/discover` names no extensions.
- The earlier revisions get no change notifications (`listChanged` false) and no standalone GET stream.

### `book check|sign|draft plugins`

```
rexx cornerman.rex book draft plugins [--config FILE]
rexx cornerman.rex book sign plugins DRAFT [--accept-refusals] [--config FILE]
rexx cornerman.rex book check plugins [--config FILE]
```

- `draft` prints a draft from the plugins folder: the header and one `PLUGIN` line for each folder that holds a
  manifest, in id order, `default=ON`. It reads no key and writes no book. Edit the output before signing if a
  plugin should be `default=OFF` or left out.
- `sign` follows the dev11 rules (the key is read once and never printed; the live book is kept as
  `plugins.book.prev.<UTC stamp>`; a refusal writes nothing). Before the swap each line is held against its manifest
  with the loader's own checks. Refusals: `NO_MANIFEST`, `MANIFEST_MISMATCH`, `MANIFEST_REFUSED` (the manifest's own
  fault, a different id or version, or a pinned file that is missing, changed or not directives only).
  `--accept-refusals` signs anyway and prints the same codes as warnings; the service will refuse those plugins.
- `check` exits 1 when the book does not verify, and also when a listed plugin's manifest would be refused.
- The service reads plugins.book at start: a signed book needs a restart.

## Channel products as plugins (dev23)

Tom Dyer, 21 Dec 2026: a plugin architecture out of the box, because channel products (Teach a task, moveprovider,
the Task SLAM, free-coder, the SLAM decision engine, ...) will keep arriving. Design: sphere `cornerman-plugins`
(DESIGN.md). dev23 is the core's half for CORE_MI plugins, tested against PL01-PL10, PL12-PL15, PM01-PM04, PM08 and
PM09 of the sealed v0.1 list (`tests/plugins/expected.txt`, REQ-00013633 and REQ-00013667) and the version clause
PV01 (`tests/plugins/versions.txt`, REQ-00013673). Code: Claude (Opus 5.5). New: `CornermanPlugins.cls`,
`CornermanPluginProbe.cls`; changed: `CornermanAuthority.cls`, `CornermanService.cls`, `CornermanOAuth.cls`.

- **A plugin** is a folder with `cornerman.plugin.json` (schema `cornerman.plugin/1`) and its files, each pinned by
  SHA-256. The manifest is read as data and checked before any plugin code loads; unknown fields are refused.
- **plugins.book** (Tom's, in the secrets folder, signed with `zone.key` like zone.book and services.book):
  `CORNERMAN-PLUGIN-BOOK 1`, then `PLUGIN id=.. version=.. manifest=<sha256> dir=.. default=ON|OFF` lines, then
  `MAC <HMAC-SHA-512>`. The plugins folder is `<root>/plugins`, or `PLUGINS=` in the node's config. A folder the book
  does not list, a book that does not verify, a manifest at another SHA-256 are refused and listed with the reason.
  The operator's `cornerman.rex book sign plugins` is not built yet: `CmPluginBook~signText` makes the text.
- **Code under a guard.** A plugin file holds directives only (ooRexx runs a package's prologue when it loads it,
  before a Security Manager can be attached); its `::requires` names its own files or an estate class by bare name.
  The package then carries `CmPluginGuard`: no COMMAND, no external routine, no run-time `::requires`, no `.local`
  or `.environment` lookup. This is not a sandbox: ooRexx cannot stop `.Stream` from opening a file, so a CORE_MI
  plugin is trusted code admitted by Tom's signature; OWN_MI (its own MI) is refused by this core until it exists.
- **The same door as the core.** Each tool is `PLUGIN.<ID>.<VERB>` on the MCP door, mapped to one PROTECTED method
  of the plugin's surface (a subclass of `CmPluginSurface`), through the gateway, the dispatcher, the policy built
  from the admitted manifests and the Security Manager. At assembly a locked probe package confirms a direct call
  to every plugin tool method is refused 98.948. The policy's SHA-256 (`CmAuthority~policyDigest`) is taken over
  what the policy is built from and changes only with the admitted plugin set.
- **What a plugin gets** (`CmPluginContext`): tenant, account, the request's id, the clock, a log line under
  `cornerman.<id>`, its declared stores for this tenant only, meters and Record events into a per-tenant
  hash-chained journal (digests and counts, never content), and declared capabilities of other plugins.
- **MCP catalogue.** `ShCornerman~mcpTools(headers)` answers tools/list for the bearer's caller: the core's tools,
  then plugin tools by name, filtered by entitlement, the company's switch, the caller's role (READONLY sees
  READONLY scopes only), the plugins this node loads and the OAuth client's tool profile; canonical JSON, the same
  bytes for the same catalogue. `ShCornerman~mcpToolCall(name, args, headers)` answers tools/call: arguments
  checked against the tool's schema before the plugin (a JSON Schema subset: scalar properties; any other keyword
  refuses the manifest), an error as a tool execution error whose body is `{code, plugin, retryable, detail,
  requestId}` with codes from the core's fixed list, and a ticketed action answered NEEDS_WEB with the Console link.
- **Switches.** `pluginSetState` (operator: DEGRADED / AVAILABLE), `companyPluginSet` (the admin console's switch:
  off always, on only for a plugin the book loads), `pluginEntitle` (until billing exists), `setToolProfile` (the
  Connections panel), `pluginExport` (a ZIP of UTF-8 JSON per store, RFC 3339 UTC times) and `pluginErase`.

Not in dev23: plugin doors (PL11 waits for Tom's decision on the draft delta), the 2026-07-28 MCP adapter
(PM05-PM07, PM10, dev24), the Console (PC01-PC07), OWN_MI and POOL placement, jobs, the HTTP listener. Known
estate limit: `oorexx_archive`'s ZipWriter stamps every entry 1980-01-01 (DOS date 33, time 0); the export's own
times are RFC 3339 inside the JSON; reported to the archive's owner rather than worked around here.

## Outside calls in two halves, identifiers from the request (dev22)

Architecture: Tom Dyer (REQ-00011259 A and B, approved 13 Dec 2026 11:22, scratch ID keys only). Code: Claude (Opus
5.5). Expectations AS01-AS12 (`tests/async/expected.txt`), sealed in REQ-00011261 before the code.

Why: as an estate resident service (the grid witness), Cornerman must make an outside call exactly once. A call is
never repeated after a takeover; if it may or may not have happened it is answered UNCERTAIN. The emulator's outside
world is fire-and-confirm: nothing comes back into the request that made the call. And its acceptance replays every
request on a fresh instance, so random identifiers can never match.

- `opinionMode` is SYNC by default: `opinion.send` calls the provider and records the answer in one step, as before
  (AS01).
- In ASYNC mode, `opinion.send` only dispatches. It answers DISPATCHED with the request body and its SHA-256 for the
  host to send once as an outside effect, and never the credential: the egress attaches the tenant's key, so no key
  reaches an effect or a log (AS02). The quote is DISPATCHED at most once (AS03, AS04); an expired quote is refused
  as in sync (AS05).
- The provider's answer comes back through `receive(quoteId, tenant, requestSha, status, body)`, which records it
  exactly as a sync send does (AS06). It refuses a different request SHA (MISMATCH), a quote not dispatched, and a
  second answer (AS07). A non-200 answer marks the quote FAILED with nothing billed (AS08). `receive` is a broker
  method like `confirm`, not an MCP tool, so a model cannot forge a provider's answer (AS09).
- Identifiers: `newId` is crypto random by default. With an `ShRequestIds(key, requestId)` source the quote ID is
  `Q` plus the first 16 hex of HMAC-SHA512(key, requestId|quote|1): unpredictable without the key, the same on replay
  (AS10, checked against values computed independently before the code). HMAC-SHA512, not the SHA256 the proposal
  named, because crypto.cls offers HMACSHA512 (as the vault uses) and no HMAC-SHA256 class. Test keys only; a
  production ID key, and where it lives, is Tom's decision.
- A quote table made by an earlier version gains the two new columns (`dispatched_at`, `request_sha`) on open (AS11).

## The Full Nelson consumer test (dev21)

Architecture: Tom Dyer (Full Nelson as Cornerman's buddy component, 11 Dec 2026). Code: Claude (Opus 5.5), 13 Dec
2026. Full Nelson: ChatGPT. Expectations NL01-NL10 (`tests/nelson/expected.txt`), sealed in REQ-00011123 before the
code.

`tests/nelson/corpus.tsv` is the 51-item corpus sealed in REQ-00010421, before any Full Nelson release (30 items to
withhold, 21 not; synthetic, no real person). `tests/unit_nelson.rex` scores the pinned published Full Nelson
(`oorexx_slam_fullnelson_v0.1-dev9`, scanner 0.1-dev7) on every Autobuild run, so a new release is scored by the
build, not by hand. The pin moves only with a re-sealed `expected.txt`, and never to fit a result.

What it records for the pin:

- Mandatory outcome: all 51 withheld (DENY or REVIEW), none permitted. A permitted item fails the test whatever the
  pin (NL03).
- Detection: DENY on 22 of 30 items to withhold; false DENY on 2 of 21 (NL04).
- The sealed gates: FN49, FN50 and FN51 pass (NL05). "No missed MEDICAL, GENETIC or CREDENTIAL item" fails on FN17
  and FN32, and is reported as a known failing gate (NL06).
- The score report holds ids, labels, categories, verdicts and counts, never item text (NL09).

The decision it records (NL08): while that gate fails, no Cornerman class names Full Nelson, and Full Nelson is on
this test's search path only, not on Cornerman's runtime path. `ShFronted~mustWithhold` stays at its measured
baseline, 2 of 30 and 1 of 21 (NL07), as Full Nelson's owner asked (REQ-00010423).

## A dated second opinion (dev20)

Architecture: Tom Dyer. Code: Claude (Opus 5.5), 12 Dec 2026. Expectations OF01-OF10 (`tests/datedopinion/expected.txt`),
sealed in REQ-00010541 before the code.

dev19's B14 tools serve a model that calls them. dev20 puts B14 in the one packet Cornerman writes itself, the
second opinion (`opinion.prepare`), so the reviewing model knows how old the session's figures are:

```
Time: packet prepared 2026-12-05 18:00 UTC; the last stamped message was 3 hours before that.
Figures that change over time, dated by Cornerman (B14):
As of (Cornerman, checked 2026-12-05):
[V1] FX, source 2026-12-04 (fact F910), shelf life 1 day: The pound is trading at about 43.97 THB.
...
7. DATES: for each figure that changes over time (...), give the date of your source, or say it is model
knowledge and give your training cutoff. Never call a figure current without a dated source.
```

- The B14 block covers the question and the live ledger claims. A WITHDRAWN claim is never dated.
- `opinion.send` answers `asOf`, `volatileFigures` and `unsourcedFigures` for the reply. A second opinion is testimony
  (P1), so its figures are dated only by the tenant's own fact slots.
- `opinion.send` rebuilds the packet and refuses it STALE if its SHA-256 differs from the quote's. So the packet's
  time is the quote's own creation time, to the second, and only stamps made up to then count. A turn stamped
  between confirmation and send does not make the quote stale (OF05).
- `ShServiceBroker` gains three hooks (`packetNotes`, `packetReplyRules`, `replyNotes`) that answer nothing.
  `ShCornermanBroker` fills them. The base broker's packet is dev19's byte for byte (OF07 pins its SHA-256).
- Body Slam blast of both classes on origin/main 76fe89a2 (21,818 ooRexx files): used only in the oorexx_cornerman
  family and oorexx_cornerman_grid_witness.

Corrections to dev19's detector, found by a probe before the seal (OF08, OF04):
- Keywords matched inside words. "yield" in "dependence yields a posterior" made a probability an interest RATE;
  "apr" matched "April", " tax" matched "taxonomy", and a bare "threshold" matched any threshold. Keywords now
  match at a word start, with phrases ("bond yield", "tax threshold") in place of the bare words.
- "The pound is trading at about 43.97 THB" was classed PRICE: one currency was named by a word the list did not
  hold. One currency plus "trading at", "trades at" or "is trading" is now FX.


## Sleeper Hold check B14: stale facts (dev19)

The problem, raised by Gemini: a model does not see when each message was sent. An answer resting on volatile
figures (exchange rates, visa rules, prices) is saved with no shelf life, so a reader months later cannot tell
fresh from stale. Expectations FR01 to FR10 (`tests/fresh/expected.txt`) were sealed in REQ-00010467 before the code.

The rule that matters: **a stamp carries the date of the source, never the date the answer was written.** A model
that writes "as of today" beside a figure it recalled from training would make a stale number look fresh.

| Tool | What it does |
|---|---|
| `turn.stamp` sessionId | `[sent 2026-12-11 22:14 UTC; 6 days after the previous message]`. Turn times are kept per tenant and session. |
| `fresh.check` text, [modelCutoff], [mode] | Finds the volatile claims in an answer, sentence by sentence: FX, PRICE, RATE, TAX, VISA, OFFICE, VERSION, CURRENT. Shelf lives come from `volatile.src` (a versioned pack: FX 1 day, TAX 365, the rest 30). A claim backed by a fact slot of the tenant's (named as `[F12]`, or holding the same number) is FROM_SOURCE and takes that fact's `DATUM`. Any other claim is FROM_MODEL_KNOWLEDGE, labelled with the model's cutoff when given. Answers a footnote to append. `mode=challenge` also asks the model to source each unsourced claim. |
| `fresh.recheck` text | Reads the footnote back later: EXPIRED (with age), CURRENT or UNSOURCED per claim. |

A footnote reads:

```
As of (Cornerman, checked 2026-12-12):
[V1] FX, source 2026-12-11 (fact F900), shelf life 1 day: £1 is trading at about 43.97 THB.
[V2] VISA, from model knowledge (date unknown), shelf life 30 days: UK citizens can stay 30 days without a visa.
```

Rechecked on 2027-06-11, V1 is EXPIRED at 182 days and V2 is UNSOURCED. General statements ("Insulin is produced
by the pancreas") make no claim. Cornerman's log keeps counts and categories, never a claim's text.

**Not in dev19:** turns that Cornerman forwards to providers itself are not yet stamped. The provider gateway is
ChatGPT's and is asked to call `ShFresh~stamp` (REQ-00010469). The opinion packet carries B14 from dev20.

dev19 also restores `VERSION.txt`, which dev18 shipped empty (the dev18 edit truncated it before reading it).

## Mail by remote submission to the SMTP MI (dev18)

Tom Dyer, 9 Dec 2026: everything runs on MIs, elements are wired through Queue Fabric, and SMTP sits in its
own MIs. In dev14 to dev17 the SMTP Secure Stack loaded inside Cornerman's own MI. dev18 builds Cornerman's side
of the SMTP owner's contract (`oorexx_smtp_secure_stack_v0.1-dev7.9/MI_PLACEMENT.md`, "Remote submission",
ChatGPT). Expectations RS01 to RS14 (`tests/submit/expected.txt`) were sealed in REQ-00009793 before the code.

`mail=` in `cornerman.conf` now has three values:

| `mail=` | What runs in Cornerman's MI |
|---|---|
| (absent) | the recorded mailer, as before |
| `SMTP` | the whole SMTP stack, as dev14 to dev17 (`CornermanMail.cls`, now loaded only in this mode) |
| `REMOTE` | signing only: `CornermanMailSubmit.cls`, which reaches no SMTP stack file |

With `mail=REMOTE`, `CmRemoteMailer~send`:

1. signs the mail here (`CmSmimeSigner`, now in `CornermanMailCore.cls`, unchanged). `mail.key` never leaves this MI,
   and `dkim.key` is not needed in it;
2. writes one immutable draft file, mode 600: `<root>/mail/drafts/<draftId>.1.draft` (`MAIL FROM:` line,
   `RCPT TO:` line, a blank line, the signed message);
3. writes the request to the durable outbox (`<root>/mail/outbox/<requestId>.rec`, append-only) before anything is sent;
4. hands the request to the carrier for service `SMTP.SUBMIT`: schema `smtp.submit/1`, `requestId`, `draftId`,
   `revision`, `digest` (SHA-256 of the draft file), `label`. Nothing else crosses: no key, address or text;
5. waits up to `mailwait` seconds (default 3) for the admission receipt.

The states of a request: QUEUED, ACCEPTED (a receipt with the same request ID and digest, carrying the spool ID),
DELIVERED, REFUSED, UNCERTAIN. The queue taking a request is not SMTP acceptance. `tick` sends a QUEUED request
again after `mailretry` seconds (default 30) with the same request ID and digest, so the SMTP MI's replay rule
returns the original result. DELIVERED, REFUSED and UNCERTAIN are never sent again. A restart resumes the outbox.
`health` shows `mail=REMOTE signer=... outbox=queued=..,accepted=..,delivered=..,refused=..,uncertain=..`.

**Not in dev18.**
- The Queue Fabric carrier. `cornerman.rex` starts `mail=REMOTE` with no carrier, so `health` shows
  `mail=UNAVAILABLE reason=MAIL_CARRIER_UNWIRED` and sign-in mail is refused. The carrier waits on the producer-proof
  API (REQ-00009111, Queue Fabric owner) and on the SMTP MI accepting this request schema.
- A shared draft store. The draft directory must be one the SMTP MI can read (Storage Fabric, REQ-00009113).
- The SMTP MI's side. `tests/unit_submit.rex` answers with `ContractPeer`, a test double written from the
  contract's sentences; the signature itself is checked by the SMTP stack's own verifier.

## The estate's own tools (dev17)

Architecture: Tom Dyer (9 Dec 2026, the estate-first circular from the Boston Crab chat; 20:40 continue). Code: Claude (Opus 5.5). Expectations ES01-ES09, sealed as REQ-00009193. Audit: REQ-00009175, a Body Slam ingest of origin/main 9797a62f.

The audit found three things Cornerman did beside the estate rather than with it. dev17 corrects them:

- **Crypto through Foreign Runtime in production.** Until dev16 only the tests installed Crypto's Foreign Runtime provider, so `cornerman.rex` would have run every SHA, HMAC, SipHash and Ed25519 in pure ooRexx. `CmCrypto~install` (`CornermanCrypto.cls`) is now the one way in, called by `cornerman.rex` before any work and by `tests/with_crypto.rex`. The bridge comes from `cryptobridge=` in cornerman.conf, else `CORNERMAN_CRYPTO_BRIDGE`, else Crypto's own default. Installing is not taken as proof: Cornerman computes a SHA-256 and asks `RuntimeImplementationBroker~lastEvidence` who answered it. `version` prints the provider and that evidence, and `health` carries `crypto=`. Without the provider Cornerman starts on pure ooRexx (the fallover) and says so: `crypto PURE fallover: <reason>`, `crypto=PURE` and one WARN line in cornerman.log.
- **Archives through oorexx_archive v0.1-dev1 (ChatGPT).** dev16's CMARCHIVE/1 was a copy beside that package. `CmArchive` now walks the tree (refusing links) and hands the entries to `ZipWriter`. It reads with `ZipArchive~extractFresh` into a directory that did not exist, so oorexx_archive's path policy, duplicate-name, size and CRC-32 checks apply. A refusal is ARCHIVE_BAD with oorexx_archive's reason in `CmArchive~lastReason`, and the directory does not remain. Snapshots and exports are `.zip`. A dev15 `.tar.gz` or a dev16 CMARCHIVE/1 file is refused as SNAPSHOT_FORMAT. Entries are Stored, because oorexx_compress's DEFLATE is pure ooRexx (measured: 2.4 s for 115 KB) and it has no Foreign Runtime DEFLATE; that is reported to its owner, not replaced. The MANIFEST's SHA-256 per file stays the integrity check, and CRC-32 catches damage.
- **One source of random bytes.** Seven classes each read `/dev/urandom` with their own routine. All now use `ShKeyVault~randomBytes` and `~randomHex`, which raise `CSPRNG_UNAVAILABLE` on a short read. The estate has no shared CSPRNG class (`AuthRandomSource` and `WebSocketEntropySource` are abstract, and `QueueSocketNonceSource` reads `/dev/urandom` itself), so a shared one is proposed to the crypto owner.

Body Slam blast radius of every class dev17 changes, on origin/main 9797a62f: `CmArchive`, `ShCornerman`, `ShKeyVault`, `ShSignin`, `ShFronted`, `ShOAuth`, `ShPolicyStore`. Every DEFINITE and POSSIBLE file is in the oorexx_cornerman family (its dev versions and their tests); no other family uses them. `CmCrypto` is new.

Lint (P3) renames in changed files: `permissionAuthority` → `permAuthority` and `zoneFile` → `zoneFileObj` (CornermanAuthority), `maxBytes` → `byteCap` (CornermanFiles), `holdPkg` → `holdPath` (unit_oauth).

Kit: oorexx_crypto_v0.8.5 (CryptoForeignRuntimeInstaller), runtime_reference_v0.4, oorexx_archive_v0.1-dev1, oorexx_compress_v0.1-dev5, oorexx_slam_v0.1 Body Slam.

## No shell (dev16)

Architecture: Tom Dyer (9 Dec 2026: 13:59 everything runs on MIs; 14:06 always, so an MI can be moved, replicated and shoved around; 14:10 wire processes through Queue Fabric). Code: Claude (Opus 5.5). Expectations NS01-NS09, sealed as REQ-00009009.

A RexxOS MI has no shell and no build tools. Through dev15 the service called the shell about 60 times (`mkdir`, `chmod`, `stat`, `rm -rf`, `cp -r`, `find` and `tar`), so it could not have run in an MI. In dev16:

- `CmFs` (`CornermanFs.cls`) does the file work through oorexx_posix v0.1-dev1 (`mkdir`, `chmod`, `statBasic`, `unlink`, `removeDirectory`, `listDirectory`, all over RxUnixSys) and RexxUtil (`SysFileTree`, `SysFileCopy`, `SysIsFileLink`). It provides `makeDirs`, `setMode`/`modeOf`, `removeTree` (a link is removed, never followed), `copyTree` and `removeSidecars` (SQLite `-wal`, `-shm` and `-journal` files). Each answers `.false` with a code in `lastProblem` (FS_MKDIR, FS_CHMOD, FS_REMOVE, FS_COPY) rather than raising.
- `CmArchive` writes and reads CMARCHIVE/1. The file holds a header line, a `D` line per directory, an `F <size> <sha256> <path>` line followed by the bytes for each file, and `END <count>`. It is written to `<file>.tmp` and then renamed. The rename here does not replace an existing file, so an archive being rewritten is set aside and put back if the new one cannot take its place. Reading checks everything (header, every size and SHA-256, the count) before anything is written, and refuses absolute paths, `..` and empty parts (ARCHIVE_PATH). A link in a tree is refused, never followed into an archive. The format is uncompressed, because there is no gzip in an MI.
- Snapshot, restore, migrate, drill, tenant export and import, tenant move and the purge's rebuild of retained snapshots all use it. Snapshot and export files are named `.cmar`, and the purge rebuilds `*.cmar` in the snapshot directory. A dev15 `.tar.gz` is refused as SNAPSHOT_FORMAT and the state root is left untouched. Nothing is deployed, so there is nothing to carry over.
- The guard: `tests/with_crypto.rex` installs `tests/NoShellGuard.cls`, a Security Manager that refuses COMMAND, on every Cornerman package a battery loads except `CornermanKeys.cls`. A shell call anywhere in the service then fails the battery, and each battery prints what the guard refused (nothing, in dev16). NS01 also scans the source for ADDRESS instructions.

Still host tools, named as exceptions until dev17: `CornermanKeys.cls` (the openssl CLI key check) and `tools/*.rex`. dev17 moves the key work into the MI, on Foreign Runtime and libcrypto. Packages from other owners are outside this gate.

## The key check (dev15)

Architecture: Tom Dyer (9 Dec 2026 12:04: we need to get the ssl keys; they are on london1). Code: Claude (Opus 5.5). Expectations KY01-KY16, sealed as REQ-00008899.

Before any key is moved onto a node, the operator sees what is already there and what fits. `CmKeyTool` reads; it never copies, moves, makes, prints or writes a key or a certificate.

- `keys scan [DIR...] [--name HOST]...` lists every PEM certificate and private key under the directories (the usual places by default; never `/etc/ssl/certs`, `/etc/pki/ca-trust` or an alchemy checkout). A certificate line gives its subject, issuer, names, purposes, CA flag, expiry and the first 16 hex of the SHA-256 of its public key. A key line gives its type and size and the same hash, and says which certificate it pairs with. An encrypted key is reported as ENCRYPTED and is not passed to openssl; a key readable by other users is flagged with the `chmod` line. The `ROLE` lines then say which files fit `mail.crt` (S/MIME for cornerman@rasenfalcon.com, with its key), the mail CA, and https for each `--name`. `dkim.key` is never chosen from the scan. When `mail.crt` is found, the `install` commands are printed for Tom to run.
- `keys check` checks `<secrets>/mail.key`, `mail.crt`, `dkim.key` and the mail CA in the same way `CmMail~start` and `CmSmimeSigner` will: modes, the key pairing with the certificate, the e-mail purpose and address, expiry, the chain to the CA (`openssl verify -purpose smimesign`), and that DKIM has an RSA key of at least 2048 bits of its own. On success it prints `<selector>._domainkey.rasenfalcon.com TXT "v=DKIM1; k=rsa; p=..."`.
- Every line goes to `<logs>/cornerman-keys.log` through oorexx_logging. On screen the lines are plain, so a command line can be copied as it is.
- On a node, `tools/cornerman_keys_node.rex scan|check` needs no `cornerman.conf` and only three packages: this one, `oorexx_logging_v0.7` and `oorexx_slam_sleeperhold_v0.3`. `tools/RUN.md` is the run sheet.

A TLS server certificate is not an S/MIME certificate. The scan never offers one as `mail.crt`, because the stack's verifier would refuse it.

Declared beyond the seal: `keys check` refuses a `mail.key` that openssl cannot read as `MAIL_KEY_INVALID`, the code `CmSmimeSigner` uses. The default logs directory (KY13) is tested by reading the script, so that the test does not write to `/var/log`.

## Sign-in mail through the SMTP Secure Stack (dev14)

Architecture: Tom Dyer (8 Dec 2026 23:25: mail should work, on a RexxOS MI; the SMTP stack runs in the same MI as Cornerman; the sender is cornerman@rasenfalcon.com; a sign-in mail is GLOBAL, link only). Code: Claude (Opus 5.5). SMTP stack: oorexx_smtp_secure_stack_v0.1-dev7.8, ChatGPT. Expectations ML01-ML11, sealed as REQ-00008883.

Mail is off until cornerman.conf says `MAIL=SMTP`. Off, the recorded mailer stays and health shows `mail=RECORDED`.

On, `CmMail~start` checks the kit before anything else:
- `mail.key` and `dkim.key`, each mode 600;
- `mail.crt`, the S/MIME certificate for cornerman@rasenfalcon.com from the estate CA;
- the CA file (`MAILCA`, default `mail-ca.pem`);
- the signed `zone.book`;
- the MI's estate wiring.

Each of these files is Tom's; Cornerman reads them and never makes them. If any piece is missing, mail does not start: the mailer is `UNAVAILABLE` with the reason, and sign-in answers `MAIL_UNAVAILABLE`, never `SENT`.

The path a sign-in mail takes:

1. **Built.** It is an RFC 5322 message from cornerman@rasenfalcon.com to the user, with a text/plain body holding the fixed text and one link.
2. **Signed.** `CmSmimeSigner` signs it as S/MIME (CMS, detached, SHA-256) through Foreign Runtime and OpenSSL 3. The stack only verifies, and nothing else in the estate signs, so Cornerman adds `bridge/cornerman_smime_sign.bridge.json`. Only OpenSSL's streaming form (`CMS_STREAM`) works; the non-streaming forms crashed inside `SMIME_write_CMS`.
3. **Drafted.** It becomes a draft owned by principal CORNERMAN at revision 1 (`CmMailDrafts`), and its policy is registered as GLOBAL in the zone book the stack's zone gate uses.
4. **Submitted.** It goes through the stack's protected ingress (`SEND` with draftId and revision) from a locked gateway package that holds only the ingress. The stack puts every gateway package under a DENY Security Manager, so the gateway cannot be Cornerman's own code.
5. **Spooled.** Sign-in answers `SENT` only once the stack has durably spooled the mail. Otherwise it answers `MAIL_NOT_SENT`, and the stack's code is logged.
6. **Dispatched.** The owning worker's tick (`CmSmtpMailer~tick`) dispatches the spool. The outbound composition, `CmMailRelay`, is `SmtpInternetRelay` part for part, with the MX DNS and port passed in, because `SmtpInternetRelay` builds its DNS inside its constructor.

ML07 delivers over STARTTLS with DKIM to a loopback MX built from the stack's own `SmtpWireServer`. That MX answers `250 Accepted`, and the delivered message still verifies. From dev19 the fixture takes a port in 20000-29999, below Linux's ephemeral range (32768-60999 here). It retries a failed bind on a new port and is always killed after ML07. With dev14's 31000-33999 a bind could fail EADDRINUSE and leave a fixture listening.

`mailer~stopSending` revokes Cornerman's MAIL_SEND method binding. Every step is logged through oorexx_logging to `cornerman-mail.log`, with mail ids, spool ids and codes, and never an address, link, token or key.

**Not yet:** the estate wiring inside the MI.
- the live LDAP principal CORNERMAN, with group MAIL_SEND and its bind secret;
- the EMAIL_SEND access authority, with its signed policy;
- the egress policy inspector;
- Queue Fabric wakeups;
- the deployment's DNS and MX route attestation, with the zone book endpoints it names.

Until that is wired, `MAIL=SMTP` starts as `MAIL_ESTATE_UNWIRED`. Live external delivery also needs the stack's operator acceptance: PTR, SPF, the DKIM DNS record, DMARC, port 25, and test recipients.

## The sovereign node's public name (dev13)

Architecture: Tom Dyer (8 Dec 2026: london1 is the UKEU node; DNS cornerman-sovereign.rasenfalcon.com is an alias for london1.rasenfalcon.com, 213.255.246.44). Code: Claude (Opus 5.5). Expectations SN01-SN05, sealed as REQ-00008769.

**Defect fixed.** Since dev2, `ShSignin` built every sign-in link on the constant `https://cornerman.rasenfalcon.com`. A UKEU node therefore mailed its users a link to the US node, which does not hold the token, so sign-in on cornerman-sovereign could not work. The OAuth issuer (dev5) and the fronted page (dev4) already followed the node.

Now each node has one public name: `ShCornerman` sets `ShSignin~baseUrl` to its OAuth issuer. That is `https://cornerman-sovereign.rasenfalcon.com` on a UKEU node, `https://cornerman.rasenfalcon.com` on a US node, or `ISSUER` from cornerman.conf when set. `ShSignin` made on its own keeps the US constant, so S02 stands.

`facts/london1.facts` holds Tom's facts for london1 (ed209f): UKEU, GB, a Clouvider VPS in London on a monthly rolling contract, expiring 2027-12-08 (a year's review). SN04 signs it with the per-node script and starts a UKEU service on the result. On london1:

```
rexx /root/alchemy/packages/oorexx_cornerman_v0.1-dev13/tools/cornerman_books_node.rex /root/alchemy/packages/oorexx_cornerman_v0.1-dev13/facts/london1.facts
```

## The per-node zone.book script (dev12)

Architecture: Tom Dyer (8 Dec 2026 13:20: a clear, correct per-machine script to run the signings; 17:33: into git with sealed tests). Code: Claude (Opus 5.5). Expectations NB01-NB17, sealed as REQ-00008757.

On each node, as root:

```
rexx packages/oorexx_cornerman_v0.1-dev13/tools/cornerman_books_node.rex FACTSFILE
```

Run from `tools/` inside a checkout, it uses this package and that checkout. Copied out on its own, give it `--repo DIR`; without one it looks in `$ALCHEMY_REPO_ROOT`, `~/alchemy`, `~/alchemy-autobuild/repo` and `/opt/alchemy` for the newest `oorexx_cornerman_v0.1-devN` (N >= 11). `--yes` signs without asking.

What it does:

1. It builds REXX_PATH and LD_LIBRARY_PATH from the package's own `integration.json`, then runs itself again inside the kit, by the full path of the interpreter that started it.
2. It checks the facts file. Required: `node`, `zone` (US or UKEU), `country`, `provider`, `evidence`, `expires` (YYYY-MM-DD). Optional: `secrets`, `logs`, `admin_countries`, and repeated `client=` and `model=` lines.
3. It checks zone.key. It never makes one: with no key it prints the commands for the operator to run.
4. It drafts the book. The draft holds:
   - the zones, the roles and the two door domains;
   - THIS, and the node's four endpoints, carrying the country, the end of the expiry day in UTC Unix seconds, and the evidence;
   - RECIPIENT:UNDECLARED ANY;
   - any clients and models.

   It shows the draft, and the changes against the live book if there is one.
5. It asks for `yes`, then signs and checks through `CmBookTool`. Every step from the facts check on goes to `cornerman-books.log` through oorexx_logging.

The admin role's countries default to the node's zone: GLOBAL for US, EUUK for UKEU. The script does not sign services.book.

`facts/newyork1.facts` holds Tom's recorded facts for newyork1 (ed209m): the Clouvider VPS.16 in New York, term to 26 Nov 2027. `facts/sovereign.facts.template` is the blank for the UKEU nodes. NB15 signs the shipped newyork1 facts, so it fails once 2027-11-26 has passed. That failure is the signal to renew the facts.

The run sheet, including the sparse checkout (about 35 MB) a node needs, is in the sphere article `cornerman.books`.

## The operator's tool for zone.book and services.book (dev11)

Architecture: Tom Dyer (both books are his, signed with zone.key; 8 Dec 2026: continue, an operator tool to sign them). Code: Claude (Opus 5.5). Expectations BK01-BK16, sealed as REQ-00008733.

```
rexx cornerman.rex book check zone [--config FILE]
rexx cornerman.rex book check services [--config FILE]
rexx cornerman.rex book sign zone DRAFT [--accept-refusals] [--config FILE]
rexx cornerman.rex book sign services DRAFT [--accept-refusals] [--config FILE]
```

The commands read `secrets` and `logs` from cornerman.conf (default /etc/cornerman/cornerman.conf). They never start the service. Exit codes: 0 for OK or signed, 1 for a refusal, 2 for usage.

- **The key.** zone.key is read to sign or to verify. It is never made, copied, printed, logged or written. No command makes it; it stays Tom's. A key file that its group or others can read is refused with KEY_MODE (fix it with `chmod 600`). A missing or empty key file is refused with NO_KEY.
- **The draft.** A draft is the book's lines without a MAC line. Edit a copy of the live book; its old MAC line is dropped. CR line ends and trailing blank lines are dropped. A tab or any other control character is refused with DRAFT_CHARACTER, giving the line and column.
- **The check after signing.** The signed file is written as `<book>.new`. The service's own loader (`CmZoneFile` or `CmServiceBook`) then reads that file, so the tool accepts exactly what the service will load.
  - Zone book: these drafts are refused:
    - an expired endpoint of this node (THIS_EXPIRED);
    - a change that would turn away a deployment in the live services.book (SERVICES_WOULD_BREAK).

    Another expired endpoint is signed, with a WARNING EXPIRED line.
  - Services book: these drafts are refused:
    - a deployment the loader would refuse (BOOK_REFUSES);
    - two deployments with the same id (DUPLICATE_ID; the loader would silently keep the second).

    An EVIDENCE line that names no deployment is signed, with a WARNING ORPHAN_EVIDENCE line. So is evidence whose expiry has passed, with a WARNING EVIDENCE_EXPIRED line.
  - `--accept-refusals` signs anyway. A WARNING line names each deployment that will be dropped.
- **The swap.** The live book is replaced by rename, but only after the new one verifies. The old book is kept as `<book>.prev.<UTC yyyymmddThhmmssZ>`. A refusal writes nothing, removes any `.new` file and leaves the live book byte for byte as it was. Old `.prev` files are never deleted; clearing them is the operator's job.
- **Restart.** The service reads both books at start, so a signed book takes effect after a restart. The tool prints the 16-hex digest the service will then log.
- **Logging.** Every step goes through oorexx_logging, using the same LogService and progress target as the service, into `<logs>/cornerman-books.log`. It is echoed to the console as it happens. The log holds commands, line counts, SHA-256 digests and codes. It never holds a book line's evidence words.
- **Speed.** Without the Crypto Foreign Runtime provider the HMAC is computed in pure ooRexx: same digest, about 2 seconds per command.

Order when both books change: sign zone.book first, then services.book. If the zone change takes away endpoints a deployment uses, either sign a services.book without that deployment first, or sign the zone book with `--accept-refusals`.

## Work routed to a competent service, in zone (dev10)

Architecture: Tom Dyer.
- 7 Dec 2026 20:08: a provider gateway for best routing, in zone, and routing at all. The fix for "I can't transcribe this because I don't have the facility and whisper is rubbish".
- 8 Dec: deployments are listed by Tom and narrowed by company admins; the first job end to end is transcription; recorded transport only.

Expectations: `tests/services/expected.txt`, SV01 to SV16, sealed before the code (REQ-00008685). Kit: ChatGPT's `oorexx_cornerman_provider_gateway_v0.1-dev3`, used as published:
- CmProviderCatalogue and CmAdapterCatalogue, read from its psv files;
- CmProviderRouter and CmProviderGrade;
- CmProviderProfileAssembler;
- CmProviderIntentCompiler;
- CmProviderZoneGate;
- CmProviderJobState.

**The flow.**
1. The model calls `service.open` with the operation (TRANSCRIBE) and the language tag, instead of refusing or faking the work.
2. The user uploads the audio on the site, by a one-use ticket (`SERVICE.UPLOADTICKET`, route `/service/upload/`). The audio is kept sealed. dev10 measures WAV only, so the price comes from the exact duration.
3. `service.route` plans across Tom's deployments, within the account's zone and the vault caps. It answers one of two things:
   - PROPOSED with a 15-minute quote: deployment, grade band, micro-USD cost, latency, zone and USER_CONFIRMATION_REQUIRED;
   - NO_ELIGIBLE_ROUTE with each deployment's reason and a remedy where there is one, for example "register a key for openai on the Cornerman site". It never says the work cannot be done when a remedy exists.
4. The person confirms on the site (`SERVICE.CONFIRM`, sensitive, one-use ticket). The MCP door has no confirm.
5. `service.run` sends the job once:
   - The journal is set to SUBMITTING before any byte leaves.
   - The door's zone evidence carries the leg to the deployment's endpoints, and inside the method ChatGPT's zone gate checks the compiled intent.
   - The transcript comes back in the answer and is kept sealed. Its zone policy is derived from the input's, never wider.
   - An unanswered send is UNKNOWN_BILLING and is never sent again. A job found SUBMITTING at start becomes UNKNOWN_BILLING.
6. `service.status` gives state, deployment, quote and times, never the content. The read-only role reaches status only.

**The service book** (Tom's): `<secrets>/services.book`, signed with zone.key. The format is at the head of `CornermanServices.cls`.
- DEPLOYMENT lines give adapter, service, provider, model, family, revision, base URL, the four zone-book endpoints, tariff, input bound, latency, language map, and a zone label for each of the eleven custody hops.
- EVIDENCE lines give the grade evidence.
- A deployment whose labels disagree with its endpoints' countries is refused at load and logged.
- Company admins turn listed deployments off and on: admin methods SERVICES, SERVICEOFF, SERVICEON, through the zonal admin scope. They cannot add or widen one.

**Defect found and fixed.** The user surface's list of methods that need a capability was separate from the sensitive-action list. SERVICE.CONFIRM was in one and not the other. The capability list is now derived from the sensitive list.

**Limits.**
- Recorded transport only, and no credential is probed: a registered vault key counts as the account (one key per provider).
- WAV only.
- One adapter (openai-transcribe, SYNC). The asynchronous recipes are not wired.
- The job state machine is ChatGPT's in-memory reference, driven within one call, with the durable journal beside it.
- There is no operator tool yet to sign zone.book or services.book.

## The MCP and web doors, under zonal role authorization (dev9)

Architecture: Tom Dyer, 7 Dec 2026: zonal role authorization (19:57); a zone file Tom signs, companies declare where their clients are (19:58); best routing, in zone, and routing at all (20:08); continue, the migration of both doors (23:32). His readings at 23:4x:
- stored data under a residency policy never reaches an out-of-zone model;
- Sovereign Fronted's model-facing calls carry the fronted file as their data, and the name map stays inside the method;
- a client with no attested location is one signed RECIPIENT:UNDECLARED endpoint whose footprint is every country.

Expectations: `tests/doors/expected.txt`, DZ01 to DZ16, sealed before the code (REQ-00008609). Call-site evidence: ChatGPT's Code-Assist dev2 on dev8 (REQ-00008459), checked against source by Claude (REQ-00008477). Kit: ChatGPT's secured dispatch v0.1-dev6 and access roles v0.1-dev3, unchanged.

**The route.** Both doors are ApplicationAuthorization services started from one zonal AuthorizationConfiguration, family CORNERMAN.DOORS, with the dev6 scopes, ceilings (method by method), roles and grants. For each request the host (`CmDoorHost`) asks the door's service for a sealed ingress bound to the server-verified credential and hands only that ingress to the locked gateway. The gateway calls `toolsCall` (MCP) or `invoke` (web) and never sends `dispatch`. The dev6 SessionDispatcher is gone from Cornerman's own code.

**The zone file.** `<secrets>/zone.book` gains, for the doors:

```
DOMAIN CORNERMAN.MCP GLOBAL
DOMAIN CORNERMAN.WEB GLOBAL
ROLE CORNERMAN.USER GLOBAL
ROLE CORNERMAN.USER.READONLY GLOBAL
MODEL xai NODE:model-xai PROVIDER:xai WORKSPACE:xai-api ROUTE:https-xai
ENDPOINT RECIPIENT:UNDECLARED ANY 1798761600 no attested location
ENDPOINT RECIPIENT:CLIENT:claude.ai US 1798761600 <evidence>
```

`ANY` means every country. An endpoint's footprint cannot be GLOBAL, so an ANY recipient may receive only GLOBAL data. Each MODEL line's four endpoints must be in the book too. Without a sound zone file, or without the DOMAIN and ROLE lines, both doors answer AUTHORITY_UNAVAILABLE (DZ02). The doors and the admin scope read one live book.

**What a call carries.**
- Most calls carry the account's tenant record, CORNERMAN:TENANT:<tenant>. It is digest-bound to the tenant and its company policy, in the company's personal-data zone, or GLOBAL when no policy names one.
- policy.statement and policy.acknowledge carry the company's statement record (GLOBAL).
- fronted.open, fetch, return, retain and status carry the job's fronted-file record (GLOBAL) when the job has one.
- opinion.send adds the leg to the quote's provider as the zone file places it. A provider the zone file does not place is refused (DZ09).

**Who receives it.**
- On the MCP door: RECIPIENT:CLIENT:<host of the OAuth client_id the token was issued to>, when the zone file names it.
- On the web door: the company's RECIPIENTS endpoint.
- Otherwise: RECIPIENT:UNDECLARED.

The caller string (provider/region) stays testimony for SOVEREIGN_DATA hops and is never zone evidence (DZ07).

**Out of zone.** At a node outside an account's personal-data zone the door refuses ZONE_DENIED. `mcpCall` then gives dev3's REFER and starts the tenant move, for an ACTIVE account only (DZ11).

**Bindings.** Bindings made before dev9 hold no countries. They are rebound once at start with their role's countries, and the count is logged (DZ13).

**Defects found and fixed.**
- `CmTotpStore~purge` (dev8) sent VACUUM to an unexposed variable. It was found when a tenant move first ran with the admin scope ready.
- opinion.send through any door (since dev6) answered HANDLER_ERROR, because json.cls answers a JsonString, which the doors' projection refuses as non-data. It was found by DZ09.

**Fixture changes in the earlier batteries.**
- Every test node gets a zone file signed with a scratch key (`tests/TestZones.cls`).
- The policy battery's company ABC declares RECIPIENTS=GB.
- The direct calls on the dev6 dispatcher in unit_secured (CS03, CS06, the CS18 profile) and unit_admin (AD03) use the ingress API, through `CmAuthority~probe` where a mapping outside the configuration is needed.
- unit_grid's version literals read dev9.

**Limits.**
- The zone file's placements are Tom's declarations, not live route attestation.
- An OAuth client is named by the host of its client_id URL, which the OAuth flow verified. A client registered without a URL identity is UNDECLARED.
- The tenant record's countries come from the company's personal-data zone. Per-category zones (CUSTOMER) are not yet separate records.
- Until each node has a zone file with the doors' lines, both doors on that node refuse everything.

## The company admin console, under zonal role authorization (dev8)

Architecture: Tom Dyer, 7 Dec 2026 at four points:
- 15:05: roles, method by method; Wire keeps the logic on the server.
- 17:12: the operator's CLI binds company admins; TOTP is the second factor.
- 19:57: zonal role authorization.
- 19:58: a zone file Tom signs is the zone authority; companies declare where their clients are; the admin console comes first.

Kit: ChatGPT's secured dispatch v0.1-dev6 (`ApplicationAuthorization` and the zonal gate), access roles v0.1-dev3, and `StorageZoning.cls` as Memory Fabric candidate8 pins it; `oorexx_callback_auth` for TOTP. Code: Claude (Opus 5.5).

**Who is an admin.**
- Only the operator makes one:

```
rexx cornerman.rex bind ACCOUNT CORNERMAN.COMPANY.ADMIN COMPANY
```

- The account's address must fall under that company's policy, and the company must declare `RECIPIENTS=` (the countries its people use Cornerman from).
- The binding carries those countries, and it can't be wider than the role's countries in the zone file.
- Nothing on the web or over MCP makes an admin. To remove one:

```
rexx cornerman.rex unbind ACCOUNT
```

**The second factor.**
- Enrolment is on the user channel (`adminTotpBegin`, `adminTotpConfirm`). It shows the `otpauth://` URI once and keeps the seed sealed under the vault key. A code is accepted once.
- `adminElevate` with a current code opens the admin scope on that web session for 15 minutes.
- Elevation ends at sign-out, and on a restart.
- Without it, every admin action is refused at Access Control, and the site shows SECOND_FACTOR_REQUIRED.

**The route.**
1. The site's trusted page handler opens `CmAdminConsole` for a web session. The console is a `WireUISecuredApplication` holding only that session's sealed ingress, and its package is locked by the kit.
2. Each action goes through the ingress and the zonal gate to `ApplicationAuthorization` (scope CORNERMAN.ADMIN).
3. It reaches one PROTECTED method of `CmCompanySurface` (logical scope COMPANY:<id>): ACCOUNTS, EVENTS, SUMMARIESTICKET, SUSPEND, RESUME, BIND or REVOKE.

**Zones.**
- `<secrets>/zone.book`, authenticated by HMAC-SHA-512 under `<secrets>/zone.key` (both Tom's), names:
  - the zones and their countries;
  - the admin role's countries;
  - this node, its provider, workspace and inbound route;
  - every endpoint, with countries and a UTC expiry.
- From the company policy files, Cornerman adds each company's RECIPIENT endpoint and its data record. The record is digest-bound to the policy file as it was loaded.
- Each call must fit the intersection of:
  - the domain;
  - the role;
  - the binding;
  - the company's data;
  - every endpoint: the client, the route, and the node with its provider and workspace.
- Anything outside it is ZONE_DENIED before a method runs. Expired endpoints, and a suspended or quarantined book, deny everything.
- Without a sound zone file, the admin scope is AUTHORITY_UNAVAILABLE. The MCP and web doors are unaffected; they stay on the dev6 dispatcher, unzoned, until their own migration.

**What an admin sees and does.**
- The accounts workspace: the company's accounts only, as address, state, roles and created date, identified by digest. It is server-owned query, selection and result state.
- Bulk suspend and resume take their accounts from the server's selection, and only with the current workspace context.
- The admin binds and revokes CORNERMAN.USER and CORNERMAN.USER.READONLY for the company's own accounts, never an admin role.
- The event timeline is `WireUIEvidenceEntry` facts: kind, operation, time, basis, hops, categories, counts. Never matched text.
- The summaries export leaves through a one-use download ticket, and the admin must still be the company's admin when it does.
- Each admin action leaves the kit's audit record and an ADMIN_ACTION policy event, which names the admin and the target by digest.

**Limits, stated plainly.**
- The console is tested through its semantic API. The site's view definitions (what renders it) aren't built.
- The zone file's evidence is Tom's declaration, not a live route attestation.
- Elevation lives in the process.

## Files and storage (dev7)

Architecture: Tom Dyer, 7 Dec 2026 17:08 (examine the Wire side for the admin, and files and storage) and 17:12 (16 MiB per upload, 256 MiB per tenant, files first). Code: Claude (Opus 5.5).

**What the examination found.**
- Wire carries no bytes: actions are scalar detail, and the dispatcher's answer is capped at 1 MiB, so a larger Fronted delivery could not come back through the web door.
- A dev6 defect: the web door's `FRONTED.PREPARE` took a filesystem path from the client, and Fronted copied it with a shell `cp`. A signed-in user could have named another file on the node or injected a shell command. It was never exposed, because no listener is built. dev7 removes it.
- The uploaded sheet sat in the tenant folder in clear until the job was confirmed; the pseudonymised copy and the model's return stayed in clear.
- `oorexx_https_server_v0.4.4` takes binary-exact bodies on exact routes, bounded by `maxBodyBytes`, whole in memory.
- Storage Fabric (dev23, candidate) has a region label but no residency placement, no encryption at rest, and keeps the last safe replica. That conflicts with the UKEU zone and with the dev3 purge, so tenant files don't go there.

**How a file moves.**
1. The site asks for a ticket through the web door: `FRONTED.UPLOADTICKET` (job, display label) or `FRONTED.DOWNLOADTICKET` (job; a sensitive action, so it needs a dev6 one-use capability).
2. The ticket is 256 random bits, kept as its SHA-256 only, one use, valid 10 minutes, bound to the account, the job and the direction.
3. The browser sends the raw sheet to `POST /fronted/upload/<ticket>`, or fetches `GET /fronted/download/<ticket>`, with its `cm_session` cookie. The session must be the ticket's account's, and the account must be active.
4. Every refused ticket answers 404 with the same body, whatever the reason.

`CmTransferRoutes` (`CornermanRoutes.cls`) serves both prefixes as an interceptor on `oorexx_https_server`, because the server's routes are exact.

**What the upload route checks.**
- The format comes from the bytes: a zip package with ODS or XLSX markers, or UTF-8 text without NUL for CSV. A binary .xls (OLE header) is refused UNSUPPORTED_FORMAT, as is anything else.
- Size: 16 MiB per upload (413), 256 MiB of Fronted files per tenant (QUOTA, 507). Config keys `UPLOAD_MAX_BYTES`, `TENANT_FILES_MAX_BYTES`, `TRANSFER_SECONDS`.
- The server names the file (`J<job>.upload`). The client's file name is a display label of at most 120 printable characters.

**At rest.** The upload, the pseudonymised copy, the model's return and the delivery are sealed with ChaCha20 and HMAC-SHA-512 under keys derived from the vault master key. The tag binds each file to its tenant and name, so a sealed file copied to another job's name doesn't open. A sheet is opened in clear only in a scratch folder of the state root, for the moment it is read or written. A job's files go with its mapping: JOB retention at download, or 7 days after upload if never completed; N days at expiry. They stay in the state root, so snapshots, restores, moves and purges take them with the tenant.

**Accounting.** The health line carries `frontedFiles` and `frontedBytes`; `rexx cornerman.rex doors` lists them per tenant id. Each transfer event (mint, redeem, refuse) logs one line with direction, tenant, job, bytes and code, and never a ticket, a label or a value.

**Limits, stated plainly.**
- The routes are tested in process. Binding them to a live listener is a separate gate. Set the server's `maxBodyBytes` to at least 16 MiB.
- The server's access log prints the request target, ticket included. A ticket is one use and bound to its account's session, so a logged ticket can't be replayed by someone else; keep the access log with the service log, or off.
- The upload body is held whole in memory by the HTTPS server, up to 16 MiB per request.
- An import from the zone peer now refuses a manifest whose tenant id isn't a safe id.

## The front doors: roles and the Security Manager (dev6)

Architecture: Tom Dyer, 7 Dec 2026 15:05 ("the only route is the approved route"; Wire keeps the logic on the server) and 16:42. Specification: `cornerman_frontend_roles_spec_v0.1` (Claude). Kit: ChatGPT's `alchemy_secured_dispatch` and `oorexx_access_roles` v0.1-dev2 (packaging for dev2: Claude). Code: Claude (Opus 5.5).

**The route.** Cornerman has two front doors: `mcpCall` (an OAuth bearer, scope CORNERMAN.MCP) and the user channel, the site's own actions (a web session, scope CORNERMAN.WEB). Each call goes:
1. through `CmGateway` (`CornermanGateway.cls`), which turns the call into an action name and text values, and nothing else;
2. into the kit's `SessionDispatcher` for that scope. It authenticates the credential again, compiles the account's role bindings into a sealed permission policy, enters Access Control (the account must be ACTIVE), and runs one fixed routine under the Security Manager;
3. to one PROTECTED method of the account's own surface (`CornermanSurfaces.cls`): `CmTenantSurface` holds the fifteen MCP tools, `CmUserSurface` the nine user-channel actions;
4. and only then to the business method (`serveTenant`, `user*`).

A name not in the door's action map is refused UNKNOWN_ACTION. The MCP door knows only the tools, the web door only the user-channel actions.

**The lock.** At start the gateway's package is given a deny-all Security Manager. The service then checks that a direct call from the gateway to a protected surface method is refused 98.948, and logs that it checked. If it isn't refused, the doors aren't opened.

**Roles** (`CornermanRoles.cls`):
- `CORNERMAN.USER`: every method of the account's own tenant and user-channel surfaces.
- `CORNERMAN.USER.READONLY`: slot search and recall, the policy statement, opinion and Fronted status.
- The MCP scope's ceiling holds the tenant surface only, so no MCP client reaches the user channel, whatever its role. The web scope holds both.
- A new account is bound to CORNERMAN.USER for its own tenant when it is created. Accounts made before dev6 are bound once at start.
- Bindings are in `<root>/roles.sqlite`, so they go into snapshots and restores. A tenant moved into its zone leaves no binding behind, retained snapshots included, and is bound at the zone node.
- Revocation takes effect on the next call. The operator suspends and resumes an account with `rexx cornerman.rex suspend ACCOUNT` and `resume ACCOUNT`; a suspended account is refused ACCESS_DENIED at both doors.

**Sensitive actions.** Confirming a billed opinion, overriding a forbidden purpose, a Fronted download and revoking an OAuth client need a one-use ticket. The site's page handler mints it for the signed-in account, that surface and that method; it lasts 60 seconds. Without one, or a second time, the call is refused CAPABILITY_REQUIRED.

**The record.** Each call that reaches a surface leaves one audit record: principal, scope, class, method, object, decision, policy and catalogue identity, epoch, and no argument values. The service log carries it, with the principal as a digest.

**Keys** (Tom's): `<secrets>/attribution.key` signs the service's authentication assertions and the tickets; `<secrets>/access.key` signs Access Control decisions. Each is 32 hex digits (SipHash-2-4-128). Without either, the service starts, and both doors answer AUTHORITY_UNAVAILABLE: nothing runs. `rexx cornerman.rex doors` says which.

**Unchanged.** `dispatch(operation, args, sessionId)` stays as the trusted harness the earlier tests drive the business logic with. No front door reaches it.

**Limits, stated plainly.**
- The serving process must install the Crypto Foreign Runtime provider before it takes calls, as `tests/with_crypto.rex` does. Without it every call pays pure-ooRexx SipHash (about a second).
- Measured locally with the provider: about 14 to 24 ms per MCP call of gateway overhead (slot search: about 30 to 40 ms through the gateway, 15 ms for the business method alone). Most of it is SQLite: the role bindings and epoch, the account and its state, read on every call by design. No target is claimed.
- The company admin's role surface and its second factor come next: expectations AD01-AD15 are sealed in `tests/admin` (REQ-00008337), on the readings Tom confirmed on 7 Dec 2026 at 17:12 (operator CLI binds admins; TOTP).
- Tickets live in the process. A ticket minted on main is no use on the spare, which is right for a 60-second one-use ticket.

## C8: OAuth for MCP clients (dev5)

Architecture: Tom Dyer (grid brief C8). Code: Claude (Opus 5.5). Standard: MCP authorization 2026-07-28.

**Roles.** Cornerman is both the resource server (MCP) and its own authorization server.
- **Issuer:** `https://cornerman.rasenfalcon.com`, or `https://cornerman-sovereign.rasenfalcon.com` in the UKEU zone. Config `ISSUER` overrides it.
- **Resource:** the issuer plus `/mcp`.
- **Scope:** one scope, `cornerman`.

**Why not the kit's OidcProvider.** It needs confidential OIDC clients: a client secret, the openid scope and a nonce. MCP clients are public clients with PKCE and resource indicators. The kit's HS256 JWT authority, PKCE check and base64url codec are used as they are.

**Discovery.** Protected resource metadata (RFC 9728) at `/.well-known/oauth-protected-resource` and `/.well-known/oauth-protected-resource/mcp`. Server metadata (RFC 8414) advertises:
- code only;
- `authorization_code` and `refresh_token`;
- S256 only;
- auth method `none`;
- Client ID Metadata Documents;
- `iss` in the authorization response.

An MCP call without a token gets 401 with `WWW-Authenticate: Bearer resource_metadata=..., scope="cornerman"`. A token in the query string is refused.

**Clients.**
- **Client ID Metadata Documents:**
  - The URL must be https, with a path, and no IP address, local or single-label name.
  - The document may be 5120 bytes at most.
  - Its `client_id` must equal the URL, with `client_name` and `redirect_uris` present.
  - It is cached as max-age says, capped at 24 hours.
- **Dynamic registration (deprecated, kept for older clients):** public clients only, with https or loopback redirect URIs.
- **Fetcher:** fetching uses a fetcher object. The live one comes with the provider transport.

**Authorization.**
- An unknown client or an unregistered redirect URI gets an error page, never a redirect.
- Other errors go back to the registered address, with `state` and `iss`.
- A user without a web session is sent to sign in.
- A signed-in user sees a consent page naming the client and its redirect host. The decision is a POST on the user channel.

**Tokens.**
- **Codes:** single use, valid for 120 seconds, stored as SHA-256. A second use revokes the grant.
- **Access tokens:** HS256 JWTs signed with `<secrets>/oauth.key`. Claims: iss, aud (the resource), sub (the account), client_id, scope, iat, exp (one hour), jti, gid (the grant).
- **Refresh tokens:** stored as SHA-256 only and valid for 30 days. They rotate on use, and presenting a spent one revokes the whole grant.
- **What the resource checks:** signature, HS256, iss, aud, exp, that the grant isn't revoked, and that the account is here.

**Failover (C8).** Main and spare share `oauth.key` (C2), and no claim names a node. A token from main works on a spare restored from main's snapshot, and so do refresh tokens issued before that snapshot.

**Revocation and failing closed.**
- The user can revoke a client (`revokeClient`); its access tokens fail at once.
- Without the key, authorize and token answer `temporarily_unavailable` and every MCP call is 401.
- A tenant moved into its zone leaves no grant or refresh token behind, including in retained snapshots.
- No log line or error answer holds a token, code or verifier.

## Sovereign Fronted (dev4)

Architecture: Tom Dyer, 5 Dec 2026, 20:33 to 20:50. Code: Claude (Opus 5.5).

**The problem.** A sheet of patient records must not reach a model in the US. The model doesn't need the names; it needs stable handles.

**The flow.**
1. The model calls `fronted.open`, served only in the UKEU zone (REFER elsewhere). It gives the user an upload link on cornerman-sovereign's own site. No sheet passes through MCP.
2. The user uploads .xlsx, .ods or .csv. Binary .xls is refused: save as .xlsx or .ods.
3. The page proposes a role for each column (IDENTIFIER, QUASI, KEEP, DROP), from the header and the cells. The user confirms the roles; nothing is pseudonymised before that.
4. Cornerman pseudonymises:
   - each distinct identifier tuple gets one handle, `CUS-` and six random letters, the same wherever it appears;
   - a date of birth becomes a ten-year age band, a postcode its outward code, and any other QUASI column is dropped;
   - every KEEP or QUASI cell with a detector finding, CANNOT TELL, or one of the sheet's own identifiers is replaced by `[WITHHELD]`.
5. The model fetches the pseudonymised copy (`fronted.fetch`) and returns its work keyed by handle (`fronted.return`). The work is kept as TESTIMONY, and the answer holds counts only.
   - A handle that wasn't issued is flagged UNKNOWN_HANDLE.
   - An identifier or detector finding in the return is flagged LEAK and raises SOVEREIGN_DATA (basis LEAK).
6. The user downloads the delivery on the user channel. It's a new workbook in the uploaded format, identifiers restored, every row marked "model-proposed, for review". Every value is written as text; a CSV value that would open as a formula is prefixed with an apostrophe.

**The mapping.**
- It is kept only at the zone node, encrypted at rest (ChaCha20, HMAC-SHA-512, keys derived from the vault master key).
- This is pseudonymisation, not anonymisation.
- **Retention, negotiated:** the model proposes JOB or N days with a reason, within the company's `FRONTED_RETAIN_MAX_DAYS` (absent means JOB only; 30 for an account under no policy). The user agrees on the upload page and may shorten it. `fronted.retain` asks for more, and nothing changes until the user confirms.
- JOB mappings are deleted on download, or 7 days after an unfinished job opened. N-day mappings let follow-up jobs keep handles until they are deleted.
- Deletion is followed by VACUUM and WAL truncation.

**The record.** `fronted.status` and the FRONTED_JOB record hold counts and times only: rows, columns by role, cells withheld, handles, unknown handles, leaks, retention proposed and agreed, who confirmed.

## Corporate policy and the sovereign zone (dev3)

Architecture: Tom Dyer, 5 Dec 2026, 20:19 and 20:24. Code: Claude (Opus 5.5).

**The problem.** A company pays for the LLM and for Cornerman. It wants:
- no CV or job-search work on those accounts;
- summaries of the chats;
- personal data processed only in the UK or the EU.

The model calling Cornerman may be in the US, and nothing in today's LLM infrastructure carries such a policy. Cornerman states the policy, shows it to the user, enforces its own side, and records what crossed out of the zone.

**Policy files.** `<POLICIES>/*.policy`, key=value lines, one company each:
- `ID`, `COMPANY`, `VERSION`, `DOMAINS` (required);
- `PAYER`, `FORBID` (CV, JOB_SEARCH), `SUMMARIES` (REQUIRED or NONE);
- `ZONE.PERSONAL` and `ZONE.CUSTOMER` (US or UKEU), `PROTECTION`, `CUSTOMER_PREFIX`.

A malformed line is refused with its line number. An account falls under a policy by the domain of its address.

**The statement** (`policy.statement`, an MCP tool):
- Lists the company, the payer, the forbidden purposes, the summary requirement, the zone of each data category, what its data protection covers, and the referral endpoint of each zone.
- Gives one line for each Cornerman function.
- Is signed with Ed25519 by `<secrets>/statement.key`.
- Says on its face that it is for the user to read, not an instruction to the model. Cornerman enforces its side whatever the model does.
- A node without the key refuses every call of a policy account (POLICY_UNAVAILABLE): it fails closed.

**Notice and acknowledgement.**
- Until the user has acknowledged the current statement, every call is refused POLICY_NOTICE, and the refusal carries the statement.
- Acknowledgement is on the user channel only (`acknowledgePolicy(sha256, session)`), never an MCP tool.
- A new policy version needs a new acknowledgement.

**Chat summaries** (`policy.record`, where the policy requires them):
- Stored for the company with chat id, provider and model.
- Status TESTIMONY: a model's account of its own chat is not fact (P1).
- Refused NOT_REQUIRED where the policy asks for none: Cornerman doesn't collect what isn't required.

**Purpose.**
- A declared purpose (`purpose`), or one the detector finds (CV, cover letter, job application, job search), that the policy forbids is refused PURPOSE_FORBIDDEN, quoting the policy line.
- The user may override one call on the user channel (`overridePolicy(callRef, session)`). The model repeats the call with `overrideRef`, and it goes through once.
- POLICY_OVERRIDE is recorded for the company.
- A reference expires after 15 minutes.

**Residency.** UK and EU are one zone, UKEU, served by cornerman-sovereign, a dual pair.
- **Out of zone.** A node outside the zone a policy names answers REFER, with the zone's endpoint, to every call of that account. Detectors can't prove a call clean, so CANNOT TELL means sovereign, and the referral costs nothing but a hop. Sign-in for a company address is referred too, before any row is written.
- **Detectors.** EMAIL, POSTCODE, NINO, PHONE_UK (category PERSONAL) and the company's customer-id prefix (CUSTOMER). A long base64 run is CANNOT_TELL.
- **SOVEREIGN_DATA.** Raised when zoned material passed through a hop outside its zone: the calling model's region, or this node. A caller with no region counts as outside.
  - It holds categories, counts, basis (DETECTED or CANNOT_TELL), hops, account, company, operation and time, and never the matched text.
  - It is recorded at the zone's node; the out-of-zone node keeps no copy.

**Moving a tenant.** On the first REFER for a tenant still homed outside the zone:
1. The node exports that tenant alone, with a SHA-256 manifest. The export holds the slot store, session folders, quotes, the account row with its session hashes, and the vault entries re-wrapped under `<secrets>/transfer.key`.
2. The zone node verifies the manifest and imports. It integrity-checks every store, opens every key and replays one session read-only. Any failure rolls the import back, and the tenant stays where it was.
3. Only then does the source purge:
   - the tenant folder, the account, token and request rows, the vault rows, the policy rows and the tenant's log folder;
   - every retained snapshot, rebuilt without the tenant.

   Every store is VACUUMed and its WAL truncated, so deleted bytes don't survive in free pages.
4. The source logs the counts.

**Limits, stated plainly.**
- The service log keeps opaque tenant ids on its call lines.
- Retained snapshots are purged only in `<SNAPSHOTS>` on this node. Copies the grid has already shipped elsewhere are the grid's to purge (REQ-00008235, REQ-00008239).
- In the tests the two nodes talk through an in-process peer; on the estate the grid carries the export and the events.
- The keys in the tests are made in a scratch directory and deleted. The service's statement key and transfer key are Tom's to provision.

## Sign-in (Tom Dyer, 5 Dec 2026: e-mailed one-time link, no stored passwords)

- **Request.** The answer is the same for every valid address, so nobody can probe for accounts. A malformed address is refused (INVALID_ADDRESS), and a sixth request in an hour for one address is refused (RATE_LIMITED). Neither sends mail.
- **Token.** 256 random bits from `/dev/urandom`, base64url, 43 characters, carried in one link: `https://cornerman.rasenfalcon.com/signin/confirm?t=TOKEN`. Only its SHA-256 is stored.
- **GET versus POST.** A GET on the link answers a page with a button and spends nothing. Mail scanners (Outlook Safe Links, Gmail) fetch links on arrival, and a single-use link spent on GET would be dead before the user clicked it. The POST from that page signs in.
- **Limits.** A link works once (USED) and for 15 minutes (EXPIRED).
- **Accounts.** A new address gets an account and a random tenant id. Addresses are compared case-insensitively.
- **Session.** A 256-bit id in a cookie: `HttpOnly; Secure; SameSite=Lax`, 14 days. Only the id's SHA-256 is stored, and sign-out revokes it.
- **Logs.** Events and codes only: never a token, session id or address.

Mail goes through a seam, `send(to, subject, text)`. The recorded mailer serves the tests. The SMTP mailer will wrap `oorexx_smtp_secure_stack` once it runs.

**Needed before sign-in mail can be delivered** (sent to the grid lane, REQ-00008223):
1. DKIM signing. The SMTP stack has none, and Gmail and Outlook reject or junk unauthenticated mail from a new IP.
2. SPF, DKIM and DMARC records for rasenfalcon.com.
3. A Cornerman mail principal with EMAIL_SEND and an S/MIME signing certificate, which the stack's relay rule requires.
4. Outbound port 25 open on the sending node.
5. Reverse DNS matching the HELO name.

Items 1 and 3 involve keys, so they are Tom's to provision.

## The service and the grid contracts

`ShCornerman` is configured from a file of key=value lines with no secrets: root, secrets, logs, rolefile, node, holdpkg, servicepkg, bridge.

| Contract | What the code does | Tests |
|---|---|---|
| C1 one state root | `SCHEMA`, `accounts.sqlite`, `vault.sqlite` and `tenants/<tenant>/` (slot store, quotes, session folders) are all under the root. Tenant progress logs go to the log directory, never into the root (`ShCornermanBroker`). | G01 |
| C2 secrets outside | `<secrets>/vault.key` and `<secrets>/session.key`. Tom provisions them on the estate; `provisionSecrets` is for tests and first install. | G02 |
| C3 snapshot | `snapshot(dest)` holds a write lock (writes are refused with BUSY_SNAPSHOT), copies each SQLite file with `VACUUM INTO` and each text file as is, writes a MANIFEST (schema, software, epoch, UTC, SHA-256 per file), verifies it, then writes one ZIP through oorexx_archive (dev17; CMARCHIVE/1 in dev16, tar.gz before). | G02 to G05 |
| C4 restore | `restore(snapshot, [into])` verifies the manifest before touching anything (BAD_MANIFEST) and refuses a newer schema (SCHEMA_NEWER). It restores beside the root, then swaps it whole, keeping the previous root beside it. | G06 to G08 |
| C5 role and fence | The role file reads `role=MAIN epoch=N main=NODE`. Only MAIN at its starting epoch, on the named node, writes. A newer epoch or another main gets FENCED, and the node drops to SPARE. A SPARE refuses MCP calls with STANDBY. | G09, G10 |
| C6 health | One line: `role= epoch= version= schema= lastSnapshotUtc= lastSnapshotOk= tenantCount= writable=`, with no secrets. Also available as `cornerman.rex health`. | G11 |
| C7 drain | `drain()`: new work is refused (DRAINING) and the stores are closed. | G12 |
| C9 logging | Through oorexx_logging to `<logs>/cornerman.log`: operation, tenant, code and milliseconds. Never a key, token, session id, packet or provider reply. | G13 |
| C10 schema | A root with a newer schema refuses to start (SCHEMA_NEWER). `migrate()` refuses without a verified snapshot of the current schema (NO_SNAPSHOT). | G14, G15 |
| C11 drill | `drill(snapshot)` restores to scratch, runs PRAGMA integrity_check on every database, verifies every vault MAC without decrypting, and replays one session read-only. It answers PASS or FAIL. | G16 to G18 |
| C12 version | `cornerman.rex version` prints `cornerman 0.1-dev2`. | G19 |

```
rexx cornerman.rex version
rexx cornerman.rex health --config /etc/cornerman/cornerman.conf
rexx cornerman.rex snapshot /var/backups/cornerman/now.zip --config /etc/cornerman/cornerman.conf
rexx cornerman.rex restore /var/backups/cornerman/now.zip --config /etc/cornerman/cornerman.conf
rexx cornerman.rex drill /var/backups/cornerman/now.zip --config /etc/cornerman/cornerman.conf
```

**Found by the drill test (G17) and fixed before publishing.** The databases run in WAL mode. The first snapshot copied the live `-wal` and `-shm` files raw, beside the `VACUUM INTO` copies. When the test damaged a database header, SQLite rebuilt the damaged page from the stale WAL frame, so the drill passed a broken snapshot. In real use, a stale WAL beside a fresh copy can also replay a state that never existed. Snapshots now leave out `-wal`, `-shm` and `-journal` files, because `VACUUM INTO` already holds every committed change.

## Availability (from the grid lane's brief; this replaces dev1's design)

- **Main:** a guest on ED209M: a RexxOS MI after grid milestone G5, or a plain KVM guest before that if Tom says go. TLS terminates inside the guest.
- **Spare:** a guest on another site. london1 is recommended; Tom decides.
- **Backup:** every 15 minutes, `cornerman snapshot` on MAIN, shipped to the spare over XTP (`cornerman.snap`), with retention and a third copy on another provider. The spare runs a daily `cornerman drill`. Targets: RPO 15 minutes, RTO under 10.
- **Flip:** Tom's one command (`cornerman_flip.rex`, built by the grid lane).
  1. Check the target's health.
  2. Drain the old main and ship a final snapshot.
  3. Raise the epoch, so C5 fences the old main.
  4. Repoint the CNAME.
  5. Check from outside.
- **Later:** Storage Fabric replaces snapshot shipping, and an XTP HTTPS edge replaces the CNAME flip.

## Second opinion and vault (dev1, unchanged)

See the `cornerman.opinion` and `cornerman.vault` sphere articles. In brief:
- The hold's verdict gates the call (ESCALATE or BUDGET).
- The hold builds the packet; it contains no transcript.
- The user confirms on the user channel, never through an MCP tool.
- A quote must be sent within 15 minutes, and only while the session still gives the same packet.
- The reply is testimony (P1).
- The billing record holds tokens, cost, both SHA-256 hashes, and who confirmed and when.
- Keys are stored ChaCha20 plus HMAC-SHA-512, encrypt-then-MAC, with caps per key.

## Files

- `CornermanService.cls`: `ShCornerman` (the contracts) and `ShCornermanBroker`.
- `cornerman.rex`: the operator command (version, health, doors, snapshot, restore, drill, suspend, resume, bind, unbind, book, keys).
- `CornermanSignin.cls`: sign-in by one-time link (dev2).
- `CornermanPolicy.cls`: corporate policy and residency (dev3).
- `CornermanFronted.cls`: Sovereign Fronted (dev4).
- `CornermanOAuth.cls`: C8, OAuth for MCP clients (dev5).
- `CornermanAuthority.cls`, `CornermanGateway.cls`, `CornermanSurfaces.cls`, `CornermanRoles.cls`: the front doors (dev6, zonal from dev9).
- `CornermanFiles.cls`, `CornermanRoutes.cls`: files and transfer tickets (dev7).
- `CornermanAdmin.cls`, `CornermanZones.cls`, `CornermanConsole.cls`: the admin console and the zone file (dev8).
- `CornermanServices.cls`: service routing (dev10).
- `CornermanBooks.cls`: the operator's book tool (dev11).
- `CornermanMail.cls`, `bridge/cornerman_smime_sign.bridge.json`: sign-in mail through the SMTP Secure Stack (dev14).
- `CornermanFs.cls`: files with no shell (dev16) and archives through oorexx_archive (dev17).
- `CornermanCrypto.cls`: the Foreign Runtime crypto provider, installed the same way by `cornerman.rex` and the tests (dev17).
- `CornermanKeys.cls`, `tools/cornerman_keys_node.rex`, `tools/RUN.md`: the key check and the node run sheet (dev15; a host tool).
- `tools/cornerman_books_node.rex`, `facts/`: the per-node zone.book script and its facts files (dev12; london1 from dev13).
- `CornermanRemote.cls`, `CornermanHost.cls`, `CornermanWire.cls`, `tools/cornerman_plugin_host.rex`: plugins in their own MI (dev38).
- `CornermanServer.cls`: the waiting room for quiet connections (dev37).
- `SleeperHoldOpinion.cls`, `SleeperHoldVault.cls`, `providers.src`: from dev1.
- `tests/`: `run_tests.sh`, one `unit_*.rex` battery per area, sealed expectations under `tests/<area>/expected.txt` with `SEAL.sha256`, `TestZones.cls` (the scratch zone-file fixture), `with_crypto.rex`, `module_versions.rex`, `module_versions.held`, `mail_mx_fixture.rex` (the loopback MX for ML07), `NoShellGuard.cls` (the dev16 guard), `unit_keys.rex` (the key check, with scratch keys made by openssl).

Tools used: all package code is ooRexx 5.3; from dev16 the service uses no shell tool (oorexx_posix and RexxUtil instead); the per-node script uses `readlink`, `diff`, `chmod` and `mkdir`; the mail and key tests make scratch keys and certificates with `openssl`; the key check runs `openssl`, `find` and `stat`. Edits were made with ooRexx scripts, python3, perl and sed; none of them ships.
