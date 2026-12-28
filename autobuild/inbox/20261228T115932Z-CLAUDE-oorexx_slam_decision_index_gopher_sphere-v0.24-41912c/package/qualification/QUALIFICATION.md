# Qualification: slam-decision-index sphere v0.10

Architecture: Tom Dyer. Test written by Claude (Opus 5.5), 2026-12-20; updated 2026-12-21 for v0.2, v0.3 and v0.4.

## What is qualified

The sphere's structure only. `tests/test_sphere.rex` checks:

- sphere, access policy, profile and integration ids agree; the policy grants no write;
- every article: id matches its file name, section exists, summary over 200 characters,
  invariants present, every provenance entry pinned in `SOURCE_MANIFEST.json` with a
  64-character lower-case SHA-256, every `related` link resolves;
- every `start_here` entry exists; the continuity corpus has 6 or more records;
- the load-bearing words appear in the packs (board figures, kit commit, board SHA-256,
  HANG_ON reason codes, the triage shape, the credits).

## Local run before submission

ooRexx 5.3.0 r0, built from github.com/ooRexx/ooRexx (shallow clone, 2026-12-20),
json.cls from that build.

Result: `PASS slam-decision-index sphere: 13 articles, 9 continuity records, 16 pinned sources`, exit 0.
Negative check: one provenance SHA-256 altered by one digit gives FAIL, exit 1.

## What is not qualified

No SLAM decision code exists. The first real result will be the kit's own scorer on the
Home appliance test rows (plan step 2), recorded in `slam-decision-index.qualification`.
