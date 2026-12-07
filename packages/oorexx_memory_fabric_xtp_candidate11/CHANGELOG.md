# 0.1-candidate11 — 2026-12-07

- Actual canonical ApplicationAuthorization dev6 and Access Roles dev3; no homebrew permission compiler and no legacy unzoned mode.
- Host-only MemoryRoleZoneAuthority supplies exact current digest, typed source/recipient/execution footprints and both transit paths, same shared Storage book, generation and expiry.
- Read and reserve authorization require exact session-to-transport proof, not just principal; reserve requires an attested job-manifest source.
- Read and reservation surfaces pin book generation and expiry; old surfaces cannot revive after suspend/resume.
- Full native Crypto qualification and portable smoke, plus upstream dev6 suite against the newer book; supersedes dev5 diagnostic (historical candidate9/10 remain immutable).

# 0.1-candidate10 — 2026-12-07

- Pin exact Storage dev24-zoning1 canonical class (REQ-00008399), use effective policy/endpoint views and generation fencing.
- Read permits bind exact book, generation, physical scope and minimum request/authority/route expiry; no revival after suspend/resume or evidence replacement.
- Trusted allocation lease ceiling uses actual provider/workspace expiry (not a lease issuer); local job/block policy intersection observes same book generation.
- Role/dev5 interoperability diagnostic retained; delayed distributed publication/actual cross-host transport remain open.

# 0.1-candidate9 — 2026-12-07

- Protected native read slices under actual Secured Dispatch and Security Effect, no second permission engine. Exact source/destination incarnation, block digest, roles and forward/reverse physical route scope.
- Trusted owner verifies whole-block SHA-256 and derives immutable per-slice hashes; checks current read context immediately before and after native read; corruption quarantines source.
- Package-private native reader plus credential-bound surface factory blocks direct and cross-principal sends. No raw handles returned.
- Bounded qualification path (16 MiB block, 512 KiB logical slices), not complete large-page XTP transport; no writes or ownership moves authorized by read role.

- Actual dev5 canonical digest interoperability diagnostic; tested validation-only repair proposal (not an upstream accepted release). No policy aliases.

# 0.1-candidate8 — 2026-12-07

- Exact StorageZoning source from Storage secured continuation (REQ-00008375): UTC endpoint expiry, suspension/quarantine, actual provider/workspace footprint.
- Both source and destination footprint and ordered forward/reverse routes checked again after route resolution, including pending changes and per-page continuation.
- Protected exact-resource reserve operation via actual ApplicationAuthorization dev4 and Access Roles dev2, with centrally assigned role binding, independently current data zoning, and no raw registry returned.
- Core dev10 unchanged; role-protected remote read and distributed end-to-end commitment remain deployment gates.

## Candidate7 / sphere v0.6 — 2026-12-07
- Supersede provisional zone names with exact StorageZoneBook.
- Digest-bound identity, typed bidirectional routes, derived policy intersection, local attach and non-widening MOVE.

## 0.1-candidate6 — 2026-12-07
- Zoned capacity/residency, transfer path and page admission; fail closed.
- Preserve dev10 native baseline; test with current XTP dev38, dev5 planner.

## Candidate5 (2026-10-29): protected XTP dev34 message ingress
- Added actual dev34 accepted-socket/protection/keyPrincipal adapter and bounded MFXR1 decoder.
- Live key-state and expiry checks, conservative encrypted-only policy, page-by-page revocation.
- Read-only fixture regression for protected metadata, ACL, replay and malformed messages.
- Updated Memory Fabric Gopher sphere to v0.4 and direct Git publication route.
- Not yet integrated with real dev34 native listener/LDAP in two processes; no page data response.

## 0.1-candidate4 (2026-10-27)

- Fail closed on authenticated principal drift between credential resolution and ACL/replay admission. Add a regression with alternating identities. Update sphere v0.3.

# Memory Fabric XTP changelog

## 0.1-candidate4 (2026-10-27)

- Add `MemoryXtpReadIngress.cls`: provider-authoritative source-side unicast read admission, pluggable mandatory identity/ACL, service-route/class verification, bounded TTL/window/request ID, bounded duplicate ledger, and page-level revocation/epoch rechecks.
- Add real MemoryFabricRegistry and ServiceDescriptors source-side regression.
- Update Gopher sphere to v0.2 and document remaining native ingress, capacity and multicast gaps.
- Preserve candidate2 planning, capacity admission and native XTP rate qualification without implying distributed page transport.
# Memory Fabric XTP candidate changelog

## Candidate2 — 2026-10-23
- Rebased design and native qualification on Memory Fabric dev10, XTP dev25, Operational Planner dev5, Storage Fabric dev23.
- Added authoritative block and replica verification gate; fixed planning aggregate overcommit.
- Added per-domain operational capacity tickets and actual dev25 rate-limited named-service send adapter.
- Added tests for emergency, contraction, epoch, revocation, class/peer mismatch, and live XTP/UDP pacing.
- Created separate source-level Gopher Memory Fabric sphere v0.1 and identified canonical Gopher qualification still missing.

## Candidate1 — 2026-10-16
- Added two-replica planning semantics, XTP FIRST control seam, dev23 registration patch and architecture draft.
