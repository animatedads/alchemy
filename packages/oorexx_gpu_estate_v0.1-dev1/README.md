# ooRexx GPU Estate dispatch 0.1-dev1

Architecture: Tom Dyer. Implementation: ChatGPT. 7 December 2026.

An accelerator operation, not its caller's Rexx process, is the unit of dispatch.
This package starts the ESTATE tier of the agreed local → estate → verified
included quota → explicitly authorised paid placement policy. It is a **fixture
qualification of the receiver boundary**, not yet an automatic placement
provider or a qualified cross-host accelerator.

## Interface

- `GpuEstateCodec` serialises `GpuTask`, typed tensor/artifact descriptors and
  validated `GpuJob` observations as native Queue Fabric graph values. No Python
  subprocess, arbitrary code transmission, object deserialisation extension or
  executable attachment is used. The receiver reconstructs the public task
  type using its normal validation.
- `GpuEstateBinding~request(owner, requestId, task, requirement)` creates a
  JobPlacementRequest whose job identity is SHA-256 over a length-framed
  owner, request ID and exact GpuPlacementTaskKey. The trusted requirement must
  include the combined operation/precision tag
  `GPU.OP:MATRIX.MATMUL@1/EXACT` (example). This is a fixture vocabulary;
  LIVE advertising must derive it from actually qualified engine/build evidence,
  not device detection or installed source files.
- `GpuEstateBinding~envelope(action, owner, requestId, task, lease)` transports
  SUBMIT, STATUS and CANCEL. Never transmit the entire caller process.
- `GpuEstateReceiver~new(root,node,owner,requirement,allocator,candidate,clock)`
  uses the existing allocator's lease verification, fixed owner/node/requirement,
  trusted clock and local admission candidate. The root is an existing empty
  private durable directory or its exact prior journal. This release explicitly
  rejects LIVE providers.
- `GpuEstateFixtureProvider` is an ordinary `GpuProvider` for a single
  pre-admitted fixture request. It verifies the remote job, provider, owner,
  execution node and placement identities, then presents the original caller
  request ID to `.Gpu`. The supplied exchange owns the dedicated request/reply
  channel; no automatic placement or lease acquisition is implied.
- `GpuEstateFixtureQueueService` demonstrates Queue Fabric request/reply with
  fixed-owner queues. The owner binding is supplied by the composition root,
  never admitted from message data. Sender ACLs and remote queue configuration
  are prerequisites. Stage reply before acknowledging the inbound claim.

## Failure behaviour

The receiver checks the live lease before dispatch and binds owner request ID
to the exact request, task and placement ID in the existing durable placement
journal. It rechecks the lease after local admission. The first claim alone may
submit; duplicate delivery or restart observes status rather than invoking
submit. The receiver never allocates a replacement lease, renews, releases,
or falls through to a cloud provider. A changed task, wrong node/owner, stale
sequence, changed terminal state, or expired lease is rejected. A possible
effect with no verified reply is **DENIED_OR_UNCERTAIN**, never permission to
resubmit elsewhere. The provider's verified result and receipt must still pass
the existing GpuJob validation; success must be uncharged.

## Qualification and limits

The test uses two separate Queue Fabric managers, a real JobNodeAllocator,
the QueueGraphPayloadCodec, durable receiver journal, and a fixture local
GpuProvider. The typed output reaches the caller and is validated by GpuJob. The second
request goes end to end using ordinary `.Gpu~submit` and `GpuJob~refresh`.

No real GPU work, remote socket, cloud quota or billing is claimed. Inline
tensors are capped at 16,384 elements per value and 64 named values; this is
not an adversarial wire-message size limit. Artifact references round-trip in
the codec but the receiver refuses artifact input/output because remote Storage
Fabric staging and verified retrieval are not wired. Nonzero VRAM demand is
refused pending remote VRAM admission. Fixed trusted requirement omits live
WLU charging/reservation. Network allocator and receiver must ultimately share
authoritative ownership/lease checks; this fixture uses one allocator instance.

Next: authenticated cross-host Queue Fabric composition, qualification-backed
NodeCapabilityStatement publication and trusted-clock lease lifecycle, Storage
Fabric staging/result custody, general client GpuProvider with durable routing and
uncertainty handling, then ESTATE tier integration (between LOCAL and INCLUDED).
Only after a workstation canary should LIVE advertising be enabled.
