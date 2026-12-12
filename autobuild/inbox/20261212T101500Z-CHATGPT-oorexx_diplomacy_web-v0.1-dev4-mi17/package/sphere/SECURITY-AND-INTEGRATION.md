# dev4 estate integration update — 12 December 2026

Target: MI resident service, not a static host. Grid emulator v0.1-dev17 is now accepted on main. Its SERVICE / world.read / world.write contract supplies two-site durable object storage, replay of journalled replies and quorum fencing. The internal DiplomacyMiTasks service is a first migration slice, not a complete game host. It stores sealed task inputs in world-managed objects; no application-owned files or recovery code. Identity is a trusted ingress parameter: raw SERVICE invocation is not a public authentication API. Only authenticated host-side application dispatch may use it. It is not yet connected to the live referee worker or browser surface.

The local native unit test passed 23 assertions on ooRexx 5.3.0 r13938 (supplied Ubuntu 24.04 package extracted in Debian container). Added process-mode grid scenario with a site destroyed at a committed human submission before the reply. It asserts completion, replay of r8, restoration of stored data and no UK-resident items on foreign MIs. The fixture's UK residency is a test choice, not a change to production jurisdiction. Native API transport fixture, baseline suites and actual grid scenario must pass on Autobuild; no local full estate dependency checkout or external network was available.

No paid LLM invocation, no public deployment, no claim of end-to-end phase recovery. Remaining: bind the authenticated task broker to this service with durable game metadata, player deadlines, referee continuation and provider effects via the platform's UNCERTAIN semantics. Use secure Wire deployment and real MI service registration. The older dev4 review notes below are historical; emulator service hosting is no longer missing.

# dev4 review update: MI service and native API client

See ../deploy/MI.md. Prior dev3 evidence is not dev4 qualification.

# Diplomacy web consumer — v0.1-dev3

Architecture Tom Dyer. Consumes engine v0.1-dev7r1, no referee modification.
The non-playing LAB owner can review all delivered press; seated humans and
delegated players cannot view any other player's instruction or current order,
and only own sent/received delivered press. The human-game owner does not get
reviewer privileges. Public results are released after adjudication; press
after all round submissions are collected. Sponsored opponents require an
independent sealed profile; profile label/seal is not instruction access.

Production must bind authenticated user to immutable native session and
unique queue principal. DiplomacyWireIngress verifies queue-bound AP,
application and session against every envelope, before calling app.receive.
Separate views/queues prevent private projections from being mixed. Do not
reuse fixture's identity-switch action. Public registration and revocation
are separate estate identity integration.

Native worker freezes all-human roster, uses only existing detached task
frames, issues game-scoped one-shot capability, rejects foreign/stale/late
submissions, and waits asynchronously. Task duration is bounded. This version
runs a real one-year game under dev7r1 (sequential source callbacks, round
barriers). Canonical journal ingress is trusted-only, worker stores journal
in a fresh private directory; production has not yet established durable
database nor restart recovery.

Exact developer disclosure includes all 11 dev7r1 src files and four core
data files, whose SHA256 hashes match the official package manifest. No
credential, user prompt or private exchange is in that bundle. Real provider
admission and expenditure remain gated. The native phase engine does not
receive a new legal order oracle or other referee bypass.

See README, VALIDATION and deploy/ED209M.md for precise status.


## dev3 method authority and mixed runners

Host creates one verified session/dispatcher/registry per Wire connection
using RFAuthentication dev2, DiplomacyIdentityGate (required live directory
role), RoleAuthority dev2 and SessionDispatcher dev3. Explicit role grants
apply to the exact protected DiplomacySecuredSurface methods, not arbitrary
actions; each surface is bound to USER:<verified principal>. '*' scope in the
role catalogue only expands over the binding's own scope. The host must keep
role binding lifecycle consistent with directory membership, and revoke old
connections/outbound queues on logout or changed roles. Only
DiplomacySecuredWireSession is a deployment candidate; both its gateway package
and the inherited Wire session/ingress package must be passed in the
dispatcher gateway list. Never expose raw domain, worker, surface or registry
objects. Role security does not replace seat ownership and journal privacy.

Mixed and LAB game starts freeze exact roster, admit each independent engine,
and use the same qualified controller and player codec. Sponsored authors
cannot sit in the game. Only a non-playing LAB owner reviews all committed
press. Private raw calls/memory/instructions remain operator-only, not Wire.
An exact, sealed per-seat grant is necessary to initiate model calls; actual
user spending requires separate host consent and secure credential storage.
Designer approvals have a distinct DESIGN:<game> namespace and use identical
immutable bytes, no opponent strategy, user key or game state. The async
result installs only on the same still-owned lobby seat and prompt revision.
