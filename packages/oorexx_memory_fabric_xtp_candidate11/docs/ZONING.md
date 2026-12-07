# Memory Fabric zoning candidate11 — shared Storage authority and expiring footprint

Architecture: Tom Dyer. Implementation: ChatGPT. 2026-12-07.

Contract: memory.fabric.zoning/0.6, consuming **storage.fabric.zoning/0.1**.
Candidate6 was accepted through Autobuild (ready commit 9bc4b0596dc18825e1acb3c3b324130c29d710d0).
Rasen Falcon coordination REQ-00008371, REQ-00008375 and REQ-00008399 supplied the Storage contract; this
increment replaces the provisional independent zone-label vocabulary with the
exact upstream country-policy/endpoint book, without changing the dev10 core.

## One authoritative country policy

Authority adapter supplies the same StorageZoneBook instance/current snapshot
used by Storage and the estate Security Manager, not a request-supplied book
or application configuration. StorageZoning.cls is pinned unmodified from
Storage dev24-zoning1 immutable candidate commit a22fdac440a5751ce4de4856b1e7e630c4b28838, Git blob
fa983be109781e1e1a72b6c55ed9ff0fd1d58240. The upstream candidate is in review;
the vendor copy makes this increment reproducible, not a second authority.
Use its single canonical class and authority snapshot rather than independent
loaded copies. Raw recordedPolicy/recordedEndpoint are trusted persistence
only; ordinary admission uses effective policy/endpoint/check.

Candidate10 introduced, and candidate11 retains: the book identity and mutation generation during each
admission; a suspend/resume or endpoint/policy mutation during callbacks
invalidates that decision even if the eventual country sets match. A read
permit pins the book identity, generation, exact physical scope, and an
exclusive expiry at the minimum of request, policy, source/peer metadata,
route metadata and canonical routeExpiryMillis across all physical paths.
Neither resuming authority nor renewing endpoint evidence can revive an old
permit. Request replay retention stays at the original request TTL.

MemoryZonedFabric~reservationLeaseUntil supplies a trusted placement ceiling
clamped to requested, policy/provider, and earliest backing-footprint expiry.
Zero means deny. The existing capacity counter is not a lease issuer, and
Job-to-Node must consume the ceiling and revalidate at commit. The local
job/block admission compares both effective policies against the same book
generation. These are local fences, not distributed atomic commit or host
attestation. All signed authority and irreversible-commit gates remain open.

The StorageZonePolicy holds explicit country set and object ID+digest; GB
and EU are distinct, EU+UK is an explicit union. Explicit GLOBAL is permitted
only when the authoritative policy expressly says GLOBAL AND every endpoint is
known. Unknown/unclassified, mismatched digest and stale evidence deny. Every
country in a multi-country provider/endpoint footprint must satisfy policy:
region advertised by the provider is not sufficient.

MemoryZoneDataRef canonical identity
MEMORY:<JOB|BLOCK>:<hex fabric>:<hex subject>:<generation> uniquely binds
the stable subject to an immutable version's sha256:<64 hex> digest.
MemoryZonedBlockRef extends MemoryFabricBlockRef with immutable digest,
including it in canonical reference. Digest must be verified by the
trusted owner service, not supplied by a remote client. Old undigested
core handles are denied at the zoned façade. MOVE retains identical content
digest; a new generation may narrow its prior country policy, never widen it.
Job policy binds an authoritative digested job/data manifest through the same
book. MemoryZoneDerivedPolicy calls upstream StorageZonePolicy~derive using
exact book-verified input object IDs/digests. The intersection of all source
policies (Storage and Memory) is required before publishing a derived output;
missing or disjoint lineage denies. Issuance is Security Manager authority,
not a public application API.

## Trust and admission boundary

Construct MemoryZoneGate(authority,fabricId) only inside trusted estate
service. The provider has methods:

- zoneBook: actual current StorageZoneBook authority instance, not a fresh
  client-specific mutable replica; either one known book or current signed
  snapshot. Production requires anti-rollback, lifecycle and consistency.
- policyFor(fabric,kind,subject,generation): authenticated .Directory
  VERIFIED exact .true, FROM/UNTIL epoch milliseconds validity, FABRIC,
  KIND, SUBJECT, GENERATION, REVISION, WORKGROUP, PROFILE, DIGEST,
  POLICY_EVIDENCE (exact StorageZonePolicy~evidenceRef).
  It supplies metadata, not independent country policy. Gate resolves the
  exact shared policy and checks it is still current around endpoint checks.
- providerFor(id,epoch,generation,boot): authenticated fresh ID, EPOCH,
  GENERATION, BOOT, ENDPOINT_ID (typed NODE: stable identity), WORKGROUP,
  PROFILE, FOOTPRINT: ordered dense array beginning with ENDPOINT_ID and containing actual PROVIDER: and WORKSPACE: stable IDs, plus all cache, staging, spill and other resident/processing footprint IDs. Unknown, untyped or incomplete evidence denies. The footprint must independently bind the real MI/MU and its data handling, not just the request-facing node.
