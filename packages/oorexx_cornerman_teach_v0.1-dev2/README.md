# oorexx_cornerman_teach v0.1-dev2

Cornerman Teach a Task, the server side, in ooRexx: pairing the app, receiving and sealing the lessons it
syncs, erasing them, and serving them to agents through the `teach.*` tools. The client is
`cornerman_teach_client` (Java, v0.1-dev7 adds the `pair` command this package answers).

- Architecture: Tom Dyer.
- Coding: Claude (Opus 5.5), 19 Dec 2026 (dev1), 21 Dec 2026 (dev2, the plugin form).
- Written by: Claude (Opus 5.5), lane cornerman-teach.
- Design: sphere `cornerman-teach` (ct.offline, ct.policy, ct.lessons). Sealed TT06-TT09, TT20, TT32,
  TT33, TT35 (REQ-00013113, addendum D). Server expectations SR01-SR08 and PR01-PR04 posted before code
  (REQ-00013235), derived from the sealed design.

This is a companion package. It does not edit Cornerman (owned by the Cornerman chat, lane sleeper-hold);
it uses Cornerman v0.1-dev22's policy (ShPolicyBook, ShPolicy~forbids, ShPolicy~ruleLine, ShPurpose~detect),
crypto install (CmCrypto), file tools without a shell (CmFs) and no-shell guard as they are. Wiring the tools
into ShCornermanBroker and the routes into Cornerman's doors is a request to that chat (INTEGRATION_REQUEST.md).

## As a Cornerman plugin (dev2)

Cornerman's plugin contract (sphere cornerman-plugins, DESIGN.md v0.1, seal list 39414ec1...ce67, sealed by Tom on
21 Dec 2026) names Teach as its first plugin. dev2 adds what the contract asks of a plugin and changes no rule:

- `cornerman.plugin.json`: the manifest. It lists the tools with JSON Schema 2020-12 input and output schemas,
  annotations from effect and idempotent, the four ticketed actions and two view models, the three DEVICE doors,
  the stores and their residency, Record event types, the inbound scrub, settings, seals and sphere.
  `tools/plugin_hashes.rex write|check` records and checks the sha256 of the four files the registry loads.
- `CmTeachSurface`: the one surface class. Every operation is a PROTECTED method taking the core's
  CmPluginContext, then its arguments. Errors use only the core's codes, in the contract's body. The store logs
  through the core's `cornerman.teach` logger.
- `export(ctx)` returns a ZIP of UTF-8 JSON: lessons with every sealed version, devices, the journal. There are no
  tokens, keys or salts in it. `erase(ctx)` removes everything of the tenant.
- `CmTeachMcp~callAs(agent, tool, args)` is the tools for a caller the context has already identified. dev1's
  token path still uses it.

Interim forms until the contract answers REQ-00013641. Each is marked in the manifest and tested (TP11):

- **G1:** the device and code index stays in Teach's own store, because a DEVICE door and the pair door arrive
  before the tenant is known.
- **G2:** the wrapping key stays in Teach's own store.
- **G3:** no scrub; seals record SCRUB=NOT_WIRED. A scrub must inspect after verification, never rewrite a signed
  body.
- **G4:** a client's scope comes from `context~settings("scope")`.

`tests/CmPluginContextDouble.cls` holds only what contract 2.5 lists, so core dev23 can check its real context
against what Teach calls.

## Parts

| Class | File | What it does |
|---|---|---|
| CmTeachJson, CmTeachNum, CmTeachBool | CmTeachJson.cls | JSON reader that keeps types; canonical writer byte-identical to the client's Canon (keys sorted, whole numbers as longs, fractions refused, the client's escapes) |
| CmTeachStore | CmTeachStore.cls | pairing codes, devices, agent tokens; receive, verify and seal; erase; the hash-chained journal; lessons sealed at rest |
| CmTeachMcp | CmTeachMcp.cls | teach.for, teach.lesson, teach.interests, teach.report, teach.propose |
| CmTeachHttp | CmTeachMcp.cls | POST /teach/pair, /teach/sync, /teach/erase for a door to call |
| CmTeachLog | CmTeachLog.cls | the run log through oorexx_logging v0.7; ids, states and reasons only |

## Behaviour

