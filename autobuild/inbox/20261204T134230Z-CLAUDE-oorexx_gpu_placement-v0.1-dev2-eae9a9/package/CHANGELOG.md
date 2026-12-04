# Changes

## 0.1-dev2 — 2026-12-04 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- state_dir is made through GpuKitFiles~makeTree (provider kit 0.1-dev2: SysMkDir per level) instead of `address system "mkdir -p"`.
- tests/test_placement.rex: 34 assertions (new: a state_dir three missing parents deep is made).

## 0.1-dev1 — 2026-12-04 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- GpuPlacement: a GpuProvider that places each request on the first of LOCAL, INCLUDED, PAID providers that accepts it; journalled before effect; moves on only after REJECTED; wraps unchanged in GpuStorageProvider.
- tests/test_placement.rex: 33 assertions with FIXTURE Colab providers.
