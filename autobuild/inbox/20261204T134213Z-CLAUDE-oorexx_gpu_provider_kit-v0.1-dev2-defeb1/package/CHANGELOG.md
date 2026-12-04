# Changes

## 0.1-dev2 — 2026-12-04
Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
- GpuKitFiles~makeTree is native ooRexx. RexxUtil's SysMkDir makes a single level and fails when the parent is missing (and SysMkDirPath does not exist), so 0.1-dev1 shelled out to `mkdir -p`. makeTree now walks the path from its root and calls SysMkDir for each missing level; a level made by another process meanwhile counts as made; a file in the way raises 88.900 naming the level and SysMkDir's code.
- The Foreign Runtime crypto warning names the bridge file it tried and shows LD_LIBRARY_PATH, which must reach libforeign_runtime.so.
- tests/test_kit.rex: 39 assertions (makeTree absolute and relative, doubled and trailing slashes, existing tree, file in the way, exact entry count).
- Drop-in for 0.1-dev1: Intel 0.1-dev3, Colab 0.1-dev4, jobs 0.1-dev2 and placement suites pass over it (Intel's only differences are its own pins on the kit's version strings).

## 0.1-dev1 — 2026-12-03
Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
- Lifecycle extracted unchanged from oorexx_gpu_intel 0.1-dev1 (qualified live on AMX) into GpuDetachedProvider with provider hooks.
- GpuKitConfig with provider defaults; GpuKitLog named per provider.
- Ledger also records time spent by failed jobs that report it.
- Worker liveness fixed (found by the Colab provider, which runs longer jobs): /proc files report size 0 and a positioned charIn reads nothing there, so every running worker read as dead and a job could be marked LOST on its first poll. /proc is now read with lineIn; a zombie (state Z/X) is dead; death needs two observations a second apart. Regression test in tests/test_kit.rex.
- Snapshots report the provider's real execution mode (was hard-coded LIVE).
