# Estate Jobs framework, v0.1-dev8 design (draft 6 for Tom)

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7–8 Dec 2026.

Draft 6 (9 Dec 2026) adds stage 3b part 1, as built: units placed by Job-to-Node under signed, journalled, renewed leases, checked and enforced by the MI (Stage 3b, below).

Draft 5 (8 Dec 2026) records stage 3a as built: the application contract agreed with ChatGPT for Knowledge Field (REQ-00008737, -8763, -8811), units on one durable queue, leases renewed by MI heartbeats, retries, splits and the dead letter queue, and the qualification that proves them (Stage 3a, below). Where stage 3a differs from the earlier sections, stage 3a is what runs; the earlier sections remain the target for stage 3b.

Draft 2 follows two directions from Tom (7 Dec 2026, 15:18):
- "it should be designed so that it can be put on MI from the get go";
- "consider how QF is best used with QF subscriptions used to permit centralised job decision control".

Draft 3 takes in the releases Tom named on 7 Dec 2026, 19:58 ("updates to security, storage fabric, memory fabric, gpu & placement"). The next section says what each one changes. In short, the framework now builds its own versions of very little:
- authorization goes through ApplicationAuthorization;
- leases come from Job-to-Node zonal2;
- country and residency rules come from the shared StorageZoneBook;
- GPU work goes through GpuPlacement.

## What the 7 Dec releases change

