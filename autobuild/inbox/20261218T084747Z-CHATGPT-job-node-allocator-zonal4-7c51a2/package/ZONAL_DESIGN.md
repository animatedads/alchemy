# Job-to-Node data-zone placement — 0.6-network1-zonal1

Architecture: Tom Dyer. Implementation: ChatGPT. 2026-12-07.

## Invariant

Residency is a hard constraint on *data use*, not a score, country tag, VPN,
operator jurisdiction, provider brand or billing preference. Execution must be
permitted wherever protected data are actually present: source and destination,
CPU/GPU/NPU, RAM, paging/swap, scratch/model cache, output and intermediate storage,
logs/backup replicas, and transit or external API processing where applicable.
Derived results inherit the intersection of the source policies unless the
responsible data authorities explicitly issue a new policy.

The estate's Storage Fabric owns object/replica policy and location; Memory
Fabric owns block/provider residency and generation; Job-to-Node owns
placement. Neither of the fabrics is replaced by the allocator. A queue delivery,
a signed placement lease or an encrypted tunnel alone is not transfer authority.
The country registry and authorities must establish actual physical locations,
including any externally managed service. No inference from IP address, node
name, tags or cloud region marketing; no implicit global allow.

## Integration surface (native ooRexx)

* `JobNodeZoneConstraint~new(resourceRef, allowedCountryCodes)`: immutable exact
  resource reference (use content digest or fenced block identity/generation)
  and explicit canonical uppercase ISO country identifiers. It is not a jurisdiction
  requirement. An array means alternatives; different resources combine by
  intersection, not union or containsAll. Unknown/wildcard identifiers refused. The trusted authority supplies knownCountry, using the shared StorageZoneCountries catalogue.
* `JobNodeDataZonePolicy~new(policyRef, revision, jobId, ownerNodeId,
  validUntilEpochMs, proofRef, constraints)`: authoritative complete manifest.
  Length-framed, canonical sorted digest; empty or duplicate resources refused,
  empty intersection cannot be placed. Even control-only/public work must
  have an explicit policy in strict compositions. No data listing in queue.
* `JobPlacementRequest~new(..., policyTags, zonePolicyDigest)`: optional
  final digest so the existing request and signed lease bind the exact zoning
  revision. A strict allocator refuses requests with no digest. Legacy
  compatibility compositions refuse any request carrying the digest rather
  than ignoring it. They are **not approved for protected data**.
* `JobNodeZoneAuthority~policyFor(request,nowEpochMs)`: retrieve and verify
  current authoritative complete manifest for the exact job/task and owner.
  A real implementation must verify all actual input/output references and
  authoritative versions, not return a policy merely because the caller
  describes it. No user-supplied policy record is accepted over the wire.
* `JobNodeZoneAuthority~routeFor(request,capability,nowEpochMs)`: retrieve
  verified actual location/route evidence; return
  `JobNodeZoneRouteEvidence~new(requestDigest,nodeId,capabilityGeneration,
  executionCountries,memoryZones,storageZones,transitZones,routeMode,
  validUntilEpochMs,proofRef)`. LOCAL_ONLY means memory/storage footprints equal the full execution footprint
  and transit is empty. Multiple countries in an endpoint are all checked. NETWORK needs explicit known transit zones.
  Unknown location, missing proof, stale evidence, or any disallowed touched
  zone denies placement. For externally managed compute, include every
  processing/custody location; if unavailable, do not dispatch.
* `JobNodeEligibilityPolicy~new(externalAssessors,zoneAuthority)` enables
  mandatory zoning. `JobNodeAllocator~new(registry,eligibility,placement,
  digestProvider,proofAuthority,policyGeneration,admissionAuthority,
  ownershipRegistry,clock)` requires lease proof/ownership authority and a
  trusted clock supplying `nowEpochMs`. Callers cannot override clock.
  Continue using existing Security/Legal/Access/WLU constraints.
* Network service gets the same eligibility policy and clock as the allocator.
  Request schema `job.node.allocator.network.request/2` prevents a new client
  silently downgrading a protected request against an old server. Strict
  service rejects /1. The original /1 schema is legacy-only. PLAN is advisory,
  not transfer admission. Network client uses /2.
* Lease lifetime is bounded by policy and route evidence expiry; verify and
  renew re-evaluate current authority, including after durable recovery.
  Existing signed lease canonical digest incorporates the exact job request.
  A new policy revision requires a new admitted request. The zone-aware
  network ledger rechecks positive ALLOCATE/RENEW/CHECK replay against
  current authority with trusted server time. A cached PLAN must be requeried.
  Older superseded lease cannot verify or release replacement.

## Wiring the other lanes

Storage candidate 4e6d29bfc57fb9032248c782b75facd47638b673 (draft PR #152) defines storage.fabric.zoning/0.1. The optional JobNodeStorageZoneAdapter consumes its actual StorageZoneBook, StorageZonePolicy and StorageZoneEndpoint classes, verifies object ID+digest through book~policy(ref), expands explicit GLOBAL only to the known country list, and resolves complete typed endpoint footprints via the authority-owned book. It never invents location. The independent Memory Fabric candidate is still being developed.
This package supplies a *contract* for their verified policy and residency
adapters, not a new source of sovereign policy. No independently defined jurisdiction groups or country catalogue, actual node zone enrollment, host geolocation, provider capability
assertions or cross-border legal conclusions are hardcoded. A production
adapter must implement both authority methods, bind them to authenticated
Security Manager/registry records, and attest all actual storage and memory
locations. Allowing a policy such as UK/EU only means explicitly expanding
StorageZoneCountries~euUk (GB separate from EU) or other authority-owned group membership; never infer group membership from a node name.

GPU placement: the origin hashes the exact GPU task, including artifact/block
identities, builds the authoritative data manifest and pins its digest on the
JobPlacementRequest. All LOCAL, ESTATE, INCLUDED and PAID candidates must pass
the same zoning boundary *before* allocation, staging or cloud activation.
Remote .Gpu receiver must check the same lease and current authority before
any GPU operation; Storage/Memory Fabric must independently admit each actual
movement and output. A GPU/NPU capability or included quota cannot override a
zone rejection. Do not fall through to another zone if a lease goes uncertain.

No enforcement of actual network routes, remote providers, spill, or derived
data movement is claimed by this allocation-only fixture qualification.
The adapters must supply true current evidence and workers must recheck at
point of use. Old callers on legacy composition are not covered; strict
composition and schema /2 deployment is a remaining production gate.
