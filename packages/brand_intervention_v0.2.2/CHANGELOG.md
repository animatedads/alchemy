# Changelog

## v0.2.2 — 2026-12-13

- Completes the Journey Population v0.3 provenance-ownership rebase after the v0.2.1 Autobuild receipt exposed one remaining stale `BrandJourneyPopulation~configureProvenance(...)` caller in `test_confidence_weak_observe_only.rex`.
- Splits that regression correctly: source/sampling/deduplication provenance belongs to `BrandJourneyPopulation`; selection/inclusion/exclusion/outcome ascertainment belongs to `BrandJourneyCohortDefinition`.
- Repairs the latent Runtime Registry regression so package generation identity and the registry expectation both use v0.2.2 while API `brand.intervention/0.2` remains unchanged.
- Records the v0.2.1 receiver result truthfully: manifest PASS, suite FAIL at the stale confidence-only weak-signal provenance caller.
- Runtime intervention semantics, evidence modes, Service-as-Sales boundary, association-only outcome semantics and action-authority boundary are unchanged.

## v0.2.1 — 2026-10-23

- Repairs the v0.2 regression/caller assumption that `BrandJourneyPopulation` still exposed the pre-v0.3 full `configureProvenance(...)` method.
- Uses Journey Population v0.3 ownership correctly: `configureSourceProvenance(...)` on the population and `configureSelectionProvenance(...)` on the cohort.
- Keeps the cohort selection rule explicitly `UNSPECIFIED` in the evidence-quality regression, preserving the intended `COHORT_SELECTION_RULE_REQUIRED` failure and `COHORT_EVIDENCE_QUALITY_REVIEW` intervention path.
- Bumps package/runtime generation identity to v0.2.1 while preserving API `brand.intervention/0.2`.
- Adds root `integration.json` for Autobuild qualification against Journey Population v0.3 and current accepted dependencies.

## v0.2 — 2026-08-24

- Added explicit Brand Interaction Effect v0.6 cohort-quality awareness.
- A `WEAK_SIGNAL` caused by a failed cohort-quality gate now routes to `REVIEW_REQUIRED` with `COHORT_EVIDENCE_QUALITY_REVIEW`, rather than being treated as an ordinary observation-only behavioural signal.
- Added bounded objectives for explicit selection provenance, selected-unit missingness, unresolved eligibility, and reanalysis after evidence-quality review.
- Added negative constraints against behaviour change from cohort-quality-failed evidence, treating an analyzable subset as the source population, or inferring representativeness from sample size.
- Preserved the existing `OBSERVE_ONLY` path for confidence/effect weak signals whose cohort-quality gate passes.
- Qualified unchanged downstream Brand Intervention Effectiveness v0.1 and Governance v0.1 against the v0.2 API.
- Updated validation dependencies to Alchemy Objects v0.8, Brand Interaction Effect v0.6, Brand Journey Population v0.2, and Runtime Registry v0.14.

## v0.1 — 2026-08-23

- Added evidence-bound intervention reasoning above Brand Journey Population.
- Added explicit evidence-age / as-of binding.
- Added `BASELINE_ONLY`, `OBSERVE_ONLY`, `REVIEW_REQUIRED` and
  `REASONING_GUIDANCE` modes.
- Added bounded objective/avoidance/obligation proposals rather than canned
  customer-facing prose.
- Added sass/dismissiveness guidance which explicitly avoids teaching extreme
  apology as a default recovery mechanism.
- Added journey context-loss/repeat-burden recovery objectives.
- Preserved Service-as-Sales brand significance without creating sales
  authority.
- Added post-intervention outcome observation and population bridge for later
  association measurement.
- Added Alchemy disclosure/relationship support and Runtime Registry module.
