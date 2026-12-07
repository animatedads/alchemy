# Memory Fabric zoning candidate 6 — 2026-12-07

**Contract:** memory.fabric.zoning/0.1 (proposed common Storage/Grid authority adapter).
**Status:** LOCAL_PASS, not sovereign deployment certification.

Memory Fabric is a data-plane sovereignty boundary. A UK/EU-only workgroup must not
spill volatile memory, derived results, page buffers, replica data, migration state
or checkpoint material into a USA node, nor traverse one. Encryption, cheap/spare
capacity, same machine or same MU, failover, and emergency state cannot override
this. Unknown/unverified/expired policy or path denies. No global default.
A sovereign profile is an explicit membership/control assurance identifier, not
an inference from the cloud's region marketing. Zone identifiers are exact
authority-issued names (e.g. EU, UK); wildcard/UNKNOWN/GLOBAL/ANY/WORLD not accepted.

## Deployment boundary

Construct MemoryZoneGate with a locally configured, authenticated estate adapter
and fabric ID. Construct MemoryZonedFabric with the private dev10 registry and
trusted clock, not a caller-supplied registry. Expose the zoned façade to trusted
scheduler/owner services; raw dev10 registry, native DMA bag, and built-in
allocators are retained as **internal legacy primitives**, not a sovereign service.
Do not expose them to cluster workloads. The existing per-page XTP ingress and
sender-capacity admission now default-deny without a zone gate/context.
MemoryXtpNamedControl~send is deliberately disabled (-8); it had no block/zone proof.
Planner rejects offers before locality/parallelism. Revalidate at capacity
admission and immediately before send with actual selected socket evidence.
Do not publish bytes after a failed per-page check. A zone check is additional
to existing ACL, fresh key, epoch, native transfer integrity and receipt checks.

## Authority contract (trusted injected local adapter, not request input)

All records are .Directory, VERIFIED exact .true, FROM inclusive / UNTIL exclusive
in epoch milliseconds. Lookup failures deny. No exposed secrets or payloads.
All IDs are exact case-sensitive canonical values, and numeric generation values
are whole numbers. The authoritative source owns expiry, revocation and binding.

- policyFor(fabric,kind,subject,generation): FABRIC, KIND (JOB or BLOCK),
  SUBJECT, GENERATION, REVISION, WORKGROUP, PROFILE, ZONES (.Array, nonempty
  explicitly allowed registered zone IDs). Missing/classification pending denies.
  Storage import and job outputs must inherit the intersection of all parent
  data policies; if empty or workgroup/profile incompatible, deny. This revision
  must come from the same authority as Storage Fabric; Memory never invents or
  expands it. New generation must not widen previous zones; an expired predecessor
  is not permission to relabel. Reclassification is an explicit external process.
- providerFor(providerId,membershipEpoch,providerGeneration,bootId): ID,
  EPOCH, GENERATION, BOOT, ZONE, WORKGROUP, PROFILE, fresh verified evidence.
  Identity Directory/Grid must bind site/legal zone and provider incarnation,
  not IP geolocation; evidence for stale boot or epoch fails.
- peerFor(authenticatedPrincipal,transportProof): same location fields plus
  PRINCIPAL exact match; local transport identity adapter, not caller labels.
- routeFor(operation,policyRecord,sourceEvidence,destinationEvidence,peer,proof):
  FABRIC, KIND, SUBJECT, POLICY_GENERATION, POLICY_REVISION, WORKGROUP, PROFILE,
  OPERATION, PEER, SOURCE/DESTINATION plus _EPOCH/_GENERATION/_BOOT/_ZONE,
  TRANSIT_ZONES and REVERSE_TRANSIT_ZONES (ordered full paths and ends, at least two entries each). Both control and data paths must be attested independently.
  This MUST be current attested path/route pinning for actual carrier and all
  possible fallback routes; no guess based on destination. If route cannot be
  fenced to allowed jurisdiction(s), refuse. A native route score isn't proof.
- MemoryZonePullContext uses routes~proofFor(peer,source,dest) for candidate
  planning; routes~proofForSocket(peer,source,dest,service,socket) must attest
  selected/fenced socket path before actual send. Unknown fails closed.
- Clock~epochMilliseconds comes from trusted service time.

Every allowed operation also needs normal auth/lease/ACL/receipt evidence.
Zoned service publishBlock only permits resident placement and same-owner
generation progression. publishMovedBlock checks old current owner, non-widening
policy, new provider zone, and MOVE route; it must be called only AFTER the
existing owner service has independently verified resident data and commit.
It is not a replica byte-transfer/receipt protocol. RTO2/MOVE/replica/checkpoint/
restore/migrate orchestration must consult the gate before transfer and commit;
Storage Fabric still performs independent backing/checkpoint policy and durable
write admission. For storage provider targets not represented by a Memory
Fabric provider, use the Storage Fabric authority and deny until adapter ready.

## Estate continuation / remaining gates

- Current Git main base observed 18870ecb7bbe0c383257964c6e712853d1165e2e;
  candidate5 src byte-identical to Library. Core dev10 archive SHA256
  91a05494c86ce7627f7a010af182c167701b5bf1f8ce2d93c99cda9d992644d8;
  dev6 is older Git base, do not silently downgrade. Bundled dev10 sources
  unmodified, native connector rebuilt from source in private test temp.
- Storage Fabric dev23 archive SHA256
  739f24089f5a73aad08dc225b774ebf7b0ab31336647b448bcfe823938a78ce0.
  Storage sphere v0.3 does not yet publish a common zoning authority.
  This is a proposed adapter shape, not competing policy ownership.
- The real signed LDAP/Security Manager/Storage policy & path attestation
  implementation and cluster application-framework/Job-to-Node/RTO2 service
  wiring are still required; no production authorization provider shipped.
- Local QEMU/DMA remains efficient, but actual secure activation must isolate
  zoned bags/leases and scrub pages before another workgroup receives them.
  Test OS swap, core dumps, hibernation, telemetry, temp/checkpoint staging,
  logs, crash recovery, replication/failover and route changes. No raw cores
  or page dumps across zone boundaries; no cross-zone confidential multicast.
- Derived policy issuance, durability of policy revisions, authoritative
  path attestation and native protected MU/MI page responses are not proven.
  Do not claim sovereign cloud compliance or ED209 FIELD_PASS from fixtures.