| Release | What it is | What the framework now does |
|---|---|---|
| Secured Dispatch v0.1-dev6, Access Roles v0.1-dev3 | `ApplicationAuthorization.cls`, the normative authorization API for every application on every transport. The gateway holds only a sealed `SecuredIngress` (query / available / invoke). Default deny, enforced at the real Security Manager METHOD checkpoint. Zonal: domain, role and binding country ceilings | Every Estate Jobs front door (submit, cancel, drain, status, and the runner's advertise, report and result) is an action on one AuthorizationConfiguration. There are no role tables or ACL logic in the framework. Topic ACLs remain transport defence only (Authorization, below) |
| Crypto v0.8.5 | The Foreign Runtime/OpenSSL provider for SHA-256/512, HMAC-SHA-512 and SipHash-2-4-128, with a fixed default bridge path | Installed at boot. `check` proves it from the broker's own evidence on a published vector. `crypto.requireAccelerated` (default true) fails the check rather than run about 200 times slower on the fallback |
| Job-to-Node v0.6-network1-zonal2 | A role-protected allocator: PLAN, ALLOCATE, CHECK, RENEW and RELEASE on `JobNodeRoleSurface` behind ApplicationAuthorization. A signed lease. Hard assessors are rechecked at reservation, renewal and lease verification. Physical country ceiling per resource scope | The decider's placement **and leases** are the allocator's. Draft 2's own epoch-and-expiry lease is withdrawn: the signed allocator lease is the lease. A runner starts a unit only after a current secured CHECK, and its heartbeat is RENEW |
| Memory Fabric candidate10 (pins Storage dev24-zoning1 `StorageZoning.cls`) | One shared StorageZoneBook: country policies, endpoint footprints with UTC expiry, suspension and quarantine, generation fencing. `MemoryZonedFabric~reservationLeaseUntil` gives a placement ceiling that Job-to-Node must consume. `MemorySecuredReservation` is protected allocation | Draft 2's trust domains (`PUBLIC`, `LOCAL_ONLY`) are withdrawn in favour of the book (Zones, below). A unit's lease is clamped to the memory reservation ceiling; zero means deny |
| Storage Fabric (dev24-zoning1, in review; vendored byte-exact in Memory candidate10) | The canonical zoning class; durable object residency and transfer | Unit inputs and outputs are digest-bound Storage object references. Their policies intersect (StorageZonePolicy~derive) before a derived output is published |
| GPU v0.1-dev3, GPU Placement v0.1-dev3 | `.Gpu` with `GpuPlacement`: local first, then included; one dispatch per request; a persistent route journal on one host; never a paid tier; CPU reference only in FIXTURE mode | A GPU unit calls `.Gpu` inside its process. The framework adds no second GPU router. The placement root is one host and is not a multi-node lock, so a GPU unit is placed on the MI that owns the root (GPU units, below) |

## Standing rules for work on Estate Jobs (Tom Dyer, 9 Dec 2026)

1. **Check the estate before writing anything.** Before writing a routine, or changing how Estate Jobs uses another package, run Cornerman Code-Assist (`oorexx_cornerman_code_assist`, built on Body Slam): `scan` the packages concerned, then `lookup`, `dependencies`, `outbound` and `impact`. That shows whether the feature already exists, and what a change would break. Reading by grep is not a substitute: a model's limited context is the reason the tool exists.
2. **All cryptography goes through Crypto's Foreign Runtime provider (OpenSSL)**: SHA-256, Ed25519, SipHash and the rest Crypto supports. Crypto's pure-ooRexx path is the fallback only. Estate Jobs installs the provider in every process (`EstateCrypto`), and with `crypto.requireAccelerated` it refuses a large digest that did not go through OpenSSL.
3. **No home-made copies of estate packages.** Where an estate package cannot be used as it is, report it to the owner with evidence. Any stand-in is temporary and named as such, as `EstateFileWindow` was until Storage Fabric precision2.
4. **Jobs run on RTO2 with failover; that is the design.** (Tom Dyer, 9 Dec 2026: "the module used using rto2 and failover is the way it was designed. if you didn't use that design you were wrong.") Every unit of work runs as an RTO2 pair on `AlchemyClusteredApp` (`alchemy_rto_core`): a LIVE that mirrors each committed step to a SPARE as a sealed, epoch-fenced envelope, and a SPARE that holds state and runs nothing. On loss of the LIVE the SPARE is promoted at epoch+1 from its last commit and a new SPARE is brought up; the job does not notice. Re-running a lost unit from its start, as Estate Jobs stages 3a and 3b part 1 do, was the wrong design and is being replaced.

## Why

Tom (7 Dec 2026): "no quick fix when it should be designed belt and braces correctly. Getting this to work properly, utilising estate features, is important as it provides a model other tasks can then use." And: "start by making a framework app which gets everything ready, which you can then extend. One time is better than 30 times."

The Learner's long runs failed in four ways in three days:
- killed by the kernel with no error line;
- hours of silent work;
- the whole process lost on one failure;
- the same failure met again on every rerun.

Each failure was patched inside the Learner. That rebuilt by hand what the estate already provides. This framework does the wiring once, so the Learner and any later long job can just declare its work.

## What the framework is

One ooRexx application, `bin/estate.rex`, with a host class `EstateJobHost`. It brings up the estate services a long job needs, checks each one, and keeps them running. Jobs then plug in through one small interface (below).

```
rexx bin/estate.rex check      every component found, its version, loadable, self-test
rexx bin/estate.rex up         bring up (or join) the services below, then wait
rexx bin/estate.rex status     services, queues, runners, operations in flight
rexx bin/estate.rex submit <app> <args>   plan an app's work into units and queue it
rexx bin/estate.rex down       quiesce runners, drain, stop the services it started
```

## Topology: MIs from the start, one decider

```
            ┌───────────────────────── decider (main) ── QM.ESTATE.JOBS ─────────────────────────┐
            │  Job-to-Node placement · WLU reservations · unit ledger (durable PERMANENT queues) │
            │  Instrumentation collector · subscriptions: capacity/#, demand/#, progress/#,     │
            │  result/#  · the only principal allowed to publish assign/* and control/*         │
            └───────────────▲─────────────────────────────┬──────────────────────────────────────┘
       distributed topics   │ advertise, report           │ assign, control
       (queue.transport/2)  │                             ▼
   ┌────────────────────────┴───┐   ┌────────────────────────────┐   ┌──────────────────────────┐
   │ MI on Tom's PC  QM.MI.<id>  │   │ MI on ED209M   QM.MI.<id>  │   │ decider spare (other site)│
   │ runner: executes only what  │   │ same runner, same code     │   │ follows retained topics;  │
   │ is assigned to it           │   │                            │   │ takes over by epoch       │
   └─────────────────────────────┘   └────────────────────────────┘   └──────────────────────────┘
```

Every runner is an MI, from the first cut. A run on Tom's PC alone is one MI plus the decider, using the same code, topics and protocol as a run across the grid.

- An MI on Tom's PC is started by `rexxos_mi_launcher`. It is a real MI, not a special local mode.
- Units name their inputs and outputs as Storage Fabric material references, not local paths. On Tom's PC the material provider is local disk; elsewhere, Storage Fabric moves the material.
- Each unit carries the locked dependency namespace (General ooRexx Deployment dev5). The MI materialises and verifies the exact code before running it.
- Private material (a channel marked private) carries a data policy in the shared zone book, plus a workgroup that contains only Tom's PC (Zones, below). A unit that reads it is admitted only where every endpoint and route satisfies that policy.

## Centralised decision control over Queue Fabric subscriptions

Standing rule R4 (grid plan): "controllers advertise capacity, a cluster arbitrator decides; no bidding without a decider." The jobs layer follows it:
- runners never pick work for themselves;
- they advertise, they execute what is assigned to them, and they report;
- one decider decides.

Queue Fabric topics carry all of it, under the root `estate/jobs`, with distributed topic interest between the decider's queue manager and every MI's. Queue Fabric grants PUBLISH per **named** topic, not per topic string, so each row below is its own named topic (`ESTATE.CAPACITY`, `ESTATE.DEMAND`, `ESTATE.ASSIGN`, `ESTATE.CONTROL`, `ESTATE.PROGRESS`, `ESTATE.RESULT`, `ESTATE.DECISION`). That is what makes "decider only" and "that MI only" enforceable by the fabric.

| Topic string | Publisher (ACL) | Subscribers | Durability | Carries |
|---|---|---|---|---|
| `estate/jobs/capacity/<mi>` | that MI only | decider, decider spare, status | **retained**, persistent | abilities (incl. GPU_ROOT:<id>), workgroup, free memory and disk, CPU load average and the busiest local process (so the decider sees a box saturated by other work, such as the ooRexx compiler), WLU/s, units running, health. A new or failed-over decider sees the current estate at once |
| `estate/jobs/demand/<app>/<plan>` | submitters | decider | persistent | a plan: units (core and read ranges), requirements, WLU quote, reduce step |
| `estate/jobs/assign/<mi>` | **decider only** | that MI only (PERMANENT subscription into its local queue) | persistent | a unit envelope plus the Job-to-Node signed lease, and the unit's data references (object id, sha256 digest). This is the centralised control: nothing else can put work on an MI, and the runner still checks the lease itself before it starts |
| `estate/jobs/control/<mi>`, `estate/jobs/control/all` | decider only | MIs | persistent | drain, cancel unit, quiesce, resume |
| `estate/jobs/progress/<plan>/<unit>` | the assigned MI | decider, collector, status | non-persistent, except state changes | `instrumentation.event/1`: STARTED, progress and memory gauges, COMPLETED, FAILED, REFUSED |
| `estate/jobs/result/<plan>/<unit>` | the assigned MI | decider | persistent | output references (object id, sha256 digest) and the lease they ran under |
| `estate/jobs/decision/<plan>` | decider only | status, Tom | **retained** | each decision and its reason (assigned, re-planned, split, sent to the dead-letter queue) |

How the decider decides:
- It holds the unit ledger in durable PERMANENT queues: READY, ASSIGNED, DONE and a dead-letter queue.
- An assignment takes a unit from READY and publishes it to `assign/<mi>` in **one unit of work**, so the two happen together or not at all. Queue Fabric UOW covers GET plus topic fan-out.
- The choice belongs to Job-to-Node zonal2, called through its secured ingress: PLAN, then ALLOCATE, which returns the signed lease. Hard eligibility (abilities, zone, memory and liveness) comes first and is never outweighed by idle CPU or cost. Then come the WLU reservation and the memory reservation ceiling. Then the assignment is published.

Leases and fencing (Job-to-Node's, not the framework's own):
- The assignment carries the allocator's signed lease. Its expiry is clamped to `MemoryZonedFabric~reservationLeaseUntil` and to the earliest endpoint-evidence expiry in the zone book.
- Before starting, the runner calls CHECK through its own sealed ingress. Its progress heartbeat calls RENEW. Roles, account state, zone and hard assessors are re-resolved on every call, so a revoked role or a quarantined endpoint stops the next RENEW.
- When a lease lapses, the decider RELEASEs it and allocates again. A late result is refused unless it carries the current lease.
- Outputs are idempotent by unit id and input digest.

Decider main and spare:
- The spare (another site, as for LDAP.main and spare) subscribes to everything and keeps the same retained view.
- It takes over by epoch, as the arbitrator model does. Its ledger comes from the main's journal through Storage Fabric.
- The first cut runs the main only, with spare takeover specified and tested offline.

## Services, and which estate package owns each

| Need | Estate package (newest in the repo) | Used for |
|---|---|---|
| Exact dependencies | oorexx_deployment v0.1-dev5 | Materialise a locked package namespace (REXX_PATH) and verify it before launch; never the ambient path |
| Service lifecycle | runtime_registry v0.14 | Stage, self-test, activate and acquire each service generation; quiesce and stop on `down` or replacement |
| Queue, topics and broker | oorexx_queue_fabric v0.9-dev6 | The decider's queue manager holds the unit ledger. Each MI has its own queue manager. They are joined by distributed topics over `queue.transport/2` (above), with `QueueBrokerService` under Runtime Registry pumping channels and heartbeats. Restart recovery returns INFLIGHT to READY |
| Process execution | queuerexx v0.1-dev12 (QueueBash 0.18.144 compatible) | Each unit runs as its own process group. PID and exit code are written durably, and reconciliation after a crash never relaunches blind. Cancellation is confirmed by observation |
| Instrumentation | oorexx_instrumentation_mesh v0.1-dev8, oorexx_instrumentation_intentions v0.1-dev2 | `InstrumentationOperationObserver` per unit: STARTED, progress, COMPLETED or FAILED, with correlation id = run and causation id = plan. Memory and progress gauges. Collector in the host, published over the Queue Fabric carrier. `status` reads through Intentions |
| Logging | oorexx_logging | Unchanged: the evidence log. Instrumentation does not replace it (estate rule) |
| Work accounting | oorexx_work_load_units v0.12 | Each unit is quoted in WLU (work) and WLU/s (pace); admission before claim through the broker's admission policy |
| Authorization | alchemy_secured_dispatch v0.1-dev6 (ApplicationAuthorization), oorexx_access_roles v0.1-dev3, oorexx_access_permissions v0.2, security_effect v0.14 | One sealed configuration for the domain `ESTATE.JOBS`; each front door gets only a credential-bound `SecuredIngress` |
| Crypto | oorexx_crypto v0.8.5, oorexx_foreign_runtime v0.22.6, runtime_reference v0.4 | Provider installed at boot. Native libraries built from source by `check` |
| Placement and leases | job_node_allocator v0.6-network1-zonal2 | PLAN / ALLOCATE / CHECK / RENEW / RELEASE behind the secured ingress. Hard requirements per unit: abilities PYTHON_BRIDGE, MEDIAPIPE, POCKETSPHINX, GPU_ROOT:<id>; zone admission; minimum memory |
| Zones | StorageZoning.cls (Storage dev24-zoning1, vendored in Memory candidate10) | The one shared StorageZoneBook, supplied by the deployment, not owned by the framework |
| GPU | oorexx_gpu v0.1-dev3, oorexx_gpu_placement v0.1-dev3, oorexx_gpu_intel v0.1-dev3 | `.Gpu~configureDefault(router)` at the MI's composition root; GPU units call `.Gpu` |
| MIs | rexxos_mi_launcher, rexxos_rto2_grid | Runners are MIs from the first cut: on Tom's PC, and on ED209M under R9 |
| Memory | oorexx_memory_fabric_xtp candidate10 | `RegisteredJobExecutionProfile` per unit kind (minimum and preferred memory) as admission evidence. `MemorySecuredReservation` for allocation and `reservationLeaseUntil` as the lease ceiling. Block storage is not used in the first cut: units are sized to fit |
| Work split | oorexx_media_methodologies v0.1-dev9 | `MediaWorkShape` and `MediaMethodologyExecutionPlanner`: core range plus halo, so neighbouring units read overlapping material and own non-overlapping output (Tom's blocks plus overlap) |
| Material | oorexx_storage_fabric v0.1-dev23-precision1 (dev24-zoning1 when published) | Unit inputs and outputs as digest-bound immutable object references, local on Tom's PC and moved elsewhere |
| Later | migratable_job v0.2.5, oorexx_generalized_compute_intentions | Moving a running checkpointed unit between MIs; route planning |

## Authorization: one configuration, sealed ingresses only

One `AuthorizationConfiguration` ("ESTATE.JOBS", version 1), built at decider boot from reviewed configuration and sealed. A rule change means a new reviewed version, not a live edit.

| Domain | Front doors | Actions (methods on protected surfaces) | Data |
|---|---|---|---|
| `ESTATE.JOBS.CONTROL` | cli, mcp | submit, cancel, drain, resume | required: the plan's input references |
| `ESTATE.JOBS.CONTROL` | cli, mcp, wire | status | data-free (explicit `.false`), so it still passes domain, role and route geography |
| `ESTATE.JOBS.RUNNER` | queue | advertise, report, result | result is data-bearing: output references and digests |

| Role | Grants | Countries (decided by Tom; GB shown) |
|---|---|---|
| SUBMITTER | submit, status | GB |
| OPERATOR | cancel, drain, resume, status | GB |
| VIEWER | status | GB |
| MI_RUNNER | advertise, report, result, for its own MI scope only (`MI:<id>`) | that MI's footprint |

- A binding is made by trusted role administration only (`bindRole` / `revokeRole`). Revocation takes effect on the next call, including a runner's next RENEW.
- The Queue Fabric listener's PSK proves the transport, not the principal. A runner's messages are admitted by its own credential through its sealed ingress, so a stolen PSK alone cannot submit or report.
- `zoneAuthority` is the deployment's adapter over the shared book (`contextFor`, `zoneBook`). The framework does not own a book and never invents country defaults (open point 7).

## Zones (replacing draft 2's trust domains)

- Each unit input is a digest-bound reference with a `StorageZonePolicy` in the book. A derived output's policy is the intersection of its inputs' policies (`StorageZonePolicy~derive`). Missing or disjoint lineage denies.
- The union of every endpoint footprint a unit touches must lie within the intersection of the data, application, role and binding country ceilings. That covers the ingress, the execution MI (node, provider and workspace), staging, spill and the reverse control route. Unknown or expired evidence denies.
- Private material: country zoning alone cannot say "this one machine". A GB policy admits any GB endpoint. Private material therefore also needs a WORKGROUP with one member, Tom's PC, which the deployment adapter enforces (`contextFor` WORKGROUP and PROFILE). Whether that should become a first-class node-pinned policy in Storage zoning is open point 8. Until it is settled, no unit reads private material anywhere but the MI on Tom's PC, and `mi.workgroup` is empty on every other MI.
- A zone denial is never re-planned to a wider place. The unit is held, with ZONE_ADMISSION in `decision/<plan>`.

## GPU units

- A unit kind that needs acceleration declares ability `GPU_ROOT:<placementId>`. The MI that owns that GpuPlacement root advertises it; on Tom's PC that is the Intel local route. Hugging Face is added in the MI's GPU configuration only when Tom grants that account.
- Inside the unit, `.Gpu` submits with the unit's stable request id. GpuPlacement is the only GPU dispatcher: there is no second router, no CPU fallback (CPU reference is FIXTURE only) and no paid tier.
- A GPU request that ends UNCERTAIN is held, never resubmitted under the same id (GPU Placement dev2 rule). A new id is an explicit operator decision.

## Crypto at boot

`check` and `up` install the Crypto Foreign Runtime provider with explicit bridge paths in `state/native/lib`, where `check` built the libraries. `check` proves the provider served a published SHA-256 and SipHash-2-4-128 vector, from the broker's own evidence and not from timing. A damaged or replaced native library is rebuilt: reuse needs both the source tree hash and the library's own hash to match.

## The broker rule (as built in dev3)

Every node, the decider and each MI, is a broker of its own: one queue manager with a durable store, its own listener, and channels to its peers. They "register" with each other through configuration (the nodes in `config/estate.json`) and Queue Fabric's own wiring, not through a registration message.

`rexx bin/estate.rex up <node>`:
1. runs `check` first, every time. It reuses the native libraries, so this costs seconds. A node therefore runs only on a namespace that matches the repository and this package as they are now. Concurrent `up`s on one machine take turns through a check lock.
2. refuses to start if `check`'s transport probe failed. The probe runs two brokers in one process, on 127.0.0.1, and makes one delivery one way, then both ways at once, under a hard time limit. A broken Queue Fabric transport therefore stops a node with a clear message, instead of starting one that can never talk.
3. if a node is already running (`state/nodes/<id>/broker.txt`), the node's own listener bind fails and it says so.
4. builds or recovers that node's queue manager: the queues, the seven topics with their grants and subscriptions, sender and receiver channels per peer, remote queues, and distributed topic peers. All of it is idempotent, so a restart recovers the same wiring from the journal.
5. link keys: one 256-bit key per decider-MI link in `state/secrets/<a>-<b>.psk`. It is created with umask 077 from /dev/urandom, and the mode must be 600 or the node refuses to start. It is never logged or written to status. For a link that crosses machines, the same file goes on the other machine by hand, never through git.
6. installs the Crypto provider, then stages and activates `QueueBrokerService` as a Runtime Registry module (`estate.broker.service`).

An MI whose decider is down still starts. Its adverts wait in its transmission queue, store-and-forward, until the decider answers. It never decides for itself.

`down <node|all>` puts a stop request in the node's request folder (mode 700), then waits for the node to drain and for its process to exit. `all` stops the MIs first, then the decider. `status [node]` prints what each node last wrote. `ping <mi>` and `assign-test <mi>` go decider to MI and back through CONTROL or ASSIGN and then PROGRESS, and wait for the answer.

The request folder is the local operator's door only. Remote and application doors are ApplicationAuthorization (stage 3).

## Runners (on each MI)

A runner advertises its capacity (retained) and subscribes to its own `assign/<mi>` and to the control topics. For each assignment:
1. call CHECK on the lease through its own sealed ingress, then its own admission (memory profile against free memory, disk);
2. publish STARTED;
3. launch the unit as its own process group through the QueueRexx direct runner provider, so the unit's memory is freed when it ends;
4. watch the process, publishing progress and gauges; each heartbeat is a RENEW, and a refused RENEW stops the unit (cancel confirmed by observation);
5. publish the result, or FAILED with evidence.

Two runner slots on Tom's PC's MI by default: Tom's two task runners. More MIs simply add slots to the decider's view.

## The app interface (as built in dev5)

An application is one class, a subclass of `EstateApp` (`src/EstateApp.cls`), registered by appId in `config/estate.json` `apps` and listed as a component entry, so it is resolved, hashed and loaded in the namespace like everything else.

```rexx
::class SomeApp subclass EstateApp
::method appId                         -- "knowledge.field.wiki", say
::method unitKinds                     -- EstateUnitKind: name, abilities, min/preferred MB, workgroup, splittable
::method plan(planId, request, pctx)   -- in the decider: array of EstateUnit; pure and deterministic
::method run(unit, ctx)                -- in the unit process: EstateUnitResult OK | REFUSED | FAILED(class)
::method split(unit, pctx)             -- a unit out of memory: smaller units covering the same core, or .nil
::method reduceUnit(planId, results, pctx) -- every leaf done: one combining unit, or .nil
::method commit(planId, outputs, pctx) -- the plan's last step; answers a one-line summary
```

- **Material** is never a path. A unit names its inputs as `EstateMaterialRef` (objectId `sha256:<digest>`, sha256, sizeBytes, zonePolicyRef). `estate.rex put` stores a file as a Storage Fabric object (StorageObject, a verified StorageLocation, the zone policy as a StorageEA).
- **Digests** are Crypto's streaming SHA-256 through OpenSSL (`EstateCrypto`), fed 64 KiB at a time from Storage Fabric's `StorageLocalFileByteSource`, in bounded memory. Every Estate Jobs process that digests installs the provider first; with `crypto.requireAccelerated`, a large digest that did not go through OpenSSL is refused.
- **Reading** is `ctx~open(ref)`: only declared inputs, a bounded binary `read(n)` (at most n bytes, `""` only at the end, `atEnd` distinct from failure), within the unit's `EstateRange` (BYTES, RECORDS, SHARD or TIME; core and read bounds; a SHARD range must carry its boundary proof). A whole object is digested as it is read and checked at its end; a mismatch is an INPUT failure.
- **Writing** is `ctx~output(name)`: staged in the unit's folder. Only when `run` answers OK (the application's verdict that its parse was complete) are the outputs moved into the store and named by digest. Anything else leaves them staged, and they are deleted with the folder.
- **Every read and write is a window**: cancellation (the lease was withdrawn) and quotas are checked there, and a heartbeat is written when one is due.
- **Failure classes** decide what happens next: ENVIRONMENT is retried; INPUT and CODE are not (the same unit would fail the same way); a reason starting `MEMORY` (or interpreter error 5) means the unit ran out of memory and is split.

## Failure handling: every case, its detection, its action

| Failure | Detected by | Action | Evidence kept |
|---|---|---|---|
| Error raised in the unit | exit code nonzero; FAILED event with the condition text | NACK; retry once if classed ENVIRONMENT, not if DATA | condition, stage, last progress, memory gauges |
| Unit killed (signal 9 or other) | durable exit locator (137 etc.) or a dead process group with no exit code | NACK. On SIGKILL, assume memory: re-plan the unit as two halves (core range split) and retry. Second kill of a half goes to the dead-letter queue | signal, last gauges (memory used, free) before death |
| Memory about to run out | memory gauge against the unit's profile and machine free memory | unit stops itself cleanly with FAILED (MEMORY_LOW) before the kernel kills it; treated as SIGKILL above | gauges |
| Unit hangs | no progress for `stallSeconds` | cancel through the provider, confirmed by observation; FAILED (STALLED); retry once | last progress |
| MI or runner dies | its lease expires (no progress heartbeat); its retained capacity advert goes stale | decider RELEASEs and ALLOCATEs again (new signed lease); a late result under the lapsed lease is refused | MI id, unit id, both leases |
| Decider dies | MIs see no decisions or heartbeat; the spare sees the main's advert go stale | MIs finish what they hold and report (results queue up in their own queue managers via store-and-forward); the spare takes over by epoch, or the main recovers its durable ledger on restart | recovery warnings, epochs |
| MI refuses an assignment | REFUSED on progress (reason: memory, disk, trust, missing ability) | decider re-plans elsewhere, or holds the unit with the reason in `decision/<plan>` | refusal reason |
| Same unit fails repeatedly | backout count reaches threshold | dead-letter queue; the plan's reduce is held; `status` lists it with its evidence | full history |
| Disk nearly full | free-space gauge before each claim | runner pauses admission, says so | gauge |
| Role revoked or account not ACTIVE mid-run | the next CHECK or RENEW is denied | unit cancelled (confirmed by observation); result refused; plan held | detached audit event, no credential |
| Zone evidence expired, endpoint suspended or quarantined | the next RENEW (book generation changed) | as role revoked; never re-placed to a wider zone | ZONE_ADMISSION decision |
| GPU request UNCERTAIN | GpuPlacement status | held; no resubmission under the same id | route journal entry |
| Crypto provider unavailable at boot | `check` boot probe | with `requireAccelerated` true: refuse to start; with false: warn and run on the fallback | broker evidence |

Nothing fails silently. A unit is either ACKed with output, or NACKed with a reason that `status` can show.

## Learner on the framework (first client)

| Unit kind | Split by | Size |
|---|---|---|
| EXTRACT | video × time range (the existing 5-minute pieces) | memory profile ≈ 600 MB |
| PHONES | video × caption chunk | |
| LEARN.MAP | performer × video × 10-minute core, 5 s halo | viseme samples, expression statistics and events, speaker turns, gestures (the 3.6 MB-per-gesture leak fixed and measured) |
| LEARN.REDUCE | performer | merge into the library; held-out evaluation |
| EXPORT | run | as today |

Speaker turns and reactions-to-what-was-heard are written by LEARN.MAP per unit. The words stay private and the export carries timing only.

## Qualification before anything is called done

- `check` on Tom's machine lists every component and version, and passes their self-tests.
- Tests kill a unit with signal 9, kill an MI's runner, and kill the decider. Each must recover as the table says, with no lost or duplicated output, and a late result under a lapsed lease must be refused.
- A two-MI run (Tom's PC plus ED209M under R9) must show public material spread across both, with private material only on Tom's PC.
- Authorization: a revoked runner role stops its unit at the next RENEW. A VIEWER cannot submit. A stolen PSK without a credential cannot report.
- Zones: an expired endpoint denies, and a quarantine mid-run stops the unit.
- Stage 2 bring-up: done (see Stage 2 qualification).
- `check` boot: done here. 42 entries (dev5) load in one process, and SHA-256 and SipHash are answered by the OpenSSL provider. A truncated library is rebuilt.
- A memory test drives a unit to its memory floor and expects a clean FAILED (MEMORY_LOW).
- A stall test expects cancel and retry.
- A real run: the two ingested podcasts (two performers), two runners, with `status` showing every unit.

## Open points for Tom

1. (unchanged) QueueRexx keeps its public submit/run CLI disabled; its execution service is a qualified internal API. The host would call that API directly. Is that right?
2. PSK storage: the file (mode 600) is a stand-in until a secret authority is wired. Which authority should it be?
3. Package name: `oorexx_estate_jobs` (proposed).
4. I could not see whether a broker is running on your machine. Access to `~/.queuebash` and `~/alchemy-runtime` was refused here. `up` checks for itself on your machine.
5. Where should the decider main live: your PC, or ED209M (R9)? And where should the spare be, later?
6. Should ED209M be the second MI for the two-MI qualification, under R9?
7. The zone book on your estate: which service supplies the deployment `zoneAuthority` (the shared StorageZoneBook plus `contextFor`) on your PC and ED209M? The secured packages ship fixture authorities only, and a real adapter is a field gate in each of them.
8. Private material: should it be a node-pinned policy in Storage zoning (Storage and Memory owners), or a one-member workgroup enforced by the adapter? Draft 3 uses the workgroup.
9. Role countries: GB for every role, or EU+UK for OPERATOR?
10. The transport probe's occasional interpreter crash (about one run in twenty, SIGSEGV, two socket activities in one process): it is retried, but its cause is unknown. It needs a core dump on an ooRexx debug build, and is likely a matter for the ooRexx developers.
11. Settled 8–9 Dec: Storage Fabric v0.1-dev23-precision2 requires its sibling classes by file name, so `StorageStreaming.cls` loads in the deployment namespace. From dev7, Estate Jobs reads material through its `StorageLocalFileByteSource`; dev5's own `EstateFileWindow` is gone.
12. Settled 8–9 Dec: Crypto v0.8.6 streams SHA-256 into one OpenSSL context after 64 KiB. From dev7, material digests go through it (`EstateCrypto`), not `sha256sum`. Measured in `tests/stage3.rex`: 256 MiB hashed with the process's peak memory going from 29.2 MB to 33.7 MB.

## Stage 2 qualification (8 Dec 2026)

`tests/stage2.rex` runs three real node processes in a scratch copy: the decider, `pc` and `pc2`, on their own ports. In dev3 it needed the Queue Fabric fixes below, applied to a scratch copy. In dev4 it runs on Queue Fabric v0.9-dev7 as published, and passes 12 of 12 in each of seven consecutive runs (one earlier run failed when the probe crashed, before the crash retry was added):
- both MIs' adverts reach the decider;
- `ping pc` is answered by pc, and pc2 never sees it;
- `assign-test pc2` is answered by pc2;
- the decider is killed with SIGKILL and started again: its view comes back from the two retained adverts at once, and `ping pc` works again;
- `down all` stops every node, and no node process is left;
- no link key appears in any log or status file, and the key file has mode 600.

A round trip, decider to MI and back, takes 1.8 to 2.0 s. `tests/run.sh` runs this test only when `check`'s transport probe passed on the machine. Otherwise it says NOT RUN, and why.

## Queue Fabric v0.9-dev6 defects found by stage 2 (fixed in Queue Fabric v0.9-dev7, now pinned)

1. **Every encrypted socket write fails on stock ooRexx 5.3.** `QueueSocketFramer~writeAll` treats `charOut`'s answer as the number of characters written. ooRexx streams answer the number left, so success is 0. All Queue Fabric socket suites fail unpatched, and pass with a one-line fix (REQ-00008709).
2. **Two brokers sending to each other deadlock.** `QueueChannelFabric~pump` holds the fabric guard across `transport~deliver`, and the peer's `receiveEnvelope` needs its own fabric's guard (REQ-00008717). The transport probe's "both ways at once" step exists to catch this.
3. **`QueueSocketListener~stop` cannot wake a blocked accept**, because it is guarded like `serveOne`. The framework works around it by connecting to itself while the broker quiesces.

Queue Fabric v0.9-dev7 (ChatGPT, accepted 8 Dec 2026) fixes all three, and Estate Jobs dev4 pins it. dev4 also drops the dev3 workaround for 3. The transport probe stays in `check`, so a node still refuses to start on any machine where the transport does not work.

Probe crashes: the interpreter has crashed in the transport probe (SIGSEGV within its first second; two socket activities in one process) in about one run in twenty here. A crash is not a verdict on Queue Fabric. `check` therefore retries a crash up to three times and records it in the probe's detail. A crash is known by the probe's exit status (signal death, 128 plus the signal, other than the probe's own KILL time limit), not by any text: with core dumps on, `timeout` says "the monitored command dumped core" and nothing says "Segmentation fault". Until dev6 the text was matched, and on Tom's machine one crash stopped a node restart. A wrong answer or a deadlock is a verdict, and is never retried. The cause sits under Queue Fabric, in the ooRexx sockets or the native libraries, and is reported as an open point.

## Version skew found while repinning (reported, not patched)

The current set does not agree on one version of each shared class. One process must load one copy, so `check` proves all its entries (42 in dev5) load together:
- Secured Dispatch dev6 pins Memory candidate8's `StorageZoning.cls`. Candidate10's copy is a superset (generation fencing, effective views) and is the one loaded.
- Job-to-Node zonal2 pins Secured Dispatch dev4. Dev6 is loaded, and its README states the application API is unchanged.
- GPU Placement dev3 pins Crypto v0.8.3. v0.8.5 is loaded.

Each owner should repin, so that the estate converges on Storage dev24-zoning1 once it is published.

## Stage 3a: units, as built (8 Dec 2026)

### The pieces

| Piece | Where | What it does |
|---|---|---|
| `ESTATE.UNITS` | decider's queue manager, durable | every unit of every open plan; `configureBackout(maxAttempts, ESTATE.UNITS.DLQ)` |
| `EstatePlan` | `state/nodes/<decider>/plans/<planId>/` | the plan record: units, leaves, splits, queued, reduce, state; one file per result; every file written whole and renamed into place |
| decider | `EstateNode` | claims a unit only when an MI has a free runner for it; publishes ASSIGN under a lease; settles every attempt |
| MI | `EstateNode` + `EstateRunner` | runs each assignment as its own process in its own session; forwards heartbeats; reports a disposition and the unit's own verdict |
| unit process | `bin/unit.rex` | loads the application, runs one unit through `EstateUnitContext`, publishes its outputs only on OK, writes `result.json` |
| `NODE.DLQ` | every node | a message a node's handler fails on three times is set aside, so one bad message never stops its queue |

### One unit, start to end

1. `estate.rex submit <app> <request.json>` copies the request to the decider's submissions folder and leaves a request line. The decider plans it (`plan()`), records every unit, queues each on `ESTATE.UNITS`, marks them queued, and sets the plan RUNNING. A plan whose `plan()` fails is FAILED with the reason.
2. Each pass, the decider counts free runners: MIs whose advert is fresh (three intervals), minus the attempts it holds on them, skipping an MI resting after a refusal or one that let a lease run out and has not advertised since. It claims a unit and picks the MI with the most free runners that has the kind's abilities, workgroup and memory. None: the unit is released to the head of the queue and waits (logged once).
3. The attempt id is `<planId>/<unitId>#<deliveryCount>`; the attempt number is the unit's backout count plus one. ASSIGN carries the unit, the lease, the quotas.
4. The MI checks its runners, its memory floor and the kind's memory, else REFUSED (the unit is released, the MI rests). It writes `unit.json` and starts `setsid bash run.sh`. The wrapper closes every descriptor inherited from the node (its sockets, its pipes), runs `unit.rex` under the namespace, and writes the exit status to a file by rename.
5. The MI forwards a heartbeat every `heartbeatSeconds` while the unit lives; each renews the lease. A unit with no heartbeat of its own for `stallSeconds` is killed (STALLED). Below `minFreeMemoryPercent` the MI kills the unit with most resident memory (KILLED_MEMORY).
6. The MI reports a disposition: COMPLETED (with the unit's verdict), KILLED_MEMORY (a signal while the kernel's oom_kill count rose, or the MI's floor), KILLED, CRASHED, STALLED, CANCELLED or VANISHED.
7. The decider settles it:

| What happened | Action |
|---|---|
| COMPLETED, OK, outputs in the store with the digests named | result recorded, unit acked; when every leaf is done, the reduce unit is queued; when that is done, `commit()` and COMMITTED |
| out of memory (KILLED_MEMORY, or FAILED ENVIRONMENT "MEMORY…") and the kind is splittable | `split()`; the parts replace the unit among the plan's leaves and are queued; the unit is acked (not counted as a failure) |
| FAILED INPUT or CODE | straight to `ESTATE.UNITS.DLQ` with the reason; plan FAILED |
| REFUSED by the application | released; the MI rests |
| anything else (KILLED, CRASHED, STALLED, VANISHED, lease ran out, OK without its outputs) | nack: queued again; at `maxAttempts` Queue Fabric moves it to the DLQ and the plan FAILS |

8. A lease not renewed in time: the attempt is withdrawn (CANCEL to the MI, which writes the cancel file the unit sees at its next read or write window, and kills it after 10 s) and counts as a failed attempt.

### Restarts

- **Decider**: units claimed when it died return to READY (Queue Fabric recovery). Plans are reloaded; a plan found PLANNING is FAILED ("submit again"); a pending unit not marked queued is queued again. A result arriving for an attempt the decider no longer holds is kept if it is OK, its outputs verify, and the plan still needs that unit: a unit's work depends only on its definition, and outputs are named by content. The queued copy is then discarded when it comes round. Any other late result is refused. (Draft 4 said every late result is refused; keeping a verified OK one avoids rerunning hours of work after a decider restart, and cannot change any output.)
- **MI**: unit folders left by a dead run are killed by session and removed; the decider has already, or will on lease expiry, assigned those units again.
- **Duplicates**: a unit can run twice (a decider restart, a lease that ran out while the unit still finished). The first verified result is recorded; every later one is discarded. No output is published twice under different names, because outputs are named by digest.

### Qualification (`tests/stage3.rex`, three real nodes, short leases)

| Check | Result here |
|---|---|
| 256 MiB digested through Storage Fabric and OpenSSL equals `sha256sum`, peak memory under 64 MiB and growing under 16 MiB (dev7) | PASS |
| 6-unit count over two MIs equals `wc` | PASS |
| crashOnce: SIGKILL on the first attempt, retried, equals `wc` | PASS |
| failInput: INPUT failure dead-lettered at once, plan FAILED with the reason | PASS |
| oomAbove: units out of memory split until they fit (6 splits, 8 leaves), equals `wc` | PASS |
| unit processes share no socket or pipe with their node | PASS |
| MI SIGKILLed mid-plan: leases run out, units re-run on the other MI, equals `wc`; the MI restarted clears its dead run | PASS |
| decider SIGKILLed mid-plan and restarted: plan resumed from its record, equals `wc` | PASS |
| `down all`: no node and no unit process left | PASS |

26 of 26, in each of the last three runs here (one run before that found the spawn defect below), and in Autobuild on Tom's machine. In Tom's own run of dev5 the decider restart failed: the transport probe crashed in `up`'s check and was not recognised as a crash (fixed in dev6, above).

### Defects found and fixed while qualifying

- The unit process was started through a captured command. ooRexx waits until every copy of a captured output pipe is closed, and the unit inherited one, so the MI's loop stopped for the whole of each unit: no heartbeat reached the decider, and healthy units lost their leases. Units are now started without capture, by a wrapper that first closes every inherited descriptor (which also keeps the node's sockets out of its units).
- A dead MI's advert still looks fresh for up to three intervals after its leases run out, so the retry could go back to it and spend the unit's last attempt. An MI that lets a lease run out now gets no work until it advertises again.
- A message whose handler always fails was released and claimed again for ever, holding its queue. Handlers now nack; after three failures Queue Fabric moves the message to `NODE.DLQ`.
- An argument named `result` in `EstateUnitProcess~outcome` was not the value passed (ooRexx's special variable), so every result travelled as the string `RESULT`.

### Not in stage 3a (stage 3b)

- Job-to-Node signed leases in place of the decider's own lease: done in dev8 (below).
- ApplicationAuthorization on submit, cancel and drain; the DEMAND topic as the remote door.
- Material between machines (Storage Fabric peer transfer); until then the decider and its MIs share one machine's store.
- `StorageZonePolicy~derive` for outputs of inputs under different policies (refused as INPUT until then).
- Draining an MI; a cgroup memory limit per unit.
- Head-of-line: a unit no MI can take holds the queue head until one can. With one app per estate this is harmless; with several, units need per-kind queues.

## Stage 3b, part 1: units under Job-to-Node leases (dev8, 9 Dec 2026)

### Who decides what

| Question | Answered by |
|---|---|
| Is this MI allowed to run this kind (abilities, workgroup, jurisdictions, architecture, freshness)? | Job-to-Node's hard eligibility, from the MI's capability statement and capacity observation |
| Which allowed MI? | Job-to-Node's ranking, among the candidates the decider passes |
| Which MIs are candidates? | the decider: a free runner by its own count, and the kind's memory free |
| Who owns this unit now? | Job-to-Node's ownership registry: one current lease per `<planId>/<unitId>`, with an ownership epoch |
| Is this lease real? | the decider's Ed25519 signature over the lease's canonical form |
| Does the unit keep running? | the MI: only while its lease is unexpired, within `leaseAllowanceSeconds` |

### Mapping

| Estate Jobs | Job-to-Node |
|---|---|
| MI capacity advert, first of an MI run | `NodeCapabilityStatement` (nodeId = MI id, generation = MI start time in UTC ms, abilities, `WORKGROUP:<wg>` tag, jurisdictions, architecture, memory, disk, CPUs) |
| every advert | `NodeCapacityObservation` (generation = advert time in UTC ms, strictly increasing; observed by the decider when it arrives; expires after three advert intervals; free memory, free disk, free runners, units running) |
| a unit | `JobPlacementRequest` (jobId `<planId>/<unitId>`, owner = the decider, the kind's abilities and workgroup) |
| assign | `JobNodeDurablePlacementManager~allocate`, the lease in ASSIGN with the decider's public key |
| heartbeat, half the lease gone | `renewPlacement`, the renewed lease sent to the MI (CONTROL RENEWED) |
| result, refusal, or a lapsed lease | `releasePlacement` |

### Leases and fencing

- `units.leaseSeconds` (60) is the most a lease is granted. Job-to-Node also bounds it by the MI's capacity observation, so an MI that stops advertising cannot keep a lease longer than three advert intervals.
- The decider renews on a heartbeat once half the lease is gone. Every renewal is a signed checkpoint in the journal; renewing on every heartbeat would grow the journal several times faster for nothing.
- At expiry the decider sends CANCEL. After `units.leaseAllowanceSeconds` (30) it counts the attempt as failed and places the unit again.
- The MI stops a unit itself once its lease is `leaseAllowanceSeconds` past expiry with no renewal. That covers a decider that cannot reach it, or is frozen. So a unit runs on one MI at a time, unless the two machines' clocks differ by more than the allowance.
- The MI pins the decider's public key on first sight (`state/nodes/<mi>/decider.pub`). The first sight comes over the PSK-authenticated link. A new decider key afterwards is refused until an operator removes the pin.

### Restart

The journal restores the placement sequence, ownership epochs and current leases. `inflight.json` names the attempts. An attempt whose lease is still current is adopted:
- its heartbeats renew it;
- when its queue message is claimed, Job-to-Node answers ACTIVE_PLACEMENT_EXISTS, and the message joins the adopted attempt;
- its result is accepted.

An adopted attempt whose lease runs out is dropped, and its unit is placed again. This replaces dev5's rule for results from before a restart (kept if OK and verified) with a lease-based one. The verified-OK rule remains for attempts that have no current lease.

### Journal growth, and the rebase

Job-to-Node's journal appends a whole snapshot for every placement, renewal and release. Each snapshot lists every ownership epoch ever issued, which is one per unit, and epochs are never removed. A restart verifies the signature of every snapshot. Measured: 400 units give a 5.7 MB journal, and the growth is quadratic.

When the journal passes `units.journalRebaseBytes` (1 MiB), the decider rebases it (`EstatePlacements~rebase`), using only Job-to-Node's public API:
1. A new ownership registry gets the current leases and the epochs of the units that can still be placed. Those are the pending units of open plans and the attempts in flight or adopted.
2. A new allocator starts at the same placement sequence.
3. One signed snapshot is written to `placements.journal.rebase`.
4. The decider restores that file in a scratch allocator and checks the sequence. Only then does the file replace the journal by a rename.

Dropping the epoch of a finished unit is safe because a finished unit is never placed again: its queue message is discarded before placement. Compaction and epoch retirement belong in Job-to-Node, and the request has gone to its owner.

### What a corrupt journal does

`placements.journal` that fails its integrity check stops the decider at start, with the reason ("DURABLE_JOURNAL_INTEGRITY_FAILED"). Moving it aside is an operator's decision, because every unit it held may then run twice.

### Held

Step 6b of `tests/stage3.rex` (decider frozen and resumed while units run on two MIs) passed in one full run here. In the other, it hung all three nodes in Queue Fabric's transport: blocking session reads with no timeout, and listeners starved by a guard. Evidence: `docs/QUEUE_FABRIC_HANG_20261209.md`. Reported as REQ-00009091. dev8 waits for that fix.

### Still to do in 3b

- ApplicationAuthorization on submit, cancel and drain.
- Material between machines.
- Zone derive for outputs.
- Jurisdictions in unit kinds. Job-to-Node checks them, but no kind declares any yet.

- A standby decider on a second machine. It must be a subclass of RTO core's `AlchemyClusteredApp` (`alchemy_rto_core` v0.1-dev6: epoch fencing and the promotion rollback fix from the grid chat, on dev5's Foreign Runtime test gate; core coded by ChatGPT, dev4–dev6 by Claude), not a mechanism of Estate Jobs' own (standing rule 3). Code-Assist (9 Dec, scan of rto_core dev4 and Estate Jobs dev8) found `promote`, `applyReplay`, `acceptReplayCommit` and `commitMirroredState`, with fencing by `activationEpoch`, and nothing in Estate Jobs that overlaps them except restart from disk. Mapping:
  - the decider's committed state (plans, in-flight assignments, the placement journal's head) is `rtoExportState`, sent to the SPARE as an RTO envelope over Queue Fabric, sealed with the Ed25519 verifier;
  - the SPARE replays and executes nothing: it assigns no unit and signs no lease;
  - promotion at a higher epoch comes from the grid's dead-MU quorum, never from the SPARE itself; the new ACTIVE's first act is `rtoRollbackToCommitted`, then the same adoption of in-flight units as a restart;
  - Job-to-Node ownership epochs move with `activationEpoch`, so a deposed ACTIVE's leases fail the MI's check.
  ChatGPT's `rexxos_qemu_rto2_failover` v0.1-dev2 and `rexxos_qemu_rto2_wan_failover` v0.1-dev1 already run this pattern (LIVE counts, SPARE replays, `kill -9`, PROMOTE epoch=2, SPARE continues). Crypto: rto_core calls only the public Crypto classes (`.HMACSHA512`, `.Ed25519`), so the Foreign Runtime provider that `EstateCrypto~install` puts in the decider process at boot answers its seals. No change to rto_core is needed; the decider namespace loads Crypto 0.8.6 in place of its 0.8.3 pin, reported as a substitution.
- Qualification inside the NewShell MI emulator (Tom, 9 Dec 2026: "no more excuses"). Stage 3, the freeze soak and the standby decider are to be run in it as soon as it is published, not only as host processes. Known to fail there today, because an MI has no shell: four `address system` sites. `EstateRunner` starts each unit with `setsid bash run.sh` and finds its group with `ps --sid`; `EstateKit` runs commands through the shell (lines 24 and 424); `EstateCountApp`'s crash fixture. The unit launcher must move to NewShell Native Providers' process handles (`NativeObservedProcess`, `ProcessProvider~openProcessHandle`, the pidfd lifecycle that `rexxos_mi_launcher` uses), not a new Estate Jobs mechanism; /proc reads by `grep` go with it.

### Division with the grid emulator (9 Dec 2026; the RTO2 part is standing rule 4)

`rexxos_grid_emulator` v0.1-dev1 (grid chat) passed here: five MUs, two jobs, kill, freeze, lossy link, revive, residency audit 0. It also contains a job placer of its own (split, live nearest the submitter, backup elsewhere, RTO2 pair per part). Two job frameworks would break standing rule 3. Proposed:
- **The emulator emulates**: MUs, MIs, links, faults, the control socket, the residency audit. Its placer stays as its example harness only.
- **Estate Jobs decides**: submission, plan, split, placement under Job-to-Node leases and zones.
- **Estate Jobs runs every unit on RTO2 with failover (rule 4).** Stages 3a and 3b re-run a lost unit from the start; that was wrong. Instead, a step-fold unit kind (the emulator's job contract, same names: `init(data, rows)`, `steps`, `zero`, `add(a, b)`, `compute(k)`, `report(total)`) runs as an RTO2 pair on `ClusterPart`: the live mirrors each step to a spare that runs nothing, and on loss the spare promotes at epoch+1 from its last commit. The job does not notice. `CustomerFile.cls` should run unchanged under Estate Jobs.

## Stage 3b, part 2: units as RTO2 pairs (dev9, 9 and 10 Dec 2026)

Standing rule 4. Both sides are built: the decider places and promotes pairs under Job-to-Node, and the MIs run them on RTO2.

### The pieces

- **`alchemy_rto_pair` v0.1-dev1** (new shared package, on main, Autobuild PASS 10 Dec). It is the LIVE/SPARE runtime over `alchemy_rto_core` dev6 and is transport-neutral: it is handed a sender with `pairSend(toRole, type, partId, fields)`.
  - `RTO2PairLive` steps an `AlchemyClusteredApp`. It captures each step as a sealed replay envelope, sends it (DELTA), and commits only after the SPARE's ACK, then sends COMMIT.
  - BASELINE brings up a new SPARE. A repeat is answered, and anything is resent after 3 s.
  - With protection REQUIRED and no SPARE, the LIVE holds (SUSPENDED). With PREFERRED it runs on ALONE and counts the steps.
  - `RTO2PairSpare` admits images through `AlchemyRTO~admitReplay`, with fencing, sequence and seal checks. It promotes at a given epoch from its last commit.
  - The REQ-00009343 answer from the grid chat did not come, so I wrote this as a package of its own rather than inside Estate Jobs. The grid emulator can use it too.
- **The job** is any class with the grid emulator's step-fold contract (`init(data, rows) steps zero add compute report`). Its RTO2 part is the emulator's `ClusterPart`, required from `rexxos_grid_emulator` dev8 and not copied. Stage 4 runs the emulator's own `examples/CustomerFile.cls` unchanged.
- **`src/EstateFold.cls`**:
  - `EstateFoldApp` (app `estate.fold`) plans parts as step ranges and sums the parts' totals with the job's own `add` and `report`.
  - `EstateFoldHost`, in each MI, holds LIVE and SPARE halves.
  - `EstateFoldDirector`, in the decider, places, promotes, re-spares, renews, and takes results.
- **Request keys**: `input` (material), `package`, `class`, `rows` (per step), `parts`, `jurisdictions` (e.g. `["GB"]`), `protection` (`PREFERRED` or `REQUIRED`), and `headerLines` (lines that are not data, e.g. 1 for a CSV header). The job is handed the rest of the file, as the grid emulator hands it (`grid-emulator.rex`, JOB line).

### Who talks to whom

- **Decider to MI** (`ESTATE.ASSIGN`, kind `PAIR`): HOST (role ACTIVE or REPLAY, peer, peer's public key, the half's lease, epoch), PROMOTE, RESPARE, RENEW, STOP.
- **MI to decider** (`ESTATE.PROGRESS`, kinds `PAIR.*`): OUT (step, about once a second), PAIRED, RESULT, FAILED (the job's own error: the plan fails and nothing is promoted, because a SPARE would fail the same way), REFUSED.
- **MI to MI**: a direct Queue Fabric channel to every other MI (`EstateTopology~meshOf`), queue `MI.PAIR` through remote alias `<ID>.PAIR`. Pair traffic never passes through the decider.
- **Keys**: each MI's own Ed25519 key (the issued grid key, else `node-signing.ed25519` in its folder) seals its LIVE's envelopes. Its public key is in its capacity advert, and the decider hands it to the SPARE, which trusts only that key.
- **Checks**: every HOST, PROMOTE and RENEW carries the half's Job-to-Node lease, checked by the MI as before (job id `plan/unit#LIVE` or `#SPARE`). A LIVE's lease epoch must equal the RTO2 epoch it is told to run at. An MI also refuses a part whose jurisdictions it is not in, before reading the material.

### Failures

- **An MI is lost** when its adverts stop, its capability generation changes (a restart: what it held in memory is gone), or the decider cannot renew one of its leases.
- **LIVE lost, SPARE alive**: `promotePair`. The SPARE's MI is promoted at the new lease's epoch, carries on from its last committed step, and a new SPARE is placed at another site within the jurisdictions, or none (`PROMOTED_UNPROTECTED`). The deposed LIVE, if it comes back, is told STOP. Any image it still sends is answered FENCED and it stands down; a result from it is refused.
- **SPARE lost**: a new SPARE (BASELINE at the LIVE's committed step), or none, said so.
- **Both lost**: the part's state is gone. It starts again from step 0 in the same jurisdictions (logged as an ERROR, counted as a restart).
- **A LIVE whose lease runs out unrenewed** stands down by itself (Job-to-Node fencing), even with no word from the decider.
- **The decider restarts**: open fold plans are re-adopted from the lease journal. Leases that expired while it was down count as lost halves.

### Placement (`EstatePlacements`, src/EstateLeases.cls)

- Each half has its own lease: `plan/unit#LIVE` and `plan/unit#SPARE`.
- `placePair(planId, unitId, kind, liveIds, spareIds, leaseSeconds)`: the LIVE among `liveIds`, then the SPARE among `spareIds`, never at the LIVE's site and never at an MI that names no site (two MIs at one site are not two failure domains; REQ-00009135). If no SPARE can be placed, the LIVE's lease is released and the answer is `RECOVERY_UNAVAILABLE`: the unit waits and is never widened.
- Both halves carry the kind's jurisdictions (new `EstateUnitKind` argument, e.g. `GB`), checked by Job-to-Node (`JURISDICTION_NOT_PERMITTED`). UK-only means GB only, for the SPARE and for every recovery too (REQ-00009119).
- `promotePair(planId, unitId, kind, spareIds, leaseSeconds)`: the LIVE is lost. The old LIVE lease and the SPARE lease are released, and the SPARE's MI takes a new LIVE lease. Its ownership epoch is higher than any the old LIVE held, and it is the epoch `AlchemyClusteredApp~promote` is called with, so Job-to-Node's fencing and RTO2's are the same number. A new SPARE is then placed at another site; if none can be, the answer is `PROMOTED_UNPROTECTED` and the job goes on, saying so.
- MIs advertise `site` (a location such as `uk-london`); the decider keeps it and tags the capability `SITE:`.

### Qualification

`tests/pair_probe.rex`, 31 checks, run as stage 3 step 0c; five MIs at four sites in GB and US. It also drives `RTO2CountJob` from `alchemy_rto_core` v0.1-dev6 to show the lease epoch promotes the SPARE and the old epoch cannot take it back. All 31 pass here; `tests/lease_probe.rex` still passes (38).

`tests/stage4.rex` is Tom Dyer's residency scenario with real nodes: a decider and four MIs, lon and edi in GB at two sites, nyc and sjc in the US at two sites. The UK customer file is run with jurisdictions GB and protection REQUIRED; the US file with US and PREFERRED. The test checks:
- each part is a LIVE and a SPARE ("2 out of 4 say running and two say backup"), the UK pair on the GB MIs and the US pair on the US MIs;
- the UK LIVE is SIGKILLed mid-run; its SPARE is promoted `PROMOTED_UNPROTECTED` at a higher epoch and carries on from its last committed step (e.g. step 21 of 100), not from the start;
- with no second GB site and protection REQUIRED, it holds rather than run unmirrored;
- the killed MI is started again, becomes the new SPARE by a BASELINE, and the pair is PAIRED again;
- both plans commit with exactly the result of the job run straight through in one process (`tests/fold_expect.rex`): "as far as the job is concerned, it hasn't noticed anything";
- no US MI's log names the UK plan, and the lease journal never placed it on a US MI.

30 checks. Here: 30/30 twice, but only on a local overlay of Queue Fabric dev8 with a one-guard change in `runListener`. On Queue Fabric dev8 as published, the brokers deadlock (next section) 4 times out of 4, and stage 4 reports KNOWN DEFECT REPRODUCED.

### Queue Fabric broker deadlock (REQ-00009867; root cause of REQ-00009503)

- `QueueBrokerService~pumpCycle` is guarded, so the pumper holds the service guard across a blocking receive with no deadline (the peer's CHALLENGE). `runListener` takes the same guard between `accept`s.
- When two brokers dial each other at once, each pumper waits for the other's listener and each listener waits for its own pumper. They wait for ever. A frozen peer (stage 3 step 6b) does the same.
- Stage 4's mesh and 3 s adverts make the crossing near-certain. Evidence (gdb stacks, accept backlogs from /proc/net/tcp) and the suggested fixes are in REQ-00009867.
- Estate Jobs pins Queue Fabric dev8 as accepted and patches nothing (standing rule 3).
- `tests/EstateTestKit.cls` `knownHang` recognises the deadlock only when both signs are present: a node logged "stuck" and an estate listen port has unaccepted connections. A stage that fails with both kills its nodes (nothing can be told to stop), prints KNOWN DEFECT REPRODUCED and exits 3. `tests/run.sh` reports such a stage as NOT COUNTED; it is never a pass.

### Shell: the true count, and what goes

dev8's DESIGN and REQ-00009211/-9215 said four shell calls. That counted only `address system`; every `EstateCommand~run` is a shell too. The real count in dev9 is 63 call sites:
- **42 in code that runs on an MI** (node, units, material, plans, leases): `mkdir`, `mv`, `rm`, `ls`, `chmod`, `stat`, `od /dev/urandom`, `nproc`, `df`, `uname`, `ps`, the unit launcher and its process-group kill.
- **21 in host tooling** (`check`, the native builds, the namespace launcher, the `estate.rex` CLI), which run on a build or operator host that has a shell.
Replacements: files and folders through ooRexx's `.File` and `SysFile*`; random bytes by reading `/dev/urandom` as a stream; `/proc` read as streams; the unit launcher, its process-group kill and `ps` disappear when units run inside the MI as RTO2 pairs. ooRexx's Unix extensions (`::requires "rxunixsys" LIBRARY`; Tom Dyer, 9 Dec 2026: "oorexx unix extensions has chmod") cover the rest: `SysChmod` (symbolic modes such as `rw-------`; the decimal form documented is refused by 5.3.0 here), `SysStat(file, "P")` to read a mode back, `SysUmask` (decimal: 63 for 077), `SysUname`, `SysKill`, `SysGetdirlist`, `SysGetpid`. One question remains for its owner: where an MI's lease-signing key comes from (it should be commissioned, not made in the MI).

Done in dev9 (all of `EstateLeases.cls`, now shell-free): the lease signing key is made with `SysUmask` and `/dev/urandom` read as a stream, set with `SysChmod` and checked with `SysStat`; the journal rebase no longer calls `mv`. ooRexx cannot rename over a file, so the old journal is deleted first and `restore` completes an interrupted rebase from the verified `.rebase` file (pair probe check 9). Count after these: 60.

### Shell removal, continued (dev9, 9 Dec 2026, later)

`EstateFs` (src/EstateKit.cls) is the one place files, folders, modes and randomness are handled, with no shell: `.File~makeDirs`, `SysGetdirlist`, `SysFileDelete`/`SysRmDir`, `SysFileMove` after a delete (ooRexx cannot rename over a file; `readJson` waits out the gap), a 1 MiB stream copy, `SysMkDir` as an atomic lock, `SysUmask`/`SysChmod`/`SysStat` for owner-only folders and keys, `/dev/urandom` read as a stream (not opened explicitly: `open("read")` answers `ERROR:2` on a character device in ooRexx 5.3 while the implicit open reads it), `SysUname`, `/proc/cpuinfo`. Disk capacity comes from NewShell Native Providers' `POSIXProvider~capacity` (statvfs), not `df`. Unit process groups are killed with `SysKill(-pid, 9)`. `ps` is gone (the advert's "busiest" field is now empty).

Moved off the shell: the node, plans, applications, material store, leases and the count application's crash fixture. Left: `EstateUnitProcess` (6 sites: the unit launcher, which goes when units run inside the MI as RTO2 pairs) and 22 sites of host tooling (`check`, native builds, the namespace launcher, the `estate.rex` CLI, tree hashes), which run on a build or operator host.

The status writer starts at most one broker reader at a time; a reader still out after 10 s makes the status say `broker STUCK` and logs it once (dev8 started a new reader every 2 s and piled up threads during the Queue Fabric hang, REQ-00009155).

Qualification here, ooRexx 5.3.0: `check` passes (51 entries); stage 2 12/12; stage 3 38/38 twice, including the freeze step 6b, the MI kill (process groups killed with `SysKill`) and crashOnce (`SysKill` on the unit itself).

### Lease-signing keys on the grid (dev9)

On a grid MI the decider's lease-signing key is issued by the grid commissioning at `/etc/grid/lease-signing.key` (REQ-00009427): `leases.signingKey {"path": ..., "issued": true}`. An issued key is only read; missing, a symbolic link, a folder, a mode other than `-rw-------`, or not 64 hex digits refuses the start. Off the grid the key is still made once in `state/secrets`.

Because the decider will itself run as an RTO2 pair, a promoted SPARE decider signs with its own MI's key. MIs therefore take `leases.trustedDeciderKeys` (the public keys of every MI that may hold the decider) and accept only those, pinning nothing; renewals are checked against the same list. Without the list, the first key seen is pinned as before. How the commissioning issues that list is asked of the grid kit lane (REQ-00009449).