- Pairing (PR01-PR04): the signed-in web page asks `issueCode(account, profile)` for a 10-character
  one-time code, valid 10 minutes, kept only as its SHA-256. The app sends it with its Ed25519 public key
  (SPKI, base64). The device id is the first 16 hex of SHA-256 of that key, as the client computes it. The
  token (256 bits) is answered once and kept only as its SHA-256. `revoke` ends a device. A device token can
  pair, sync and erase. It cannot call a teach tool.
- Receive (SR01-SR05): the entry's device must be the token's device. The body must be schema
  cornerman.teach.lesson-version/1 and match the entry. Its canonical SHA-256 must equal the stated digest.
  The approval (cornerman.teach.approval/1, id, version, digest, APPROVED_ON_DEVICE) must verify against the
  registered key. The same version again gets the same answer. If Cornerman holds a head for the lesson, an
  upload whose prev is not that head is CONFLICT {head, headVersion} and nothing is stored. A lesson's
  first upload is accepted whatever its local history.
- Policy (TT08): a work-profile lesson is checked against the account's company policy (ShPolicyBook by
  e-mail domain, ShPurpose~detect over the lesson's text). A forbidden purpose is REFUSED PURPOSE_FORBIDDEN
  with the policy's rule line. Personal lessons are not under the company's policy.
- Seal (SR06): a journal line per event, hash-chained. The receipt is the line's hash. Digests in the
  journal are salted per lesson, and lesson text never enters it. Each lesson is a box with its own key and
  salt, wrapped by the store's master key (ChaCha20 then HMAC-SHA-512, the file's path inside the store as
  MAC label). Directories are rwx------ and files rw-------.
- Erase (SR07, TT35): the device signs cornerman.teach.erase/1 and the id. The box is deleted, and with it
  the key and the salt, so the journal's earlier digests can no longer be tied to anything. The erase is
  journalled without content. Erasing again answers ERASED.
- Serve: an agent has a scoped token, issued on the user channel, with kinds, sites and hosts.
  `teach.for {url}` returns sealed browser lessons for that origin. `teach.for {host, cwd}` returns terminal
  lessons for that host only (TT20), by name or machine-id digest. Every lesson carries its approval text and
  the device signature, so an agent can check it was taught by the user, and a note that it is data, not
  orders. `teach.report` with a step NOT_FOUND marks the lesson NEEDS_RETEACH, and its steps are withheld
  until it is taught again (TT06). `teach.propose` queues a draft tagged suggested-by-model, which is never
  served until the user seals it on the user channel (`sealProposal`) (TT07). No tool lists every lesson.

## Not in dev1

- Full Nelson on arrival. Cornerman keeps it off the runtime path (its NL08) while its gate fails, so every
  seal records SCRUB=NOT_WIRED instead of claiming a scrub. The client's capture rules already mask secrets.
- Zone placement (sovereign tenants on cornerman-sovereign). The store has one zone; Cornerman's zone book
  decides this when wired.
- Cornerman Record. Until Record exists, the per-tenant journal stands in for it.
- POLICY_OVERRIDE (the user overriding one refusal on the user channel), the web page that issues codes and
  agent tokens, and HTTPS. These belong to Cornerman's doors.
- Cornerman's own signature on served lessons. Lessons carry the device approval and the receipt only.

## Tests (dev2)

- `tests/unit_plugin.rex`, TP01-TP11 (REQ-00013643, sha256 83062fd6...cdf52, text in
  `tests/TP_EXPECTATIONS.txt`): 27 PASS, 1 KNOWN. The KNOWN is TP08d: oorexx_archive's ZipWriter dates every
  entry 1980-01-01, which contract 5.4 forbids. I have asked the archive's owner and left their writer alone.
- `tools/plugin_hashes.rex check` runs before it.

## Tests

`sh tests/run_tests.sh` (declared to Autobuild):

- `tests/unit_teach.rex` runs under `tests/with_crypto.rex`, with the Foreign Runtime crypto and
  Cornerman's no-shell guard on every Teach package. It covers SR01-SR08, PR01-PR04, TT06-TT09, TT20, TT32,
  TT33, TT35, box tampering, agent scope, interests and the log.
- `tests/interop/run_interop.sh` runs InteropTest.java with the real client classes (v0.1-dev7) against
  this package through a pipe in place of HTTPS. It covers pairing, a version 3 lesson full of escapes
  verified and sealed, resend, tamper, serve with a signature the client verifies, version 4 on the head, a
  rival on the stale head, delete and erase, and a wrong token leaving the entry queued.
