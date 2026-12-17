# ooRexx GPU placement v0.1-dev5

Architecture: Tom Dyer. Original placement dev1 and gpu_jobs integration: Claude (Opus 5.5).
Hardened placement dev2 coding and qualification: ChatGPT.
Underlying Intel/Colab providers and provider kit: Claude (Opus 5.5).
Hugging Face provider and Storage Fabric adapter: ChatGPT.
Python bridge: Josep Maria Blasco, upstream; no new Python jobs or scripts here.

## Compose once; applications remain native ooRexx

An operator explicitly binds a private, existing and persistent placement
root and one or more known provider instances. The application submits
a .GpuTask through .Gpu exactly as before. A task's accelerator model,
minimum VRAM, operation and precision remain requirements, not hints.
The placement class never changes them to make an accelerator fit.

Example composition (illustrative; does not authorize an allocation):

    local=.IntelAcceleratorProvider~new(.IntelAccelConfig~new("/private/intel.conf"))
    hf=.HFGpuProvider~new(.HFGpuConfig~new("/private/hf.conf"))
    localRoute=.GpuIntelLocalCandidate~new(local,"intel","my-workstation",.true)
    hfRoute=.GpuHFIncludedCandidate~new(hf,"hf","my-exclusive-hf-account")
    router=.GpuPlacement~new("/srv/gpu-placement","estate-gpu","LIVE", -
      .array~of(localRoute,hfRoute))
    .Gpu~configureDefault(router)
    gpu=.Gpu~new
    ins=.directory~new
    ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
    ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
    task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20)
    say router~plan(task)["TRACE"]
    job=gpu~submit(task,"my-stable-request-id")
    job~wait(400,1)
    if job~state=="SUCCEEDED" then say job~result["C"]~payload~toString("L"," ")
    ::requires "GpuPlacementIntel.cls"
    ::requires "GpuPlacementHuggingFace.cls"

The fourth local-candidate argument is explicit authorization for unmetered
*local* accelerator use when a daily limit is not known; default false.
No automatic installation, discovery of accounts, token acquisition or
paid dispatch is performed. Use appropriate provider configs and do not
include a provider whose authority has not been granted.

For durable outputs, construct the published .GpuStorageProvider over
router and .GpuFabricOutputAuthority at the composition root instead of
configuring the router directly. See oorexx_gpu_storage v0.1-dev1; retain
the routing and underlying provider journals as well as Fabric objects.

    .Gpu~configureDefault(.GpuStorageProvider~new(router,store))

## Existing gpu_jobs integration and intentional upgrade boundary

The dev1 public class and fromFile entry point are retained, with providers,
stateDir, PLACED_ON and PLACEMENT_ATTEMPT compatibility for gpu_jobs.
Dev2 changes policy: only one actual child dispatch, no paid tier, and no
unproven included Colab admission. File configuration adds explicit owner
identity, root and placement ID:

    state_dir /srv/gpu-placement-dev2
    placement_id estate-gpu
    local intel /private/intel.conf my-workstation unmetered
    included huggingface /private/hf.conf my-exclusive-hf-account
    included colab /private/colab.conf my-colab-account

unmetered is optional (local only). Each provider config path is absolute
and space-free. This syntax retains the original auto CLI integration
without altering its code; a legacy providers file without these additional
authority fields refuses. Use the original dev1 configuration and code to
inspect outstanding dev1 jobs. Dev2 requires a new, empty dedicated root
and refuses any pre-existing non-dev2 root including dev1 request logs.
Do not resubmit previously used IDs into a new placement authority.
No automatic journal migration. The programmatic constructor now expects
the explicit (root,id,executionMode,candidateArray) signature, not
dev1's (stateDir,entries) array pairs.

## Selection (read-only plan; admission at submit)

- LOCAL first, then INCLUDED; ties are explicit array order inside a tier.
  No hidden tie-breaking, live CPU fallback, precision reduction or paid tier.
- Intel calls the actual native provider's choose(task), checking exact task
  eligibility and precision, then requires zero charged seconds, known
  sufficient local available seconds or explicit unmetered-local policy.
  The local daily limit remains a quota observation, not an enforced
  cross-process reservation by Intel. Keep the router the sole dispatcher
  if the local limit matters. The provider reselects its eligible engine
  at actual submission and independently verifies observed acceleration.
