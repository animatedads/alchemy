# NoSQLServer columnar v0.93-dev5 — Grid integration repair

Architecture: user. Implementation: ChatGPT. **Source-only Autobuilder candidate** built from dev4; no production migration.

## Verified underlying dev4

The 12 December Autobuilder receipt for dev4 was FAIL, but its real-stack compile, sparse-layout test, adaptive dictionary test, SQL engine compatibility test, NoSQLServerSQL query + rollback smoke and standalone Grid Job test all passed on the build host. The final Grid emulator run failed because the JOB declaration omitted the explicit *class* token: `ColumnarJob.cls columnar_observations.txt UK-RESIDENT...` shifted the datafile field to `UK-RESIDENT`. It was **not a residency or failover assertion failure**.

## dev5 changes

- Correct the documented Grid v0.1-dev17 JOB fields: `classfile class datafile label parts rows`. Class now explicitly `ColumnarJob`.
- Add the input file's `station amount` header. The Grid runner strips the first line; every one of the 120 data records is now retained.
- Explicitly grant imported NoSQLServer/Alchemy packages, avoiding the compatibility-mode security bypass. The scenario requires a `SECURITY GRANT` and refuses `SECURITY NOTE`.
- Add a fail-closed portable Python preflight that verifies JOB positional arity, class definition, file existence, allowed UK/ANY label, positive partition/row counts, required package grants and the no-cross-zone audit.
- Add four negative controls (missing class field, missing data file, wrong label, missing grant), plus the **literal ooRexx Grid JOB parse grammar** r13938 acceptance.
- Add module_version/module_lastChanged metadata on the job.
- Retain the dev4 SQL engine `queryPatternLog` repair and dev3 adaptive P/R/D column codec and corruption checks.

## Evidence / qualification boundary

Local supplied ooRexx **5.3.0 r13938**: Grid positional-parser acceptance PASS. Python scenario preflight and four negative controls PASS. This establishes input correctness, **not** actual Grid failover, routing or tenancy. Previously qualified dev4 real SQL and job tests on host were run with ooRexx 5.3.0 r13762; this is not mislabelled r13938.

The Autobuilder contract's `sh run_tests.sh` **must** execute real NoSQLServer and Grid dev17 tests and cannot silently skip them. A PASS receipt is required to claim estate integration. Persistent SQLPort crash/WAL/concurrent writer and planner benchmarking still require independent tests.
