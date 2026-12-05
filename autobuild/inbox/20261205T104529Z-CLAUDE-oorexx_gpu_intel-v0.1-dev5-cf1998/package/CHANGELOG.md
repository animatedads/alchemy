# Changes

## 0.1-dev5 — 2026-12-05 (Claude, Opus 5.5)
Architecture: Tom Dyer. Live evidence: CODEX-PC REQ-00008079 on Tom's PC (Core Ultra 7 155H, upstream OpenVINO 2026.4.0 through openvino_path).
- What 0.1-dev4 proved live: openvino_path works with no hand-set PYTHONPATH (probe CPU,GPU,NPU from the upstream install); three separate cache namespaces with correct identities; cold canary 3/3; EXACT auto job placed on INTEL_XE at attempt 1, 512/512 exact, FABRIC-VERIFIED, no Colab session (balance 240.00).
- What it got wrong: warm canary 1/3. Both GPU runs FAILED PRECISION_NOT_HONOURED with UNKNOWN(unknown): a GPU model imported from the blob cache raises when asked for INFERENCE_PRECISION_HINT. NPU and CPU answer either way. This, not a blob of the other precision, was the cause of the 4 Dec failure; 0.1-dev4's diagnosis is corrected in its comment and the sphere.
- Fix: precision comes from the compiled model; else, for the NPU, its design (FP16); else from VERIFIED.txt in the cache namespace, written only after a cold compile of the same padded shape and precision whose reported precision matched. Never verified -> PRECISION_NOT_HONOURED with ACTUAL_PRECISION UNREPORTED. Evidence: PRECISION_SOURCE (COMPILED_MODEL | DEVICE_DESIGN | CACHE_VERIFIED <when>) and LOADED_FROM_CACHE.
- A failed canary now records result=FAIL and revokes qualification on that OpenVINO build until a later pass (0.1-dev4 kept the GPU "qualified YES" after its warm failure).
- tests: test_intel.rex 130; test_worker_cache.rex 27 (stand-in mode `raise` reproduces the Arc GPU's unreporting imported model).

## 0.1-dev4 — 2026-12-04 (Claude, Opus 5.5)
Architecture: Tom Dyer. Live evidence: CODEX-PC on Tom's PC, reported by ChatGPT (REQ-00008053).
- First live Arc GPU run (Core Ultra 7 155H, Arc iGPU, upstream OpenVINO 2026.4.0 wheel): INTEL_XE EXACT, INTEL_XE FP16 and INTEL_NPU FP16 passed through 0.1-dev3 unchanged. A rerun on an existing cache failed the contract's precision check (Gpu.cls: actual compute precision does not match task); with a fresh cache it passed.
- Compiled-model cache namespaced by runtime identity: the worker gives OpenVINO CACHE_DIR/<16 hex>, the SHA-256 of OpenVINO build and install, device plugin build, device and full name, requested precision, and NPU compiler type and version. NAMESPACE.txt beside the blobs records that identity; CACHE_NAMESPACE is in the evidence. A changed runtime or precision never loads another's blob.
- PRECISION_NOT_HONOURED: a compiled model that does not compute at the requested precision fails in the worker, naming the actual precision and the cache namespace, before any output is written.
- config `openvino_path`: the OpenVINO install the worker imports, put first on the worker's PYTHONPATH (the caller's PYTHONPATH kept after it); refused at config time if it is not a directory. Placed jobs need no hand-set environment. OPENVINO_BUILD and OPENVINO_ROOT are in the probe and the evidence.
- Detection and qualification reported apart: the probe report lists `detected` engines and, per engine and precision, `qualified` YES only after a passed canary on the same OpenVINO build (STATE_DIR/qualified.txt, written by `intel_accel.rex canary`). Capabilities carry ENGINE.x.QUALIFIED.
- Built on oorexx_gpu_provider_kit 0.1-dev2 (native makeTree).
- tests: test_intel.rex 128 assertions (live on AMX here); new test_worker_cache.rex, 19 assertions live on the CPU, with tests/standin_precision/sitecustomize.py (a test double that makes OpenVINO report a wrong precision; Python because it replaces OpenVINO's Python API).

## 0.1-dev3 — 2026-12-03 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- NPU: choose the compiler. config `npu_compiler AUTO|DRIVER|PLUGIN` (default AUTO: the driver's compiler only when it reports a version, else OpenVINO's PLUGIN compiler). On Tom's PC the driver's compiler (linux-npu-driver 1.38.0, NPU_COMPILER_VERSION 0) rejects every graph; PLUGIN compiles and runs. NPU_COMPILER is recorded in the evidence.
- bin/npu_diagnose.rex: read-only diagnostic ladder (seven graphs, versions, plugin compiler), qualified on CPU in tests/run.sh when the bridge and OpenVINO are present.
- Worker and canary report now carry the real version (they still said 0.1-dev1).
- Found while qualifying: an ooRexx process that has loaded OpenVINO through the bridge sometimes segfaults while exiting (rc 139), after its output is written (about 1 run in 5 here, OpenVINO 2026.5). Harmless for jobs, because the worker writes outcome.txt atomically before exiting and the provider reads the outcome, not the exit code; run.sh judges the diagnostic by its output.

## 0.1-dev2 — 2026-12-03
Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
- Lifecycle moved unchanged into oorexx_gpu_provider_kit 0.1-dev1; IntelAcceleratorProvider is now subclass GpuDetachedProvider.
- Built on oorexx_gpu 0.1-dev2 (ChatGPT): accelerator kinds and ACTUAL_PRECISION; test overlay removed.
- ACTUAL_PRECISION reported as the contract's tokens; NPU compiled without a precision hint.
- Failed jobs that report seconds are recorded in the ledger (kit).
- 112/112 live on AMX against dev2 unmodified.

## 0.1-dev1 — 2026-12-02
Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
- IntelAcceleratorProvider (subclass of ChatGPT's GpuProvider, LIVE): matrix.matmul@1 on Intel Xe GPU, NPU or AMX, chosen from the task.
- IntelAcceleratorProbe: CPU accelerator flags, /sys/class/accel, /sys/class/drm, OpenVINO devices; tags for node.selftest.
- Worker in ooRexx over Josep Maria Blasco's ooRexx/Python bridge (detached process); no Python source.
- Request journal: mkdir claim, exact task binding, persisted SEQUENCE, LOST / CANCELLED reconciliation.
- Exact decimal -> FLOAT32 encoding (ties to even) for canonical little-endian inputs; output receipts recomputed with the crypto package (Foreign Runtime found automatically).
- Running log through oorexx_logging; worker progress relayed into it.
- 108-assertion live suite on AMX hardware; CLI probe and canary.
