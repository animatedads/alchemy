# ooRexx GPU / Storage Fabric pipeline v0.1-dev2

Architecture: Tom Dyer. Coding and qualification: ChatGPT.
Shared GPU provider kit: Claude (Opus 5.5). Storage Fabric: estate component.

## Contract

A native ooRexx composition layer for existing .GpuProvider implementations.
The application continues to use .Gpu, .GpuTask and .GpuJob; no Python workload
or fork of the provider kit, Colab, HF, Intel, or Storage Fabric.

At the composition root, an operator explicitly designates separate, existing,
private authority and retained object directories. They must be canonical real
paths outside disposable worker directories, owned by the single writer, on a
storage service the operator has qualified as SAFE/STABLE. Do not label cloud
VM scratch, a temporary cache, or unknown storage SAFE. All processes writing
the dedicated authority must honor its gpu.commit.lock. Other Storage CLI
writers must not use the same authority root. This is a one-replica adapter,
not an automatic storage placement or multi-node replication service.

    base=.HFGpuProvider~new(.HFGpuConfig~new("/private/hf.conf"))
    store=.GpuFabricOutputAuthority~new("/srv/gpu-authority", -
      "/srv/gpu-retained-objects","ed209c","site-owner","london","SAFE","LIVE")
    .Gpu~configureDefault(.GpuStorageProvider~new(base,store))
    gpu=.Gpu~new
    ins=.directory~new
    ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
    ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
    task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
    job=gpu~submit(task,"my-stable-id")
    job~wait(400,1)
    if job~state=="SUCCEEDED" then do
      say job~result["C"]~payload~toString("L"," ")
      say job~evidence["RECEIPT"]
      stored=store~storedTensor(job)
      say stored~payload~objectId
    end
    ::requires "GpuStorage.cls"
    ::requires "HFGpuProvider.cls"

This is a usage example, not an instruction to dispatch against an account.
The controller/provider configuration and authorization still govern any
compute charge. Fixture mode must be explicit for both objects.

## What is committed

The decorator validates the original provider snapshot using the existing
GpuJob contract and waits for a genuinely successful accelerator result with
its local verified receipt. It reconstructs canonical little-endian FLOAT32
bytes using GpuFloat32 from the shared kit; size and SHA-256 must agree
exactly with that receipt. A different sign of zero or ambiguous decimal
rounding does not pass if its bytes differ.

The designated retained directory receives a content-addressed file via a
verified same-directory stage and rename, never overwriting existing content.
StorageCommandService registers the actual file and binds it read-only to the
dedicated rexx-gpu namespace at /gpu/HEX-COMPOSITION-ID/HEX-REQUEST-ID/C.f32.
The adapter reloads StorageAuthorityStore, verifies the exact binding,
object identity, size, type and known physical location and independently
reads the file SHA-256 again. StorageReplicaPolicy must confirm exactly one
SAFE/STABLE/AVAILABLE/VERIFIED location with the configured node, vendor,
site and failure domain. No stale or other-provider entries are counted.
The public snapshot carries the Fabric receipt, object ID, digest, byte
count, authority identity/revision, namespace binding and the original
compute receipt. The inline result and compute/billing evidence are retained.
Fixture evidence says FIXTURE_BOUND, not production BOUND. The configured
SAFE designation is operator evidence, not a hardware reliability test.

store~storedTensor(job) re-verifies the persisted object and returns a native
GpuTensor with a GpuArtifact payload (content object ID, SHA-256, size, type
and original shape). An artifact is not a local pathname. The optional
new GpuStoragePipelineProvider can materialise these typed inputs as below;
ordinary GpuStorageProvider remains output-only and retains its dev1 identity.

## Typed artifact input pipeline (dev2)

The original output-only constructor and storage binding identity are
unchanged. To enable chained input, create a new separate, existing,
empty private persistent input journal directory, and supply a stable
operator-designated identity for the compute authority (not a token value).
This is a new composition identity and isolated child request namespace.
Use the original dev1 composition for existing dev1 requests; do not
resubmit an old request as new pipeline work.

    router=.GpuPlacement~fromFile("/private/gpu-providers.conf")
    store=.GpuFabricOutputAuthority~new("/srv/gpu-authority", -
      "/srv/gpu-retained-objects","ed209c","site-owner","london","SAFE","LIVE")
    pipeline=.GpuStoragePipelineProvider~new(router,store, -
      "/srv/gpu-input-journal","estate-compute-authority")
    .Gpu~configureDefault(pipeline)
    gpu=.Gpu~new

    /* After the first job has reached SUCCEEDED: */
    stored=store~storedTensor(firstJob)
    inputs=.directory~new
    inputs["A"]=stored
    inputs["B"]=stored
    task=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),20)
    nextJob=gpu~submit(task,"square-result")
    nextJob~wait(400,1)
    ::requires "GpuStorageInputs.cls"

The example assumes the first result is square. All normal .GpuTask rules,
including precision, model, requested VRAM, budget and shape, still apply.
Both artifact inputs and mixed inline/artifact tensors work. The reader
requires a typed GpuTensor (not a bare artifact without shape), canonical
sha256 content ID, exact declared size and canonical little-endian media
type. Actual persisted catalogue metadata and one qualified local replica
at the expected content-addressed path must match the configured node,
vendor, site and failure domain. Hash the exact bytes read into memory;
an existing file or a valid syntactic digest alone is not admission.
NaN/infinity and malformed byte strings refuse. Signed zero and finite
binary32, including subnormals, round-trip exactly.

