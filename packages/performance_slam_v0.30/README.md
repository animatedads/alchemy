# Performance SLAM v0.30 — measured stroke-timing feedback

An isolated development experiment on the fourteen-cue v0.28 commentary trial. The production baseline remains v0.27. The purpose is better synchronisation of expressive movement with the existing accent timeline, not the selection of new source gestures or the invention of sign-language signing.

## What changes

1. Measure shoulder-relative wrist movement in the **final**, guarded 25 fps track using the existing rig calibration and forward kinematics in genuine ooRexx. Smooth the squared displacement of both wrists over three adjacent intervals. Measure peak timing within the primary stroke **and** across the whole cue, plus wrist travel.
2. Generate bounded timing corrections from those measurements. Keep source and preparation clip identities, active stroke durations, source anchors, expression selections and accent timestamps fixed. Experiment with warping the stroke, shifting onset, and lengthening body-only joins. Limit onset shifts to 320 ms earlier / 240 ms later, preparation source speed to 0.5–1.5x and body joins to 280–960 ms, bounded by the cue. Constrain anchor warp against excessive source speed and additional static holds.
3. Apply a hash-pinned, narrow overlay to the v0.28 ooRexx composer. Repeat the original collision and trajectory filters. Measure the reconstructed final track, not the intended timing. Compare four initial schedules, a per-cue combination, and a refinement of the best first pass.
4. Reject any candidate that fails to improve mean stroke timing, worsens mean whole-cue timing by over 40 ms, retains under 90% of total wrist travel, or retains under 60% of travel in any cue. Score survivors using stroke error + 0.35 × whole-cue error + 150 × lost total travel fraction. The hybrid independently requires at least 75% per-cue travel before full recomposition and qualification.

No source video, private motion or expression libraries, source identity keys, generated tracks, audio, rigs, or player assets belong in this package. The evidence records aggregate metrics and cue numbers; the regenerated player remains local. No sign-language corpus has been processed.

## Reproduction

Requires the Alchemy genuine ooRexx runtime with `json.cls`, Node.js, shell, and the locally reconstructed v0.28 trial using authorised private data. Rebuild the v0.28 trial first following its README. The v0.25 player must be prepared separately with locally authorised rig and hair assets. The native implementation here does not require Python. Output directories are ignored by git.

```sh
node tests/test_policy.cjs
sh rebuild_feedback.sh
sh prepare_player.sh tracks/ph.json
winner=$(node -p "require('./work/selection.json').winner")
node tests/qualify_feedback.cjs player report /local/private/cohort/traits.json "$winner/measure.json"
```

The browser test needs Playwright and Chromium (set `CHROMIUM_PATH` or `SPARTICUZ_MODULE` if required). Optional `CAPTURE=1 FIRST_FRAME=0 LAST_FRAME=360` captures an identical 14.4-second visual comparison. No candidate is selected for display if the native selection falls back to the baseline.

## Results (same private fixture, 14 cues / 735 frames / 29.4 seconds)

| Metric | v0.28 | v0.30 selected refinement |
|---|---:|---:|
| Mean stroke peak error | 449.29 ms | 238.57 ms |
| Mean whole-cue peak error | 810.00 ms | 752.14 ms |
| Total shoulder-relative wrist travel | 1790.94 cm | 1721.69 cm |
| Relative total travel | 100% | 96.13% |
| Worst per-cue travel retention | 100% | 69.26% |

Measured stroke timing improved by 46.9%. The hybrid gives a useful alternative: 272.14 ms mean stroke error, 669.29 ms whole-cue error, 98.21% total travel and 90.96% minimum per-cue travel. The predefined score only narrowly prefers the refinement. Cue 2 loses about 31% of its wrist travel; some individual cues become worse in timing. This tradeoff is explicitly retained in the evidence rather than interpreted as an improvement in every gesture.

This is **in-fixture timing optimisation**, not a held-out evaluation or evidence of perceived naturalness, finger-shape validity, comprehension or generalisation. Wrist motion is a timing proxy, not a linguistic or expressive accuracy score. The v0.27 broad-pool results are not a like-for-like comparison. Keep v0.27 as the general-purpose baseline; evaluate the feedback on independent recordings and with human reviewers before promotion. The separate BSL/Auslan/NZSL/ASL project requires authorised, language-specific data and Deaf-led validation.

Actual Chromium 158 headless qualification of both versions: 735/735 frames with every sampled hand point in frame, zero collisions by the existing body-contact detector, no browser errors, all angular rate caps respected, hair attached to the head at every sampled frame. All 37,485 face-weight values and all expressive weights agree exactly between versions; 15,435 protected articulation values agree with the audio track. Ten distinct primary motions across fourteen cue selections, all fourteen expression events unchanged. The actual renderer agrees with the native stroke timing measurement. The timing changes deliberately target observed motion rather than the planned source-anchor error (which rises in the refined plan).
