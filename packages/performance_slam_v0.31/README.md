# Performance SLAM v0.31 — measured speech articulation

An additive ooRexx articulation module. It runs on a guarded Performance SLAM
track without reauthoring the language, gesture selection, timing, hand
articulation, body, head motion or non-articulation facial channels. Only 21
jaw/mouth channels can change; smile, frown and dimple channels are retained.
The existing body/gesture engine is not replaced.

## Approach

- Load a locally retained learner 0.2.7 phoneme/viseme library with the exact
  51-channel face schema and opaque performer profile.
- Admit only alignment-qualified libraries with matching holdout evidence;
  compare neutral, pooled class centre, phone centre and five-phase phone
  trajectory prediction. A phone or viseme class must have 25 observations
  to be used. Reject missing, invalid or mismatched profiles and evidence.
- Align the *known* author transcript against the target 16 kHz WAV using
  PocketSphinx two-pass forced alignment, not unconstrained phoneme guessing.
  The wrapper checks the audio, transcript and learned library SHA-256.
- Use bounded joins and 65% learned articulation blend, respecting measured
  p99 limits on the learned target. The bilabial closure guard limits the
  learned jaw target for p/b/m. Short or unsupported intervals retain
  existing articulation rather than inventing movements. Refuse output if
  fallback exceeds 10%.
- The separate ConversationDirector class implements an explicit speaker
  state fence: self, other, overlap, silence and uncertain. Only sufficiently
  qualified listening profiles during confirmed other-speaker spans may
  request new listening reactions, with debounce and transition envelopes.
  This is tested policy, not yet a rendered conversational motion model.

## Reproduction

Requires genuine ooRexx 5.3.0, Josep Maria Blasco's in-process Python bridge
and the configured local dependencies for learner 0.2.7 (NumPy 2.3.5,
PocketSphinx 5.1.1 for this run). Use locally authorised material only. The
Autobuild learner artifact is recorded in
`autobuild/artifacts/performance_slam_learner/0.2.7/`.
The original runtime and bridge commits are recorded in the evidence.

Set LEARNER to the unpacked, locally configured learner directory, and
activate the ooRexx runtime (including its shared-library paths).
Paths passed to the Rexx command must not contain whitespace.

```sh
export REXX_PATH="$PWD/code:$LEARNER/src:$LEARNER/vendor:$REXX_PATH"
node tests/test_policy.cjs
rexx tests/test_conversation.rex

# Use an existing locally authorised, aligned cohort; no fetch or ingest.
rexx "$LEARNER/bin/learn.rex" learnone <private-performer-id>

mkdir -p work tracks
rexx code/align_text.rex "$LEARNER" /local/author/audio16k.wav /local/author/transcript.txt "$PWD/work/alignment.json"
rexx code/evaluate_retained.rex "$LEARNER" <private-performer-id> "$PWD/work/engine_eval.json" /local/profile/viseme_library.json

sh apply_articulation.sh /local/guarded_track.json /local/profile/viseme_library.json /local/profile/articulation_evaluation.json "$PWD/work/engine_eval.json" "$PWD/work/alignment.json" p-<opaque-profile> /local/author/audio16k.wav /local/author/transcript.txt "$PWD/tracks/ph.json" "$PWD/work/overlay.json"

# With the v0.25 player already prepared using authorised local assets:
sh prepare_player.sh /local/guarded_track.json tracks/ph.json /local/author/audio16k.wav
# Playwright and Chromium must be available locally.
node tests/qualify_player.cjs player report
```

Replace angle-bracket placeholders with actual private values before running.
The browser test accepts CHROMIUM_PATH and optionally SPARTICUZ_MODULE.
The generated track, media, profile and frame screenshots remain private.

## Qualification — 2026-12-07

A limited existing solo-recording cohort, not the incoming podcast pair:
6,405 aligned phones, 3,951 observed phone samples, coverage of 38 of 39
phones, five thin phones. Learner held out 1,465 frames. The exact engine
sampler was evaluated on 1,135 observed aligned speech frames (14
non-corner articulators); all 1,135 were covered.

| Predictor | Mean RMSE | Mean correlation |
|---|---:|---:|
| Neutral | 0.093282 | 0.000 |
| Class centre | 0.084770 | 0.244 |
| Phone centre | 0.083692 | 0.275 |
| Phone trajectory | 0.082723 | 0.289 |

This is an 11.3% reduction in RMSE against neutral and 1.16% against phone
centre. The deterministic split holds out the last 20% of each shot, not
independent speakers or entirely unseen videos. The same split was used to
select the method, so these are preliminary results, not a blind test.
The improvement is modest; it does not establish exact mouth movements
or guarantee surface/lip closure geometry.

The 29.4-second author fixture has 80 known words and 312 aligned phones,
29,390 ms covered. Unconstrained all-phone labels agreed with the forced
labels on about 51% of the forced-speech frames; agreement alone is not
ground-truth accuracy. The new articulation layer uses forced labels.

The original v0.28 guarded motion track was used for a controlled face-only
A/B in the original character player. Both passes tested all 735 frames. All body, head and
plan values and all 22,050 non-articulation weights in the final face
channel array were preserved exactly. Both passes had zero detected
contacts, full hand coverage in all frames, and a verified head-parented
hair transform. The overlay produced 620 phone, 21 pooled-class and 94
silence frames with no fallback, and exercised the bilabial guard on 26
frames. Maximum one-frame articulation weight step reduced from 0.3900
to 0.3745. This checks the actual browser playback, not only arrays.
The 13 policy test scenarios and the conversation policy tests passed.

The full v0.30 timing search was also rebuilt, selecting the same winning
refine candidate. Applying the new articulation to this candidate and
repeating both actual browser playback passes confirmed the same exact
non-articulation preservation, zero detected contacts, full hand coverage,
trajectory-rate caps, head-parented hair and zero overlay fallback. Thus
this overlay is qualified on the latest v0.30 gesture timing as well. The
close-up preview was made from the earlier v0.28 controlled A/B.

The full two-person podcast corpus was not yet available for this
qualification. Test new cohorts independently, including actual
turn-conditioned listening, before admitting new style libraries.
No source recordings, personal identifiers, identity keys, derived
learned profiles or private character assets are distributed here.
The separate sign-language project requires its own authorised source
materials and community validation.

See `evidence/articulation_qualification.json` and
`evidence/browser_qualification.json` and
`evidence/browser_qualification_v030.json` for aggregate measurements.
