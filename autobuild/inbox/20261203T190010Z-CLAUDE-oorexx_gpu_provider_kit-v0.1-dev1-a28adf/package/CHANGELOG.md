# Changes

## 0.1-dev1 — 2026-12-03
Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
- Lifecycle extracted unchanged from oorexx_gpu_intel 0.1-dev1 (qualified live on AMX) into GpuDetachedProvider with provider hooks.
- GpuKitConfig with provider defaults; GpuKitLog named per provider.
- Ledger also records time spent by failed jobs that report it.
- Worker liveness fixed (found by the Colab provider, which runs longer jobs): /proc files report size 0 and a positioned charIn reads nothing there, so every running worker read as dead and a job could be marked LOST on its first poll. /proc is now read with lineIn; a zombie (state Z/X) is dead; death needs two observations a second apart. Regression test in tests/test_kit.rex.
- Snapshots report the provider's real execution mode (was hard-coded LIVE).
