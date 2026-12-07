# SPEAR SLAM — estate integration, v0.1-dev3

Private. Architecture: Tom Dyer. Implementation: ChatGPT.
Historical dev3 integration status (retained unchanged in dev4): executable local acoustic prototype; optional estate GPU class adapter
tested with explicit CPU-only FP32 fixture and actual estate Maths reference. No live accelerator allocation,
real speech, production queue dispatch, or cross-zone transfer was attempted.

## Division of responsibility

| Work | Execution |
|---|---|
| Approved audio retrieval and decoding/resampling | Estate Storage Fabric and media library at composition root; local signed 16-bit mono 16 kHz PCM only in this prototype |
| Feature calculation (13 MFCC, 25 ms window, 10 ms hop) | In-process native Rexx library, bounded segment |
| Per-speaker and pooled sufficient statistics | CPU Welford/merge; no GPU launch for small reductions |
| Batched diagonal Gaussian emission calculation | Optional estate GpuTensor/GpuTask/GpuJob, matrix.matmul@1 |
| Duration-aware word decode, routing, WER and job policy | Rexx; no new scheduler or accelerator provider |
| Large orchestration and artifact retention | Existing estate Queue Fabric, Job-to-Node, Storage Fabric, security/access authorities (binding still required) |

The current GPU contract is the existing `packages/oorexx_gpu_v0.1-dev3/src/Gpu.cls`
from Alchemy, Git blob `159c733aa50bf09caa998348596b74415b67ceeb`
(catalogue commit `5387b23b77f1`). The dependency is not copied into this
archive. It must be on REXX_PATH. The optional adapter requires exactly the
public classes in that source. No Python bridge, fake GPU success, or
implicit provider is present in production classes.

## GPU maths

Each phone has 13 means and diagonal, floored variances. Define an origin
o as the mean of all selected phone means. Each frame row A has 27 terms:
the 13 squared centered features, the 13 centered features, and 1.
Each phone column B has 13 inverse variances, 13 linear coefficients
-2(mu-o)/variance, and twice its CPU NLL at o. Then C=A*B; C/2 is the
same Gaussian negative log likelihood as the reference kernel, up to
floating-point rounding. Phone and frame order are explicit. The default
device constraint is ANY_GPU. EXACT uses the existing task precision policy
with FLOAT32 tensors; it does not promise real-number arithmetic.

Bounded batches obey 65,536 elements per input/output tensor, K=27 (<=32).
Split batches can be submitted independently only by the authorized
composition root. No auto retry, implicit fallback, provider selection, billing, or
parallel job launch happens implicitly. Batch construction computes no GPU
work; dispatch only through an explicitly injected .Gpu (one provider).
The output must be a committed FLOAT32 C of the expected shape. Mixed,
incomplete, reordered batch plans and duplicate IDs are refused. Inline
result tensors are supported in dev3; artifact outputs deliberately fail
closed until the authorized Storage Fabric materialization boundary exists.

Example (synthetic fixture only; actual production dispatch is refused):
```rexx
adapter=.SpearGpuEmission~new
batches=adapter~prepare(frames,model,model~phones,5,'ANY')
/* composition root must first persist task identity and stable request IDs
   in the admitted work journal. gpu is an explicitly injected FIXTURE .Gpu. */
/* each admitted batch, exactly once: */
j=batches[1]~submit(gpu,stableRequestId)
/* on ambiguous outcome attach the original task/ID, not resubmit: */
/* j=batches[1]~attach(gpu,stableRequestId) */
j~wait(10)
/* only after ALL batches have a committed result: */
costs=adapter~collect(batches,frames~items)
out=.SpearWordDecoder~new~decode(frames,model,lexicon,costs)
::requires 'lib/gpu_emission.cls'
```

This is a kernel adapter, not a durable queue worker. The caller must persist
the full task identity, provider/zone identity, authorized input/output
StorageRefs, split/version provenance, request IDs, and result receipts.
Do not generate a new ID after an ambiguous submit. A submitted batch
cannot be submitted again on the same in-process object. Attach with the
same provider and task; the provider verifies task identity across restart.
The example does not authorize real deployment or transfers.

## Actual estate CPU-reference test

