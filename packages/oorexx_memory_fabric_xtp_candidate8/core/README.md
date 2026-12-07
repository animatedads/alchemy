# ooRexx Memory Fabric v0.1-dev10

This is the first service-layer cut from the earlier in-process clustered-memory proofs.

## Contracts

- `memory.fabric/0.1`
- `registered.job.economic/0.1`

## What this cut adds

`MemoryFabricRegistry` gives an MU a stable discovery binding for a logical Memory Fabric service. The current provider can be:

- the MU itself (`kind=MU`), or
- an MI hosted on that MU (`kind=MI`).

An MI provider is intentionally compatible with being managed/reconstructed by RTO/RTO2. The stable Memory Fabric identity is separate from provider identity and endpoint.

Providers expose capacity, committed bytes, locality facts, provider state (`ACTIVE`, `SPARE`, `DRAINING`, `OFFLINE`), allocation state and fencing generations. SPARE remains on-mesh and discoverable but is not chosen for ordinary allocations unless explicitly allowed.

Blocks carry provider identity, generation and provider owner epoch. Advancing a provider membership epoch fences blocks published by an older incarnation.

## Execution locality

The fabric does not implement transparent remote pointers. It preserves the earlier rule: resolve the block owner and move/dispatch execution toward resident memory. Job-to-Node remains the placement/admission authority.

The recovered prototype `cluster_big_memory_v0.1.cls` is included unchanged under `upstream/` as evidence of the earlier executable semantics: stable logical indexes, physical offsets, generation fencing, spare-extent reuse, directed reads, local parallel method execution and explicit materialisation.

## Registered Job economic hold

`RegisteredJobEconomicHold.cls` is deterministic scheduling-policy support, not an LLM polling loop and not a second queue authority. It accepts already-observed commissioning offers and optional ML price-forecast evidence and returns one of:

- `RUN_EXISTING`
- `RUN_COMMISSIONED`
- `ECONOMIC_HOLD`
- `DEADLINE_RUN`
- `NO_ELIGIBLE_OPTION`

Existing idle capacity is preferred when it satisfies hard minima, even when it has less memory headroom or lower speed. A price forecast may recommend holding a Registered Job until the target is expected, but `latestStart` overrides that hold.

## Management / Intentions

`FabricManagementIntegration` exposes ordinary state objects suitable for dynamic Intention discovery and management presentation. This package deliberately does not modify Coding Intentions or hard-code cloud SKUs. A commissioning service can turn a semantic requirement such as “64 GiB for one hour, same site preferred, Spot allowed” into provider offers.

## Environment qualification

Run:

```sh
tests/environment_test.sh
```

Set `REXX_BIN` if ooRexx is installed under another executable name.

The script exercises the real ooRexx runtime, MU-provider discovery, MI-provider discovery, ACTIVE/SPARE selection, owner-epoch fencing, idle-capacity preference, economic hold, target-price start and latest-start override.


## v0.1-dev2 — execution follows memory and storage

The placement model is now deliberately LPAR-like in one architectural respect: a Registered Job is placed into a resource context formed around suitable memory and storage rather than treating those resources as afterthoughts attached to an already-selected compute node.

`MemoryFabricCapacityPlanner` can satisfy one logical request from multiple providers while retaining every provider boundary. A 64 GiB requirement can therefore be planned as two 32 GiB same-site providers. The result is a segmented logical capacity plan, not transparent cache-coherent remote pointers.

`registered.job.execution-context/0.1` combines:

- Job-to-Node hard eligibility supplied as an authoritative input;
- ordered Registered Job execution profiles;
- Memory Fabric capacity/locality plans;
- Storage Fabric locality/workspace/durability evidence;
- existing idle-node capacity;
- commissioning offers;
- deterministic economic hold / latest-start policy.

It returns an advisory action: `RUN_EXISTING`, `COMMISSION`, `ECONOMIC_HOLD`, or `NO_CONTEXT`. It never issues a Job-to-Node lease itself.

