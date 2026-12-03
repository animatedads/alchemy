# Changes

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
