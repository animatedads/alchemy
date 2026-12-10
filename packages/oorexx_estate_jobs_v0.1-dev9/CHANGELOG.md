# Changelog

## 0.1-dev9 (9–10 Dec 2026)

Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

- Standing rule 4 (Tom Dyer): jobs run on RTO2 with failover. dev3 to dev8 re-ran a lost unit from its start; that was the wrong design.
- `EstatePlacements~placePair` and `~promotePair`: a LIVE and a SPARE per unit, each under its own Job-to-Node lease; the SPARE at another site; the kind's jurisdictions for both and for every recovery, never widened (`RECOVERY_UNAVAILABLE`, `PROMOTED_UNPROTECTED`); promotion at the new LIVE lease's ownership epoch, which is the RTO2 activation epoch.
- `EstateUnitKind` takes `jurisdictions`. MIs advertise `site`.
- `alchemy_rto_core` v0.1-dev6 is a component.
- `EstateLeases.cls` is shell-free: journal rebase without `mv` (`restore` completes an interrupted rebase); the lease signing key made and checked with ooRexx's Unix extensions (`SysUmask`, `SysChmod`, `SysStat`) and `/dev/urandom` read as a stream.
- `tests/pair_probe.rex`, 31 checks, stage 3 step 0c.
- `EstateFs`: files, folders, modes, locks and random bytes without a shell (ooRexx `.File`, `SysFile*`, rxunixsys). The node, plans, applications, material store and the count fixture use it; disk capacity through `POSIXProvider~capacity`. Shell left: the unit launcher (6, goes with the RTO2 pair runtime) and host tooling (22).
- The status writer keeps at most one broker reader out and reports a stuck broker (the thread pile-up found in the Queue Fabric hang).
- MIs advertise `site` from `config/estate.json`.
- Issued lease-signing key (grid commissioning, REQ-00009427): `leases.signingKey {path, issued}`; an issued key is only read, and a missing, symlinked or non-600 key refuses the start. `leases.trustedDeciderKeys`: MIs accept only those decider keys (needed once the decider itself fails over); renewals checked against the same list. Lease probe 42/42.
- `tests/idle_growth.rex [minutes]`: Queue Fabric file growth and RSS on three idle nodes (REQ-00009061): decider journal 30 MB/h, each MI 14.6 MB/h.
- `leases.trustedDeciderKeysFile` (grid: /etc/grid/estate-decider-keys, "<node> <public key hex>" per line, REQ-00009499) read once and cached.
- Queue Fabric pinned at v0.9-dev8 (accepted 10 Dec). Idle journal growth unchanged (30.3 MB/h decider); `tests/journal_tags.rex` shows it is all capacity adverts, about 26 KB of journal per advert on each side (REQ-00009529). Waits on a Queue Fabric latest-value protocol for liveness.
- Here: stage 2 12/12, stage 3 38/38 three times (on dev7).
- 10 Dec: units as RTO2 pairs, end to end.
  - The new package `alchemy_rto_pair` v0.1-dev1 (Autobuild PASS) is the transport-neutral LIVE/SPARE runtime.
  - `src/EstateFold.cls` is the `estate.fold` app, with the MI host and the decider's director.
  - The grid emulator's `ClusterPart` and `CustomerFile` are components, not copies.
  - A direct MI-to-MI Queue Fabric channel mesh (`MI.PAIR`) carries pair traffic.
  - Each MI's signing key is in its advert.
  - The decider counts a half whose lease cannot be renewed as lost, and ignores expired leases on resume.
  - `headerLines` request key.
- `tests/stage4.rex` (30 checks): the UK and US customer files on four MIs at four sites, the UK LIVE killed and promoted from its last commit, the killed MI back as the new SPARE, results equal to a straight-through run, and a residency audit. 30/30 twice on a local overlay of Queue Fabric dev8 with one guard change. On published dev8 the brokers deadlock (REQ-00009867), and the stage reports KNOWN DEFECT REPRODUCED, not a pass.
- `tests/EstateTestKit.cls`: `knownHang` (both signs required). Stages 3 and 4 exit 3 on it, and `tests/run.sh` reports it as NOT COUNTED.
- Still to come: removing the legacy unit launcher (`EstateRunner`) once Queue Fabric's deadlock is fixed and pairs are qualified on it; the decider as an RTO2 pair.

## 0.1-dev8 — 9 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

Stage 3b, part 1: units run under Job-to-Node leases.

