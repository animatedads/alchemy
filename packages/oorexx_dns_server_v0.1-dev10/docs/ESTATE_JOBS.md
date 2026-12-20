# DNS signing on Estate Jobs — dev6 preparation

Architecture: Tom Dyer. Implementation and documentation: ChatGPT.
Estate Jobs design/code: Claude (Opus 5.5). 8 Dec 2026.

## Accepted estate evidence (read-only)

Inspected animatedads/alchemy main at
06faac695e159e1d4560da9b034db00e869a5e2a (8 Dec 13:01 UTC).
Estate Jobs dev3 accepted under run 20261208T125746Z-a118b5a05d38-195209dd.
Sources: packages/oorexx_estate_jobs_v0.1-dev3/{README.md,docs/DESIGN.md};
spheres/estate_jobs_sphere_v0.1-dev3; job-node-allocator authority-map and
data-zoning articles. Read lane estate-jobs-framework, including
REQ-00008709, REQ-00008717, REQ-00008735, REQ-00008737.
No coordination request, live submission or repository change performed.

The accepted stage is kit and broker topology. It is not an accepted generic
EstateApp implementation. Its transport probe rejects Queue Fabric v0.9-dev6
due to charOut semantics, blocking two-node transport; Claude's scratch
correction also identifies listener-stop and bidirectional pump deadlock.
REQ-00008735 confirmed failed transport on Autobuild; stage-2 three nodes
passed 12/12 on the scratch-corrected fabric, six runs. Stage 3 (submit,
unit/lease/runner and commit) is still proposed. Do NOT silently patch or
vendor Queue Fabric, deploy a new broker, or claim live Estate Jobs admission.

Crypto 0.8.5 / Foreign Runtime 0.22.6 / Runtime Reference 0.4:
CryptoForeignRuntimeProvider.cls at the same accepted commit registers
crypto.sha256.digest/1, crypto.sha512.digest/1, HMAC, SipHash, Ed25519, RSA,
etc. It does not register P-256 sign/verify or NSEC3 SHA-1. A separate
crypto.auth SHA1 exists but is not evidence of native acceleration. Need
accepted provider operations and actual authorized key-custody capability
before DNSSEC production. No portable or lab-native substitution is
permitted for the production acceleration gate. SHA256 input/output digest
adapter should use the installed shared Crypto provider (broker evidence
COMPLETED, provider foreign.openssl.crypto, op crypto.sha256.digest/1).
The lab SHA256 provider only qualifies the app kernel.

## Separation of services

A DNS listener is a resident MI service, NOT an Estate Jobs unit or
QueueRexx process per DNS request. DNS remains entirely in memory,
no scheduling, LDAP, queue or Security Manager calls on packet hot path.
The existing DNS control role fetches each committed LDAP generation once,
prepares the new view, persists exact authority envelope and floor, then
switches. Nudge is metadata only; a queue delivery has no writing authority.

Use Estate Jobs for compiling / signing / refreshing complete generations,
not for answering DNS. Its decider and Job-to-Node own routing, admission,
allocation, memory reservation, CHECK/RENEW, fencing and recovery. No
duplicate DNS-local scheduler, permission tables, quota counters or lease
issuer. AuthorizationConfiguration in Secured Dispatch dev6 remains the
normative method-level and zonal security surface; consume the sealed
SecuredIngress only. Actual data, application, role and binding policies
intersect through StorageZoneBook. A private signing key must remain in its
approved custody boundary (single-member workgroup if necessary); the job
receives an opaque authorized capability scoped to its admitted plan, zone,
key and material. Never put keys, record text or private inputs on Queue
Fabric. Storage material IDs and SHA256, sizes, zone policies only.

## Proposed DNS EstateApp binding (draft stage 3, not executable today)

App ID rexxos.dns. One DNS.SIGN_ZONE unit kind:
- abilities: exact DNS compiler namespace, approved crypto verifier/hash
  operations, authorized key-custody endpoint (actual identifiers supplied
  by estate configuration, not hardcoded here);
- minimum/preferred memory profile via RegisteredJobExecutionProfile,
  workgroup as the zone policy/key-custody composition permits;
- not splittable, no reduceKind. One complete zone is necessary to form
  the full NSEC/NSEC3 chain; independent zones may run in parallel.
- inputs: complete immutable ordinary zone material ref, optional previous
  complete signed zone ref, reviewed signature window, zone/profile and
  pinned key identity. Both materials are Storage Fabric references.
  Generation intent includes exact current base digest, epoch/revision.
- range: whole SHARD, core/read both entire material, boundary proof:
  complete verified zone generation, not arbitrary record chunks.
- plan: pure, deterministic metadata. No signer, input reads or leases.
  Stable framework planId/unitId; never private key or zone bytes in queue body.