- HF validates its real supported operation envelope, observes its verified
  HF_ZERO_GPU_QUOTA_API source in LIVE (FIXTURE only in fixture mode),
  requires STATUS=OK, zero paid-overage and reserved seconds, sufficient
  included seconds with the actual 2x xlarge rule; the existing HF provider
  rechecks inside its exclusive account reservation. Configure the same
  exclusive account/state authority everywhere; do not bypass it.
- Colab candidate explicitly refuses automatic dispatch
  (COLAB_INCLUDED_QUOTA_UNPROVEN). Its current CU balance and locally
  configured seconds limit are not proof of included GPU entitlement.
  Existing explicit Colab provider operation remains available unchanged.
- plan(task) returns disposition, route, child ID, tier, admission code,
  trace and observation time. It does not claim a request or book capacity.
  An unavailable or invalid observation means ineligible. An eligible plan
  is not a promise the provider will accept a later submission.
- quotaFor(routeKey) observes the named provider; aggregate quota returns
  UNKNOWN. Quotas are not fungible; they must not be summed as available
  estate capacity.

## Persistent routing and failure boundary

The owner creates one private, canonical real root on a retained local
POSIX filesystem with the estate Atomic File v0.1-dev1 native provider installed. Do not
use symlinked/shared/untrusted roots or temporary worker storage. All
writers must obey the same guards. This is not a multi-node lock service.
Preserve one root and one stable placement ID across process restarts.
Never recreate a lost root and reuse prior IDs; recovery requires the
actual route and child journals. Do not archive raw task bindings where
unauthorised readers can obtain inputs.

The request directory is claimed by atomic mkdir. Task binding uses
length-framed exact native field strings, sorted named inputs and params,
including tensor shape and typed inline values or artifact identity.
Each request has one immutable route or rejection: provider ID, stable
route key, tier, admission trace, observation time and authority fingerprint.
The fingerprint binds the explicit node/account identity, provider ID,
mode, persistent state directory and relevant provider authority fields.
Do not repoint the same identity/state to a different machine or account.
It is not an authentication signature and depends on honest owner config.

Writes use AtomicFile FULL (file fsync, rename, parent fsync) and exact readback.
New claims persist a sibling marker in the requests parent before any child dispatch; a marker without its directory is never a fresh claim.
A new request obtains the dispatch guard and persists its exact task and
route before calling the one child. Repeated submit uses status, never
submit, after the original claim. No alternative dispatch after a selected
child refuses, raises or disappears. An existing claim without route is
UNCERTAIN. A later provider may not rescue a refused original ID; a new
request is an explicit separate operator decision.

Per-request control guards serialize operations. Hard death retains the
guard(s); do not remove without checking the original route/task, child
journal and any possible external effect. Previously claimed IDs cannot
be replayed. Changing account/node/config binding with a pending job yields
UNCERTAIN. A terminal success cannot be reconstructed if the child receipt
is no longer independently verifiable. Monotonic child sequence and state
are checked against the recorded observation. Projected sequence advances
per persisted observation. Child device/precision/time/charge/receipt
evidence is retained; placement metadata adds route, tier, child and trace.
A malformed journal fails closed. Owner modification/deletion, power-loss
and shared filesystem semantics are not qualified; retain and protect roots.
The layer serializes new admissions for its own root, not unrelated direct
provider calls or other router roots.

## Scope

Native classes only. Uses current exact shared accelerator contract;
fixture mode explicit, mixed mode forbidden. Matrix providers' existing
limits apply. No artifact input materialization, paid fallback, Colab
included-quota proof, cross-site routing authority or multi-node dispatch
service. Live Intel and Colab execution have been demonstrated independently
by Claude on CODEX-PC; these placement tests are not additional hardware
evidence. No live HF account or allocation was accessed for qualification.
See VALIDATION.txt and integration.json.

## dev3 — explicit CPU reference for accelerator-free tests

