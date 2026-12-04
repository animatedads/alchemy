PERFORMANCE SLAM v0.13 — camera / body framing trial
Architecture: Tom Dyer
Coding: ChatGPT (GPT-6.2)
ooRexx/Python bridge: Josep Maria Blasco
X Bot and Face Cap: existing assets from v0.12; skin option 4 unchanged.

Run on openSUSE using estate rexxenv.sh:
  sh run.sh
  Open http://127.0.0.1:8765/
  Play, seek, lead and device-offset controls as in v0.12.

Changes are restricted to renderer calibration. All 196 face frames and
98 native body frames, audio, hand validity decisions, bones, lengths,
skin and source timing are unchanged; body_motion.json is byte-identical.
The former head fitting method (aggregate scene bounds) left the actual
visible face too small. Merely doubling camera zoom drove wrists outside
the viewport. v0.13 applies a single global 1.75x head-mount scale and
a lowered mount (nominal visible chin at 150cm), so the neck does not
dominate the image. The body and its skeleton are not scaled.

The original 640x360 source was measured with MediaPipe Face Landmarker
via python.cls. Three manually estimated full head silhouettes per shot
(including hair / ears) expand the captured face oval. Fixed lens and
camera position per original cut match the median source head height and
centre, while minimizing visible arm joint projection error and applying
a strong penalty for wrist / fingertip clipping. Camera is NOT tracking
the head or changing within each shot. Viewport remains 16:9 on resize.
The four per-shot camera configurations are in player/framing.json.
See reports/framing_report.json for the numeric fit and original baseline.
A copy of the rejected camera-only fit is in data/framing/.

Measured representative visible head height increased from ~64–66px to
~129–147px at 640x360. 196/196 source-visible native wrist observations
and 614/655 source-visible fingertip observations are in frame in the
projection check (not a guarantee that the whole hand surface is visible).
A few fingers remain cropped. This is camera calibration, not exact
2D IK: differing body proportions, fixed torso/head, depth estimation
and absent desk constraints leave residual joint-position errors.
Consequently head position and arm placement are not frame-exact.
No new hardware playback or flash/pip measurement was performed.

Reproduce the renderer fit from preserved v0.12 geometry measurements,
capture coordinates and native raw landmarks (Node.js calculation of
projection only; no changes to the ooRexx motion controller):
  node code/fit_camera.cjs .
Source capture implementation: code/capture_framing.rex via python.cls
(use original aligned 640x360 reference MP4 and pinned Face Landmarker).
The source video itself is not included in the runnable package.

Rebuild motion if desired (unchanged):
  rexx code/retarget.rex spec.json player/body_motion.json
  node code/verify_retarget.cjs .
Player validation:
  mkdir -p render
  node code/render_xbot.cjs .
  (Chromium, Playwright, localhost static server on 8765 required.)

README_v0.12_baseline.txt records original asset handling and retarget
method; original head mounting and framing details there are superseded
by this v0.13 README. The accompanying comparison video contains the
same four cuts, 196 frames at 25fps, 7.84 seconds of aligned audio.
