# Cloud Economics / Economic Workload Planning — LLM Gopher sphere v0.3-dev10

**Role:** durable architecture, semantics, evidence and continuation guidance for the Cloud Economics component. This sphere is **documentation**, not an executable authority.

Grounded baseline: `cloud_economics_v0.1-dev8.zip`, SHA-256 `8354043fc133ef9b6fdb593ec8d000e278e0748228224464b9ebb7feb485e735`, API `cloud.economics/0.1`. The source candidate was submitted to `animatedads/alchemy` using the Autobuild Git-branch protocol on 2026-10-23. The dev8 source has since been accepted into GitHub main. Dev9 code is separately on a development branch; its Python tests passed but the native ooRexx suite is not requalified.

## Architectural decision

Optimize the **cheapest valid completion of an intention**, not simply the cheapest advertised VM. Only rank candidates that passed the actual eligibility authorities. A quoted tariff does not establish capacity, identity, legal eligibility, a current node lease, a WLU reservation, a checkpoint, a transfer, or purchase permission.

Cloud Economics owns cost estimates, opportunity observations, economic comparisons, forecasts, paper commitments and their local ledger. It does **not** own Queue Fabric, Job-to-Node Allocator, WLU, Memory Fabric, Migratable Job, Connect Selector, cloud-provider credentials, legal/security/access policy, live provisioning, or accounting-system financial settlement.

## Lookup

```sh
gopher --profile cloud-economics context cloud-economics --full
gopher --profile cloud-economics open cloud-economics.start
gopher --profile cloud-economics search 'savings' --sphere cloud-economics
```

Profile: `profiles/cloud-economics.json`. Pack: `packs/cloud-economics/`. Articles: architecture, authority, observation, workload cost, migration, financial evidence, intentions, qualification and next work.

## Source and qualification

Source files and version-specific status are enumerated in `evidence/source-baseline.json` (dev8) and `evidence/dev9-reconciliation.json` (dev9). Run `python3 tests/test_sphere.py` for structural and source-inventory checks. This test does not prove Gopher index loading, live provider API retrieval, live status subscription, cloud purchase authority or accounting settlement. Such claims require independent qualification.

## Separation of financial claims

- **Forecast:** a modelled counterfactual, never a realized saving.
- **Paper commitment:** locally simulated decision, never real spending.
- **Observed consumption:** operational measurement without financial settlement.
- **Provider charge/invoice:** financial evidence with jurisdiction, currency and reconciliation status.
- **Realized saving:** only when compatible actual baseline and settled cost evidence are available. The dev8 runtime does **not** calculate this.

Unverified data remain labelled unverified; missing data remain absent, not zero.

## Dev9 observation and evidence contract (2026-10-29)

The dev9 package adds `cloud-cost reconcile-ingest`, `reconcile-report` and `reconcile-audit`. This is a read-only, exact-decimal, locally hash-chained observation journal for unmanaged baseline, metering, and caller-reported charge lines. Source input is explicitly `FIXTURE` or `UNVERIFIED`: even a syntactically INVOICED line is not authenticated by this observer. The reporter emits `UNVERIFIED_COUNTERFACTUAL_DELTA`, **never realized savings**. Any attempt to infer payment, provider billing correctness, an execution lease, or purchasing authority from this local journal is invalid. See `cloud-economics.financial-observation-dev9`.

## Dev10: native r13938 and real Grid Emulator contract (2026-12-12)

Added a genuine native ooRexx walk-forward error/skill gate; historical statistical skill is necessary for PAPER_HOLD but cannot authorize capacity or cash. New article `cloud-economics.forecast-walkforward-dev10` explains this contract. The portable GridJob scenario uses dev17's own JOB/KILL/PROBE/EXPECT, with residency enforced by the grid, not by an economic facade. New `cloud-economics.grid-emulator-dev10` distinguishes the passed native class test from an outstanding independent full-grid scenario. Dev9's exact-decimal observation and no-realized-savings boundary remain unchanged. See `evidence/dev10-native-and-grid.json`.
