# RexxOS Object Execution — dependency-homing proof
**Architecture: Tom Dyer; implementation and local qualification: ChatGPT.**
2026-12-05. Separate experimental source delta; **not** a new release or a merge into dev4.

## What is proved
A method on a ClusterObject can state a required class that is not installed on
every runner. The manager discovers effective class availability over the existing
runner inbox queue, excludes incapable runners before ranking, and grants the
method only to eligible live runners with headroom. The home provider remains the
checkpoint authority. No node name, role or placement is written in the job.
The test actually constructs the class and invokes its method on the executor.

The test uses the dev2-claude LocalFabric filesystem queue stand-in, not the
production Queue Fabric or a remote network. Runner directories and extension
paths are separate; common source is symlinked. The class fixture is real ooRexx,
NOT python.cls, Whisper, or a mocked claim of a live Python/GPU import.

### Focused qualification
ooRexx 5.3.0 r13196 (user-supplied package). Two runners, population 3. Node1
MAXOBJ=2, Node2 MAXOBJ=4 unless otherwise noted. Pure PREPARE; EXTERNAL
requires Homeable.cls:Homeable; pure FINISH. Expect 140,143,146; digest 870.
73/73 focused checks passed, including:

* Node2-only: P1 remains Node1 owned at epoch 1, execution moves to Node2 for
  round 2, two transient replicas, writeback through existing queue, returns
  to Node1 execution in round 3. Peaks Node1=2, Node2=3; identical reference.
* Reversed: Node1 MAXOBJ=4, Node2 MAXOBJ=2; only Node1 has class. P1
  stays owned by Node2, execution moves to Node1 and back; digest unchanged.
* Both: stay at each home when eligible.
* Node1-only: Node1 has no replica headroom for P2; whole round refused before
  any restricted computation. Capability does not override MAXOBJ.
* Neither; wrong public class in file; capable Node2 with insufficient headroom;
  capability only on a SPARE (Node1 MAXOBJ=3 so it holds all objects): explicit
  NO_ELIGIBLE_EXECUTOR; no restricted computation, liveness fencing or promotion.
* Stale/incorrect task grant sent directly through the queue to an incapable
  runner: generation-keyed dependency refusal, no application code. This test
  does not simulate a concurrent real package removal after a positive probe.

Raw per-run logs, plans and receipts in evidence/. The job-source hash is identical
to each published copy.

## Reproduce
Base: user-supplied rexxos_object_execution_v0.2-dev2-claude.zip
SHA256 e89dc8ab64e8286eec2b378e73c13f9be4b690126eac53cd151f97bd3037cb46.
Create a fresh base copy, extract this archive separately, use the same ooRexx
interpreter or a compatible one. With absolute paths (space-free, shell-safe
controlled test paths):
```sh
cd /path/to/fresh/rexxos_object_execution_v0.2-dev2
patch -p1 < /path/to/homeable-proof/changes/dependency-placement.patch
cp /path/to/homeable-proof/changes/Dependency.cls src/
rexx /path/to/homeable-proof/tests/qualify.rex "$PWD/src" /path/to/homeable-proof /path/to/new-run
```
Use a new work directory each time. The ooRexx harness uses shell commands only
for process launch and symlinks. No Python harness or detached Python process.
It leaves per-scenario logs and state under new-run. The patch is tied to dev2;
port the design to the accepted merge rather than blindly applying it to dev4.

## Design for the actual estate
1. Requirements are immutable metadata on a method/call block (prototype class
   message placementRequirements). The application supplies intent; node IDs,
   queue and cost policy stay below the application. Requirement evaluation
   must be pure, available everywhere, and not import the external dependency.
   More granular manifests may allow different blocks of the same round to
   declare different dependencies.
2. Job-to-Node evaluates the conjunction of live role, class/package identity,
   interpreter ABI, actual in-process library import/version, model/backend
   availability, policy, MAXOBJ/transient capacity, WLU/VRAM, tenant/security
   domain, and authorized data/route requirements. A declared installed file
   alone is insufficient. Separate capability observation from admission.
3. Rank only eligible nodes (locality, data movement, model residency/warmth,
   available included quota, energy/cost, follow-the-sun schedule). Unknown
   profile must not silently bypass a hard dependency: proof permits transfer
   to an eligible node and records UNKNOWN, explicitly pricing only known
   state transfer, staying home when eligible. Production needs conservative
   bounds and resource admission for unknown traffic.
