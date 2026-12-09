# Provenance: rexxos_grid_emulator v0.1-dev2

New package, 9 Dec 2026. Architecture: Tom Dyer. All files by Claude (Opus 5.5), grid chat, except:
- `src/ClusterPart.cls`: by Claude (Opus 5.5) for the G5.5 rehearsal, on `AlchemyClusteredApp`.
- `examples/mock_uk_customers.csv`, `examples/mock_customers.csv`: mock data supplied by Tom Dyer.

Requires (read, not copied): `alchemy_rto_core_v0.1-dev6`, `oorexx_crypto_v0.8.6`,
`runtime_reference_v0.4`, `oorexx_foreign_runtime_v0.22.6`, `oorexx_logging_v0.7`, and ooRexx's
own `socket.cls`. The scenario was run on ooRexx 5.3.0 with Foreign Runtime crypto: PASS.

## dev2 (9 Dec 2026)

Base: v0.1-dev1 (Autobuild 20261209T215547Z). New: `src/GridProcess.cls`, `bin/mi-process.rex`,
`examples/processes.scn`, `examples/noshell.scn`, `examples/ShellProbe.cls`. Changed: `src/GridEmulator.cls`
(process mode, placement lives first, stand-down only for a known MI), `bin/grid-emulator.rex` (MODE, noref),
`bin/grid-emulator`, `tests/run_tests.sh`, `README.md`, `integration.json`. Also requires
`oorexx_queue_fabric_v0.9-dev7` and `alchemy_objects_v0.8`. dev2: Claude (Opus 5.5).

## dev4 (9 Dec 2026)

Base: v0.1-dev2 (grid chat, Autobuild 20261209T230746Z). By Claude (Opus 5.5), Cornerman chat. Changed:
`src/GridEmulator.cls` (MiEmulator: step, HOST and thread traps, jobFailed, conditionText, FAILED and early FAILED,
NUMERIC DIGITS 18 in start; Grid~ticker NUMERIC DIGITS 18; module_version on every class), `src/GridProcess.cls`
and `src/ClusterPart.cls` (module_version only), `bin/grid-emulator.rex` (job errors, default EXPECT-NOT, a wait
for backups to stand down, COMBINE guard), `tests/run_tests.sh`, `README.md`, `integration.json`. New:
`examples/StepJob.cls`, `examples/step_ok.csv`, `examples/step_raise.csv`, `examples/step_long.csv`,
`examples/job_error.scn`, `examples/job_error_expected.scn`, `examples/heartbeat.scn`, `tests/unit_jobs.rex`.
The same changes on dev1 passed Autobuild (run 20261209T233205Z, all sections); that run was not published,
because dev2 already existed.
