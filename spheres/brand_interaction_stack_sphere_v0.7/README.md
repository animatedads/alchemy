# Brand Interaction Stack Gopher Sphere v0.7

Authoritative project-continuity sphere for the provenance-preserving Brand interaction stack:

```text
Structured Response / Structured Utterance Producer candidate
        ↓
Structured Utterance v0.3
        ↓
Interaction Event v0.3
        ↓
Brand Interaction Effect v0.6
        ↓
Brand Journey v0.1
        ↓
Brand Journey Population v0.3
        ↓
Brand Intervention v0.2
        ↓
Brand Intervention Effectiveness v0.2
        ↓
Brand Intervention Governance v0.2
        ↕
Institutional Policy v0.8
```

Grounded roll-up: `oorexxapis(20260902-164522).zip`, SHA-256 `190c3e9f7b484cfccc3e0fa4fe7fe07e6f0d15838ae2024b028ccaffd9652830`.

Load with LLM Gopher v0.19-dev1 or later:

```sh
gopher sphere load brand-interaction-stack --override brand_interaction_stack_gopher_sphere_v0.7.zip
gopher --profile brand-interaction-stack context brand-interaction-stack
gopher --profile brand-interaction-stack open ops.brand.start
gopher --profile brand-interaction-stack lookup topic=causality --sphere brand-interaction-stack --corpus brand.lessons
```

The sphere records the wider Structured Response producer boundary, generation-time intent/information-use provenance, rich Interaction Event evidence, privacy lineage, Brand Interaction Effect cohort/statistical reasoning, journey continuity, Journey Population denominator/provenance ownership, non-executing intervention guidance, effectiveness confidence/guardrail rules, governance/Institutional Policy authority seams, qualification evidence and rebase procedure.

## Current compatibility note

The Sep-2 composition is not falsely described as fully green. Direct suites pass for Interaction Event v0.3, Structured Utterance v0.3, Brand Interaction Effect v0.6, Brand Journey v0.1, Journey Population v0.3, Effectiveness v0.2 and Governance v0.2 against Institutional Policy v0.8. Brand Intervention v0.2 currently stops in `test_cohort_quality_review.rex` because its v0.2 test/caller setup invokes `BrandJourneyPopulation~configureProvenance(...)`; Journey Population v0.3 moved upstream provenance ownership to `BrandJourneyPopulation~configureSourceProvenance(...)` and keeps the legacy full `configureProvenance(...)` method on `BrandJourneyCohortDefinition`.

That gap is continuity evidence and is deliberately retained rather than hidden.

This sphere is documentation/project-continuity authority only. It grants no customer-data access, sales authority, causal authority, Institutional Policy publication/deployment authority, Brand governance decision authority, Legal authority or execution authority.

## v0.2 continuation note

The 2026-10-23 library/GitHub audit found a first-class Brand Interaction Stack sphere already existed, so newer evidence work is folded into this authority instead of creating a competing sphere. v0.2 records Structured Response as the wider producer envelope, Cognitive Admission as a separate authority seam, and Structured Utterance Producer v0.1 as qualified standalone work pending repository/registry admission. The existing Brand Intervention v0.2 versus Journey Population v0.3 test/caller compatibility gap remains explicit until repaired and requalified.

## v0.3 submission-status note

Two missing-work items are now committed as immutable Autobuild submissions but are **not yet accepted** because no receiver receipt exists at this sphere update:

- Structured Utterance Producer v0.1 — submission `20261023T174500Z-CHATGPT-structured-utterance-producer-v01-3583dc`.
- Brand Intervention v0.2.1 Journey Population v0.3 compatibility repair — submission `20261023T180500Z-CHATGPT-brand-intervention-v021-jp03`.

Until receipts exist on `main`, the accepted stack remains unchanged and the v0.2 Intervention compatibility gap remains operationally open.

## v0.4 sphere-source qualification hygiene

v0.4 regenerates the source-tree qualification manifest and updates `tests/run.sh` to the current sphere version/articles. The prior v0.3 source commit is retained as history but is superseded because it inherited the old v0.1 test/version assertions and qualification manifest.


## v0.5 current-source note — 2026-10-29

The Sep-2 roll-up remains the latest whole-stack executable baseline recorded here. Git main is ahead of that baseline because the 2026-10-23 manual catch-up publication copied pending source trees onto main while explicitly running no tests and writing no receipts.

Current development includes `structured_utterance_producer_v0.2-dev1` at `c4ebebcb0fc71e8a953e5946397460419597b41d`. It adds the typed domain payload `structured.utterance.production-result/0.1` without defining Structured Response common envelope fields. Independent exact-r13196 test request `REQ-00001495` is pending.

Cognitive Continuity v0.7 also corrects the earlier wording: Structured Response owns the common occurrence/result envelope; Brand and cognitive data are domain result payloads carried by it. Brand Narrative Directive v0.1-dev4 is now tracked as the downstream evidence-bound NO_DISPATCH handoff with publication authority NONE.


## v0.6 source-state correction — 2026-10-29

Structured Utterance Producer v0.2-dev1 is superseded before independent qualification. Source audit found eight eager ooRexx boolean guards, including five nil-test/object-message combinations that could raise Error 97 rather than return the documented fail-closed result. packages/structured_utterance_producer_v0.2-dev2 at commit faa81c230408c8954ded7669a3d0e57fee246ac0 replaces those with sequential checks and adds a nil-guard regression.

The public API remains structured.utterance.producer/0.1; the domain payload schema remains structured.utterance.production-result/0.1; Structured Response still owns the common occurrence/result envelope. Independent exact-r13196 qualification is tracked by Rasen Falcon request REQ-00002161. Autobuilder is offline, so this sphere makes no receipt or Autobuild-PASS claim.


## v0.7 — 2026-12-12
The supplied r13938 interpreter reproduced the exact dev4 split-package loader defect. Dev5 repairs explicit imports, passes local compilation/regressions and adds an estate dev17 synthetic resident-service scenario. Submitted via 20261212T105900Z-CHATGPT-brand-narrative-directive-dev5-1e8170; no receiver receipt or estate execution is claimed at authoring. See ops.brand.estate-qualification and ops.brand.current-source-state. This sphere update is a source-continuity candidate, not a new runtime authority.
