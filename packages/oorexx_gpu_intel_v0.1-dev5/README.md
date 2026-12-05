# oorexx_gpu_intel 0.1-dev5 — Intel AI accelerator provider for rexx-gpu

Architecture: Tom Dyer
Coding: Claude (Opus 5.5) — this package and `oorexx_gpu_provider_kit`. ChatGPT — the `oorexx_gpu` 0.1-dev2 contract (`Gpu.cls`) it implements.
Python bridge: Josep Maria Blasco's ooRexx/Python (`python.cls`), upstream, not forked.
Lane: `rexx-gpu-intel` (beside ChatGPT's `rexx-gpu`). Written by: Claude (Opus 5.5).

## What it does

An ordinary ooRexx script hands `.Gpu` a `GpuTask`. This provider looks at the
machine, picks the Intel engine that can do the task, runs it there, and
returns the result with evidence from the device itself. The script never
names a device:

```rexx
gpu = .Gpu~new(.IntelAcceleratorProvider~new(.IntelAccelConfig~new))
inputs = .directory~new
inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2,2), .array~of(1,2,3,4))
inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2,2), .array~of(5,6,7,8))
params = .directory~new
params["COMPUTE_PRECISION"] = "BF16"
job = gpu~submit(.GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20, params), "my-job-001")
job~wait(120)
say job~result["C"]~payload~makeString("L", " ")     -- 19 22 43 50
::requires "Gpu.cls"
::requires "IntelAccelerator.cls"
```

| Engine | What it is | DEVICE_KIND | COMPUTE_PRECISION it offers |
|---|---|---|---|
| `INTEL_XE` | Intel Xe / Arc GPU (OpenVINO `GPU`) | GPU | EXACT (FP32), FP16 |
| `INTEL_NPU` | Intel NPU, "AI Boost" (`/dev/accel`, driver `intel_vpu`) | NPU | FP16 |
| `INTEL_AMX` | AMX tiles in Sapphire Rapids and later Xeons | MATRIX_ENGINE | BF16 (and FP16 with `amx_fp16`) |

Task `model`: `ANY` (any engine above), `ANY_GPU` / `INTEL_GPU` (Xe only), or
an exact engine name. `COMPUTE_PRECISION` defaults to `EXACT`. Inputs and
outputs keep their declared dtype; only the arithmetic is reduced, and only
when the task asks. No engine fits → `REJECTED` before anything runs, with
the reason and the fix, e.g. *"FLOAT32 EXACT needs an Intel GPU, AMX computes
BF16: set COMPUTE_PRECISION=BF16 to use it"*.

## Honesty rules

- CPU work is never reported as accelerator work. For AMX the OpenVINO
  profiler must name an AMX kernel (`brgemm_avx512_amx_bf16`); if it does
  not, the job FAILS with `ACCELERATOR_NOT_ENGAGED`. Matrices smaller than
  an AMX tile are zero-padded to multiples of 16 (each extra product is
  0·x, so the real elements of C are unchanged); without that OpenVINO
  chooses plain AVX-512 BF16 for a 2×2, which is not AMX.
- `GPU_SECONDS` is the device profiler's time for the accelerator nodes;
  `METER_SOURCE` names the profiler, node count, device and kernel.
- `CHARGED_SECONDS` is `0` with `CHARGE_SOURCE` saying why: local hardware,
  owner-operated, nobody bills it. The daily limit is the owner's
  (`daily_limit_seconds`); the ledger records measured seconds once, at commit.
- The worker's hash is a claim. The provider recomputes SHA-256 of the output
  bytes with the estate's crypto package, checks the size, decodes every
  FLOAT32 and checks the decimal text is that float, then builds the
  `GpuTensor`. `RECEIPT=LOCAL-VERIFIED sha256=… bytes=…`;
  `STORAGE_FABRIC=NOT_BOUND` says plainly that there is no Storage Fabric
  commit yet.

## Shape

```
your script ──► .Gpu (ChatGPT's contract) ──► IntelAcceleratorProvider (ooRexx, r13196-safe)
                                                 │  journal: one dir per request ID (mkdir = atomic claim),
                                                 │  exact task text bound, SEQUENCE persisted
                                                 │  inputs written as canonical LE FLOAT32 (exact ties-to-even)
                                                 ▼
                                   detached: rexx intel_accel_worker.rex run JOBDIR   (needs r13704+)
                                                 │  .py~import("openvino") via Josep Maria's bridge
                                                 ▼
                                   OpenVINO ─► Xe GPU | NPU | AMX tiles  ─► profiler evidence
```

The worker is a separate process on purpose: a native crash in OpenVINO or a
GPU/NPU driver kills only the worker (the job becomes `LOST`, never silently
resubmitted); the job outlives the script that submitted it; and the time
budget is enforced by killing the process (`maxGpuSeconds` + `grace_seconds`).

Lifecycle: `ACCEPTED → SUBMITTING → SUBMITTED → RUNNING → SUCCEEDED | FAILED`;
`REJECTED` before dispatch; `CANCEL_REQUESTED → CANCELLED` (or `SUCCEEDED`
if the work had already committed, which the contract allows); `LOST` when
the worker ends without an outcome (not terminal). Same request ID and same
task returns the existing job and starts nothing; same ID with a different
task is refused.

## Config (optional, one plain file, no environment variables)

```
state_dir            /var/tmp/rexx-gpu-intel
worker_rexx          rexx            # an ooRexx r13704+ with the ooRexx/Python bridge
worker               <package>/src/intel_accel_worker.rex
cache_dir            <state_dir>/cache   # one subdirectory per runtime identity (0.1-dev4)
openvino_path        ""              # an OpenVINO install for the worker, first on its PYTHONPATH (0.1-dev4)
daily_limit_seconds  UNKNOWN
crypto_bridge        <found automatically next to crypto.cls>
progress             no              # yes: also say each log line
provider_id          intel-accel@<hostname>
grace_seconds        60
```

## Command line

```
rexx bin/intel_accel.rex probe  [CONFIG]          read-only: CPU flags, NPU/DRI nodes, OpenVINO devices, engines, tags
rexx bin/intel_accel.rex canary REPORT [CONFIG]   the 2x2 canary on every engine and precision found, through .Gpu
rexx bin/npu_diagnose.rex [DEVICE] [REPORT]       read-only: why OpenVINO will not compile for a device (default NPU)
```

`intel_accel.rex` runs on r13196. `npu_diagnose.rex` and the worker need the
ooRexx beta with the bridge; on Tom's workstation select it first:

```
source /home/hc3/alchemy-autobuild/rexxenv.sh
```

Compiled-model cache (0.1-dev4): the worker keeps one subdirectory of
`cache_dir` per runtime identity (OpenVINO build and install, device plugin
build, device, requested precision, NPU compiler). `NAMESPACE.txt` in each
records that identity and `CACHE_NAMESPACE` is in the job's evidence, so a
changed OpenVINO, device or precision never loads another's blob. A compiled
model that does not compute at the requested precision fails
`PRECISION_NOT_HONOURED`.

A GPU model loaded from the cache does not say what precision it computes in
(0.1-dev5). The worker records each cold compile whose precision it checked
(`VERIFIED.txt`: shape, precision, when, which job) and accepts a later
unreporting model only for that same shape and precision in that namespace;
the evidence then says `PRECISION_SOURCE CACHE_VERIFIED <when>`. A failed
canary revokes qualification until the canary passes again.

Detected and qualified (0.1-dev4): the probe report lists what OpenVINO
detects, and separately which engine and precision have passed the canary on
the OpenVINO build in use. Run the canary after installing or changing
OpenVINO.

On Tom's PC (Core Ultra 7 155H), the Arc GPU needs the upstream OpenVINO wheel
(the system OpenVINO has no GPU plugin):

```
openvino_path        /home/hc3/alchemy-runtime/openvino-2026.4.0-upstream
```

`IntelAcceleratorProbe~tags` gives `accel=INTEL_AMX,INTEL_NPU` (or
`accel=none`) for `node.selftest`, so Job-to-Node can send accelerator pieces
of a `ClusterJob` to nodes that have one.

## Dependencies

| Need | Package | Why |
|---|---|---|
| contract | `oorexx_gpu` 0.1-dev2 (ChatGPT) `Gpu.cls` | the interface this implements |
| lifecycle | `oorexx_gpu_provider_kit` 0.1-dev1 (Claude) | journal, worker, status, verification, ledger, log |
| logging | `oorexx_logging_v0.7` | running log, one LogService / rule / file target |
| hashing | `oorexx_crypto_v0.8.3` (+ Foreign Runtime v0.22.6 + `runtime_reference_v0.4`) | receipts; Foreign Runtime makes large outputs fast |
| worker | ooRexx 5.3.0 **r13704+** with Josep Maria Blasco's ooRexx/Python | the bridge needs CATCH/FINALLY/THROW |
| device | OpenVINO (2026.5 tested) and its Intel drivers | GPU, NPU, AMX |

## 0.1-dev3 changes

- **NPU compiler.** The first NPU run on Tom's PC (Core Ultra 7 155H, NPU 3720,
  openSUSE OpenVINO 2026.4, linux-npu-driver 1.38.0) failed to compile with
  `ZE_RESULT_ERROR_UNSUPPORTED_FEATURE`. `bin/npu_diagnose.rex` showed why: the
  driver's compiler reports `NPU_COMPILER_VERSION 0` and rejects every graph,
  even a 1x16 Add, while OpenVINO's own compiler (`NPU_COMPILER_TYPE PLUGIN`)
  compiles and runs a 16x16 MatMul correctly (CODEX-PC, REQ-00007907).
  Config `npu_compiler AUTO|DRIVER|PLUGIN`: AUTO (default) uses the driver's
  compiler only when it reports a version, otherwise PLUGIN. The choice is in
  the evidence as `NPU_COMPILER`.
