# Memory Fabric zoning candidate7 — shared Storage authority

Architecture: Tom Dyer. Implementation: ChatGPT. 2026-12-07.

Contract: memory.fabric.zoning/0.2, consuming **storage.fabric.zoning/0.1**.
Candidate6 was accepted through Autobuild (ready commit 9bc4b0596dc18825e1acb3c3b324130c29d710d0).
Rasen Falcon coordination REQ-00008371 supplied the Storage contract; this
increment replaces the provisional independent zone-label vocabulary with the
exact upstream country-policy/endpoint book, without changing the dev10 core.

## One authoritative country policy

Authority adapter supplies the same StorageZoneBook instance/current snapshot
used by Storage and the estate Security Manager, not a request-supplied book
or application configuration. StorageZoning.cls is pinned unmodified from
Storage candidate commit 4e6d29bfc57fb9032248c782b75facd47638b673, Git blob
49c90d19fdc1f0743aa082dcb5c2eedba4ca0d02. The upstream candidate is in review;
the vendor copy makes this increment reproducible, not a second authority.
When Storage publishes the accepted API, use its single canonical class and
authority snapshot rather than independent loaded copies.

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
  PROFILE. These must independently bind the real MI/MU and its data footprint.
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
  the attested path. StorageZoneBook~check enforces all their countries.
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

## Qualification and remaining gates

Local r13196: 89 assertions plus candidate5 ingress/protected read with
current shared book fixture, 15 inherited dev10 core regression programs
with native connector rebuilt, XTP dev38 native build and planner dev5
sender/capacity tests. No actual sovereign node/cloud movement.
Fixture authorities are test-only and not deployment adapters.

Security Manager / signed LDAP policy and provider records, live attested
carrier and actual selected socket proof, multi-process transactional policy
fences, verified digest calculation at owner byte boundary, canonical storage
authority snapshot adoption, native bag isolation, swap/core dump/log/cache
and scrub/reassignment tests, cluster workgroup/Job-to-Node/RTO2 wiring and
ED209 live field qualification remain mandatory before sovereign activation.
An already emitted byte cannot be recalled; revoke before the next page and
commit. Fail closed when authority missing or unknown.
