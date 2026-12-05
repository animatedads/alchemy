# Rexx GPU Intel sphere v0.1-dev5

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Contract: ChatGPT (oorexx_gpu 0.1-dev2). Python bridge: Josep Maria Blasco.

## scope
GpuProvider (ChatGPT's Gpu.cls contract) for Intel engines: Xe GPU, NPU (AI Boost), AMX tiles. A script gives .Gpu a GpuTask and never names a device. Operation offered: matrix.matmul@1 on FLOAT32.

## engines
INTEL_XE = GPU, EXACT(FP32)/FP16. INTEL_NPU = NPU, FP16. INTEL_AMX = MATRIX_ENGINE, BF16 (FP16 with amx_fp16). Task model ANY = any engine, ANY_GPU/INTEL_GPU = Xe only, or an exact engine name. Found by IntelAcceleratorProbe: /proc/cpuinfo flags, /sys/class/accel, /sys/class/drm, OpenVINO available_devices.

## precision
Task parameter COMPUTE_PRECISION = EXACT (default) | BF16 | FP16 | INT8 (INT8 refused for matmul@1). Inputs/outputs keep declared dtype; only arithmetic is reduced, only when asked. ACTUAL_PRECISION is reported from the compiled model. No fitting engine -> REJECTED before dispatch with the reason and the fix. Reported as contract tokens: f32->EXACT, f16->FP16, bf16->BF16; the NPU is compiled without a precision hint (FP16 by design).

## honesty
CPU work is never accelerator success. For AMX the OpenVINO profiler must name an AMX kernel or the job FAILS ACCELERATOR_NOT_ENGAGED. Matrices are zero-padded to multiples of 16 so AMX engages (a 2x2 otherwise runs plain AVX-512 BF16); padding leaves real elements of C unchanged.

## evidence
GPU_SECONDS = device profiler real_time of accelerator nodes; METER_SOURCE names profiler, nodes, device, kernel. CHARGED_SECONDS=0 with CHARGE_SOURCE: local hardware is not billed. RECEIPT=LOCAL-VERIFIED sha256 bytes; STORAGE_FABRIC=NOT_BOUND stated, not hidden.

## worker
Device work runs in a detached ooRexx process that drives OpenVINO through Josep Maria Blasco's ooRexx/Python bridge (no Python source). Separate process so a native OpenVINO/driver crash kills only the worker, the job outlives its submitter, and the budget is enforced by kill. Worker needs ooRexx r13704+ (bridge uses CATCH/FINALLY/THROW); the provider runs on r13196. Config worker_rexx names the worker's rexx.

## lifecycle
One directory per request ID; mkdir is the atomic claim; exact canonical task text bound. Same ID + same task returns the existing job, starts nothing. Different task refused. SEQUENCE persisted. Worker gone without outcome = LOST (not terminal, never resubmitted). Cancel = SIGTERM then CANCELLED, or SUCCEEDED if already committed.

## receipts
Worker hash is a claim. Provider recomputes SHA-256 with the estate crypto package (Foreign Runtime/OpenSSL found automatically next to crypto.cls, proven on a known digest; WARNING logged if only ooRexx SHA is available, minutes for large outputs), checks size, decodes every FLOAT32 and checks the text is that float. Any mismatch FAILS OUTPUT_INTEGRITY.

## inputs
Inline tensors are written as canonical little-endian FLOAT32, rounded from the exact decimal (ties to even, subnormals, signed zero) in ooRexx; worker reads them with numpy.fromfile. GpuArtifact inputs need Storage Fabric: REJECTED ARTIFACT_STORAGE_UNBOUND in 0.1-dev1.

## operate
rexx bin/intel_accel.rex probe [CONFIG] (read-only). rexx bin/intel_accel.rex canary REPORT [CONFIG] runs the 2x2 canary on each engine/precision through .Gpu and writes a report. Optional plain config file, no environment variables. probe~tags gives accel=INTEL_AMX,... for node.selftest so Job-to-Node can place accelerator pieces.

## logging
Running log through oorexx_logging v0.7 (one LogService, one INTERNAL rule, one file target) in state_dir/provider.log; worker progress lines are relayed into it, so a run is never a black box.

## contract-changes
ChatGPT's oorexx_gpu 0.1-dev2 adopted DEVICE_KIND GPU|NPU|MATRIX_ENGINE, COMPUTE_PRECISION/ACTUAL_PRECISION, no private, no RESULT variable, module_version. This package runs on it unmodified; the old test overlay is gone. Lifecycle lives in oorexx_gpu_provider_kit 0.1-dev1.

## qualification
Live on Xeon with amx_tile/amx_bf16/amx_int8, OpenVINO 2026.5.0: 108 PASS 0 FAIL. Canary 19 22 43 50 on brgemm_avx512_amx_bf16. Unmodified Gpu.cls refuses an honest AMX success. Inline BF16 matmul end to end: 128^2 1.9 s, 256^2 4.5 s, 512^2 19 s (device about 1 ms; rest is Rexx per-element handling).

## limits
Xe GPU and NPU paths written but not yet run. Tom's PC: Core Ultra 7 155H, Intel AI Boost NPU visible to OpenVINO 2026.4 on the host (hidden in Codex's sandbox); Arc iGPU on i915 not listed (GPU compute runtime missing); no AMX. NPU canary: CODEX-PC REQ-00007677, needs ooRexx r13704+ with the bridge. Budget kill not tested. Only matrix.matmul@1. No Storage Fabric binding.

