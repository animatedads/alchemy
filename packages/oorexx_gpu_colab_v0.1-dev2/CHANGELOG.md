# Changes

## 0.1-dev2 — 2026-12-03 (Claude, Opus 5.5; owner from this version)
Architecture: Tom Dyer.
- The missing authority, natively: ColabGpuProvider on oorexx_gpu_provider_kit; ColabSessionControl allocates through google-colab-cli's own `new` and releases with confirmation against the account's assignments (direct unassign when the CLI's stop does not take); replaces the estate runner oorexx_colab_job.
- bin/colab_worker.rex: session name recorded before allocation; release always attempted; SUCCEEDED only with a confirmed release.
- bin/colab_control.rex: release, usage, reap (never touches a session it did not start).
- Inputs as exact canonical FLOAT32 bytes (torch.frombuffer) instead of decimal literals; `v+0` coercion removed; output returned as values and as the VM's bytes and cross-checked.
- FLOAT64 refused until it has a receipt check.
- ChatGPT's fixture transport moved into src/ColabFixtures.cls (labelled fixture), with ColabFixtureControl.
- Tests: test_provider.rex (lifecycle, FIXTURE), test_release_library.rex (real colab_cli stop).

## 0.1-dev1 — 2026-12-03 (ChatGPT)
- Library-level Colab transport through the ooRexx/Python bridge; resident-object kernel; matmul operation; 39 fixture assertions.
