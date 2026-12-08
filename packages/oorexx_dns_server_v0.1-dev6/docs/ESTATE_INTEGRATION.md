# Estate integration and authority boundary

## Reuse rather than recreate

| Existing authority | DNS consumes |
| --- | --- |
| LDAP main/spare and IdentityPeerEpochAuthority | committed generation, authority epoch, stable logical identity, fenced writer |
| RexxOS cluster arbitrator, rolling witness (grid rule R7) | placement, quorum permission and promotion; no DNS voting protocol |
| Auth | verified authority/commit receipt, signer keys, signature and revocation policy |
| Queue Fabric + XTP | authenticated DNS generation nudge, durable delivery, replay/catch-up; receipt is NOT commit authority |
| Storage Fabric or estate native durable-file provider | atomic emergency-slot generation and rollback-floor commit |
| Socket Provider + RxSock/RxSock6 | UDP/TCP listeners, IPv4/IPv6; DNS has no carrier policy |
| Instrumentation Mesh | active generation, mode, staleness, counts and readiness, not authority |

Existing sources consulted at estate listing commit 4b653224c0ad:
ldap-identity.authority, ldap-identity.semantic-boundaries, ldap-identity.current;
arbitrator.bootstrap, arbitrator.cluster, arbitrator.recovery;
grid.rules (R7 rolling witness; current plan moves witness to ED209M);
queue-fabric.routing-topics, queue-fabric.durability; rxsock6.current.
Grid R7 correction (7 Dec 2026): the rolling independent witness is not yet
implemented; signed role field seven is the seed list, not a witness grant.
The deployment plan and qualified binaries differ in some cases from checked-in
Git source. Reconcile exact accepted dependency revisions before integration.

## Write/control path

1. Operator changes the typed DNS zone resource through an authorised estate
   administrative interface. No publicly reachable DNS mutation endpoint.
2. Existing cluster authority/quorum authorises the writer. In particular no
   promotion if the independent witness is unavailable. The current LDAP
   role pair/rolling-witness rule is not replaced by DNS votes or by peer ACKs.
3. Validate and compile the complete next zone offline. One committed zone
   revision changes SOA serial according to DNS serial arithmetic; ensure
   authoritative completeness and DNS type/TTL policy.
4. Commit immutable canonical generation through LDAP authority, write before
   in-memory mutation. Sign and bind the zone, epoch, holder, committed
   revision, SHA-256 of canonical **zone bytes**, issue/expiry and commit
   evidence to the estate Auth. For a promotion with unchanged content the
   content digest and zone revision remain the same, not the signed receipt.
5. Publish durable Queue Fabric nudge topic proposed as
   `dns.zone.changed/<zone-id>`. Nudge contains zone ID and expected generation,
   not record data or permission to write. XTP carries authenticated delivery.
6. Each serving MI performs one LDAP BASE read of its configured current
   generation entry, not one lookup per RR. Decode and verify the whole signed
   envelope with a trusted estate verifier. A stale or conflicting envelope is
   rejected. Coalesced/offline subscribers can fetch the newest full generation
   on reconnect; do not require historical per-record replay.
7. Compile to a new immutable snapshot before publication. The local durable
   adapter commits exact verified envelope and monotone rollback floor in
   one atomic transaction; only after success switch the single active snapshot
   reference. Unguarded readers pin a reference for an entire query.
8. Report READY for the actual generation. Release old RAM after readers finish.

Proposed LDAP schema: separate DNS resource subtree, e.g.
`cn=<zone-id>,ou=dns,<estate-base>`, entry class `oorexxDnsGeneration`,
single-valued `oorexxDnsEnvelope` (bounded opaque canonical signed bytes).
Use a separately assigned estate OID and explicit access controls. The
current NativeLdapSchemaPolicy in LdapSchema.cls rejects unknown attributes;
this is a **required schema extension**, not already enabled. Do not overload
oorexxResourceRef, credential or identity fields. The current LdapWireClient
interface implements search(baseDn,scope,filter,attributes), returning a
DirectoryResult of LdapEntry objects with attributes~get. The adapter consumes
that verified source interface. TLS/BIND and bootstrap IPs belong to estate.

The signed-envelope format must be frozen with the Auth owner rather than
invent a competing key format. The injected verifier's verifyCommitted(envelope)
must return .nil or a detached record containing zone, epoch, revision,
holder, digest (64 hex), records (array of canonical record strings), and
envelope (the exact verified original bytes). It must verify source signatures,
commit evidence, configured authority, expiration/revocation and durable
rollback floor, and ensure records match the signed content digest.
The included tests use clearly labelled doubles, never production authority.

## Recovery and quorum loss