## npu compiler
On Tom's PC (Core Ultra 7 155H, NPU 3720, openSUSE OpenVINO 2026.4 rpm, linux-npu-driver 1.38.0) the NPU driver's compiler reports NPU_COMPILER_VERSION 0 and rejects every graph, even a 1x16 Add (ZE_RESULT_ERROR_UNSUPPORTED_FEATURE 0x78000003). OpenVINO's own compiler (NPU_COMPILER_TYPE PLUGIN) compiles and runs a 16x16 MatMul correctly. 0.1-dev3: npu_compiler AUTO (default) uses the driver's compiler only when it reports a version, else PLUGIN; DRIVER or PLUGIN forces one; NPU_COMPILER is recorded in the evidence. Proven by bin/npu_diagnose.rex, a read-only ladder of seven graphs (CODEX-PC REQ-00007907).

## npu diagnose
bin/npu_diagnose.rex [DEVICE] [REPORT]: read-only. Prints OpenVINO and NPU driver/compiler versions, then compiles and runs seven small graphs one at a time (Add, MatMul 16 and 2, constant weights, f16, the worker's config, the plugin compiler) and says which fail. Needs ooRexx r13704+ with the bridge. Qualified on CPU in tests/run.sh.

## cache namespace
0.1-dev4: the worker's OpenVINO blob cache is CACHE_DIR/<16 hex>, the SHA-256 of OpenVINO build and install, device plugin build, device and full name, requested precision, NPU compiler type and version. NAMESPACE.txt records the identity; CACHE_NAMESPACE is in the evidence. Prompted by Tom's Arc GPU (4 Dec 2026), where a rerun on one shared cache failed the contract's precision check. Correction (0.1-dev5): the cause was not a blob of the other precision but a GPU model imported from the cache not reporting its precision; see cache precision. A compiled model not at the requested precision fails PRECISION_NOT_HONOURED in the worker.

## openvino path
0.1-dev4: config openvino_path names the OpenVINO install the worker imports; the provider puts it first on the worker's PYTHONPATH (keeping the caller's), so placed jobs need no hand-set environment. Not a directory -> refused at config time. OPENVINO_BUILD and OPENVINO_ROOT are in the probe and the evidence. Tom's PC uses the upstream wheel at /home/hc3/alchemy-runtime/openvino-2026.4.0-upstream (the system OpenVINO has no GPU plugin).

## detected and qualified
0.1-dev4: detected = OpenVINO lists the device. Qualified = the canary passed for that engine and precision on the same OpenVINO build (STATE_DIR/qualified.txt). Probe report shows both; capabilities ENGINE.x.QUALIFIED lists qualified precisions or NONE. A changed OpenVINO build needs the canary again.

## live
Tom's PC, 4 Dec 2026 (CODEX-PC, reported by ChatGPT REQ-00008053): INTEL_XE EXACT, INTEL_XE FP16, INTEL_NPU FP16 all passed through .Gpu, C=19,22,43,50, upstream OpenVINO 2026.4.0 with the NPU compiler libraries from the system install. Concurrent GPU+NPU and remote dispatch not qualified.

## cache precision
0.1-dev5: a GPU model imported from the OpenVINO blob cache raises when asked for INFERENCE_PRECISION_HINT (Tom's Arc GPU, CODEX-PC REQ-00008079); CPU and NPU answer. Precision source order: the compiled model; for the NPU its design (FP16); else VERIFIED.txt in the cache namespace, written only after a cold compile of the same padded shape and precision whose reported precision matched. Never verified -> PRECISION_NOT_HONOURED, ACTUAL_PRECISION UNREPORTED. Evidence: PRECISION_SOURCE (COMPILED_MODEL | DEVICE_DESIGN | CACHE_VERIFIED when) and LOADED_FROM_CACHE.

## qualification revoked
0.1-dev5: a failed canary records result=FAIL in qualified.txt; the newest canary for an engine and precision on the current OpenVINO build decides QUALIFIED.
