# Performance SLAM v0.24 — engine diagnostics / recovery checkpoint

Architecture: Tom Dyer. Implementation: ChatGPT.
Existing ooRexx/Python bridge: Josep Maria Blasco.

This is an additive diagnostic increment, not a replacement of the engine or
learner. The frozen v0.23 source and lossless payload remain at
`../performance_slam_v0.23` (original commit
`1666ce0124c60ebcb400d801efc3f13957225bd6`).
No private reference video, voice, transcript, stock models or new captured
motion is included.

## Why audit meaning and repetition separately?

A gesture sequence may use many distinct clips yet be semantically wrong.
Conversely, repeating a gesture can be justified by repeated rhetorical intent.
A good performance needs continuity, the right declared shape and timing,
and enough motion variety to avoid distracting repetition. Do not equate
animation smoothness, novelty counts, or a matching hand label with subjective
naturalness.

`code/audit_plan.rex` is a read-only ooRexx audit of a v0.22/v0.23 semantic
plan. It emits structured JSON:

- exact requested/selected shape matches, mixed fallbacks and other mismatches;
- unique principal clips, repeated and adjacent repeated clips, repeated clips
  used for changed requested shapes, and shortest start-to-start reuse gap;
- occupied stroke/preparation time, nominal hold-before/hold-after time;
- nominal accent inclusion in the selected stroke interval;
- per-cue phase metrics and repeated-clip evidence, with cue indices.

It rejects malformed, non-contiguous or overrunning phase schedules and
unknown/missing shapes. It does **not** modify planning, select new gestures,
measure actual joint motion during nominal holds, assert actual gesture accent
after qualification, infer private emotion, or autonomously certify human
acceptance. It does not penalize justified repetition or reward arbitrary
movement. The learner/engine contract is unchanged.

Run with current ooRexx and jq:

    sh tests/run.sh /tmp/slam-audit

The test uses five existing plans, two positive controls and five malformed-plan
negative controls. Evidence from the restored plans is in `evidence/`.

| Plan | Exact declared shape | Distinct principal clips | Nominal hold |
|---|---:|---:|---:|
| Phoebe v0.22 acoustic-only | 4 / 14 | 14 | 9720 ms |
| Phoebe v0.22 semantic | 14 / 14 | 13 | 12320 ms |
| Phoebe v0.23 semantic | 14 / 14 | 13 | 10240 ms |
| A&N v0.22 acoustic-only | 6 / 14 | 4 | 4320 ms |
| A&N v0.22 semantic | 10 / 14 | 4 | 3840 ms |

One 2080 ms preparation accounts for the v0.23 hold reduction. The same
principal clip is reused once, 9600 ms apart, for the same requested shape.
All 14 accent times lie inside their nominal stroke intervals. This does
not prove actual peak gesture alignment after the rate/collision guards.
The A&N pool is small; more corpus evidence is needed from the separate
learner stream. Arbitrarily increasing clip variety cannot solve the meaning
problem, as demonstrated by Phoebe's acoustic-only comparison.

## Recovery evidence (5 December 2026)

- Existing package remote head inspected at
  `b879aa5219d14dc756e3c98026b36ff61c03e161`.
- Saved v0.22 and v0.23 source archives recovered; every v0.23 archive manifest
  entry verified. The source and configuration match the frozen GitHub package.
- `hydrate_data.sh` and `restore_assets.sh` completed; all archive and eight
  local asset checksums passed. Both historic SQLite databases returned
  `ok` from `PRAGMA integrity_check`.
- ooRexx 5.3.0 r13811 built from the official trunk mirror. Blasco's bridge
  built from pinned upstream source using Python 3.9 headers and tested in
  embedded Python 3.12.16. See runtime/README.md.
- v0.23 author adapter passed the 14-phrase/80-word round trip and eight
  independent negative tests. The collision and trajectory rebuild completed:
  735 face frames, 368 body frames, zero remaining detected proxy contacts,
  zero fallback sides, rate peaks 0 / 294.663 / 399.978 / 530.563 degrees/sec
  against 180 / 300 / 400 / 540 caps. Plan, track, collision report,
  trajectory report and compiled cues compare exactly as parsed JSON with
  the saved v0.23 archive; all 735 face rows identical.
- Node dependencies restored, and the original ooRexx-hosted static player
  answered HTTP 200 on loopback. This is not a live TTS latency qualification.

The recovered browser player subsequently passed a fresh Chromium
smoke test (seven sampled wide-shot frames, including the preparation
and final stroke). No browser errors, zero proxy contacts, all sampled
hand points in frame; the browser independently checked the 735-frame
rate caps. See `evidence/browser-smoke.json`. Run the restored player's
`rexx serve.rex` on loopback and, with Playwright installed, invoke
`node tests/browser_smoke.cjs http://127.0.0.1:8765/ /tmp/browser-smoke.json`
with `CHROMIUM_PATH` set if needed. The recorded run used a private
headless Chromium binary because the environment's system executable
was missing. The smoke test is not a complete visual re-review.
