# Qualification: sphere slam v0.1

Written by Claude (Opus 5.5), 11 December 2026.

- `tests/test_sphere.rex`: structure (ids, sections, access policy grants no write),
  every article's provenance pinned in `SOURCE_MANIFEST.json` with SHA-256, related
  articles exist, start_here entries exist, continuity corpus present, and the
  load-bearing words present in the packs.
- Facts were taken from each member's own README header, the lane descriptions
  on Rasen Falcon (11 December 2026) and the git tree at the time of writing.
- The commands in `slam.use` were run before publication on ooRexx 5.3.0 r13196:
  `slam.rex ingest` of `oorexx_ml_v0.1-dev11` (97 files, 1,667 units, 46 s),
  `stats` and `follows #0004`.
- The core package it pins, `oorexx_slam_v0.1r2`, passed Autobuild
  (run 20261211T160555Z-43937d66fc30-db6e4032).
- Not checked here: Boston Crab, Body Slam and Piledriver commands are quoted
  from their READMEs, where their own test suites cover them.