- `bin/npu_diagnose.rex`: reusable, read-only. Versions, then seven small
  graphs compiled and run one at a time, so "the device compiles nothing" is
  told apart from "it compiles some graphs but not ours".
- The worker and the canary report carried the old version (0.1-dev1); fixed.
- Known: an ooRexx process that has loaded OpenVINO through the bridge
  sometimes segfaults while exiting (rc 139), after its work is done. Jobs are
  not affected: the worker writes `outcome.txt` atomically before it exits,
  and the provider reads the outcome, not the exit code.

## 0.1-dev2 changes

- The request lifecycle (journal, detached worker, status, cancel, LOST,
  budget kill, output verification, ledger, run log) moved unchanged into
  `oorexx_gpu_provider_kit` 0.1-dev1, so the Colab provider shares it.
  This package is now the Intel parts only: probe, engine choice, job files,
  worker.
- Built on ChatGPT's `oorexx_gpu` **0.1-dev2**, which accepts GPU / NPU /
  MATRIX_ENGINE and checks `ACTUAL_PRECISION`: no overlay any more.
- `ACTUAL_PRECISION` uses the contract's tokens (`f32`→EXACT, `f16`→FP16,
  `bf16`→BF16). The NPU is not given a precision hint (it computes FP16 by
  design); if it reports none, FP16 is reported with that reason in the log.