- peerFor(authenticatedPrincipal,transportProof): same fields plus PRINCIPAL
  (exact authenticated principal); no host/IP/caller-label inference.
- routeFor(operation,policyRecord,sourceEvidence,destinationEvidence,peer,proof):
  verified fresh FABRIC, KIND, SUBJECT, POLICY_GENERATION, POLICY_REVISION,
  WORKGROUP, PROFILE, DIGEST, OBJECT_ID, OPERATION, PEER, SOURCE/DESTINATION
  plus _EPOCH/_GENERATION/_BOOT/_ENDPOINT, FORWARD_ROUTE and REVERSE_ROUTE.
  Both paths are ordered arrays of stable typed endpoint IDs, start/end at the
  actual endpoints, include at least one ROUTE: with complete attested
  jurisdiction footprint. Include staging, backups, processing, administration
  and other data-handling services; carrier fallback must be fenced as part of
  the attested path. StorageZoneBook~check enforces all their countries. Both provider footprints and both paths are checked again together after route resolution. Endpoint evidence must carry positive, unexpired UTC Unix seconds expiry according to the upstream book; legacy undated records are rejected. Book suspension fences active checks until the trusted update commits; quarantine clears prior authority.
- MemoryZonePullContext uses routes~proofFor(peer,source,dest) in planning;
  routes~proofForSocket(peer,source,dest,service,socket) before actual send.
  No actual selected socket proof means denial.
- Clock~epochMilliseconds from trusted time.

Use MemoryZonedFabric with private dev10 registry. Filter every provider before
selection/reservation. allowsLocalAccess checks the digested current resident
block and workload policy on the actual provider before native attachment,
alongside normal job/MI and attachment leases. publishBlock gates new
residency, same-owner generation and no widening. publishMovedBlock also
requires exact previous digest, current predecessor and route authority;
call only after independent resident-data receipt from existing owner service.
allowsMovement provides the additional rights check for MOVE, READ_PULL,
REPLICA, MIGRATE, CHECKPOINT, RESTORE, SPILL, WRITE and ATTACH.
It is not the data-copy, commit or ownership receipt protocol.
The native DMA bag, raw dev10 allocators and registry remain privileged
internal mechanisms; Security Manager must deny raw access by application jobs.

Ingress rechecks ACL, identity, owner epoch, current digest policy and complete
forward/reverse route before each page read/publication. Sender verifies
planning eligibility, current resident owner or independent replica evidence,
capacity admission and actual socket. No bare MemoryXtpNamedControl send.
Queue Fabric carries fenced references and compact state only, never resident
bytes. Job-to-Node retains final lease; RTO2 recovery cannot widen country
policy; Storage checks durable checkpoint, spill and restore routes separately.

## Secured reservation

Actual ApplicationAuthorization dev6 and Access Roles dev3 (Security Manager METHOD checkpoint) protects allocation via MemorySecuredReservation. Exact resource scope binds job generation/digest, policy country set, workgroup/profile, actual provider and peer incarnations, both footprints and bidirectional route. A change in any scope field invalidates admitted surface. Role grants remain central; reserve rechecks sovereignty before mutation even when role authorizes. See SECURED_RESERVATION.md. Raw dev10 APIs remain private infrastructure.

## Protected native read slices

Candidate9 adds the exact peer/source/destination/route scope and actual
owner-side native byte verification via MemorySecuredPageRead. The real
Security Manager checkpoint authorizes the bounded read, then pageContext
rechecks the same sovereign path immediately before and after native read.
See SECURED_NATIVE_READ.md. This is not live cross-host delivery; do not put resident bytes in Queue Fabric.

## Qualification and remaining gates

Local r13196: 105 assertions plus candidate5 ingress/protected read with
current shared book fixture, 15 inherited dev10 core regression programs
with native connector rebuilt, XTP dev38 native build and planner dev5
sender/capacity tests. No actual sovereign node/cloud movement.
Candidate11 composes the canonical zonal role compiler with the same shared book; see ROLE_ZONING.md. Exact session proof and non-revivable reservation admissions are in addition to the original provider/route gates.

Fixture authorities are test-only and not deployment adapters. Exact scoped allocation is exercised through actual Secured Dispatch and Security Effect, full native Crypto v0.8.5 and portable smoke; deployment still requires host admission and durable authority.

Security Manager / signed LDAP policy and provider records, live attested
carrier and actual selected socket proof, multi-process transactional policy
fences, verified digest calculation at owner byte boundary, canonical storage
authority snapshot adoption, native bag isolation, swap/core dump/log/cache
and scrub/reassignment tests, cluster workgroup/Job-to-Node/RTO2 wiring and
ED209 live field qualification remain mandatory before sovereign activation.
An already emitted byte cannot be recalled; revoke before the next page and
commit. Fail closed when authority missing or unknown.
