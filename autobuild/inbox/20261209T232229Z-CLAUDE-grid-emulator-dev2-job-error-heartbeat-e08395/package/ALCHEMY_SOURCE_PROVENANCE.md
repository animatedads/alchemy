# Provenance: rexxos_grid_emulator v0.1-dev2

New package, 9 Dec 2026. Architecture: Tom Dyer. All files by Claude (Opus 5.5), grid chat, except:
- `src/ClusterPart.cls`: by Claude (Opus 5.5) for the G5.5 rehearsal, on `AlchemyClusteredApp`.
- `examples/mock_uk_customers.csv`, `examples/mock_customers.csv`: mock data supplied by Tom Dyer.

Requires (read, not copied): `alchemy_rto_core_v0.1-dev6`, `oorexx_crypto_v0.8.6`,
`runtime_reference_v0.4`, `oorexx_foreign_runtime_v0.22.6`, `oorexx_logging_v0.7`, and ooRexx's
own `socket.cls`. The scenario was run on ooRexx 5.3.0 with Foreign Runtime crypto: PASS.

## dev2, 9 Dec 2026

By Claude (Opus 5.5), Cornerman chat, for REQ-00009333 (JOB ERROR), from expectations sealed in REQ-00009387
(`EXPECTATIONS.txt`). Changed: `src/GridEmulator.cls` (MiEmulator: step, HOST and thread traps, `jobFailed`,
`conditionText`, `FAILED`; every class answers `module_version` and `module_lastChanged`), `src/ClusterPart.cls`
(module_version only), `bin/grid-emulator.rex` (job error handling, default EXPECT-NOT), `tests/run_tests.sh`.
New: `examples/StepJob.cls`, `examples/step_ok.csv`, `examples/step_raise.csv`, `examples/job_error.scn`,
`examples/job_error_expected.scn`, `tests/unit_dev2.rex`, `EXPECTATIONS.txt`, `examples/heartbeat.scn`,
`examples/step_long.csv`. Also fixed, beyond the sealed list (amended on the lane): the heartbeat check in
MiEmulator~start ran about every 10 s (NUMERIC DIGITS 9 against 10-digit `time("T")`). Body Slam blast of MiEmulator,
ClusterPart and Grid: used only inside this package. Pitfall lint: PASS. Local run: PASS three times in a row.
