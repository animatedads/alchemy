# oorexx_cornerman_teach v0.1-dev5

Cornerman Teach a Task, the server side, in ooRexx: pairing the app, receiving and sealing the lessons it
syncs, erasing them, and serving them to agents through the `teach.*` tools. The client is
`cornerman_teach_client` (Java, v0.1-dev7 adds the `pair` command this package answers).

- Architecture: Tom Dyer.
- Coding: Claude (Opus 5.5), 19 Dec 2026 (dev1), 21 Dec 2026 (dev2, the plugin form); dev3 Claude, Opus 5.5 or
  Fable 5.2, not established (sphere article ct.keepout); dev4 and dev5 Claude (Opus 5.6), 23 Dec 2026.
- Written by: Claude (Opus 5.5); dev4 and dev5 parts Claude (Opus 5.6), lane cornerman-teach.
- Design: sphere `cornerman-teach` (ct.offline, ct.policy, ct.lessons). Sealed TT06-TT09, TT20, TT32,
  TT33, TT35 (REQ-00013113, addendum D). Server expectations SR01-SR08 and PR01-PR04 posted before code
  (REQ-00013235), derived from the sealed design.

This is a companion package. It does not edit Cornerman (owned by the Cornerman chat, lane sleeper-hold);
it uses Cornerman v0.1-dev22's policy (ShPolicyBook, ShPolicy~forbids, ShPolicy~ruleLine, ShPurpose~detect),
crypto install (CmCrypto), file tools without a shell (CmFs) and no-shell guard as they are. Wiring the tools
into ShCornermanBroker and the routes into Cornerman's doors is a request to that chat (INTEGRATION_REQUEST.md).

## Metered at 0 WLU (dev4)

Decision, Tom Dyer, 23 Dec 2026: Teach is part of the Cornerman subscription. It is metered, and each meter weighs 0
WLU, because the workload is the customer's. WLU counts only work that arrives at the estate and is processed there.
This plugin reports facts, 1 for each answered call: `teach.lookups` (for, lesson, interests), `teach.reports`,
`teach.proposals`; `teach.synced` is declared and nothing reports it until the core has INDEXED doors. A refused call
reports nothing. The weight of 0 is in the core's signed rate card (wlu.book, Cornerman dev33), not here:

    RATE TEACH.LOOKUPS 0
    RATE TEACH.REPORTS 0
    RATE TEACH.PROPOSALS 0
    RATE TEACH.SYNCED 0

Tested against that card in core v0.1-dev33 (dev5: MT01-MT05, REQ-00014275; RT01-RT06, REQ-00014299):

- With the four lines, every answered call is journalled and nothing is charged. When the allowance is used up, the
  Teach tools go on answering.
- Without the four lines Teach is free as well, but core dev33 does not log that they are missing (RT04b, KNOWN,
  reported to the core's owner). Check the lines before signing.
- With an unsound wlu.book the core refuses every Teach call with ALLOWANCE_UNAVAILABLE. An agent gets an error, not an
  empty list.

## When a subscription ends

Decision, Tom Dyer, 23 Dec 2026. Stops: sync, sealing and lessons served through Cornerman. Goes on, on the customer's
computer: open, export and delete lessons, and local agents reading approved ones. The core's entitlement check does the
stopping; this package and the client hold no subscription check.

## In the real Cornerman core (dev3)

dev2 was written to the plugin design and tested with a stand-in. Cornerman core v0.1-dev23 (Cornerman chat, lane
sleeper-hold) then shipped the real registry. dev3 loads and runs in it: `tests/unit_core.rex` stands up the real
service the way Cornerman's own battery does, admits Teach through a signed plugins.book, and calls the tools
through OAuth, the gateway and the Security Manager (TC01-TC09, REQ-00013731; 9 PASS, 0 plugin guard refusals).

What changed to fit the real core:

- **Manifest** in the core's shape: scopes as a map to USER or READONLY, `package.main`, `data.stores`, events as
  names, `requires.core >=0.1-dev23`, scalar-only input schemas. `tools/plugin_hashes.rex write|check` pins the
  five files the core loads.
- **Surface** `CmTeachSurface` subclasses the core's `CmPluginSurface`. Each tool is a PROTECTED method that takes
  its arguments and context from the core.
- **Storage** under the core is the context's own stores, `lessons` and `journal`, through `CmTeachCtxSpace`.
  No Teach file is touched. Lessons are plain JSON there, because the core's export reads stores verbatim and
  at-rest encryption is the core's (design G2, draft). The core's export and erase therefore cover Teach.
  File mode (dev1's standalone store with sealed boxes) is unchanged and still tested.
- **Arguments:** the core carries scalars only, so `teach.report` takes `results` and `teach.propose` takes
  `draft` as one JSON text field each. Bad JSON is INVALID_ARGUMENT.
- **Answers:** the core's dispatcher hands out plain data only, at most 4096 values a result, so numbers and
  booleans go out as text. Each lesson carries `bodyJson`, the sealed version exactly as signed; its SHA-256 is
  the lesson's `sha256`. A list too large for one answer goes out as summaries with `truncated`.
- **Record events** teach.sealed, teach.erased and teach.reteach go to the core (digests only).

Not possible until the core has it: the pair, sync and erase routes and the actions (doors and actions are recorded
but not wired in core dev23), the credential index (G1), core sealing (G2), scrub (G3), per-client scope (G4). In
the test, lessons are sealed through Teach's store with a real tenant context, as the INDEXED door will do.
Company policy at seal (TT08) is checked in file mode only: the core's context carries no policy book yet.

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
  first upload is accepted whatever its local history (accepted by Tom Dyer, 23 Dec 2026).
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

## Tests

`sh tests/run_tests.sh` (declared to Autobuild):

- `tests/unit_teach.rex` runs under `tests/with_crypto.rex`, with the Foreign Runtime crypto and
  Cornerman's no-shell guard on every Teach package. It covers SR01-SR08, PR01-PR04, TT06-TT09, TT20, TT32,
  TT33, TT35, box tampering, agent scope, interests and the log.
- `tests/interop/run_interop.sh` runs InteropTest.java with the real client classes (v0.1-dev7) against
  this package through a pipe in place of HTTPS. It covers pairing, a version 3 lesson full of escapes
  verified and sealed, resend, tamper, serve with a signature the client verifies, version 4 on the head, a
  rival on the stale head, delete and erase, and a wrong token leaving the entry queued.