- run: runner's leased ctx~open(ref,range) reads bounded bytes (16 MiB per
  material in this profile). Resolve the authorized key capability at
  trusted host composition; use DnsSigningWork~prepare. ctx~stillLeased
  is passed as the framework lease object. Stage output through ctx~output;
  publish reference only after framework validates current lease and digest,
  with output zone policy intersection. ctx~observe reports only progress
  and counters, never RR contents or keys.
- commit: separate secured DNS publication operation, independent of signing.
  Read source and staged output through secured Storage Fabric context,
  compare current authoritative base/epoch, use DnsSigningResultCheck~check.
  Atomically CAS the exact current base/revision and stage digest using the
  existing approved commit authority, then emit the committed generation
  nudge. Recheck current lease and authorization at commit, not only at
  preflight. A repeated planId/unitId with same accepted result returns the
  prior receipt. Different late result cannot supersede the accepted one.
  No mutation if stale, revoked, unsupported, expired or input mismatched.

The draft names are based on REQ-00008737, which specifies EstateMaterialRef,
EstateRange, EstateUnitKind, plan/run/reduce/commit and ctx methods.
Wait for accepted signatures and sealed namespace before deriving EstateApp.
This package intentionally supplies business kernels, not a fake EstateApp,
Storage provider, Auth engine or transport adapter. No grant to execute
on NewYork1 or ED209M and no deployed job.

## Dev6 executable kernels

DnsSigningWork (trusted composition only) binds zone/mode/pinned key and
signer, verifier, sha256 and trusted clock. prepare(spec,ordinary,previous,
lease) expects a detached admitted metadata directory and exact source bytes.
The metadata contract is documented in source and test_signing_work.rex.
Uses current clock/lease before private sign; checks lease before every
RRset/private signing call and after complete verification. Output status
STAGED includes exact bytes, source digest, output digest, size, generation
identity, expiry and regenerated/reused counters. Lease/digest/format/time
failure returns no result bytes. Input and output caps: 16 MiB. This kernel
cannot grant signing permission; truly authorized signing capability must
enforce its own per-call scope/revocation even across races.

DnsSigningResultCheck holds only public-key verification and a digest/clock
provider. check(plan,ordinary,staged,currentBase,lease) requires current
base and lease, metadata and byte identity, exact ordinary RR equality,
all signatures, requested signature window and current trusted time.
READY_TO_COMMIT is validation only. There is no mutable LDAP or DNS view
reference in either kernel. The actual host must not hand a raw mutable
runner directory to commit; preserve detached exact bytes and committed
digest in atomic authority transaction. The result comparison catches a
validly signed but unauthorized A-record substitution. The ordinary source
digest alone is not enough: a runner could report the right digest while
signing other data.

ECDSA is randomized, so fresh signing retries can have different valid
output digests. Never require deterministic signatures or pretend exactly
once execution; first authorised CAS with current lease wins. Stable order
and reused prior signatures give byte-identical output for unchanged
material/window. No rerun of uncertain publish under a fresh ID without
authority reconciliation.

## Refresh/withdraw

Schedule DNS.SIGN_ZONE in advance of the snapshot safe horizon (minimum
RRSIG expiration minus original TTL) with measured signing/dispatch budget,
retry margin and trusted time uncertainty. A changed SOA/ACME request is
simply another admitted generation. Budget and timer are estate configuration
not a new scheduling subsystem. A blocked job is not permission to serve
past expiry. The existing timer must withdraw before the earlier of DNSSEC,
Auth, quorum lease and source freshness bounds.
DnsActiveView~expiryTicket returns [epoch,revision,digest,horizon] under
the same guard as install. expireTicket(ticket,clock) withdraws only the
matching signed generation if upper time is at/after horizon, or clock is
uncertain. A delayed timer for the older generation returns SUPERSEDED and
cannot remove the new view. DnsNudgeController exposes expireTicket; actual
trusted control timer/scheduling remains a deployment gate. The explicit
withdraw/expire methods are retained for independent authority revocation.

## Qualification and remaining gates

Dev6 isolated ooRexx 5.3.0 r13196, with lab OpenSSL signer/verifier/digest.
Test doubles are intentionally NOT estate admission, storage, time or jobs.
See qualification/evidence/dev6-full-regression.log and dev6-staged-unbound.log.
Dev6 repeats four-transport network regression with exact historical provider
closure and adds separate independent Unbound validation of staging output
(88 secure answers and 32 wire checks). ED209M dev2 dnsperf is historical.
Before live qualification: accepted stage3, corrected accepted Queue Fabric
and successful bidirectional probe, actual sealed Auth and zoning, allocator
lease CHECK/RENEW and result fencing, trusted clock/timer, native crypto
closure with custody, durable source CAS + emergency floor, restart and
partition evidence. Then isolated four-transport dnsperf; no production
deployment until explicit approval.
