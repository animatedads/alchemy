# Learner / engine handover

Architecture: Tom Dyer. Baseline and handover coding: ChatGPT.

## Scope directed by the Architect

Claude: examine and improve the learning method, ingest authorised
additional video, expand movement collection, measure held-out quality.
ChatGPT: author/voice/performer/director/motion-control engine. Neither
work stream changes the other's interface silently. Publish learner
iterations under independently versioned paths and return measured
comparisons to the frozen engine. This handover records the work split;
it does not assert that Claude has accepted a task or that a live
Rasen Falcon lane has been successfully created.

## Existing learner

v0.15r1/reaction.sqlite and v0.17/corpus/phoebe_wave.sqlite are full
historic capture stores. The v0.17 schema and tools manage sources,
capture passes, shot-local anonymous tracks, face/pose/hand observations,
framing, gesture windows and traits. BLOB format is documented in
schema.sql; preserve model hashes, source SHA, time, shot and track IDs.
Missing or repaired hands must not be promoted to observed training
examples. Do not use the motion profiles as person's identity classifiers.
Use source material with appropriate permission; avoid republishing
original footage/audio. Separate source clips/video IDs in evaluation
splits to prevent testing near duplicates seen in training.

## Frozen interface: version 0.23

The current composer reads two JSON documents per movement profile.

**Motion document:** schema `performance-slam.xbot-capture-replay/2`
(reference example v0.17/reference/pw_motion_ik.json).
Required: `durationMs`, `fps=25`, `bodyFps=12.5`, `names` (51
ordered rig channels from the fixture), `clips`, `frames`, `bodyFrames`.
Clip: stable `id`, `startMs`, `endMs`, `durationMs`,
`timelineStartMs` (concatenated reference time). 40 ms face samples,
80 ms body samples; consistent clip range and sample offsets. Face
samples have `headWorldQ` and channel-aligned `w` plus `expressiveW`;
body samples have `bones` mapping the existing Mixamo bone names to
finite normalized parent-local XYZW quaternions, `valid` flags and
`sourceMs`. Head world quaternion is independent of torso. Use the
v0.14 calibration; no assumption that Y Bot can reuse X Bot retargeting.

**Candidate document:** top-level `candidates` array; every candidate
`clip` resolves exactly to one motion clip; `sourceStartMs`,
`sourceEndMs`, `sourceSha256`, `passId`, `shotId`, `trackId`,
`durationMs`, `handShape` (open, point, mixed, closed-or-curled),
`traits` object with at least `sourceWristSpeed`, `sourceMeanHeight`,
`sourceAsymmetry`, `handCoverage`. Provenance anchors and coverage
come from the capture, not inference. Retain additional current
traits and observed hand/finger coverage. The baseline corpus and
X Bot reference data are in v0.16/v0.17; the actual v0.22 tests consume
v0.22/reference/an_traits.json and ph_traits.json. For any new profile
supply both documents, pinned rig/calibration and a named profile
parameter set; preserve existing clip IDs or publish explicit mapping.

**Author:** JSONL phrase event carrying exact text, intent, known affect
preset, shape, 0..1 energy, 1-based phrase-local accent word. v0.23
author_cues.rex validates and converts to semantic_cues.json; audio
provides articulation, timing and relative intensity. No rig weights
from the author. The measured movement corpus controls style; the engine
combines it with meaning and audio. Do not infer inner emotions or
replace the user's avatar with a person's likeness.

## Suggested learner bake-off

1. Establish coverage and quality per source and profile: shot cuts,
   single/ambiguous track, resolution, face/pose/hand/finger coverage
   and proportion estimated. Include A&N (four baseline candidates),
   Phoebe (100), Ollie and Luke as available/authorised.
2. Compare retrieval baseline against alternative segmentation,
   gesture phase inference and sequence learning methods. Report
   sample counts, held-out source-video split and reproducible seeds.
   Separate hand-shape label accuracy from natural gesture quality.
3. Preserve observed source trajectories, timing and calibrated joint
   metadata. Measure source-to-retarget error, continuity, gesture
   variety, repetition and unintended holds; repeated motion need
   not be evidence of good learning.
4. Run the frozen v0.23 phrase fixture and an unseen text/audio pair
   against each candidate library. Keep exact lip-sync, no unsafe
   frames, same rate caps, same camera, and no hand-through-body
   errors detected by the proxy guard. Deliver before/after comparisons
   and quantitative reports; do not self-certify naturalness.
5. Prioritise complementary source clips in A&N and the other
   movement profiles; do not manufacture variants to inflate coverage.

LLM API transport and live latency are engine-side open work. The
current word/gesture tests are offline; centered planning horizons
are not measured real-time buffer bounds.