4. Reserve then durably grant a versioned call execution lease (provider epoch,
   task generation, capability/inventory generation, requirement fingerprint,
   admitted resource reservation, expiry). Recheck before invoking code.
   Capability change => reject/replan/pending or explicit unsatisfiable, not
   infrastructure liveness failure. Revalidate route and grant immediately
   before dispatch. Queue Fabric handles request/reply and dedup authority;
   Memory Fabric retains checkpoint authority; no implicit bulk data relocation.
5. External code loads lazily only on the eligible executor; never place
   `::requires 'python.cls'` in the job package imported on every runner.
   Put that directive in a separately loaded, allowlisted adapter package;
   the adapter runs the real in-process ooRexx/python.cls bridge. Whisper
   requires a qualified bridge/runtime, actual import of whisper (or explicitly
   requested equivalent), model identity plus availability, and required
   device/precision. CPU fallback is allowed only if declared. Keep reusable
   model/bridge context resident and constrain MI-local resource lifetimes.
   Persist serializable outputs and references, not live Python/GPU handles.
6. SPARE checkpoints do not duplicate computation. A spare may restore memory
   without the dependency only where a separate eligible executor is available;
   it cannot execute the restricted call until promoted, revalidated and
   admitted. If no eligible node, hold or explicitly fail; NEVER run an
   incompatible call or silently substitute a model/device. For deterministic
   pure calls recovery may replay against the last committed input. External
   effects or paid allocations require idempotency keys and reconciliation:
   unconfirmed dispatch is UNCERTAIN, not permission to resubmit elsewhere.
7. Use the same native provider abstraction as the existing GPU interface.
   GPU placement contracts v0.1-dev2 explicitly distinguish read-only observation
   from reservation, hard model/precision suitability from ranking, safe
   persisted provider binding from dispatch, and uncertain from retryable.
   Relevant spheres: rexx-gpu-placement contracts selection/quota/routing/
   recovery; rexx-gpu contracts placement/tasks/lifecycle; cluster-object-memory
   article arch.cluster-object-memory.execution-follows-memory. Read on
   2026-12-05 from project sphere commit fd5778a8ea37.

## Limitations / next integration
The local prototype has a round-wide set of simple class-path tokens. It is
not an authoritative, versioned capability registry or signed admission lease.
Only load trusted fixture packages: .Package~new can execute package
initialization code. Loading on every probe/object is intentionally simple and
not acceptable for expensive native models; cache validated loaded adapters
under runtime/lease identity. Probe timeout/refusal fails the local job rather
than automatically parking or retrying. A disappearing dependency during user
execution is not a transactional external-effect rollback. MAXOBJ here is the
framework's managed object arena, not all transient interpreter objects, native
memory, Python allocations or GPU memory. Multiple simultaneous jobs and
resource contention, actual Python/Whisper, protected cross-MI Queue Fabric/XTP,
and dependency-qualified spare failover are not established by these tests.
The patch preserves the existing dev2 runner design; it does not import all
later dev3/dev4 fixes or qualify long-method heartbeat, dependency failures
during failover, or field routes.

### Integration contract (Job-to-Node Allocator v0.6)
The authoritative engineering sphere explicitly separates NodeCapabilityStatement
(durable ability/runtime/trust facts) from NodeCapacityObservation (short-lived
free resources and WLU, tied to the same generation and expiry). Its decision
pipeline is mandatory qualification first, scoring of eligible candidates only,
then authoritative admission of the ranked candidate; admission denial permits
trying the next eligible candidate, never softening requirements. The hard
dependency/model/ABI evidence must be digest-bound and rechecked on renewal.
Production should extend that existing requirement/capability evidence, not
turn this prototype's local planner into a second authority. Sources:
job-node-allocator.capability-capacity, .decision-pipeline, .continuation-rules
(Job-to-Node Allocator engineering sphere v0.2, describing allocator v0.6).

### Compatibility observation
Unmodified dev2 jobs/life.rex, 10,100 objects, five rounds: original local
reference and patched single-runner digest 423458351; peak 10,100 against
MAXOBJ=10,100. Arena and stale-epoch checks passed as well. The full original
large multi-runner/fault suite is not part of this focused qualification;
no full regression claim. Evidence: evidence/compatibility-single/.
