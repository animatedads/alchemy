# Native ooRexx GPU / Hugging Face ZeroGPU — 0.1-dev1

Architecture: Tom Dyer. Coding: ChatGPT. Lane: rexx-gpu.

**This is a worker-level implementation, not the fully qualified .Gpu provider.** No live Hugging Face credential, ZeroGPU call or GPU allocation was available in this workspace. The code is intended to plug into the shared provider kit and authoritative account admission. Do not report a simulated accelerator result as a live result.

## What is implemented

- `HFZeroGpuQuotaReader`: authenticated non-allocating GET through Alchemy API Client. Direct Hub protocol; no Python client, CLI or subprocess. The same credential object supplies the Space and quota calls. Reads base/current/resetsAt/overquotaUsed. Calculates included quota consumed and tier-weighted request cost. Unknown account state fails closed; per-job charge remains UNKNOWN. A read is NOT a quota reservation.
- `HFGpuMatrix`: shared native typed task/wire validation and verified output conversion. EXACT matrix.matmul@1; rank-two FLOAT32/FLOAT64, matching dtype, bounded inline inputs/output (65,536 elements each), declared C, ANY/ANY_GPU or exact NVIDIA_RTX_PRO_6000_BLACKWELL model, duration 1–120 seconds, max 96 GiB. No arbitrary user script, source string or expression.
- `HFGpuSpaceWorker`: real existing HFSpaceJobRunner v0.3-dev1, not a duplicate transport. Uses its named fixed operation, v1 introspected or v2 named API, SSE event ID, included-only budget and cleanup evidence. Returns UNCOMMITTED_OBSERVATION, not SUCCEEDED. Lost submit or unknown result must be reconciled, never blindly retried.
- `HFGpuTorchBridge`: Rexx imports the resident torch library through Josep Maria Blasco's native bridge. Rexx constructs tensors, chooses exact arithmetic precision, invokes CUDA matmul, brackets the operation with CUDA events, synchronizes and verifies dtype, shape/device and elapsed time. No Python workload source file, subprocess, interpreter expression or uploaded script.
- `space/host_binding.py`: the small required Space SDK integration library. HF ZeroGPU requires Gradio and `spaces.GPU` function decoration; this binding supplies only scheduler envelope, JSON conversion and invocation of installed fixed `dispatch.rex` via upstream `oorexx.Interpreter`. Python does not implement the workload. The interpreter is created inside the allocated callback (not a parent process subsequently forked by ZeroGPU). No Python process is launched by Rexx.

## User surface

The common GpuTask remains unchanged:

```rexx
a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
ins=.directory~new; ins["A"]=a; ins["B"]=b
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
/* Shared provider kit will launch this worker with the durable admitted task. */
observation=worker~execute(task,"admitted-job-id")
::requires "HFGpuSpaceWorker.cls"
```

The caller must not treat the observation as committed GpuJob success. Native asynchronous .Gpu binding, persisted idempotent dispatch, cancellation/reconciliation and Storage Fabric commit belong to the forthcoming shared kit/authority. The worker is real but is not that complete provider.

## Space deployment (operator-authorised only)

Install ooRexx >= r13704 and the upstream ooRexx/Python bridge in the **same Python environment that hosts Gradio**. Install Gpu.cls dev2, HFGpuMatrix.cls, HFGpuTorchBridge.cls and their requirements on the worker REXX_PATH. Put host_binding.py and dispatch.rex beside the existing Space app. In its existing Blocks context import `attach` from host_binding and call `attach(gradio)`; no new standalone hosting program or Python kernel source. Use a private/authorised Space for account-budget control. Do not place test fixtures or credentials in the Space.

The endpoints are rexx_gpu_large and rexx_gpu_xlarge. The SDK receives a fixed request and _job control object, with `expected_gpu_seconds` supplying the dynamic decorator duration (bounded 1–120), and the actual size tier fixed by endpoint. The normal managed call uses `payloadParameter="request"`, `controlParameter="_job"`. Inspect deployed API info and pin the supported mode. Confirm actual SDK version, supported CUDA/torch version and native bridge package before use. The operator must own the target and deployment; this package has no deployment authority. The platform's dynamic GPU release must be verified on actual use. No paid hardware upgrade or credits are permitted.

HF official docs: https://huggingface.co/docs/hub/spaces-zerogpu ; https://huggingface.co/docs/huggingface_hub/guides/manage-spaces . Source reviewed: huggingface_hub 092dc1e0538bd03abc3b649bb07f658a5085605d (get_zero_gpu_quota and ZeroGpuQuota); upstream ooRexx/Python 11020abea554d6392e2f27c3cd50b7be3ad102e3, ooRexx source 17d0d8c3a3ea2ce6e4c63fa31a62d837b11d3820.

## First real account proof (not yet run)

Use a credential file mode 0600 supplied by Secret Broker/operator, never a token in config, command arguments or Git. Fine-grained token needs billing read permission and access to the authorised Space. The native HTTP config verifies HTTPS/host and disallows redirects. Set REXX_PATH to this src plus Gpu dev2, HF Space Job v0.3-dev1, API Client v0.4.1, Foreign Runtime v0.22.6/rexx and Crypto v0.8.3/src; install native dependency libraries in their normal paths.

1. Operator creates private local JSON config `{"token_file":"/approved/private/token-file","bridge_directory":"/installed/api-client/bridge","ca_file":"/approved/ca-bundle.pem"}`.
2. `rexx bin/hf_quota.rex CONFIG.json` reads quota only. Require real `STATUS=OK`, observed available seconds and paid-use status.
3. After confirming sole account usage/authoritative included-only admission, actual deployment and explicit 20s canary authorisation, add `"action":"EXECUTE_INCLUDED","repo":"OWNER/SPACE","claim_directory":"/private/journal/new-unique-claim"`. Parent journal is privately owned and pre-existing; claim directory must not exist. Execute `rexx bin/hf_matrix_canary.rex CONFIG.json`. A created claim is consumed even after failure: never retry blindly. During actual live testing compare quota before/after, verify CUDA device, C=19,22,43,50 and receipt. No claim of Storage Fabric integration; local read-back digest only.
4. Reconcile any unresolved outcome, delayed account meter or paid-use evidence before declaring success. Account delta alone does not attribute charge to this job. For a shared account the standalone canary does not guarantee zero paid spillover; use authoritative exclusive admission or do not run. The provider cap is requested duration, not a claim of charge.

## Qualification scope

Native tests on ooRexx 5.3.0 r13196: quota 37, typed matrix wire 24, actual HFSpaceJobRunner over fake transport 5. Current upstream ooRexx built from Git 17d0d8c... (reports r0 because Git builds do not carry SVN revision); upstream bridge built unmodified. Four embedded test assertions execute production Space binding and Rexx routine through actual bridge with a test-only fake CUDA library. No live GPU. The native service test is optional and local; see VALIDATION.txt. Python fixtures are test infrastructure only.
