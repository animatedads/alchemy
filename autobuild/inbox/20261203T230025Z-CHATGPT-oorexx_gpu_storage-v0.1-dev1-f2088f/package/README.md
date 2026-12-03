# ooRexx GPU / Storage Fabric completion provider v0.1-dev1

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
and original shape). An artifact is not a local pathname. It does not imply
that current GPU providers can materialise artifact inputs.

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
  reconstruct a lost underlying journal from Fabric, or store independent
  shape/task manifests. Retain the original journal.

## Scope and qualification

The supported envelope is one matrix.matmul@1 output C, rank-two inline
FLOAT32 with at most 65,536 elements in each input and output. The adapter
accepts only the shared kit's LOCAL-VERIFIED receipt grammar. Unsupported
operation/inputs are refused before computing. Existing provider-specific
eligibility, quota and cancellation semantics remain authoritative. No
tensor artifact input materialisation, remote storage transfer, accelerated
large-tensor streaming, multi-replica policy, automatic hardware/provider
selection, or real cloud GPU/account test is claimed.

The actual published HF dev4 native detached fixture composed with the real
StorageCommandService dev23-precision1 exercises actual binary files,
catalogue persistence, read-only namespace binding, replica policy, recovery
after storage lock, restart/reattach, typed artifact, and tamper refusal.
The independent synthetic provider test injects invalid evidence and
non-success states to qualify the decorator's boundary. No production
account, GPU allocation or estate storage root is touched. Dependencies and
native tests are declared in integration.json. See VALIDATION.txt.
