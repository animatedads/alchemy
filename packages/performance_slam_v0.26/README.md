# Performance SLAM v0.26 — learner collection readiness

Architecture: Tom Dyer. Engine coding: ChatGPT.

This is a **read-only inventory and contract audit**, not a new trained
performance. The frozen v0.23–0.25 playback, ooRexx controller, captures,
collision qualification and hair are unchanged.

## Learner delivery status (2026-12-05)

Reviewed the Learner v0.2.1 source at commit
`58b985b570e111c763061ebdcb1255a23d5900fb`, especially
`docs/CONTRACT.md`, `src/LearnerBody.cls`, `src/LearnerFace.cls`,
`src/LearnerRun.cls`, `src/LearnerEvaluate.cls`. The source is in the
learner's independent Autobuild submission. It is not the generated
corpus. The trained `libraries/p-<12 hex>/` exports on the workstation
were not available in the engine environment, Library search or repo.
Do not claim a candidate count from the new corpus without them.

The learner sends source landmarks and source-side traits, expression
events, measured articulation and listening behaviour; it does not yet
supply the frozen engine's Mixamo movement docs. The catalogue identifies
profiles using opaque references; the original source identity mapping
stays with the learner. Missing selected reference in a supplied
authoritative library root means withdrawn. Never fall back to a named
or withdrawn person's motion library.

## Exact interface delta

Keep the v0.23 engine interface frozen and introduce a versioned adapter
rather than silently mixing these measurements. Review of both source
implementations gives the following distinctions:

| Trait | v0.23 engine source audit | Learner v0.2.1 |
|---|---|---|
| Height | shoulder-centred, shoulder widths, mean of both wrists | same concept |
| Wrist speed | mean of both wrists in shoulder widths/s, 80 ms sampling | maximum wrist speed in metres/s, 3-frame smoothing |
| Asymmetry | total absolute left-right travel difference / total travel | mean per-frame speed-difference ratio |
| High fraction | individual wrist at/above shoulder, divided by twice frame count | any wrist above shoulder minus 0.25 width, per-frame |
| Near face | individual wrist above shoulder and within one width laterally | any wrist within one width of nose in 3D |
| Hand coverage | observed hand sides / (2 * frames) | frames with either hand seen / frame count |

The old retargeter is the engine's existing
`performance_slam_v0.17_gesture_fidelity/code/retarget_reference_ik.rex`
and calibration, not a fork to be maintained independently. It reads
full shot-local capture rows, validated hand associations, face/head
data and calibrated bone metadata. The new NPZ gesture export lists
arms/hands/timestamps, not the full capture rows. Do not synthesize
missing head, torso or finger observations to force compatibility.
A cohort adapter must use the retained private capture landmarks or an
explicitly extended export. Recompute canonical source and rig traits
from the same rows; qualify rate, collisions, visibility and continuity.
Keep old and new candidate pools separate until the definitions agree.
Use the new opaque clip IDs or an immutable versioned mapping; never
renumber or overwrite existing clip IDs. Private source provenance and
deletion mapping belongs with Learner; the adapter must carry opaque
source/capture/track anchors and reject orphaned candidates without
leaking the raw media hash/URL.

Articulation: replace all-phone guessing with transcript-constrained
alignment where possible. Validate exact 51-channel order, learned
ranges, held-out phone/viseme/neutral RMSE and sparse-phone fallbacks.
Listening: separate capture-backed variations for active listening;
never recycle speech-linked movements as idle animation.
No identity or source text is emitted by the audit.

## Inventory command

For an actual transfer, privately copy only the generated opaque
`libraries/` tree (summary, viseme/expression/candidate/evaluation
JSON, gesture-motion NPZ). Do not publish it to the public repo or
transfer the learner's private identity key or video/audio. The
following is an offline test command, not the production engine:

    node tools/learner_inventory.mjs --libraries /path/to/libraries ../performance_slam_v0.23/performance_slam_v0.22_semantic_performer/audio/audio_performance.json

Optional final argument: an anonymous p-reference. A missing root is
reported as "export-not-present", not zero motions. The checker reports
counts, listening/face minutes, articulation coverage, held-out RMSE,
shape breakdown, and consistency checks across summary/candidate/NPZ
keys. NPZ key inspection does not validate tensor contents or prove
retargeted motion quality. The field rendererQualifiedCandidates is
always zero: it is deliberately separate from observedCandidates.

## Repetition and meaning-match baseline

The actual published v0.22 and v0.23 plans for the same 29.4-second
14-phrase fixture give:

| Candidate pool | Distinct primary selections | Repeat selections | Repeats/min | Shape match |
|---:|---:|---:|---:|---:|
| 4 | 4 | 10 | 20.41 | 10/14 |
| 100 | 13 | 1 | 2.04 | 14/14 |

Repeat = any primary clip selected again within the performance.
Shape match is the current composer proxy, **not** a human judgement
of naturalness or intent. Preparation clips are excluded. Compare
like-for-like profile, text, audio and planner; favour varied qualified
motions over repeat penalties that force inappropriate gestures.
The new data must also be assessed on unseen text, phrase semantics,
and source-video-held-out recordings.

    node tools/learner_inventory.mjs --legacy ../performance_slam_v0.23
    node tests/test_inventory.mjs ../performance_slam_v0.23

Evidence: `evidence/legacy_inventory.json` uses the actual plans,
and `evidence/inventory_tests.log` records 13 passing checks.
Synthetic fixtures cover the audit only and are never accepted as
trained movements. No new performance was rendered or qualified.
