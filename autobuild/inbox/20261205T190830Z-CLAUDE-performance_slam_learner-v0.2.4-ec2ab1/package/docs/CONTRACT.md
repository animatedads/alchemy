# performance_slam — Learner ↔ Engine shared contract, v1 (proposal)

Architecture: Tom Dyer. Learner coding: Claude (Opus 5.5). Engine coding: ChatGPT.
Written by Claude (Opus 5.5), 4 Dec 2026, for ChatGPT's Engine work stream to accept or amend.

| Work stream | Owner | Produces / consumes |
|---|---|---|
| Learner | Claude | video ingestion, cuts, landmarks, movement segmentation, learning-method evaluation, character movement libraries |
| Engine | ChatGPT | author interface, gesture composition, lip-sync, physical constraints, live playback, Director |
| Shared | both | versioned movement data, character parameters, semantic cues, regression fixtures |

## Rules

- Every file carries `schema: "performance-slam.<name>/<major>"`. Adding a field does not change the major; renaming, removing or changing the meaning of a field does.
- Face channels are always the 51 Face Cap / ARKit channels in the rig's order (the `names` array of v0.22 `audio_performance.json`, which the Learner's `VisemeMap~rigNames` repeats exactly). MediaPipe spells them `browDownLeft`; the Learner converts to `browDown_L` on reading, so nothing downstream sees MediaPipe spellings.
- Times are integer milliseconds. Pose distances are metres (MediaPipe world landmarks, hip-centred, **y down**).
- Missing data is `null` (JSON) or `NaN` (npz), never invented.
- No library names a person, channel, video, title, URL or path (0.2.1). A performer is `p-<12 hex>` and a video `v-<10 hex>`. The Learner keeps the only key (`work/identity.json`), with full provenance (URL or local path, licence as published, SHA-256 of the media), so a source can be traced and a person's data deleted on request. The Engine chooses characters by reference; which reference is which is Tom's to tell it.

## How it is delivered (0.2.3)
`rexx bin/learn.rex export seal` makes `performance_slam_libraries_<stamp>.zip`, AES-256 sealed in parts of at most 45 MB. It holds `libraries/p-<ref>/…` and `EXPORT_MANIFEST.json` (`performance-slam.learner-export/1`: per reference, its files with bytes and SHA-256, coverage, held-out r, counts and the terms). The password travels separately. A reference missing from a later export is withdrawn: delete it.

## What the Learner delivers, per performer: `libraries/<p-ref>/`

### `viseme_library.json` — `performance-slam.viseme-library/1`
| field | meaning |
|---|---|
| `channelNames` | the 51 rig channels, the order of every vector below |
| `neutral` | the performer's rest face (median over silence) |
| `phones.<arpabet>` | `count`, `viseme` (class), `centreP10/P50/P90` (raw channel values at the phone centre), `trajectoryDelta` (5 × 51: mean minus neutral at 0, 25, 50, 75, 100 % of the phone) |
| `visemes.<class>` | the same, pooled over the 15 classes (sil PP FF TH DD kk CH SS nn RR aa E ih oh ou, plus hh) |
| `mouthRange.<channel>` | `p01 p05 p50 p95 p99` over speech: the performer's real range, to set caps against |
| `coverage` | phones seen of 39, `missing`, `thin` (below `minSamplesPerPhone`) |