dev3 recognises CPU_REFERENCE under the core GPU classes. The test
`tests/estate_cpu_test.rex` uses the actual unmodified dev3
GpuCpuReferenceProvider, GpuCpuReferenceCandidate, GpuPlacement and
Maths v0.21 PURE with digest-checked output and persistent placement
journals. It executes only a tiny bounded selected-expert task: 8 frames
by 27 coefficients by 3 phones. This is independent of the C++ FP32
numerical fixture. It has zero GPU and charged seconds, actual CPU wall
time, same receipt on durable attach, and refuses ANY_GPU. See pinned
dependencies and evidence/estate_cpu.txt. Pure reference and FP32 rounding
order can differ; no bitwise live hardware guarantee.

## Production composition gate

Live submit and attach in this prototype now explicitly refuse a provider
whose capability EXECUTION_MODE is not FIXTURE. The trusted local
composition must still bind only synthetic, nonpersonal inputs.
The gate is deliberately NOT a home-grown production permissions system.
Do not remove it until the actual shared authoritative estate admission
has been integrated and qualified for the exact tensors and outputs.

Memory Fabric candidate7 zoning (sphere arch.memory-fabric.zoning,
2026-12-07) uses the shared Security Manager-owned StorageZoneBook,
with policies on digested immutable Storage/Memory object identity.
Derive the intersection of every input policy using StorageZonePolicy~derive;
unknown, empty, stale, revoked and mismatched lineage deny. GB and EU are
distinct, GLOBAL explicit only with known endpoints. Check actual data
and reverse control routes, endpoint incarnation, workgroup, task profile
and policy digest/revision; recheck selected socket before transfer and
commit. Storage owns backing, Memory residency, Job-to-Node placement,
and RTO recovery. Derived acoustic models, tensors, caches, journal
bindings and results retain the same restrictions; no sandbox or cloud
dispatch merely because a GPU account is available. No live zonal route
is established in this prototype.


1. Learner handover: stable speaker IDs with attribution and confidence,
   independently confirmed labels, interval, recording group, exact source
   and derived audio hashes, verified transcripts, phone alignments,
   and independently approved use rights. No real data in this increment.
2. Use a versioned approved StorageRef to materialize original media in
   its permitted workspace, then estate media classes to produce signed,
   mono 16 kHz audio. Record derived bytes and time mapping. The current
   local manifest paths are a fixture/prototype interface, not StorageRefs.
3. Queue Fabric owns UOW dispatch and WLU admission before claiming work;
   Job-to-Node owns eligibility, ranking and leases. Hard access,
   sovereignty/security, hardware and package requirements precede
   locality. Storage publishes locality/workspace/transfer evidence;
   do not bypass the named authorities or build a new placement service.
4. Bind the existing GPU provider only after admission; prefer eligible
   local or included capacity according to the estate placement policy,
   not a paid or remote fallback. No existing cross-zone route is assumed.
   Features, model weights and tensors are voice-derived data; do not
   move them out of their approved zone. Use GpuStoragePipelineProvider/
   GpuFabricOutputAuthority for retained output only when properly wired.
5. Record actual execution mode, device, precision, elapsed/charged GPU
   seconds, receipt, and failure/recovery status. Reject FIXTURE evidence
   for any live claim. Compare FLOAT32 scores and transcript equality
   against the native CPU reference across actual approved development
   data; profile end-to-end transfer, packing, queue and decode cost.
6. Freeze acoustic models, lexicon, routing, thresholds and decoder
   before sealed test access. Do not tune using sealed test labels.

## Qualification boundaries

The fixture deliberately computes FP32 with ordinary CPU arithmetic and
no fused multiply-add. It is a contract/numerical regression and does not
represent any specific GPU's reduction/FMA ordering, throughput, quota or
actual provider behaviour. A successful fixture job is marked FIXTURE in
its evidence. On the small synthetic cases, a launch would likely be
wasteful. Keep the native CPU baseline and use GPU where a measured batch
crossover justifies it (many models, phones, or long batches). Live queue/fabric/media bindings, true speaker-dependent ASR,
open vocabulary/language model, real corpus learning and benchmarking
remain outstanding. No claim that an expert beats the pooled recognizer.
