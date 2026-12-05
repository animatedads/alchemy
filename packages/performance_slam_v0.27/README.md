# Performance SLAM v0.27 — spoken-word emphasis and moving preparation

Architecture: Tom Dyer. Implementation: ChatGPT, Alchemy Project.

Additive increment; v0.23 remains the frozen A/B motion baseline, v0.25 the
hair/rig overlay, and v0.26 the learner inventory. This is expressive spoken
performance, **not** a signing-language translation or validated BSL/Auslan/ASL
resource.

## Changes

- Pick the same primary observed clips as v0.23 from the existing 100-candidate
  qualified corpus. A kinematic anchor estimates the strongest *interior*
  movement from calibrated shoulder-relative wrist travel (80 ms source
  sampling, three-interval smoothing). It is a motion-energy proxy, not an
  automatic annotation of linguistic meaning.
- Move that anchor towards the authored stressed word, with a continuous,
  two-piece source-time map and a maximum 1.5x relative speed-up on either
  side of the anchor. The collision and rate passes still have final authority.
- Fill suitable longer gaps with captured preparatory movements (minimum
  480 ms and semantic energy 0.42), respecting hand coverage, clip length
  and pose compatibility. Penalise reuse; do not generate hand landmarks.
- Apply the authored expression during the phrase, with a smooth 360 ms
  lead and 480 ms release around the accent. Keep the audio articulation
  channels exact, apart from the separate smile/frown/dimple corner channels.
- Reuse v0.25's head-parented hair, no new textures distributed here.

## Rebuild and qualify

Requires genuine ooRexx with `json.cls` and its dependencies on REXX_PATH,
a C++17 compiler, Node.js and the local reference fixtures in the earlier
packages. This increment was executed on ooRexx 5.3.0, SVN r13811, from
source revision c0188e0744c1803ee95abce50b72fe4df42f0225. The core runtime
was built and executed; optional curses/other extensions were not required.

```sh
./rebuild.sh
# If necessary, first prepare ../performance_slam_v0.25 with the authorised pack.
./prepare_player.sh
cd player && rexx serve.rex
```

`profile=ph` selects the Expressive Presenter; add `trial=before` for the
frozen v0.23 track with the same character assets. Legacy profile keys are
only internal selectors. The new display names are synthetic. The player
directory, generated tracks and intermediate results are ignored by Git.

For regression tests (Node Playwright with a local Chromium installation):

```sh
node tests/qualify.cjs player report
# Optional exact-frame captures from the actual A/B player:
CAPTURE=1 FIRST_FRAME=380 LAST_FRAME=735 node tests/qualify.cjs player report
```

Set CHROMIUM_PATH if Chrome/Chromium is not at /usr/bin/chromium; alternatively
use SPARTICUZ_MODULE pointing to the installed serverless Chromium module.
Tests measure actual shoulder-relative hand movement on the qualified rig,
full-hand framing, collision probes, joint limits, hair attachment, retained
gesture IDs and exact audio articulation values.

## Boundaries and provenance

New learner reports enumerate 1,483 gesture candidates and 46,091 expression
events for a larger profile; the actual exports remain on the workstation
and were not imported into this increment. This build uses only the existing
100-candidate reference fixture. Future imports must retain anonymised profile
IDs, per-sample provenance and permission/withdrawal status, and undergo
physical and perceptual qualification. No new source recordings, source
likenesses or private texture assets are distributed by this package.
Numbers are fixture-specific, not claims of naturalness or linguistic
correctness.

## Executed regression (same character and same audio, 29.4 seconds)

See `evidence/browser_qualification.json` for per-cue data from Chromium
158.0.8127.0. Both tracks: 735 poses, zero tested contacts, full-hand
framing in all 735. New track: 13 distinct primary sources, 14/14
requested shape matches, five preparation slots (4.96 s versus one /
2.08 s), 15,435 exact protected audio articulation values (21 channels
x 735 frames), changed expressive values in all 735 frames. All four
rate caps passed, and hair relative-matrix error <= 4.27e-14.

After physical qualification, measured mean peak-to-authored-accent
distance was 223.57 ms (versus 354.29 ms), 36.9% lower. This is an objective
wrist-motion proxy, not a listener rating. Individual cues do not all
improve; in particular "redefining" still has an 830 ms error, and
"story" retains 530 ms. These are useful targets for the next increment.