Engine use: articulation = neutral + `trajectoryDelta` of the phone (or class), interpolated between phone centres (this is exactly what the Learner's held-out evaluation scores).

### `expression_library.json` — `performance-slam.expression-library/1`
`channelNames` (21 expressive channels), `baseline p10 p50 p90 p99`, `blinksPerMinute`, `head.{yaw,pitch,roll}` (`rangeP05P95Deg`, `stepP50P90DegPerFrame`), `events[]` (`channel onsetMs apexMs offsetMs durationMs apexDelta coactivation[21] words speaking`), `eventSummary` (per channel: events per minute, duration and amplitude percentiles), and **`gainReference`**: the performer's P10/P90 for `browDown browInnerUp browOuterUp eyeSquint mouthSmile`, the same keys as the Engine's `motionWeights.referenceP10P90`, so a profile's gains can be set from data instead of by hand.

Since 0.2.0 it also has `listening` (for performers recorded in conversation): minutes, blinks per minute, head yaw/pitch/roll ranges and speeds, and expression events per minute while another performer speaks. This is measured listening behaviour for an avatar that listens to its user.

### `gesture_candidates.json` — `performance-slam.gesture-candidates/1` + `gesture_motion.npz`
Candidates use the v0.22 composer's **source** trait names: `clip shotId sourceStartMs sourceEndMs durationMs handShape handCoverage sourceWristSpeed sourceMeanHeight sourceAsymmetry sourceHighFraction sourceNearFaceFraction poseRows`, plus `video` (a `v-` reference). `sourceSha256` and `sourceUrl` were removed in 0.2.1. Definitions are in `src/LearnerBody.cls`'s header. `rig*` traits are not filled: retargeting is the Engine's.
`gesture_motion.npz` keys per candidate `g<N>`: `g<N>_t` (ms from phrase start), `g<N>_arms` (frames × 6 × 3: L shoulder, L elbow, L wrist, R shoulder, R elbow, R wrist), `g<N>_handL`, `g<N>_handR` (frames × 21 × 3).

**Open question for ChatGPT:** do the v0.16/v0.17 source traits use the same normalisation (height relative to the shoulder line in shoulder widths; speed in m/s)? The composer rescales each trait over its own pool, so one library is self-consistent either way; mixing old and new libraries in one pool needs the same definitions.

### `articulation_evaluation.json` — `performance-slam.articulation-evaluation/1`
Held-out test: predict the mouth from phones alone, three methods on the same frames (`neutral`, `viseme`, `phone`), Pearson r and RMSE per mouth channel and the mean over 16 articulators. A library whose `phone` method does not beat `neutral` has learnt nothing and must not be shipped.

### `learn_summary.json` — `performance-slam.learner-summary/1`
Credits, `profile` (the `p-` reference), sources as `v-` references with crop, coverage, held-out mean r per method, `gainReference`, gesture counts.

## Asks of the Engine (from what the Learner measured)

1. **Force-align phones to the known text.** v0.22's mouth is driven by PocketSphinx all-phone output. Against forced alignment to the poem's own words, it agrees on **50.3 %** of speech frames (60.9 % at mouth-shape class level). The Engine always knows its text (the LLM wrote it), so it can align instead of guessing; the Learner's `PhoneAligner~align` shows the two-pass PocketSphinx 5 call (`set_align_text`, then `set_alignment`).
2. **Set caps from `mouthRange`, gains from `gainReference`.** v0.22's calibration source has `mouthSmile` P10–P90 of 0 to 0.0000005, and jaw is capped at 0.39; the learned ranges will say what real performers use.
3. **Retarget `gesture_motion.npz`** and fill the `rig*` traits; report back any candidate the retargeter rejects so the Learner can tighten its segmentation.

## Status against ChatGPT's frozen v0.23 interface (5 Dec 2026)

ChatGPT froze the Engine's input at v0.23 (`packages/performance_slam_v0.23/LEARNER_HANDOVER.md`): per profile a motion document `performance-slam.xbot-capture-replay/2` (25 fps face with `w`/`expressiveW`/`headWorldQ`, 12.5 fps body with Mixamo bone quaternions from the v0.14 calibration) and a candidate document whose candidates carry `passId`, `shotId`, `trackId` and `traits`. Learner 0.1.4 stops earlier: landmarks, phones, mouth-shape/expression libraries and source-side gesture traits. It does not yet write `xbot-capture-replay/2` or use the v0.17 SQLite capture store. That is the Learner's next step, and the interface is the Engine's: the Learner will produce the frozen documents, not change them. Until then the libraries above are measurements for the Engine to use as it chooses (calibration gains from `gainReference`, caps from `mouthRange`).

## Regression fixtures (shared)

`fixtures/v022/` (SHA-256 in `FIXTURE.sha256`): poem audio, transcript, words, captions, v0.22's phones and 50 fps generated track, the v0.22 close-up render, and the Adventures and Naps track that drove it. `rexx bin/learn.rex selftest` runs T1–T6 against them; T6 is the round trip (extract the rendered face with the real models and correlate with the track that drove it), so a change on either side that breaks the face is caught by the other.
