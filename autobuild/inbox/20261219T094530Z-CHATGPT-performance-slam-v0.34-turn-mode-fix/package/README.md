# Performance SLAM v0.33 — concept-linked emphasis

Architecture: Tom Dyer. Engine code: ChatGPT. Learner work stream: Claude.

v0.32 composes explicit, caller-attributed speaker turns over the qualified v0.31
speaking track. It is not diarisation and never infers a speaker from the
avatar's jaw. The source profile remains an opaque reference. The role contract
is independent of English, BSL or another language; this release is the spoken
performance engine, not a sign-language model.

## Contract

`performance-slam.turn-timeline/1`: durationMs, turns (startMs, endMs, role).
A complete half-open, sorted, contiguous 40 ms grid is required. No gaps,
overlap of intervals or unspecified roles. Actual crosstalk is represented by
the explicit role "overlap", not overlapping records.

- **self / overlap:** preserve all 21 own articulation values in both face
  arrays on every frame. Blend body/head and non-articulation face into the
  speaking track. Caller must ensure the supplied own speech track matches
  the own voiced material, including overlap. No listener events start.
- **other:** release the previous mouth state within 160 ms. Ease the body
  and head to a specifically selected, collision-checked rest pose over
  720 ms; remove semantic emphasis cues. No other-speaker phonemes leak in.
  After the 160 ms gate, use only actually measured, qualified listener
  expression events. Missing or insufficient listener evidence produces the
  neutral fallback, not synthetic "learned" nods.
- **silence / uncertain:** same quiet mouth and rest policy; no new listener
  reactions. Transient facial reaction envelope fades to rest. Generic
  physiological blinks are separate, never semantic reactions.

The composer copies existing bone quaternions and uses the calibrated bind
pose where the source did not explicitly store a shoulder bone. It removes
the old safety certificate because a new trajectory has been composed.
Retest with the existing trajectory provider; do not play unqualified tracks.

`ReactionBank` uses the learner's 21-channel expression-library/1 format;
validates observed listening minutes, head/blink statistics, rates, source
event validity and coactivation. It admits only listening=true, speaking=false
events, never uses mouthPress or other articulation channels, deduplicates
nearby source moments, requires at least four eligible events, excludes the
last three selected events, and bounds total starts to 12/minute and each
primary channel to its measured rate. The coactivation is an apex snapshot,
not a captured trajectory, so it uses a conservative authored 45% envelope.
The p99 limit constrains added reaction energy. No new head nod is inferred
from aggregate head ranges; actual listening head trajectories are required
for that. The measured listener repertoire is not yet supplied.

`RestBlink` adds general physiological blinks in quiet periods, from the
general observed blink rate (or the listening-specific rate when qualified).
The authored bilateral five-frame envelope is rate-capped to 24/minute,
varied in spacing, requires 480 ms quiet, and has an offline 240 ms completion
window. This does not claim the actual source blink waveform. It changes
only the two eyelid channels after physical qualification.

## Reproduction

Requires ooRexx 5.3.0, estate json.cls, original v0.23 geometry and its built
v0.28 trajectory kernel, v0.31's local track and prepared local player.
No new dependencies on Python. All privately authorised inputs stay local.
Use paths with no whitespace. Profile mismatch, invalid turn coverage or
unsupported track schema fail closed. Choose a low-motion, low-jaw rest
frame from the actual visible, qualified pose sequence.

```sh
sh tests/run.sh
sh compose_and_qualify.sh /local/v031-track.json /local/turns.json /local/expression_library.json p-<opaque-ref> 538 /local/body_calibration.json /local/collision_rig.json /local/trajectory_kernel
sh prepare_player.sh /local/v031-player /local/v031-track.json work/run/final.json /local/author.wav
REST_INDEX=538 node tests/qualify_turn_player.cjs player report
```

