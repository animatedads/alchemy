# Storage Fabric boundary integration

Recommended Storage Fabric dev23 wiring is dependency injection, not monkey patching.

```rexx
identity = ... /* Instrumentation identity */
events = .StorageFabricMeshEvents~new(identity)
hooks = .StorageInstrumentationHooks~new(events)

/* transfer construction */
t = hooks~newTransfer(id, ref, sourceLocation, targetProvider, targetLocator, size)

/* repair authority */
hooks~repairRequired(repairId, reason)
... verify/admit replacement replica through Storage Fabric ...
hooks~repairSatisfied(repairId)

/* provider observation */
providerObserver = .StorageProviderStateObserver~new(events)
providerObserver~observe(providerId, providerKind, currentState)
```

Instrumentation calls belong after the authoritative transition they describe. In particular:

- `repairSatisfied` follows verified replica admission and policy reassessment.
- `authorityCheckpoint` follows durable checkpoint commit.
- `authorityRecovered` follows successful authority reconstruction.
- Git store completion follows remote-ref confirmation plus object verification.
- transfer completion follows Storage `COMMITTED`, not merely `VERIFIED`.

The adapter must remain optional: absence or failure of instrumentation must not corrupt Storage state or invent a failed Storage operation. A production integration may isolate emitter exceptions at the call site if the configured Mesh sink can throw.


## Durable repair integration

Use `StorageRepairQueueBinding` with the existing authoritative `ObjectQueueManager`; do not create a second manager over the same store. Queue Fabric owns CLAIM/ACK/NACK and crash recovery. Invoke `StorageRepairExecutionBoundary~execute()` after CLAIM and ACK only after it returns success.


## dev6 policy and correlation boundary

`StorageReplicaRepairReconciler` accepts an optional explicit estate fallback
requirement. If neither an object policy nor that injected fallback exists, the
object is counted as `policyMissing` and no repair target is invented. A repair
payload lacking its requirement fails with `REPLICA_REQUIREMENT_MISSING`.

Instrumentation Mesh dev8 correlation is source evidence. Callers may propagate
producer-supplied correlation, causation and bounded semantic context through a
service-owned dev8 facade, but this Storage adapter must not infer correlation
from timestamps, hosts, StorageRef similarity, provider identity or payload
content. Correlation never grants Storage mutation or replica-admission authority.


## Queue Fabric dev6 worker binding (dev7)

Use `StorageRepairQueueWorker` with the same existing `ObjectQueueManager`
passed to `StorageRepairQueueBinding`. The worker principal needs the Queue
Fabric GET capability used by claim/ack/nack. Do not create a second queue manager
or copy claim tokens into Storage state.

One call to `processOne` processes at most one claimed package. A Queue Fabric
`QUEUE_EMPTY` remains a queue result rather than being reclassified as Storage
success. A successful Storage repair is not complete from the queue's viewpoint
until the exact claimed package is ACKed.


## Repair destination planning (dev8)

Construct a `StorageRepairDestinationPlanner` with:
- a source resolver exposing `resolve(object,payload)`;
- one or more destination adapters;
- optional Storage instrumentation events.

A successful source result must expose `ok=.true`, `verified=.true`, a local
`path`, and non-empty `verificationRef`. The resolver owns materialisation
only. It must not admit a durable location.

For Git-backed repair:

```
gitDestination = .StorageGitRepairDestination~new(gitProvider, measuredPreference)
destinations = .array~of(gitDestination)
planner = .StorageRepairDestinationPlanner~new(sourceResolver,destinations,events)
boundary = .StorageRepairExecutionBoundary~new(storageManager,planner,events)
```

The Git preference is an optimisation tiebreaker only. A fast Azure Store-to-Git
path may rank highly when observed evidence supports it, but provider/vendor name
is never itself a performance score.

The MU/MI networking boundary is the source resolver. It may use authenticated
Storage XTP named services to materialise the exact StorageRef, but the planner
contains no IP address, port, carrier or route selection.


## StoragePeer materialisation resolver (dev9)

The existing Storage core provides `StoragePeerClient` and
`StoragePeerMaterialiser`. Dev9 adapts those directly:

```
selector = .StorageRepairPeerSelector~new(allowedPeerNodeIds)
allocator = .StorageRepairStagingPathAllocator~new(precreatedStagingRoot)
resolver = .StoragePeerRepairSourceResolver~new(peerClient, peerMaterialiser, selector, allocator)
planner = .StorageRepairDestinationPlanner~new(resolver, destinations, events)
```

The staging directory must already exist and be governed by deployment policy.
The adapter does not create directories, discover peers from arbitrary telemetry,
or turn the staged copy into a durable replica.

If `source_peer` is carried in repair metadata, it is a bounded selection hint:
the peer must be allowlisted and represented by an AVAILABLE+VERIFIED Storage
location for the object. Otherwise the selector chooses the first allowed peer
represented by such a location.

The peer transport itself remains injected behind `StoragePeerClient`. A named
Storage XTP service may implement that transport, but this resolver has no
carrier/IP/port knowledge.

## Zoning candidate, 2026-12-07

This branch now requires the sibling unversioned Storage Fabric candidate's
StorageZoning.cls and zone-aware StorageReplicaPolicy. The historical dev23
source pin is not sufficient for the zoning path; do not promote it by label.
Pass the same current committed StorageZoneBook into the planner, execution
boundary, peer resolver, reconciliation and instrumentation. Stage/route
configuration must be authoritative and complete. See
packages/oorexx_storage_fabric/DATA_ZONING.md. This is an isolated development
candidate, not a qualified live rollout.

Planner constructor adds zonesArg and stageRouteArg; Git destinations require
a routeArg; peer-source resolver adds routesArg and zonesArg; repair execution
adds zonesArg. Repair and observation must fail closed on absence of residency
authority. Supply a current book at restart instead of trusting queued metadata.