This creates the desired flow:

```
Registered Job
  -> discover memory + storage topology
  -> test existing execution contexts
  -> use a declared degraded profile during idle capacity when acceptable
  -> otherwise evaluate commissioning
  -> optionally remain on economic hold
  -> Job-to-Node authoritatively leases the chosen execution node
```

The Storage Fabric side already treats locality as evidence rather than placement authority and supports node-scoped workspace planning; this package follows that boundary rather than duplicating Storage Fabric allocation.


## v0.1-dev3 — collection epoch snapshots

The earlier object-memory proof is now promoted into `src/MemoryFabricObjectMemory.cls`. Parallel scans, locality-preserving method execution and explicit materialisation no longer rely on an undocumented quiescent collection.

Every successful placement or pull advances a monotonic collection epoch. `BigMemory~snapshot` captures the live membership and exact address generations at one epoch. Snapshot operations use that immutable membership even when later mutations pull objects or reuse their physical extents. The live address resolver still rejects the old generation.

The snapshot contract deliberately freezes **membership and address identity**, not arbitrary mutable fields inside resident application objects. Deep application-state immutability remains the responsibility of the object/domain contract.

The default operations (`containsParallel`, `parallelMessage`, `materializeAll`) take a fresh snapshot at entry. Explicit `containsParallelAt`, `parallelMessageAt`, and `materializeAllAt` let a caller reuse one captured epoch across related reads.

This is a Memory Fabric semantic contract. It does not define transport, packetisation, carrier selection, compression or XTP behaviour.


## v0.1-dev4 — native MU memory-block bag

`memory.fabric.block/0.1` adds a second kind of fabric bag for the RexxOS/MI-on-MU topology. The memory container is owned on the MU and exposed to an MI as page-aligned large blocks. Memory Fabric retains block allocation, identity, generation, owner-epoch and recovery semantics; the native connector owns only the byte mapping/copy fast path.

The supplied Linux native backend maps the external container with `MAP_SHARED`, requests transparent huge-page treatment with `MADV_HUGEPAGE`, and provides bounded native read/write/copy/zero/flush primitives. Blocks are aligned to a configurable large-page size (2 MiB by default), released extents are reused, and generation fencing rejects stale handles after reuse.

The production QEMU path is deliberately an implementation below this ABI: a shared-memory/DMA-capable QEMU device may map the same MU container into the MI and perform page/block movement without changing `MemoryBlockBag`. The generic connector does not falsely label host `memcpy()` as DMA.

This gives Memory Fabric an alternative bag alongside object-resident/provider memory: large block storage whose natural unit is a mapped page extent rather than a Rexx object.


## v0.1-dev7 — provider lifecycle and MI attachment fencing

Provider lifecycle is now an executable Memory Fabric contract rather than descriptive state. `transitionProvider` generation-controls ACTIVE/SPARE/DRAINING/OFFLINE transitions. DRAINING closes ordinary allocation while retaining access to already-owned blocks; OFFLINE removes the provider from resolution. `reincarnateProvider` advances the membership epoch, which fences blocks from the previous provider incarnation.

`lifecycleObligations` projects the required action for resident blocks by recovery class: VOLATILE drops, RECONSTRUCTABLE rebuilds from its reference, REPLICATED verifies/promotes a replica, and CHECKPOINTED restores from its checkpoint. It does not perform Storage Fabric operations itself.

The MU memory-block bag now has the same lifecycle boundary and explicit MI attachments. An attachment binds `(bagId, MU, MI, bag owner epoch, MI epoch)`. DRAINING preserves existing attachments/blocks but refuses new allocations; OFFLINE denies attachment validation; advancing the bag owner epoch invalidates old block handles and every old MI attachment. An MI must attach again to the new bag incarnation.