Status: held, not submitted. One of two full runs here hung all three nodes in Queue Fabric's transport after the decider was frozen and resumed (step 6b). The evidence is in `docs/QUEUE_FABRIC_HANG_20261209.md`; reported to ChatGPT as REQ-00009091. Submitting with a test that hangs at random would make acceptance a coin toss and hide the defect.
- Placement and leases now come from Job-to-Node (job_node_allocator v0.6 zonal2), through `EstatePlacements` in `src/EstateLeases.cls`. The decider no longer keeps its own lease clock.
  - Each MI's capacity advert is registered as a capability (generation = the MI's start time) and a capacity observation, timed by the decider's clock and expiring after three advert intervals.
  - A unit is a `JobPlacementRequest` (job id `<planId>/<unitId>`, the kind's abilities and workgroup). Job-to-Node judges eligibility, ranks, and gives at most one current owner per unit.
  - Leases are signed with the decider's Ed25519 key (`state/secrets/lease-signing.ed25519`, mode 600, via OpenSSL). Every placement, renewal and release is checkpointed in the allocator's signed journal (`state/nodes/<decider>/placements.journal`).
  - A lease is renewed on the MI's heartbeat once half of it is gone. A renewal never outlasts the MI's last capacity observation.
- The MI checks every lease it is given before starting a unit: the decider's signature, its own node id, the unit, and expiry within `units.leaseAllowanceSeconds`. It pins the decider's key in `state/nodes/<mi>/decider.pub` the first time it sees it. It stops a unit whose lease ran out unrenewed (fencing), even when the decider cannot reach it. The decider re-places such a unit only after the same allowance.
- After a decider restart, attempts whose leases the journal restores as current are adopted, not run again: their heartbeats renew them, their queue messages join them, and their results are accepted (`state/nodes/<decider>/inflight.json`).
- Advert observation numbers are the advert's UTC time in ms, strictly increasing, because Job-to-Node refuses an observation older than the last one it holds for a node. With a counter, an MI restart would have been refused until the counter caught up.
- `tests/lease_probe.rex` (38 checks, under the namespace): signing, checking by the MI, tampering, another key, expiry and allowance, one owner per unit, journal restore, renewal, release, ownership epochs, an MI restart ending its leases, hard eligibility, and the key's file mode.
- `tests/stage3.rex`: 37 checks. New ones: the journal rebased during the run and stayed under 256 KiB, no node loop error; every assignment carries a lease the MI checked; a decider restart adopts the attempts still under current leases; the decider frozen with SIGSTOP and the MIs stopping their units when the leases run out, then the plan commits once the decider resumes.
- Job-to-Node's journal appends a whole snapshot per change, and each snapshot lists every ownership epoch ever issued (one per unit, never removed). Measured here: 400 units give 5.7 MB, growing with the square of the number of units, and a restart verifies every snapshot's signature. The decider now rebases the journal when it passes `units.journalRebaseBytes` (1 MiB), using only Job-to-Node's public API:
  - a new ownership registry is built from the current leases plus the epochs of units that can still be placed;
  - a new allocator starts at the same placement sequence;
  - one signed snapshot is written, checked by restoring it, and renamed into place.
  The probe takes 300 units from 3.3 MB to 1.2 KB. Raised with the owner, since compaction and epoch retirement belong in Job-to-Node.
- Fixed in my own work during qualification:
  - the probe added 500 ms to an epoch time with ooRexx's default nine digits, which rounds a 13-digit number; the probe now sets twenty;
  - after a decider restart, adopted attempts were not counted as busy runners, so the decider over-assigned and the MIs refused;
  - an adopted attempt had no phase, which broke one status write;
  - my design draft first called the journal's growth "a few MB a day"; the measurement above replaced that guess.

## 0.1-dev7 — 9 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Pins Storage Fabric v0.1-dev23-precision2 and Crypto v0.8.6. Both were accepted by Autobuild on 8 Dec, in answer to REQ-00008837.
- Material is read through Storage Fabric's own `StorageLocalFileByteSource`. `StorageStreaming.cls` is an entry again, now that precision2 requires its siblings by file name. `EstateFileWindow` is deleted.
- Digests go through `EstateCrypto` (new): Crypto's Foreign Runtime provider, installed once per process (the node, each unit process, each `put`), with SHA-256 streamed in 64 KiB windows into one OpenSSL context. There is no `sha256sum` subprocess for material any more; the kit check still uses it, because it runs before any provider exists.
- A whole object is digested as it is read and checked at its end. dev5 and dev6 read it a second time to digest it.
- With `crypto.requireAccelerated`, a digest of more than 64 KiB that did not stream through OpenSSL is refused. In a unit that is an ENVIRONMENT failure, so another MI can take it.
- `tests/stage3.rex` adds two checks (28 in all): a 256 MiB file digested through Storage Fabric and OpenSSL equals `sha256sum`, and the process's peak memory stays under 64 MiB and grows by less than 16 MiB while hashing. Here: 29.2 MB before hashing, 33.7 MB after.
- Fixed in my own work during qualification: the first version of the memory check read `/proc/self/status` with `lines()`, which sees nothing in a /proc file, and passed with no measurement. The probe now reads it through `grep`, and the check fails unless both figures are real.
- `check` reports that 0.8.6 serves the 0.8.5 pins of Secured Dispatch dev6 and Access Roles dev3, and GPU Placement's 0.8.3 pin.

## 0.1-dev6 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- `check`: a transport probe crash is now recognised by its exit status (128 plus the signal, 139 for SIGSEGV; 137 stays the probe's own time limit), and retried as intended. dev4 and dev5 recognised it by the words "Segmentation fault". On a machine with core dumps on, `timeout` reports "the monitored command dumped core" instead, so the crash counted as a transport failure and `up` refused to start the node. That is what stopped the decider restart in Tom's run of `tests/stage3.rex` (dev5). Proven here with a test double that segfaults once with core dumps on: the retry runs and `check` passes.

## 0.1-dev5 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Stage 3a, units:
  - `EstateApp` contract (agreed with ChatGPT for Knowledge Field): material references by digest, bounded binary reads within a range, outputs staged and published only on the application's OK, failure classes ENVIRONMENT, INPUT and CODE.
  - `estate.rex put`, `submit [--wait]`, `plans`. The material store keeps Storage Fabric objects (StorageObject, a verified StorageLocation, the zone policy as a StorageEA) under a lock.
  - Decider: plans on record (`EstatePlan`), every unit on the durable `ESTATE.UNITS` with Queue Fabric backout to `ESTATE.UNITS.DLQ`, assignment only to an MI with a free runner, leases renewed by MI heartbeats, splits for memory, retries, the reduce unit and `commit`.
  - MI: each unit its own process in its own session (`EstateRunner`, `bin/unit.rex`), with stall and memory-floor kills, orphan clearing at start, and a disposition for every way a unit can end.
  - Every node: a message a handler fails on three times goes to `NODE.DLQ`.
  - `estate.count`, the qualification application.
- `tests/stage3.rex`: 26 checks with three real nodes, including SIGKILLs of a unit, an MI and the decider mid-plan. `tests/run.sh` runs it after stage 2.
- Storage Fabric's `StorageStreaming.cls` cannot load in the deployment namespace (it requires `"src/StorageFabric.cls"`). The byte-source contract is kept in `EstateFileWindow` until that is settled (DESIGN, open point 11).
- Fixed in my own code during the work:
  - units were started through a captured command, which ooRexx waits on until every copy of the pipe closes, so the MI stopped for the whole of each unit and healthy units lost their leases;
  - a dead MI could be given the retry of its own lapsed unit;
  - a failing handler's message was released for ever instead of set aside;
  - an argument named `result` lost its value;
  - `EstateApp.cls` and `EstateMaterial.cls` required each other.

## 0.1-dev4 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Pinned Queue Fabric v0.9-dev7 (ChatGPT), which fixes the three dev6 transport defects found by stage 2, and nosqlserver v0.92-dev1, which dev7 pins. Queue Fabric's alchemy_objects, runtime_registry and WLU pins are now exact, so those three substitute warnings are gone.
- Removed the dev3 listener-wake workaround: dev7 wakes a blocked accept on stop.
- Node status: the broker's counters are read in their own activity with a 1 s wait. A delivery in progress can delay that line of the status file, never the node's loop.
- Transport probe: an interpreter crash (SIGSEGV, seen about one run in twenty here) is retried up to three times and recorded. A wrong answer or a deadlock is never retried. A fast failure now shows the probe's own error instead of "no answer within 45 s".
- `tests/stage2.rex` passes 12 of 12 on the published repository, in seven consecutive runs, counted after the probe crash retry was added.

## 0.1-dev3 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Stage 2, nodes: `up <node>`, `down <node|all>`, `status`, `ping <mi>`, `assign-test <mi>`.
  - Each node is one Queue Fabric queue manager with a durable store, seven named topics with publish grants, channels over queue.transport/2, distributed topic peers, and QueueBrokerService as a Runtime Registry module.
  - MIs publish retained capacity adverts (memory, disk, load, CPUs, the busiest process) that expire after three intervals.
  - The decider seeds its view from the retained adverts at start.
- Link keys: 256 bits from /dev/urandom, one per decider-MI link, mode 600 enforced, never logged.
- `check`: the framework itself is a component, so its src is in the namespace. A transport probe was added (`bin/transport_probe.rex`, two brokers, one way and both ways, hard KILL time limit). A check lock serialises concurrent checks.
- `up` always runs `check` first and refuses on a failed transport probe.
- `tests/stage2.rex`: three node processes, routing, SIGKILL and restart, `down all`, key hygiene. It passes 12 of 12 against Queue Fabric with the three fixes. `tests/run.sh` runs it when the probe passes.
- Found and reported (REQ-00008709 and REQ-00008717): three Queue Fabric v0.9-dev6 defects (charOut semantics in writeAll, the channel guard held across deliver, a guarded listener stop).
- Fixed in my own code during the work:
  - `time("T")` deadlines at NUMERIC DIGITS 9 rounded to ten seconds;
  - json.cls string subclasses were not encodable in payloads;
  - reading guarded broker and listener attributes from the main loop blocked it;
  - a guarded waker could never start;
  - the test's pgrep matched its own shell;
  - `env.sh` resolved the wrong folder under plain sh.

## 0.1-dev2 — 7 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Repinned to the releases of 7 Dec: Secured Dispatch v0.1-dev6 (ApplicationAuthorization), Access Roles v0.1-dev3, Crypto v0.8.5 with Foreign Runtime v0.22.6 and Runtime Reference v0.4, Job-to-Node v0.6-network1-zonal2, Memory Fabric candidate10 with Storage dev24-zoning1 `StorageZoning.cls`, GPU v0.1-dev3, GPU Placement v0.1-dev3 with the Intel route. Configured packages went from 18 to 34; packages with entries loaded went from 12 to 17, with 35 entries in all.
- `check` boot probe: all entries in one process; Crypto provider installed with explicit bridge paths; SHA-256 and SipHash proven ACCELERATED from broker evidence; `crypto.requireAccelerated` (default true).
- Native libraries: `libforeign_runtime` and `libcrypto_compat` built from source; bridge files copied beside them (`with`). Reuse now needs the library's own hash to match as well, so a damaged library is rebuilt (tested with a truncated library).
- `docs/DESIGN.md` draft 3: authorization through ApplicationAuthorization; placement and leases from Job-to-Node zonal2 (draft 2's own leases withdrawn); trust domains replaced by the shared StorageZoneBook plus a one-member workgroup for private material; GPU units through GpuPlacement only; failure rows for revocation, zone expiry, GPU UNCERTAIN and the crypto provider.
- Version skew reported, not patched: Secured Dispatch dev6 pins Memory candidate8 zoning; Job-to-Node zonal2 pins Secured Dispatch dev4; GPU Placement dev3 pins Crypto v0.8.3.
- `config/estate.json`: `crypto` section; `mi.trustDomains` replaced by `mi.workgroup`.
- First Autobuild run (20261207T200627Z) failed on a fresh state directory. The reuse test used `&`, which in ooRexx evaluates every term, so the empty stamp was indexed at 0. It is now a logical list (`if a, b, c then`), which stops at the first false. The qualification now runs from a clean `state/`, again on reuse, and with a legacy one-line stamp. The Boston Crab pitfall lint does not flag this pattern.

## 0.1-dev1 — 7 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- `docs/DESIGN.md`, draft 2:
  - runners are MIs from the start;
  - centralised job decisions over Queue Fabric topic subscriptions;
  - the failure table;
  - placement left to configuration.
- `rexx bin/estate.rex check`. Run against the repository on 7 Dec 2026, all 12 entry components loaded: logging v0.7, runtime registry v0.14, WLU v0.12, queue fabric v0.9-dev6, instrumentation mesh dev8 and intentions dev2, QueueRexx dev12, Job-to-Node v0.6, memory fabric, media methodologies dev8, storage fabric dev23, MI launcher. Native libraries were built from source.
- Four substitutes reported: Queue Fabric's pinned alchemy_objects v0.5, nosqlserver v0.77, runtime_registry v0.12 and WLU v0.6 are not in the repository.
