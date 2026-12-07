# Estate Jobs sphere, v0.1-dev1

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5).


Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7 Dec 2026.

One framework app that gets every estate service a long job needs ready once, so jobs declare their work instead of rebuilding queues, logs and recovery each time. The performance_slam Learner is its first user. The design, with the topics, the decider and the failure table, is in `docs/DESIGN.md`.

## Stage 1 (this version): the kit check

```
. ./env.sh
rexx bin/estate.rex check
```

`check` does six things:
1. Finds every estate package in `config/components.json` in the repository (`$ESTATE_REPO`, default `~/alchemy-autobuild/repo`), read-only.
2. Resolves each entry package's `::requires` graph against those components only. Anything else is a required issue, listing where the repository has the file.
3. Writes a dependency lock, and has General ooRexx Deployment v0.1-dev5 materialise and verify an exact namespace (`state/namespace`).
4. Builds native libraries (`rxprocessnative`, `rxshellposix`) from their components' own source in `state/native`. It never builds in the repository, and reuses them while the source is unchanged.
5. Loads each component in a clean process under that namespace.
6. Reports each component's version, and every substitute used where a pinned version is not in the repository.

Everything goes through oorexx_logging v0.7, to stderr and `state/estate.log`.

## Next stages

`up --role decider | --role mi`, `status`, `submit`, `down`: see `docs/DESIGN.md`.

# Estate Jobs framework, v0.1-dev1 design (draft 2 for Tom)

Architecture: Tom Dyer. Design and code: Claude (Opus 5.5). 7 Dec 2026.

Draft 2 follows two directions from Tom (7 Dec 2026, 15:18):
- "it should be designed so that it can be put on MI from the get go";
- "consider how QF is best used with QF subscriptions used to permit centralised job decision control".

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
- Private material (a channel marked private) carries trust domain `LOCAL_ONLY`. The decider assigns it only to MIs advertising that domain, which are the MIs on Tom's PC.

## Centralised decision control over Queue Fabric subscriptions

Standing rule R4 (grid plan): "controllers advertise capacity, a cluster arbitrator decides; no bidding without a decider." The jobs layer follows it:
- runners never pick work for themselves;
- they advertise, they execute what is assigned to them, and they report;
- one decider decides.

Queue Fabric topics carry all of it. Topic `ESTATE.JOBS`, root `estate/jobs`, with distributed topic interest between the decider's queue manager and every MI's.

| Topic string | Publisher (ACL) | Subscribers | Durability | Carries |
|---|---|---|---|---|
| `estate/jobs/capacity/<mi>` | that MI only | decider, decider spare, status | **retained**, persistent | abilities, trust domains, free memory and disk, WLU/s, units running, health, epoch. A new or failed-over decider sees the current estate at once |
| `estate/jobs/demand/<app>/<plan>` | submitters | decider | persistent | a plan: units (core and read ranges), requirements, WLU quote, reduce step |
| `estate/jobs/assign/<mi>` | **decider only** | that MI only (PERMANENT subscription into its local queue) | persistent | a unit envelope plus lease epoch and expiry. This is the centralised control: nothing else can put work on an MI |
| `estate/jobs/control/<mi>`, `estate/jobs/control/all` | decider only | MIs | persistent | drain, cancel unit, quiesce, resume |
| `estate/jobs/progress/<plan>/<unit>` | the assigned MI | decider, collector, status | non-persistent, except state changes | `instrumentation.event/1`: STARTED, progress and memory gauges, COMPLETED, FAILED, REFUSED |
| `estate/jobs/result/<plan>/<unit>` | the assigned MI | decider | persistent | output material references, their SHA-256, lease epoch |
| `estate/jobs/decision/<plan>` | decider only | status, Tom | **retained** | each decision and its reason (assigned, re-planned, split, sent to the dead-letter queue) |

How the decider decides:
- It holds the unit ledger in durable PERMANENT queues: READY, ASSIGNED, DONE and a dead-letter queue.
- An assignment takes a unit from READY and publishes it to `assign/<mi>` in **one unit of work**, so the two happen together or not at all. Queue Fabric UOW covers GET plus topic fan-out.
- The choice is Job-to-Node hard eligibility against the retained capacity adverts, then the WLU reservation, then publish.