A test composition can supply an additional last-tier candidate. The production
LIVE router never selects it. Existing application tasks remain native ooRexx.

```rexx
/* Use distinct, private existing state roots. */
cpu = .GpuCpuReferenceProvider~new("/private/fixture-cpu")
fallback = .GpuCpuReferenceCandidate~new(cpu,"cpu","sandbox-cpu")
router = .GpuPlacement~new("/private/fixture-router","test","FIXTURE",.array~of(fallback))
gpu = .Gpu~new(router,.true)
::requires "GpuCpuReference.cls"
```

When fixture accelerator candidates are configured, put them in the candidate
array too. Their LOCAL and INCLUDED tiers take priority irrespective of array
order. Refused or ineligible routes are skipped at planning; an ambiguous
dispatch never permits a second execution.

The backend calls Alchemy Maths v0.21's pure ooRexx matrix provider directly.
Supports bounded inline FLOAT32 matrix.matmul@1, model ANY, EXACT, zero minimum
VRAM; default bound 4096 scalar products. Dot products use high precision then
round to FLOAT32; this is a numerical reference, not a guarantee of bitwise
agreement with every accelerator reduction order. GPU-only tasks, reduced
precision, artifacts and unsupported operations are rejected. CPU wall time is
reported independently; GPU_SECONDS and CHARGED_SECONDS remain zero. Never
submit protected inputs to a sandbox without an authorised data route.
No Python, network, cloud credits or GPU hardware are needed for this test.

## dev4 — native journal publication

Uses the existing `oorexx_atomic_file_v0.1-dev1` package and its `rxatomicnative` provider. Build/install the provider outside the MI and expose its library and Rexx class directories to the process. The host test wrapper compiles that exact estate source in an isolated temporary directory. No shell command is executed by the journal publication path. A publication without complete FULL evidence is refused; no fallback. Request directories retain their existing schema. Stop all earlier-version writers before adopting dev4 on an existing root; do not downgrade a root after dev4 claims. Existing directories still reconcile status only. Keep private roots and do not remove claim markers. Local directory guards are not a distributed ownership fence. No full power-loss or emulator qualification is claimed. Other providers may still require host-specific operations. Actual native publisher fixture passed 8 checks on r13938; inherited integration tests and claim regression remain Autobuild gates.

## dev5 — GPU requirements through Job-to-Node

`GpuJobNodeAdapter~request` converts a `.GpuTask` into a native
`JobPlacementRequest`. It carries the task's exact operation, precision,
model and minimum dedicated VRAM as reserved `GPU.TASK.*` policy tags; the
node requirement gains the hard `GPU_ACCELERATOR` ability while retaining
caller-supplied legal, jurisdiction, runtime, memory, API-route and WLU
constraints. It requires the current 64-hex zoning-policy digest, so the
Job-to-Node zonal authority resolves the full Storage/Memory policy for the
same job and owner. The adapter does not ship inputs or country lists in the
queue request.

Register `GpuJobNodeCapabilityAssessor` in the allocator's existing hard
assessor list. A node's capability statement advertises a complete
per-accelerator profile using `GPU.PROFILE.<id>.KIND`, `.OPERATION`,
`.PRECISION`, `.MODEL` and `.VRAM_BYTES` tags. Complete profiles prevent
combining an operation from one device with precision or memory from another.
GPU and NPU profiles can both satisfy a zero-minimum-VRAM task when the
operation and precision match. A positive dedicated-VRAM requirement does
not silently become NPU shared memory. These tags are capability evidence;
the selected provider must still reserve the live engine and quota before
dispatch. This adapter does not yet implement remote dispatch or that
reservation transaction, and it does not change `.Gpu`'s fixture-only Maths
CPU reference route. This assessor does not verify who enrolled a node profile;
the registry source must be authenticated and the profile must come from the
node's trusted capability authority before the result is used outside a fixture.

The native fixture checks request binding, preservation of existing hard
requirements, NPU admission, precision/model/VRAM exclusions, forged-tag
rejection, and mandatory zoning. It does not attest any node or establish
physical residency. The complete Job-to-Node allocator and current signed
Storage/Memory authority remain the placement and residency authorities.
