# Estate Jobs sphere, v0.1-dev9

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7–8 Dec 2026.

One framework app that gets every estate service a long job needs ready once, so jobs declare their work instead of rebuilding queues, logs and recovery each time. The design, with the topics, the decider, authorization, zones, GPU units and the failure table, is in `docs/DESIGN.md` (draft 5). Knowledge Field's Wikipedia job (ChatGPT) and the performance_slam Learner are its first applications.

## Standing rules (Tom Dyer, 9 Dec 2026)

1. Before writing a routine, or changing how Estate Jobs uses another package, run Cornerman Code-Assist (built on Body Slam): `scan`, then `lookup`, `dependencies`, `outbound` and `impact`.
2. All cryptography goes through Crypto's Foreign Runtime provider (`foreign.openssl.crypto`). The pure-ooRexx path is the fallback only.
3. No home-made copies of estate packages. Report gaps to the owner with evidence.
4. Jobs run on RTO2 with failover: each unit a LIVE/SPARE pair on `AlchemyClusteredApp`; the SPARE takes over from its last commit and the job does not notice. Re-running a lost unit from its start was wrong.

Full text: `docs/DESIGN.md`, "Standing rules for work on Estate Jobs".

## Stage 1: the kit check (dev2: the 7 Dec security, fabric, GPU and placement releases)

```
. ./env.sh
rexx bin/estate.rex check
```

`check` does seven things:
1. Finds every estate package in `config/components.json` in the repository (`$ESTATE_REPO`, default `~/alchemy-autobuild/repo`), read-only.
2. Resolves each entry package's `::requires` graph against those components only. Anything else is a required issue, listing where the repository has the file.
3. Writes a dependency lock, and has General ooRexx Deployment v0.1-dev5 materialise and verify an exact namespace (`state/namespace`).
4. Builds native libraries (`libforeign_runtime`, `libcrypto_compat`, `rxprocessnative`, `rxshellposix`) from their components' own source in `state/native`. It never builds in the repository. It reuses a library only while both the source tree hash and the library's own hash match, so a damaged library is rebuilt.
5. Loads each component in a clean process under that namespace.
6. Reports each component's version, and every substitute used where a pinned version is not in the repository.
7. Boot probe: loads all entries together in one process (42 in dev5) (one crypto.cls, one StorageZoning class). It installs the Crypto Foreign Runtime provider as `up` will, and proves from the broker's evidence that a published SHA-256 and SipHash-2-4-128 vector were answered by OpenSSL. With `crypto.requireAccelerated` true (the default), the native fallback fails the check.

Everything goes through oorexx_logging v0.7, to stderr and `state/estate.log`.

`check` also probes Queue Fabric's encrypted transport between two brokers on this machine, one way and both ways at once, under a hard time limit (`state/transport.txt`). A failed probe does not fail `check`, because the kit is still sound, but it stops `up`.

## Stage 2: nodes (dev3; dev4 runs them on Queue Fabric v0.9-dev7)

Nodes and their addresses are in `config/estate.json`. Run each node in its own terminal (or under systemd):

```
. ./env.sh
rexx bin/estate.rex up decider
rexx bin/estate.rex up pc
```

Then, from any terminal on the same machine:

```
rexx bin/estate.rex status
rexx bin/estate.rex ping pc
rexx bin/estate.rex assign-test pc
rexx bin/estate.rex down all
```

Each node writes `state/nodes/<id>/node.log` and `status.txt`. Link keys are in `state/secrets` (mode 600). Setting `ESTATE_TRACE=1` logs every step of a node's loop.

`tests/stage2.rex` runs three nodes in a scratch copy, including a SIGKILL of the decider. `tests/run.sh` runs it whenever `check`'s transport probe passes on the machine, which it does with Queue Fabric v0.9-dev7.

## Stage 3a: units (dev5)