GpuFabricInputProvider (used inside GpuStoragePipelineProvider) reuses
the published GpuPlacementTaskKey and GpuPlacementJournal primitives.
An atomic per-request claim and guard serialize the original exact task
binding, each verified binary input snapshot and the exact materialised
task. Linux sync -f, atomic rename and readback complete before the one
possible child submit. The mapped child request ID is deterministic from
the composition ID and original ID, not the materialised values. Even
equivalent inline values cannot substitute for an originally artifact-bound
request. Repeating submit goes to status, never another submit. Status
and cancel reconstruct the exact projected task from the retained input
snapshot, not the original replica; loss of that replica after dispatch
does not itself preclude control of the compute job. Evidence identifies
INPUT_COMPUTE_REQUEST, INPUT_COMPUTE_PROVIDER, INPUT_STORAGE_AUTHORITY,
STORAGE_INPUT_COUNT, STORAGE_INPUT_PROOF and original per-input object,
digest and byte count. VERIFIED_RETAINED_SNAPSHOT is historical input
evidence, not a claim the source replica is still available.

A missing/corrupt input or interrupted preparation refuses with no child
dispatch. The exact claim remains (even if the failure was before any
effect); inspect and use a new request ID only when an operator establishes
no possible effect. A lost/corrupt retained snapshot or materialised binding
also refuses; restore only the exact bytes under operator control.
Never steal a hard-crash guard or recreate a lost input journal under the
same logical identity. Keep input journal, placement/compute journal and
retained objects together. Protect raw snapshots and task bindings from
unauthorised readers; they contain the data. No automatic migration,
cleanup, cross-site transfer or power-loss qualification.

The artifact interface removes application-side array extraction, **not**
all scalar processing. Existing providers still take inline FLOAT32 arrays;
the pipeline decodes snapshots to that exact current 65,536-element
envelope before dispatch. Direct binary/remote artifact transport, larger
tensor envelopes and zero-copy GPU upload are future provider-kit work.

## Digest path and measured local performance

GpuFabricDigest dynamically binds the estate CryptoForeignRuntimeTarget
for its PURE exact-byte SHA-256 operation using its published libcrypto
bridge. It checks the abc and NUL known-answer vectors first; uses the
existing estate SHA256 implementation on unavailability, and returns the
actual path with the digest. It does not install a global reference switch.
The hash is of the actual raw byte string, not a pathname checked separately.
All output and input validation still recomputes/compares exact digests.

On the fresh local ooRexx build, decoding 65,536 repeated finite binary32
values took 0.171697 s. SHA-256 of the same 262,144 bytes took 189.838831 s
using the unaccelerated estate implementation and 0.003158 s through
Foreign Runtime/OpenSSL, with identical digest. These are isolated local
microbenchmarks, not total job latency or cloud GPU timing. The fallback
is intentionally correct but can be slow; install the published native
crypto bridge for larger matrices.

## Fail closed / recover

- An unavailable or obviously unwritable designated store refuses before the
  decorator calls the compute provider. The preflight is not a reservation.
- Once the underlying compute succeeds, its GPU/billing release is independent
  of storage. The public job is COMMITTING with no RESULT and no Fabric receipt
  until the actual storage binding verifies. Storage polling only replays
  the content/namespace commit; it does not dispatch computation. Use the
  same exact task/ID and same provider/storage configuration on attach.
- Snapshot sequence = twice child sequence; a verified Fabric commit uses
  twice child sequence plus one. Repeated pending polls use the same sequence;
  the handle retains the first pending classification until a new sequence.
- A prior Fabric request binding is a reason to call status, never submit.
  A lost original compute journal therefore refuses; a damaged existing
  storage authority with no readable checkpoint is UNKNOWN, not empty.
- Existing content and request bindings are never overwritten. Distinct
  job IDs may bind the same content; repeating an existing committed job
  does not register it twice. Tampered bound content raises an integrity
  condition and cannot be returned as a successful new attachment or artifact.
- A hard process death during the serialized authority update retains
  gpu.commit.lock. An operator must reconcile the authority, immutable
  objects and any orphan stage before removing the guard. Never steal it.
- This is persisted/reloaded local Storage Fabric evidence; power-loss
  durability, filesystem/hardware failure tolerance and cross-site replica
  recovery are not established by these tests. StorageAuthorityStore's own
  checkpoint guarantees apply.
- The decorator requires the original provider's exact binding plus local
  receipt/files to reconstruct and verify on a fresh attach. It does not yet
  reconstruct a lost underlying journal from Fabric, or restore an absent child journal. The optional dev2 pipeline retains
  its own original and materialised input task bindings. Retain all journals.

## Scope and qualification

The supported envelope is one matrix.matmul@1 output C, rank-two
FLOAT32 with at most 65,536 elements in each input and output. Only the
opt-in pipeline supports typed artifact input; direct provider transport
remains inline. The adapter
accepts only the shared kit's LOCAL-VERIFIED receipt grammar. Unsupported
operation/inputs are refused before computing. Existing provider-specific
eligibility, quota and cancellation semantics remain authoritative. No remote storage transfer, binary GPU transport, accelerated large-tensor
streaming, multi-replica policy or real cloud GPU/account test is claimed.
Automatic placement is composed from the published placement class.

The actual published HF dev4 native detached fixture composed with the real
StorageCommandService dev23-precision1 exercises actual binary files,
catalogue persistence, read-only namespace binding, replica policy, recovery
after storage lock, restart/reattach, typed artifact, and tamper refusal.
The independent synthetic provider test injects invalid evidence and
non-success states to qualify the decorator's boundary. No production
account, GPU allocation or estate storage root is touched. Dependencies and
native tests are declared in integration.json. See VALIDATION.txt.

Dev2 additionally qualifies actual HF fixture + placement dev2 + real Fabric
chaining, mixed input, exact original task conflict, snapshots, cancellation
after source corruption, no replay on ambiguity, wrong-node/unregistered
replica refusal, binary32 round-trip and resident/fallback digest agreement.
