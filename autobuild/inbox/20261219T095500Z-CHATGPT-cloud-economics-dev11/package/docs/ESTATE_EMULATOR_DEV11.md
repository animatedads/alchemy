# Cloud Economics / Grid Emulator qualification

## Runtime and ownership

The Cloud Economics implementation is native ooRexx `0.1-dev11` and uses the supplied interpreter **5.3.0 r13938** (extracted Ubuntu 24.04 deb). This is not an independent MI or MU implementation. The real `rexxos_grid_emulator_v0.1-dev17` owns MU/MI routing, residency, MI security, job scheduling, replay and failover. Cloud Economics only supplies a portable GridJob application fixture as an **economic paper workload**.

`tests/emulator/CloudEconomicGridJob.cls` implements Grid's documented `init(data,rows)`, `steps`, `zero`, `add(a,b)`, `compute(k)`, `report(v)` methods. Additive totals are permutation-invariant and do not depend on which MI completed a step. In particular, the model does **not** call `Grid~send`, open cloud credentials, use an external shell, or own an execution lease. The output is **PAPER_ONLY**, not a financial settlement or a measurement of actual provider spend.

`tests/emulator/cloud_economics.scn` declares UK and US MUs/MIs, cross-MU links, two portable jobs (a UK-resident and an ANY workload), a KILL of the UK job's live worker, an unlawful US probe, lawful UK probe, and `EXPECT` residency and failover lines. It must complete with `GRID SCENARIO PASS`. A missing emulator is a **qualification failure**, not a silent skip.

## Host command

Run on an Alchemy checkout with its native emulator dependencies installed:

```bash
export REXX_BIN=/path/to/rexx-5.3.0-r13938
export REPO_ROOT=/path/to/animatedads/alchemy
export GRID_EMULATOR_ROOT="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
bash packages/cloud_economics_v0.1-dev11/tests/emulator/run_emulator.sh
```

When the emulator runs in virtual time, `GRID_CLOCK=VIRTUAL GRID_SEED=42` is supported only in thread mode; do not claim process-mode virtual time. The real process-mode capability additionally requires the emulator's own Queue Fabric, native Foreign Runtime, crypto and grid dependencies. The Cloud Economics package does not vendor them or add fake substitutes.

## Independent local qualification

`tests/emulator/test_grid_job.rex` ran against r13938 and passed the actual GridJob class contract. It is not an emulator execution. `tests/qualify_forecast.sh` runs the native walk-forward, GridJob interface and CLI tests independently. `tests/run.sh` runs all existing package and native upstream integration regressions when provided their exact root directories.

## Security and evidence

- UK-RESIDENT inputs never enter US MIs in a valid Grid scenario. A cheap US quote must never override hard residency eligibility.
- Killing a live MI may cause re-execution but the emulator's fenced job journal, not economics, prevents double commitment.
- The grid fixture reports modeled savings only; it never posts to actual accounts.
- Walk-forward forecast MAE, confidence and historical sample provenance cannot confer capacity or purchase authority.
- Real provider billing/invoice reconciliation and actual financial settlement remain unqualified.

Set GRID_EVIDENCE_LOG to a destination file to retain the emulator transcript. The wrapper requires every positive EXPECT line and the grid PASS verdict. The isolated test_runner.sh checks wrapper behavior only.