An application is a subclass of `EstateApp` (`src/EstateApp.cls`), named in `config/estate.json` `apps`. The framework's own, `estate.count`, counts lines, words and bytes of a text in byte ranges cut at line starts, then reduces the counts.

With the decider and an MI up (stage 2):

```
rexx bin/estate.rex put sample.txt
rexx bin/estate.rex submit estate.count request.json --wait
rexx bin/estate.rex plans
rexx bin/estate.rex status decider
```

`put` prints `MATERIAL <objectId> <sha256> <bytes>`. A request for `estate.count` names that object and the number of units:

```json
{"input": "sha256:<digest>", "units": 6}
```

`submit --wait` follows the plan to COMMITTED or FAILED and exits 0 only on COMMITTED.

What happens to a unit, and to every kind of failure, is in `docs/DESIGN.md`, Stage 3a. In short:
- every unit of every plan is on one durable queue, `ESTATE.UNITS`, and is acknowledged only when its result is recorded;
- it is placed by Job-to-Node on an MI with a free runner, under an Ed25519-signed, journalled lease that the MI's heartbeats renew; the MI checks the lease before starting and stops the unit if it runs out;
- each unit runs as its own process in its own session, holding none of its node's sockets;
- material is read through Storage Fabric's byte source and digested by Crypto's streaming OpenSSL SHA-256, in bounded memory;
- out of memory: split; INPUT or CODE failure: dead letter queue at once; anything else: one retry, then the dead letter queue;
- the decider and the MIs can each be killed mid-plan and started again, and the plan still completes.

`config/estate.json` `units` holds the lease, heartbeat, stall, retry, memory floor and quota settings.

`tests/stage3.rex` proves all of it with three real nodes: a 256 MiB digest through Storage Fabric and OpenSSL in bounded memory; the count equals `wc`; a unit killed on its first attempt is retried; an INPUT failure fails the plan at once; units out of memory are split; an MI and then the decider are SIGKILLed mid-plan. `tests/run.sh` runs it after stage 2.

## Next stage (rest of 3b)

ApplicationAuthorization on submit, cancel and drain, material between machines (Storage Fabric peer transfer), then the Learner's extract units and a Knowledge Field Wikipedia shard: see `docs/DESIGN.md`.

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


## Units as RTO2 pairs (dev9, 10 Dec 2026)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). Written by Claude (Opus 5.5).

- **What runs.** `estate.fold` runs any step-fold job (the grid emulator's contract) as LIVE/SPARE pairs.
  - The pair runtime is the new shared package `alchemy_rto_pair` v0.1-dev1, on `alchemy_rto_core` dev6.
  - The job's RTO2 part is the emulator's `ClusterPart`, required, not copied.
  - LIVE and SPARE talk directly over a Queue Fabric MI-to-MI mesh. The decider places, promotes and re-spares under Job-to-Node leases, each half on its own lease, whose epoch is the RTO2 epoch.
- **Request:** `input package class rows parts jurisdictions protection headerLines`. MIs need `site` and `jurisdictions`.
- **Stage 4** (`tests/stage4.rex`, 30 checks) runs Tom Dyer's UK/US customer-file scenario on four MIs at four sites:
  - kill the UK LIVE; its SPARE is promoted from its last commit;
  - with protection REQUIRED it holds while unprotected;
  - the killed MI comes back as the new SPARE;
  - results equal a straight-through run;
  - the UK plan never reaches a US MI.
- **Status.** 30/30 twice, on a local overlay of Queue Fabric dev8 with a one-guard change in `runListener`.
- **Known defect.** On Queue Fabric dev8 as published, the brokers deadlock: `pumpCycle` holds the service guard across a blocking receive, and `runListener` needs that guard. This is REQ-00009867, the root cause of REQ-00009503. Stages 3 and 4 then report KNOWN DEFECT REPRODUCED, exit 3, and `tests/run.sh` reports them NOT COUNTED.
- Details: `docs/DESIGN.md`, "Stage 3b, part 2".
