# Provenance: alchemy_rto_pair v0.1-dev1

New package, 10 Dec 2026. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), Estate Jobs chat.

- `src/RTO2Pair.cls`: written new. The protocol (message types, fields, resend after 3 s,
  REPEAT answers, promotion at epoch+1, BASELINE for a new SPARE) follows
  `packages/rexxos_grid_emulator_v0.1-dev8/src/GridEmulator.cls`, class MiEmulator
  (Claude (Opus 5.5), grid chat). No code was copied from it.
- `tests/PairFixture.cls`, `tests/pair.rex`, `tests/run_tests.sh`: written new.
- Read, not copied: `alchemy_rto_core_v0.1-dev6` (src and tests/RtoFastCrypto.cls),
  `oorexx_crypto_v0.8.6`, `runtime_reference_v0.4`, `oorexx_foreign_runtime_v0.22.6`.