Serve last known committed data during a minority partition **only until the
configured signed freshness deadline**, set by the authority for the zone.
No new write or promotion without the existing quorum. No DNS self-promotion. Ordinary queries never
contact quorum. A trusted controller timer calls withdraw when the deadline
arrives; service route/readiness then withdraws. Expired or unverified state
must not be silently claimed authoritative.

Emergency file is a signed exact generation, not a separate DNS authority.
Retain local A/B slots and a durable monotone floor replicated to surviving
estate storage. The writer commitGeneration(path,envelope,epoch,revision,holder,digest)
must return true only after data and floor are atomically durable (fsync file,
rename, fsync directory, or equivalent fabric commit), perform compare-and-
replace fencing and be idempotent. No unsigned fallback. On restart use
bootstrap addresses and keys from the existing role file (no circular DNS
lookup). Prefer current LDAP; on recognised transport failure try the verified
emergency slot. A fresh but invalid LDAP response is a hard error, not licence
to use an old file. If neither valid source exists, remain unavailable. A
returning former main cannot install a lower epoch. Do not edit the emergency
file to change an IP during an outage: change authority or recover the role
through the existing arbitrator and approved restore-only path.

DNS itself is a read-serving workload: use separate MIs/failure domains and
multiple independently reachable authoritative endpoints. A rolling witness
is external to the main/spare authority pair, not another public resolver.
No DNS query should wait on a quorum, LDAP or the Queue Fabric.
Cornerman's role/epoch is authority: a CNAME flip follows the verified
committed generation; DNS never elects a writer. ACME DNS-01 TXT is ordinary
data in that same signed generation, not a separate dynamic update API.
A publish-to-all-serving-workers convergence witness must probe actual wire
answers from each MI; a receipt or revision alone is insufficient. The dev3
three-loopback-worker witness is only a local component-level baseline.
An external recursive resolver may retain the previous answer until TTL
expiry, so authoritative convergence is not global cache convergence.
Production ingress policy must select explicit worker/estate quota bounds,
account for the number of independent listeners, enforce admission and
clock/deadline semantics, and instrument drops; local guard is not an
estate-wide quota or a TCP DoS defence.

## Qualification ladder

- dev1: private IPv4 loopback packet and snapshot/control seam tests; no live authority.
- dev2: explicit RR type registry, RFC 3597 opaque RDATA, typed field encoding, IPv4/IPv6 forward and reverse records and all four loopback transport modes. See IPV6.md for exact historical dependency provenance and the lab UDP6 bridge. No live authority.
- dev3: compiler-only amplification bounds, fixed-memory UDP response guard and local three-view/three-listener CNAME and ACME convergence including durability rejection/retry. Still test-double control; no estate authority.
- dev4: transport-agnostic bounded TCP session with actual loopback deadline
  and TCP4 stalled-write witness; UDP4 receive diagnosis. Raw listeners remain
  qualification-only, not sufficient for production admission.
- dev5: separate signed leaf-zone compiler, NSEC and NSEC3 proofs, signer
  capability and incremental signature reuse, signed active-view switch.
  See DNSSEC.md for native provider and key/clock/expiry gates; no production
  crypto or signing service qualification.
- Next: reconcile exact estate package versions; DNS schema and Auth signer,
  real Queue Fabric nudge with durable catch-up, atomic signed emergency writer,
  freshness timer and gate against real LDAP authority. Two serving MIs and a
  real rolling witness. Crash before/after durable commit; loss of main/spare/
  witness; stale writer reboot; corrupt/expired/rollback emergency files;
  dropped/duplicated/out-of-order nudges; partition and recovery.
- Then deployment qualification of the exact estate TCP6/UDP6 provider, accepted deadline-aware TCP worker/event-runtime adapter and fair admission, SOA serial
  tests, independent resolver interoperability, load and abusive-traffic
  testing. Compare with BIND authoritative-only baseline for throughput,
  p50/p95/p99 latency, idle CPU, resident RAM, generation-update duration.
- Only after those gates and explicit exposure approval: bind DNS port 53 and
  commission external NS records. Existing grid restore policy does not grant
  permission for new DNS exposure or DNS repointing.

**Non-claims:** no new consensus implementation; no live LDAP schema mutation,
actual Auth verification, live queue subscription, durable floor writer,
freshness timer, or MI deployment in dev5. IPv6 loopback was tested via the recovered predecessor artifacts and lab bridge, not a claim about the absent provider dev3/native 0.1.2 closure. Wire engine is real and
qualified locally. The control seams are exercised against test doubles.

Dev6: see ESTATE_JOBS.md for the separate lease-bound signing and result
preflight kernels; existing active view now exposes expiry tickets. The
Estate Jobs Stage 3 adapter, live trusted expiry scheduler and real custody,
authorization and commit authority remain integration gates.
