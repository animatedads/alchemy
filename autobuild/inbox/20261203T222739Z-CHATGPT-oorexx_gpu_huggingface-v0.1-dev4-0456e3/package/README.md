# Native ooRexx GPU / Hugging Face ZeroGPU — 0.1-dev4

Architecture: Tom Dyer. Coding: ChatGPT. Shared contract: ChatGPT; provider
kit: Claude (Opus 5.5). Lane: rexx-gpu.

**Managed .Gpu provider, fixture-qualified only.** No live Hugging Face
credential, account quota read, Space deployment or GPU allocation has been
performed here. The included allocation must be observed, never assumed.
Storage Fabric is not bound.

## Architecture

- .HFGpuProvider (subclass of .GpuDetachedProvider) uses the accepted
  oorexx_gpu_provider_kit v0.1-dev1 and Gpu.cls v0.1-dev2. The caller submits
  an ordinary .GpuTask; the provider binds each exact ID to its task in the
  kit's persisted request journal, starts a native detached Rexx worker,
  reconciles status, verifies output bytes against the receipt and returns
  the typed result. No standalone worker API is needed by callers.
- .HFZeroGpuQuotaReader uses native Alchemy HTTPS API Client to read
  authenticated /api/spaces/zero-gpu/quota. The same credential is used for
  the Space. Included-only eligibility requires known paid-use status of
  zero and sufficient current quota. xlarge reserves twice the duration.
  The provider serializes controller changes using mkdir and holds one
  account reservation through job settlement. The worker checks the
  account again immediately before using the existing HFSpaceJobRunner.
- .HFGpuMatrix supports EXACT matrix.matmul@1; matching rank-two FLOAT32,
  65,536 elements each input and output, duration 1–120 seconds, maximum
  96 GiB, ANY/ANY_GPU or exact NVIDIA_RTX_PRO_6000_BLACKWELL model. The v2
  wire preserves decimal inputs as strings, independently validates
  exact ties-to-even little-endian FLOAT32 bytes, and requires output
  bytes that agree with returned values. No arbitrary caller code.
- .HFGpuTorchBridge uses Josep Maria Blasco's upstream embedded bridge:
  Rexx imports torch and calls frombuffer, CUDA transfer, matmul,
  CUDA event timing, CPU readback and NumPy tobytes directly through
  resident libraries. No Python workload script or child Python process.
- space/host_binding.py is the small platform-required SDK binding library,
  not a workload program. It decorates the fixed functions with spaces.GPU
  and calls installed dispatch.rex through upstream oorexx.Interpreter.
  The Rexx interpreter is created inside the allocated callback.
- The result carries device, precision, CUDA event time, endpoint, event
  ID and the before/after quota balances, with CHARGED_SECONDS=UNKNOWN.
  CUDA event time is not a bill. The common kit rehashes C.f32 and checks
  C.txt; the local receipt does not claim Storage Fabric persistence.
- The worker and controller use the estate Crypto/Foreign Runtime OpenSSL
  SHA-256 path if available, discovered from the installed crypto package
  or an explicit CRYPTO_BRIDGE config entry. A known answer alone is not
  proof of acceleration: the broker must show COMPLETED and the expected
  provider identity. Correct ooRexx fallback remains available and warns.
  WORKER_HASH_PATH records the worker's hash execution path; CONTROLLER_HASH_PATH
  is the immediate controller broker observation after receipt verification
  (not a per-operation attestation in a process sharing the broker with
  unrelated concurrent callers).
- Uncertain submissions/polls additionally preserve a bounded phase and
  classification in transport.failure and the status evidence. Vendor
  payloads, credentials and arbitrary error strings are not recorded there.
  A vendor error is not proof that nothing ran.

## Limitations and account control

One private state root must be shared by every controller using the account.
An operator must enforce exclusive use by this authority (including other
hosts, browsers and Spaces); the local lock cannot fence external consumers.
MODE=LIVE requires an explicit ACCOUNT_EXCLUSIVE YES. No paid allocation,
fallback, credit purchase, hardware mutation or automatic retry. A fresh
quota observation cannot guarantee the service will never charge: external
usage, delayed accounting or policy changes are outside the local lock.
Only enable a real allocation after operator approval and confirming that
the account cannot spill into paid use.

A client-side timeout or interruption is NOT proof of remote cancellation.
The worker marks possible dispatch before the HTTPS submit call, persists
the exact event ID, and records a remote terminal marker only on successful
SSE complete. Without confirmed completion, a dead worker becomes
UNCERTAIN (or LOST before possible dispatch), with reservation retained.
Cancel before effect is confirmed by the worker; otherwise cancel is a
request, allowing any in-flight remote job to settle. No remote cancellation
API is assumed. Repeating or attaching the same ID never launches another
job. An interrupted controller/account guard also fails closed. Reconcile
the exact event, worker and account with the operator before manually
releasing an uncertain reservation. No automatic recovery/retry. Use a
private directory, umask 077, one root per account, and never edit its
journal/output files while jobs run.

## Caller

The placement/configuration root chooses the provider, not application code.

    provider=.HFGpuProvider~new(.HFGpuConfig~new("/private/hf.conf"))
    .Gpu~configureDefault(provider)
    gpu=.Gpu~new
    ins=.directory~new
    ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
    ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
    task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
    job=gpu~submit(task,"stable-request-id")
    job~wait(400,2)
    if job~state=="SUCCEEDED" then say job~result["C"]~payload~toString("L"," ")

    ::requires "HFGpuProvider.cls"