This deliberately separates control from payload movement. Memory Fabric defines bag/attachment identity and authority. The MI↔MU control path may be carried by XTP in the system architecture, while large block payload movement remains the QEMU/shared-memory/DMA path below `memory.fabric.block/0.1`. No XTP packet or socket semantics are introduced here.


## dev7 — telemetry and Instrumentation Mesh

Memory Fabric now exposes `memory.fabric.telemetry/0.1` as a read-only,
authoritative observation surface. It reports provider capacity/lifecycle, MU
large-block bag capacity/attachment state, and RexxOS paging residency, dirty,
pinned and swap/eviction totals. The core telemetry class has no dependency on
Instrumentation Mesh. `MemoryFabricInstrumentationAdapter.cls` is an optional
projection for `instrumentation.mesh/0.1` (qualified against Library baseline
v0.1-dev3), preserving the authority rule: Memory Fabric owns facts and
Instrumentation owns publication/history/query semantics. Payload pages remain
on the native QEMU/shared-memory/DMA path and are never exported as telemetry.


## dev8: sparse arbitrary-ordinal read windows

`memory.fabric.sparse-array/0.1` makes logical distance independent of physical residency. Multiple read cursors over one Memory-Fabric-backed logical object retain independent resident islands, each with its own event horizon. Overlapping or adjacent cursor windows coalesce; gaps remain reference-only metadata and are never materialised merely because two readers are far apart. Logical ordinals use exact canonical decimal arithmetic rather than ooRexx Array indexes or floating-point conversion.


## dev9: live AT horizon behaviour projection

`memory.fabric.horizon/0.1` installs paging awareness onto an already-live Memory Fabric sparse-array object using ooRexx instance `setMethod()`. The object is not replaced and its class identity is unchanged; only that instance receives a horizon-aware `AT` method. `disarmHorizonProjection()` removes the instance method and restores the baseline class implementation.

The projected `AT` keeps the normal read path first, then checks whether the accessed ordinal lies inside the event horizon of a selected resident cursor window. A read such as `A~at(20)` remains observation-free. For a `[1..200000]` window with horizon distance `20`, `A~at(199980)` performs the read and transitions the next-window demand to `TRIGGERED`. Subsequent reads in the same horizon reuse the same demand; another reader selecting the same next range joins it rather than creating duplicate movement. A distant reader on the same logical object creates an independent demand for its own resident island.

The demand is metadata/control only: object/epoch, direction, requested logical range, first access and participating cursor/task/reader identities. Page/block payload remains on the native QEMU/shared-memory/DMA path. Satisfying a demand and extending the cursor window rearms horizon detection for the newly selected block.

## dev10: adaptive horizons and crunch-sparse backing

`memory.fabric.adaptive-horizon/0.1` lets a selected cursor move its event horizon from observed consumption rate and acquisition latency. The current deterministic policy is `ceil(items_per_second * latency_seconds * safety_factor)`, bounded by declared minimum/maximum distances. The policy only moves the trigger point: Memory Fabric still owns movement demand/satisfaction and Instrumentation Mesh remains observation/history authority. Ordinary `AT` calls below the calculated threshold remain silent.

`memory.fabric.sparse-backing/0.1` separates logical sparsity from physical backing sparsity. Backing extents may be DATA, HOLE, ZERO, REFERENCE, RECONSTRUCTABLE or SHARED. `crunch()` copy-publishes a new extent-map generation, removes explicit HOLE descriptors and coalesces compatible metadata-only extents without changing logical ordinals. Existing snapshots retain the prior generation. DATA/SHARED extents are not guessed to be physically contiguous.

`transferPlan()` returns metadata vectors such as DMA_DATA, SYNTH_ZERO and RESOLVE_REFERENCE, so a logically contiguous request need not become one physical transfer. Qualification includes a logical object extending beyond 10^80 whose backing store contains only six 2 MiB DATA extents; physical backing remains 12 MiB and the astronomical gap remains a hole after crunch.
