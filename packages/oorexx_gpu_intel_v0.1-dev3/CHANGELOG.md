# Changes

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
