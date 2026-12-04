# Changes

## 0.1-dev2 — 2026-12-04 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- PROVIDER auto: GpuPlacement (oorexx_gpu_placement 0.1-dev1) over a providers file; the job names no provider.
- store=STORECONF: C committed to the Storage Fabric through ChatGPT's GpuStorageProvider (oorexx_gpu_storage 0.1-dev1) and read back.
- Report keys printed in full (they were cut at 17 characters).
- providerFor also loads huggingface (ChatGPT's HFGpuProvider).

## 0.1-dev1 — 2026-12-03 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- GpuMatmulJob.cls and bin/matmul_job.rex: a real matrix multiply as a plain ooRexx job through .Gpu on the Intel or Colab provider, checked value by value against ooRexx arithmetic (exact by construction for FLOAT32, FP16 and BF16 engines).
- tests/test_job.rex (20, r13196) and tests/run.sh (live on Intel AMX; Colab with Google stood in).