Leases and fencing:
- An assignment carries a lease epoch and expiry, renewed by the MI's progress heartbeats.
- When a lease expires the decider re-assigns the unit under a new epoch.
- A late result from an old epoch is rejected; outputs are idempotent by unit id and input hash.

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
| Placement | job_node_allocator v0.6 (+network) | Inside the decider: hard requirements per unit (abilities PYTHON_BRIDGE, MEDIAPIPE, POCKETSPHINX; trust domain LOCAL_ONLY for private material; minimum memory) checked against the capacity adverts |
| MIs | rexxos_mi_launcher, rexxos_rto2_grid | Runners are MIs from the first cut: on Tom's PC, and on ED209M under R9 |
| Memory | oorexx_memory_fabric v0.1-dev6 | `RegisteredJobExecutionProfile` per unit kind (minimum and preferred memory) as admission evidence. Block storage is not used in the first cut: units are sized to fit |
| Work split | oorexx_media_methodologies v0.1-dev9 | `MediaWorkShape` and `MediaMethodologyExecutionPlanner`: core range plus halo, so neighbouring units read overlapping material and own non-overlapping output (Tom's blocks plus overlap) |
| Material | oorexx_storage_fabric | Unit inputs and outputs as material references, local on Tom's PC and moved elsewhere |
| Later | migratable_job v0.2.5, oorexx_generalized_compute_intentions | Moving a running checkpointed unit between MIs; route planning |

## The broker rule

`up --role decider` and `up --role mi` both first look for a running broker to register with:
1. the endpoint recorded in `state/broker.json`, or the one given in the MI's bootstrap;
2. a `queue.transport/2` health probe.

If no decider broker answers, `up --role decider` starts one:
- `QM.ESTATE.JOBS` with a durable store;
- `QueueBrokerService` staged and activated through Runtime Registry;
- a listener with a fresh 256-bit PSK and per-peer IP admission, as in the OCI two-node pattern;
- `state/broker.json` written.

An MI with no decider to join stays down and says why. It never decides for itself.

## Runners (on each MI)

A runner advertises its capacity (retained) and subscribes to its own `assign/<mi>` and to the control topics. For each assignment:
1. check the lease and its own admission (memory profile against free memory, disk);
2. publish STARTED;
3. launch the unit as its own process group through the QueueRexx direct runner provider, so the unit's memory is freed when it ends;
4. watch the process, publishing progress and gauges;
5. publish the result, or FAILED with evidence.

Two runner slots on Tom's PC's MI by default: Tom's two task runners. More MIs simply add slots to the decider's view.

## The app interface (what the Learner implements)

```rexx
::class SomeApp subclass EstateApp
::method plan        -- returns MediaExecutionPlan(s): units with core/read ranges and parameters
::method requirements-- per unit kind: abilities, trust domain, memory profile, WLU quote
::method runUnit     -- executed inside the unit process; reports through the given observer
::method reduce      -- runs when every unit of a plan is ACKed
```

A unit writes its output beside its final name and renames it into place when whole. Its result names the output and its SHA-256. Rerunning a unit whose output already exists and verifies is a no-op.

## Failure handling: every case, its detection, its action

| Failure | Detected by | Action | Evidence kept |
|---|---|---|---|
| Error raised in the unit | exit code nonzero; FAILED event with the condition text | NACK; retry once if classed ENVIRONMENT, not if DATA | condition, stage, last progress, memory gauges |
| Unit killed (signal 9 or other) | durable exit locator (137 etc.) or a dead process group with no exit code | NACK. On SIGKILL, assume memory: re-plan the unit as two halves (core range split) and retry. Second kill of a half goes to the dead-letter queue | signal, last gauges (memory used, free) before death |
| Memory about to run out | memory gauge against the unit's profile and machine free memory | unit stops itself cleanly with FAILED (MEMORY_LOW) before the kernel kills it; treated as SIGKILL above | gauges |
| Unit hangs | no progress for `stallSeconds` | cancel through the provider, confirmed by observation; FAILED (STALLED); retry once | last progress |
| MI or runner dies | its lease expires (no progress heartbeat); its retained capacity advert goes stale | decider re-assigns under a new epoch; a late result from the old epoch is refused | MI id, unit id, both epochs |
| Decider dies | MIs see no decisions or heartbeat; the spare sees the main's advert go stale | MIs finish what they hold and report (results queue up in their own queue managers via store-and-forward); the spare takes over by epoch, or the main recovers its durable ledger on restart | recovery warnings, epochs |
| MI refuses an assignment | REFUSED on progress (reason: memory, disk, trust, missing ability) | decider re-plans elsewhere, or holds the unit with the reason in `decision/<plan>` | refusal reason |
| Same unit fails repeatedly | backout count reaches threshold | dead-letter queue; the plan's reduce is held; `status` lists it with its evidence | full history |
| Disk nearly full | free-space gauge before each claim | runner pauses admission, says so | gauge |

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
- Tests kill a unit with signal 9, kill an MI's runner, and kill the decider. Each must recover as the table says, with no lost or duplicated output, and a late old-epoch result must be refused.
- A two-MI run (Tom's PC plus ED209M under R9) must show public material spread across both, with `LOCAL_ONLY` material only on Tom's PC.
- A memory test drives a unit to its memory floor and expects a clean FAILED (MEMORY_LOW).
- A stall test expects cancel and retry.
- A real run: Luke's and Ollie's podcasts, two runners, with `status` showing every unit.

## Open points for Tom

1. QueueRexx keeps its public submit/run CLI disabled; its execution service is a qualified internal API. The host would call that API directly. Is that right?
2. PSK storage: the file (mode 600) is a stand-in until a secret authority is wired. Which authority should it be?
3. Package name: `oorexx_estate_jobs` (proposed).
4. I could not see whether a broker is running on your machine. Access to `~/.queuebash` and `~/alchemy-runtime` was refused here. `up` checks for itself on your machine.
5. Where should the decider main live: your PC, or ED209M (R9)? And where should the spare be, later?
6. Should ED209M be the second MI for the two-MI qualification, under R9?
