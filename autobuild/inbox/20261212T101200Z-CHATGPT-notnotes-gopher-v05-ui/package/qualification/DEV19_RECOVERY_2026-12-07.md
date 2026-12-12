# Mini NotNotes dev19 recovery candidate — 7 December 2026

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.
Baseline: main 9c4aa10363ca456f693aed3a429e752e33155444,
dev18 Git tree 502c3e32640ff730d84969f37b7c15a1237c87cb.
This candidate does not assert production deployment or release acceptance.

## Changes
- Four invalid ooRexx expressions repaired. Raw dev18 parser failed at persistence
  line 494 (rc 221); basic native gate then passed.
- Integrated already-published bounded CLI patch against exact source blob:
  50 row projection, stable in-process identity, page navigation. Native
  synthetic live-object test traversed 1,103 real documents in 23 pages
  without gaps or duplicates; first projection 0.007669 s. This is not
  a cold-persistence benchmark, nor is it evidence of query/view paging.
- Canonical versioned Rexx/SQL 0.1.1 and database selector 0.3.2 source paths.
  The native driver built against matching SQLite 3.46.1 headers and existing
  library, but current execution sandbox denies Unix sockets; rxapi cannot
  bind, RxFuncAdd fails, and the native SQL application test correctly
  fails closed. No native SQLite/WAL/migration claim.
- Restored the London TZif fixture from Single Time Service v0.10.
  Native date/fold/gap/persistence test passed.
- Batch test requires a disposable database root instead of deleting a fixed
  /mnt/data location. Original corpus never opened or changed.
- Added NotNotesReadSurface: protected READPAGE and READDOCUMENT methods using
  real app/domain projections; no raw document, app or node handle. Actual
  SecuredDispatch dev3 Access Roles dev2 PermissionAuthority/Access Control/
  Security Effect/SecurityManager checks pass. Trusted fixture authenticator,
  not production LDAP. Native Crypto 0.8.5 / Foreign Runtime 0.22.6 evidence:
  31 completed operations, zero failures (12 SHA-256, 19 SipHash). No fallback.

## Services gates
The host must use RFAuthentication from auth-roles dev2 with an estate LDAP
or approved session verifier, fixed application/tenant scope, actual sealed
ActionMap, role catalogue, isolated per-principal registry factory and real
gateway-package manager. Bind credentials server-side; clients never submit
principal, role or arbitrary method authority. Role visibility is advisory.
Scope is one isolated store; document-level ACLs, cross-tenant separation and
live LDAP/session revocation propagation, secured transport, audit persistence,
production endpoint integration are unqualified. Existing MiniNotesApp uses
the fixed Codex Reviewer: approval/edit/submit/create methods are intentionally
not mapped until actor attribution and durable approval/signing are repaired.
Do not expose the old CLI or raw app object to an untrusted request.

## Remaining release gates
Source qualification is not service installation. Stable durable native document
identity/revisions across fresh-process reopen remain a known defect; the current
read surface identities are only valid for the current session. Original
management-review and linked-dataset fixtures are absent from Git, so fixture
qualification and full inherited suite are incomplete. No automatic migration of
a live store. Native SQL gate is mandatory in Autobuild; reproduce on the
approved baseline with rxapi, exact provider, real WAL and migration. Full
954/983/10k corpus qualification, exact durable IDs, revision/signature evidence,
multi-node security and wire service integration remain open.