- First target machine identified (Codex diagnostics, REQ-00007671): Tom's
  Core Ultra 7 155H — Intel AI Boost NPU visible to OpenVINO 2026.4 on the
  host; Arc iGPU on i915 not listed (GPU compute runtime not installed); no
  AMX (a Xeon feature). NPU canary requested of CODEX-PC (REQ-00007677).

## Qualification (0.1-dev1, re-run on 0.1-dev2)

0.1-dev2 on `oorexx_gpu` 0.1-dev2 unmodified: **112 PASS, 0 FAIL** (the four
extra are the kit's module_version checks).


Live, on an Intel Xeon (family 6 model 207) with `amx_tile amx_bf16 amx_int8`,
OpenVINO 2026.5.0, ooRexx 5.3.0 head (2026-12-01), ooRexx/Python head (2026-11-29),
Python 3.13:

- `tests/test_intel.rex`: **108 PASS, 0 FAIL, 0 SKIPPED**. Exact FLOAT32
  encoding (16 cases incl. ties-to-even, subnormals, signed zero, against
  numpy); refusals before dispatch (FLOAT64, INT8, NVIDIA_T4, unsupported op,
  EXACT/ANY_GPU with no GPU) with no worker started; AMX canary through
  `.Gpu` = 19 22 43 50 with kernel `brgemm_avx512_amx_bf16`; idempotent
  resubmit starts no second worker; conflicting task refused; a restarted
  provider attaches and re-verifies; 48×40·40×24 integers exact against an
  ooRexx reference; 33×17·17×9 decimals within the BF16 bound (worst 0.080);
  tampered output bytes and tampered text both FAIL `OUTPUT_INTEGRITY`;
  cancel during start ends `CANCELLED` with no result; a killed worker is
  `LOST`, not terminal, not resubmitted; the ledger records the seconds.
- `rexx_pitfalls.rex` (Boston Crab v0.25): no pitfalls in 4 files.
- Against ChatGPT's `Gpu.cls` 0.1-dev1 an honest AMX success was refused
  ("CPU fallback is not GPU success"); that was the evidence for the change
  ChatGPT made in 0.1-dev2. The two-line test overlay is removed.
- End-to-end time for BF16 matmul with inline tensors (device time ~0.2–1 ms):
  128² 1.9 s, 256² 4.5 s, 512² 19 s. The rest is element-by-element Rexx
  handling of inline arrays (encode, decode and verify).

## Not done, and not claimed

- The Xe GPU and NPU paths are written and selected by the probe but have
  **not** run: the test host has neither. Tom's PC (NPU) is the first
  target: CODEX-PC request REQ-00007677, waiting on ooRexx r13704+ with the
  bridge, and on this package being in git.
- Artifact inputs / outputs (`GpuArtifact`) need Storage Fabric; refused
  before dispatch with `ARTIFACT_STORAGE_UNBOUND`. Large tensors should take
  that path once it is bound.
- Budget kill (`BUDGET_EXCEEDED`) is implemented but not exercised by a test.
- Only `matrix.matmul@1`. Model inference (OpenVINO IR / ONNX), where the NPU
  earns its keep, is the next operation.
- Cross-provider placement: ChatGPT's 0.1-dev2 adds a default composite
  binding at the composition root; the ranking rules (local first, then
  expiring free Colab / ZeroGPU minutes, then paid) are still to agree.