Replace the opaque reference and rest-frame example with actual local values;
the rest-frame index is zero-based. Playwright/Chromium and original player
assets must be available for the browser gate; CHROMIUM_PATH or
SPARTICUZ_MODULE can be used. CAPTURE=1 enables frame capture. The browser test
is specific to the neutral-rest qualification fixture: when a real listening
repertoire is admitted, add distinct listening and transition qualification
instead of treating this fallback A/B as proof of repertoire quality.

## Evidence

The 29.4-second v0.31 author performance fixture was partitioned into
caller-authored turns for a controlled role test. The spoken audio remains
the original author track; it is not a real conversation or a diarisation
test. 362 frames are self/overlap and 373 non-own. The retained solo
expression library has zero qualified listening minutes. Thus no trained
listening event was falsely admitted. The synthetic policy tests exercise
admitted events, but are not a trained listener test.

All 735 final poses passed native geometry, collision and trajectory checks:
zero detected collisions and zero fallback limbs; 415 arm poses edited by the
trajectory provider. Same speaking track, same scene. The final player again
checks every frame. The rest pose is a selected qualified captured pose,
not a novel biological motion. Hands are stationary during fully settled
fallback; the idle blink pass prevents completely static eyelids. It is a
conservative placeholder until the actual podcast listening repertoire arrives.

The new head and arm transitions are bounded by the existing physical policy;
the whole head max step remains the v0.31 maximum (16.52 degrees) on the
fixture, not an improvement to that speech head path. Speech body joins may
be retimed by the native guard, so this version does not assert exact speech
body preservation at turn boundaries. Own mouth channels are exact.

The public repository contains only source, tests, documentation and aggregate
measurements. No character likeness, raw media, identity keys or private
learned libraries are published. In particular no Sign BSL content is used.


## v0.33 — selected concepts carried into emphasis

The new `ConceptEmphasis` stage joins an observed `TokenObservation` to its
canonical `TopicConcept` object and the explicit phoneme intervals aligned to
that token. Alignment uses the token index and source spelling; no text is
retokenised or rewritten. The selected concept reference stays attached to the
word and each generated cue through sampling.

A cue is emitted only when the observed token has a selected sense and
`conceptStore~concept(id)` returns that exact same object. An ambiguous sense,
an unselected word, a predicted `WordHypothesis`, or a same-ID foreign object
cannot trigger semantic emphasis. Style and strength come from an explicit
caller-authored concept profile. The emphasis peak comes from caller timing;
the concept alone does not infer stress or emotion.

The aligned phone objects remain separate and unchanged. This release does not
alter the measured phoneme-to-mouth articulation model or its 21 mouth/jaw
channels. The new sampler returns semantic cues for later performer mapping;
it does not claim learned facial, hand or body trajectories.

The performer boundary does not convert BSL, Auslan, NZSL or ASL into English.
A language-specific source must provide its own validated concept objects and
timing; the current Topic Follower integration test uses its accepted
`en-GB` observed-token interface and makes no sign-language accuracy claim.

The synthetic qualification suite runs with ooRexx 5.3.0 r13938. Autobuilder
also runs `tests/run_grid.sh` against estate GridEmulator v0.1-dev58; the
grid job checks class loading and the concept-cue handoff inside an MI. Neither
fixture measures trained performance quality.


## v0.34 — correct articulation mode at speaker turns

`ConversationDirector` now maps `self` and `overlap` to `own-aligned-speech`; `other`, `silence` and `uncertain` map to `neutral-or-authored-reaction`. v0.33 had these labels reversed even though its `speechEnabled` flag was correct. Regression checks now assert the articulation label for every role.

The integration pins were refreshed to accepted Topic Follower v0.1-dev7 and Grid Emulator v0.1-dev58. The semantic cue and phoneme tracks remain independent; this correction does not infer speech from the avatar or generate new motion. The local suite passed on ooRexx 5.3.0 r13938; Autobuilder estate execution remains the release gate.
