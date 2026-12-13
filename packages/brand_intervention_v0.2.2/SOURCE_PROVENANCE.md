# Source provenance

Brand Intervention v0.2 was developed on 2026-08-24 from the accepted `brand_intervention_v0.1` source in the user-supplied/current ooRexx API line, then qualified against the byte-preserving Journey Population v0.2 successor roll-up.

Current validation stack:

- `alchemy_objects_v0.8`
- `oorexx_crypto_v0.1`
- `interaction_event_v0.3`
- `structured_utterance_v0.3`
- `brand_interaction_effect_v0.6`
- `brand_journey_v0.1`
- `brand_journey_population_v0.2`
- `runtime_registry_v0.14`

The v0.2 semantic change is specifically downstream consumption of Brand Interaction Effect v0.6's independent `COHORT_QUALITY_GATE` and controlled cohort-quality reason codes. No empirical claim is introduced. Synthetic counts in tests remain fixtures only.

Authoritative validation roll-up SHA-256:

`f84722276fba402569fb4b1a2461420ecfe6ca80788959bb2ecdb47e83eb5eab`

Key nested payload SHA-256 values:

- `alchemy_objects_v0.8.zip`: `7683ed56ea99097226ea2f13f73305fb49919ba2ec822df2253ccfff59c6c073`
- `brand_interaction_effect_v0.6.zip`: `235f2ed40206b8571630e18d17bf781d973a319107122d90ba07c751a81a7a4f`
- `brand_journey_v0.1.zip`: `cebff32a3d40f9d820c245b33a14825ffbe0da4935ccd43a8a396e90a17d4bf8`
- `brand_journey_population_v0.2.zip`: `2d1e0b82686a44c369cabdbf6419d056a1545d03d0f59ede5c229518bb040ddd`
- `runtime_registry_v0.14.zip`: `b8748634f271f5389b9e7e4fd7089eda314b0eea90ab6e47151ae1de270c6209`

Supplied ooRexx runtime: Open Object Rexx 5.3.0 r13196 Internal Test Version.


## v0.2.1 compatibility rebase — 2026-10-23

- Source runtime semantics remain derived from Brand Intervention v0.2.
- The compatibility repair is limited to package/runtime generation identity, the cohort-quality regression's Journey Population provenance setup, dependency documentation and Autobuild integration metadata.
- Journey Population v0.3 provenance ownership is treated as authoritative: population owns upstream source/sampling/deduplication; cohort definition owns selection/inclusion/exclusion/outcome ascertainment.

## v0.2.2 complete compatibility repair — 2026-12-13

Receiver-owned v0.2.1 evidence is `autobuild/receipts/20261023T180500Z-CHATGPT-brand-intervention-v021-jp03.json`: manifest PASS, suite FAIL. The failing caller was `tests/test_confidence_weak_observe_only.rex`, which still used the pre-v0.3 population-level full `configureProvenance(...)` call. v0.2.2 applies the same ownership split already used by `test_cohort_quality_review.rex` and aligns the Runtime Registry generation assertion. Runtime intervention logic remains derived from v0.2.1 except for build identity `0.2.2`.
