# Canonical Authentication Roles and Memory Fabric — candidate11

Architecture: Tom Dyer. Implementation: ChatGPT.

## Resolved dependency baseline

- Alchemy Secured Dispatch v0.1-dev6, accepted tree
  34cb0ef20dd146814e9466e3d2196f8a8f5dc764.
- ooRexx Access Roles v0.1-dev3, accepted tree
  534ff0f3eb697f4266038f96a2347695a249c11a.
- Crypto v0.8.5, Runtime Reference v0.4, Foreign Runtime v0.22.6,
  Access Permissions v0.2, Alchemy Objects v0.8, Security Effect v0.14,
  institutional-policy v0.8, Wire UI Server v0.17.
- One exact shared Storage dev24-zoning1 class, from commit
  a22fdac440a5751ce4de4856b1e7e630c4b28838, Git blob
  fa983be109781e1e1a72b6c55ed9ff0fd1d58240. This supersedes the older
  candidate8 book pinned in dev6's documentation; actual dev6 zonal test
  runs with candidate11's exact newer class first on REXX_PATH. Do not
  load both versions or maintain separate live policy books.

Candidate9 and candidate10 Autobuild PASS; dev6 repairs the canonical
prefixed Memory digest. Rasen Falcon sphere rasenfalcon-auth-roles v0.1
articles application-api, zonal-controls and current qualification were
consulted. The authorization API is canonical; no local permission table.

## Trusted service binding

MemoryRoleZoneAuthority(authority, proofResolver) is a host bootstrap
adapter only. authority~zoneBook returns the SAME current canonical
StorageZoneBook used by all fabric gates. proofResolver~proofFor(credential,
principal,domain,door) MUST resolve the authenticated server session to
the actual accepted connection/proof object; fail closed on uncertainty,
expired/revoked binding or mismatch. Do not resolve from request fields,
principal/IP strings, or a client-selected book. The test table is only a
fixture. Gateway never receives the adapter, permit, source, registration
API, native handle or configuration.

Read: MemoryReadSurfaceFactory(sealer,capabilityAuthority,permit,source,
clock,domain,roleZoneAuthority,door='xtp',action='read-page',kind='PAGE')
creates and registers an exact target for the permit. Register its exact
permit-bound scope. The adapter requires proof identity to match the
actual accepted socket retained in the permit (not just a matching
canonical principal). Per-page range, live identity/key/ACL, exact block
generation/digest, owner, current book and route are revalidated.
Reserve: MemoryReservationAdmission and MemorySecuredReservation are
described in SECURED_RESERVATION.md. For operation RESERVE, the verified
MemoryZoneGate route evidence MUST include JOB_SOURCE_ENDPOINT and
JOB_SOURCE_FOOTPRINT exactly matching the attested ingress peer footprint;
the authority is attesting the job/digest-bound manifest source, not
merely that a client requested bytes. Missing evidence is denied.

Seal the host adapter, then construct canonical AuthorizationConfiguration
with zone authority (never legacyUnzoned), defineDomain/defineRole with
explicit countries, grant exact method, bindRole with exact scope and
explicit allowed countries, configure data-required actions, seal and
start. Only expose the resulting credential-bound ingress. Query is
advisory, invoke uses real interpreter METHOD interposition and independent
per-operation fabric checks. Role zone and binding zone cannot widen
data policy or domain zone. GLOBAL still requires all endpoints known.

Context derives execution/source/ingress identities, actual NODE,
PROVIDER and WORKSPACE footprints, directed/reverse route and immutable
MemoryZoneDataRef from the same successful fabric admission. For a read,
the owner is execution/data source (local data leg) and ingress is the
remote authenticated requester; the request direction is the reverse of
the data transfer direction. For reservation, the attested manifest
source is the ingress. No arbitrary remote input identifies these facts.
The adapter returns canonical DateTime bounds and length-framed revision
including book mutation generation and attested time bounds; canonical
dev6 computes the protected evidence SHA-256. Scope and both incarnations
are separately pinned by the underlying admission. Book-generation and
exclusive expiry checks fence read and reservation even after resume;
new admission/target required. No distributed transaction claim.

## Qualification and field boundary

Run tests/run_secured_reservation.sh and tests/run_secured_page_read.sh
with actual dev6 and dev3, full native provider and separate portable smoke.
Run tests/run_dispatch_dev6_zoning.sh with the actual upstream dev6 test
against the exact current book. Native provider runner asserts completions
and no fallback. Full matrix not repeated on slow portable fallback
because the short real read permit can expire; portable smoke exercises
the same classes, actual protected invocation and wrong-session denial.
Actual native owner data is verified before return, but the transport,
identity, route and job manifest authority are synthetic test evidence.

Production still requires authenticated live LDAP/session-to-XTP
binding, signed/anti-rollback book and role state, actual node/provider/
workspace/location and transport attestation, secure bulk XTP channel,
receiver integrity and capacity/credit, native DMA/swap/dump/cache/spill
isolation, cluster recovery and distributed irreversible-commit fencing.
No sovereign deployment, live placement or field approval claimed.
