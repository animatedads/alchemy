# Changelog

## 0.1 (2026-12-18, Claude (Opus 5.5), plan42-harvest chat; architecture Tom Dyer)

First version: nine articles, continuity corpus, target-pins corpus generated from the verification run of 18 Dec 2026, pinned sources.

## 18 Dec 2026, gaps article 0.2

Re-measured with the Plan42 dev9 candidate: raw fallbacks 78.0% to 16.4%, patterns 380 to 2,782, cross-project 37 to 191. G1, G3, G4, G5 closed; G2, G6 partly. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.2, 18 Dec 2026

Gaps article 0.3: qualifying harvest on the published Plan42 dev9 (raw fallbacks 16.4%, 2,793 patterns, 194 cross-project, 2 front-end failures, both Python 3.15 grammar); Bash and C status from Plan42 dev10. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.3, 21 Dec 2026

Gaps article 0.4: first C harvest (703 files, 47.2% raw, 1,172 patterns, 129 cross-project); G7 partly closed; G10 (libclang on Autobuild). Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.4, 21 Dec 2026

Gaps article 0.5: G10 closed (Plan42 dev18). Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.5, 22 Dec 2026

Gaps article 0.6: C harvest on Plan42 dev19 (node specification 1.4): 32.9% raw against 47.2%, 1,743 patterns against 1,172, 192 cross-project against 129; G2 and G7 updated; G11 (C include paths) and G12 (Python harvest not re-run) opened. Plan42 dev19 Autobuild run 20261222T113815Z-a08d60e15842-169ad633. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.6, 22 Dec 2026

Gaps article 0.7: harvests on Plan42 dev20 (node specification 1.5). C: 29.5% raw against 32.9%, 2,141 patterns against 1,743, 314 cross-project against 192. Python: 6.1% raw against 16.4%, 3,065 patterns against 2,793. G12 closed. G11 measured. G13 opened: tables made before dev20 hold wrong lifts. G14 (harvest memory) recorded as closed in harvest 0.1-dev3. Plan42 dev20 Autobuild run 20261222T195905Z-d912a52dc204-ebe30cb6. Architecture: Tom Dyer. Written by: Claude (Fable 5.2).

## 0.7, 23 Dec 2026

Gaps article 0.8: harvests on Plan42 dev21 (node specification 1.6, Autobuild run 20261223T012326Z-e4766f310ffc-4001ebd6) with harvest 0.1-dev5 (run 20261223T015135Z-2909884d2015-b12ad79e), every pattern written. Earlier tables marked unusable. G11 and G13 closed in harvest 0.1-dev4, G16 in harvest 0.1-dev5. G15 opened (the lower table is checked to compile, not to behave). Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.8, 24 Dec 2026

Gaps article 0.9: G15 closed for the nine third-party Python targets (harvest 0.1-dev6 behaviour check; Plan42 dev22, Autobuild run 20261224T071701Z-5d51eaf85f60-ecf20186; harvest dev6 run 20261224T071807Z-0f79dcf9f1e3-d431ff82). Harvests re-run on dev22; tables before dev22 marked unusable. Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.9, 24 Dec 2026

Gaps article 0.10: G15 closed for the CPython targets too (harvest 0.1-dev7, CPython 3.15.3 built from the pinned commit; Plan42 dev23, Autobuild run 20261224T095551Z-7caa5854b2d4-0d155e24; harvest dev7 run 20261224T095859Z-36d46043202a-de51b07b). Harvests re-run on dev23, Python read by the 3.15 front end; tables before dev23 marked unusable. Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.10, 24 Dec 2026

Gaps article 0.11: the C lower table checked against ChatGPT's Rexxmas C corpus (harvest 0.1-dev8, p42h_cwitness.rex; Plan42 dev24, Autobuild run 20261224T114327Z-e1ecb6b100da-6124d81d; harvest dev8 run 20261224T114453Z-1dd1c7a320f0-5626a779). Harvests re-run on dev24; tables before dev24 marked unusable. Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.11, 24 Dec 2026

Gaps article 0.12: Plan42 dev25 (node specification 1.9, Autobuild run 20261224T134908Z-77851032562a-6096d6bb); harvests re-run on dev25 with harvest 0.1-dev8 (unchanged); C raw share 37.8% to 28.8%; tables before dev25 marked unusable. Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.12, 24 Dec 2026

Gaps article 0.13: Plan42 dev26 (c2plan42 0.11, Autobuild run 20261224T161709Z-11cb6839cf06-95ff95ff); C harvest re-run on dev26 with harvest 0.1-dev8 (unchanged); C raw share 28.8% to 28.2%; C tables before dev26 marked unusable (integer literals from macros lifted as 0). Python tables unchanged (dev25). Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.13, 24 Dec 2026

Gaps article 0.14: G17 closed in harvest 0.1-dev9 (Autobuild run 20261224T175708Z-8c8c5e30c45f-b83f5dc7): unreadable front-end JSON is one file's failure, not the end of the run. Tables unchanged (made with harvest 0.1-dev8; dev9 changes only that error path). Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.14, 24 Dec 2026

Gaps article 0.15: Plan42 dev28 (node specification 1.10, Autobuild run 20261224T221633Z-b1f4c1b249ca-224e7fff); both harvests re-run on dev28 with harvest 0.1-dev9; tables before dev28 marked unusable; G18 (Rexx comparison) closed. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.15, 25 Dec 2026

Gaps article 0.16: Plan42 dev29 (c2plan42 0.13, Autobuild run 20261225T001145Z-d240be7b2053-2909fe04); both harvests re-run on dev29 with harvest 0.1-dev9; C tables before dev29 marked unusable. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.16, 25 Dec 2026

Gaps article 0.17: Plan42 dev30 (c2plan42 0.14, Autobuild run 20261225T141849Z-2f724c4c1c5d-37187d91); C harvest re-run on dev30; Python table stays on dev29. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.17, 25 Dec 2026

Gaps article 0.18: Plan42 dev31 (c2plan42 0.15, Autobuild run 20261225T205744Z-ffcb493e128b-806de459); C harvest re-run on dev31; Python table stays on dev29. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).

## 0.18, 26 Dec 2026

Gaps article 0.19: Plan42 dev32 (c2plan42 0.16, Autobuild run 20261226T000524Z-8d33854362d0-9d368c33); C harvest re-run on dev32; Python table stays on dev29. Architecture: Tom Dyer. Written by: Claude (Opus 5.5).
