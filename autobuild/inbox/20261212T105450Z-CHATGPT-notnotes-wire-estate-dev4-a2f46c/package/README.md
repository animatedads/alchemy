# NotNotes Wire estate read port — v0.1-dev4

This is a **consumer-only, read-only, estate-ready adapter** for the accepted
`NOTNOTES.READ` named MI service. It does not replace or wrap SecurityManager,
NotNotesReadSurface, the approved ooDialog Designer, or Wire UI Server. It
normalizes the already-authorised `NotNotesUiReadModel` into the existing
NotNotes Wire semantic field names (`rows`, `detail`, `selectedKey`, etc.).

An authenticated **host-owned** `list(start,count)` / `read(key)` client facade
is injected by the production gateway. Never create credentials, a trusted
principal, route or country policy from browser-provided fields. The port
exposes `page`, `choose`, `snapshot`, and the *two* semantic actions
`NOTNOTES.READ.PAGE` and `NOTNOTES.SELECT_DOCUMENT`. The old dev13 mutating
`NotNotesWebProjectionPort` must **not** be mounted on a protected estate
session; no mutation or intention verbs are admitted here.

The source intentionally imports the already accepted
`packages/notnotes_designer_browser_v0.1-dev4/src/NotNotesUiReadModel.cls`,
instead of copying that security/identity view-model. A new `NOTNOTES.WIRE.ESTATE_READ/1`
contract identifies the restricted projection. Exports are detached directories.
Data is cleared after denied/suspended service responses; documents are
selected by KEY+IDENTITY only, never a row index. Page size is 1..100.

**Not a live deployment or production admission.** The model-based Grid
scenario in `tests/test_grid_emulator.rex` exercises two UK MUs, one US MU,
named-service request/reply, and the read projection using the estate Grid
emulator and the real NotNotesGridServiceHost transport boundary. Its host
and session fixture is deliberately non-production and does not qualify
RFAuthentication, actor attestation, LDAP, signing, native XTP, failover,
or durable SQLite storage. Existing secured NotNotes service tests retain
responsibility for authentication and legal zoning enforcement.

Native tests:

```sh
# In estate with ALCHEMY_REPO_ROOT and relevant package REXX_PATH:
rexx tests/test_port.rex
rexx tests/test_grid_emulator.rex
```

Submitted with canonical `alchemy.autobuild.integration/0.3`. The first Autobuilder dev1 run passed the native model gate but failed
while resolving WireUIProtocol.cls from the service host. dev2 adds the
accepted Wire UI Server, Grid storage, Queue Fabric dev8, Time and NewShell
dependency paths in its explicit REXX_PATH; both tests remain required
qualification gates; Autobuilder publishes only if they pass.

Grid dev17 has per-MU service-discovery tables. The native emulator test ticks
service advertisements to the client MU and asserts the named target resolves
locally before sending the first request. The global lookup is insufficient.

Trusted host lifecycle now exposes `invalidate` (not a browser semantic
action). On logout, transport closure, role/session loss or changed actor,
the host must invoke it before rendering, which recreates an empty read
model, discards protected rows/details and advances viewRevision. Reopening
a session requires an independently authorised new read.