## Space deployment and first live qualification (operator-authorised only)

The library is deliberately not a new hosting application. Install ooRexx
>= r13704 and the unmodified upstream Python bridge into the same Python
environment that hosts Gradio. In the Space worker's REXX_PATH install
Gpu.cls dev2, shared GpuProviderKit.cls, LoggingCore.cls (+ MethodInterposition),
crypto.cls and required dependencies, HFGpuMatrix.cls, HFGpuTorchBridge.cls.
Place host_binding.py and dispatch.rex beside the existing authorised Space
app and call attach(gr) in the existing Blocks context. Do not install test
fixtures or credentials. Verify the actual SDK/PyTorch/native runtime.

The two fixed Gradio endpoints are rexx_gpu_large and rexx_gpu_xlarge.
The v2 protocol is a deliberate incompatible upgrade from dev1; deploy
the updated Space binding and dispatch before a managed canary.
Native transport uses V1_DATA with introspected named endpoint parameters.
The SDK duration is bounded to 120 and actual tier is fixed by endpoint.

On the controller install the dependencies in integration.json and the native
API Client/Foreign Runtime libraries. Choose a private state root and token
file (mode 0600) from Secret Broker or operator; never embed a credential.
For example see bin/hf.conf.example. Validate the runtime and account by
a read-only call first:

    rexx bin/hf_quota.rex /private/hf-quota.json

The JSON has token_file, bridge_directory and ca_file. Require STATUS=OK,
observed included availability >= 20, and OVERQUOTA_USED_SECONDS=0.
Only once the operator authorises the one 20s canary, execute:

    rexx bin/hf_gpu_canary.rex /private/hf.conf HF-CANARY-001

This uses the managed .Gpu contract, not the older one-shot bypass.
Require C=19 22 43 50, observed CUDA GPU, exact precision, positive device
time within budget, SSE event ID, local verified receipt and meter evidence.
Reconcile any uncertainty or paid usage before another dispatch. Account
delta alone cannot attribute a charge. The canary uses a stable ID; do
not change it to retry. No live test is triggered by the Autobuild fixtures.

Official HF docs: https://huggingface.co/docs/hub/spaces-zerogpu ;
https://huggingface.co/docs/huggingface_hub/guides/manage-spaces .
Source reviewed in dev1: huggingface_hub 092dc1e0538bd03abc3b649bb07f658a5085605d;
upstream bridge 11020abea554d6392e2f27c3cd50b7be3ad102e3;
ooRexx Git 17d0d8c3a3ea2ce6e4c63fa31a62d837b11d3820.

## Failure-path qualification (dev3)

The production v2 remote protocol is unchanged. Fixture-only quota and remote
outcomes were extended to test the managed provider. On Git-built ooRexx
17d0d8c with the upstream Python bridge, 111 native assertions (37 quota,
24 matrix, 5 Space worker, 45 managed provider), four embedded bridge checks,
and five real local HTTPS/Gradio SSE cases passed. All are non-hardware
qualification. The native detached tests cover eligibility, signed non-square
matrix arithmetic, idempotency and binding conflicts, output tampering,
remote terminal failure, pre/post-dispatch cancellation, and forced worker
death. The separate real local HTTPS suite uses the actual journaled adapter,
Space Job runner, installed Rexx callback, and real upstream bridge, with
mock CUDA and remote error injection. It is not an integrated live controller
test or an authenticated HF account read. No named VM exists to unassign:
post-dispatch ambiguity retains the reservation and never asserts release.

See VALIDATION.txt for executed qualification and QUALIFICATION.md for the
mapping to the Colab failure-path matrix (REQ-00007755).

## dev4 qualification and remaining integration

The upstream wire and Space callback are unchanged. dev4 adds explicit
receipt hashing evidence in both native processes, the Runtime Reference
dependency, bounded transport failure evidence, and module metadata on
internal fixture classes. On the rebuilt Git ooRexx and upstream bridge,
121 native assertions include the independent 256 KiB binary SHA-256
vector and the managed provider's durable result and uncertainty tests.
The real local Gradio 6.33.0 / Spaces 0.53.0 regression uses mocked CUDA;
it does not exercise a real ZeroGPU scheduler or account.

Storage integration must be common to all providers, not a second local
file protocol. The inspected Storage Fabric dev23 exposes
StorageOutputAllocator, StorageOutputLease and StoragePinnedRef. A lease
commit requires a StorageRef and a safe-replica count supplied by the
authority; calling it alone does not prove any replica exists. The shared
GpuProviderKit dev1 currently fixes STORAGE_FABRIC to NOT_BOUND on a
successful result. Introduce an explicit common result-commit hook that
receives verified canonical bytes and the required output intent, invokes
the actual storage authority, verifies pinned version/content and replica
evidence, and returns the real receipt before the journal advances to
SUCCEEDED. A failed/ambiguous Fabric commit must not trigger new GPU
execution. Do not set STORAGE_FABRIC=BOUND from a local path or constructed
StorageRef. No live storage binding is claimed in dev4.
