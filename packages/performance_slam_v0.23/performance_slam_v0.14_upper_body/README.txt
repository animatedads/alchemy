PERFORMANCE SLAM v0.14 — upper body, independent head and hand gap repair
Architecture: Tom Dyer
Coding: ChatGPT (GPT-6.2)
Review input: Grok
ooRexx/Python bridge: Josep Maria Blasco
Existing X Bot, Face Cap, skin option 4 and v0.13 camera setup retained.

RUN ON openSUSE
  Source the estate's rexxenv.sh; sh run.sh
  Open http://127.0.0.1:8765/
  Controls: Play, seek, lead, device offset, Expression emphasis.
  Three.js 0.184.0 installed by npm ci when missing.

CHANGES FROM v0.13
- Same 4 source cuts, 196 face samples at 25fps and 98 native pose samples
  at 12.5fps, 7.84s audio, identical camera, skeleton and head mount.
- Source shoulder axis from camera-space pose world landmarks directly
  determines chest yaw/roll. Distribute orientation across Spine,
  Spine1 and Spine2 (32%, 66%, 100% cumulative gain). Compensate parent
  rotations when calculating arms, so directions and bone lengths stay
  unchanged. No inferred hip pitch: hips are substantially occluded.
- Rigid orientation from source MediaPipe facial transform applied to
  head independently of the chest, 85% quaternion gain at 25fps.
  No double torso rotation. Renderer only converts world to local.
- Bounded x/y body-root offsets computed by ooRexx to fit captured head
  and limb frame positions, preserving the fixed camera. Maximum +/-8cm
  per axis; same-cut smoothing; constrain source-visible wrists. No bone
  length change. Approximate measured silhouette, not per-limb IK.
- All 144 observed hand-side frames retain measured palm and segment
  directions. Missing frames: 19 bounded interpolation estimates
  (same-cut observed-to-observed separation <= 400ms); 6 nearby
  estimated finger shapes (within 240ms of same-cut observation);
  13 coarse pose-derived palm orientations (minimum landmark visibility
  .55, basic geometry sanity checks, no measured finger articulation);
  14 unobserved bind/rest samples. Nearby estimates use a coarse palm
  when available. Estimate flags never count as observed training data.
- Expression emphasis is optional and OFF by default. Two ooRexx-
  generated tracks: exact original 51 captured weights, or +35% on
  measured brow lifts and up to +18% on measured smiles, tapered to
  zero by jawOpen=.25. No jaw, articulation, blink, gaze or squint
  changes. This isolates facial gains from the movement experiment.
- No independent shoulder shrug, desk constraint,
  full screen-space IK, clothing or body skin replacement in this cut.

QUALIFICATION
  rexx code/retarget.rex spec.json unanchored_motion.json
  rexx code/anchor_fit.rex unanchored_motion.json player/body_motion.json reports/measurements_unanchored.json
  node code/verify_retarget.cjs .
  node code/verify_profiles.cjs
  mkdir -p render
  node code/render_xbot.cjs .
  node code/browser_profiles.cjs
  node code/frame_space_check.cjs reports/measurements_v14.json

The software WebGL replay rendered 196 unique images; observed 392 arm
segment directions, 98 shoulder axes, 196 applied head orientations,
144 palms, 2160 observed finger segments, and 9996 facial weights
crosschecked. All 196 reference-visible wrists remain within the camera
frame; 621/655 reference-visible fingertip observations remain in-frame.
Mean wrist error is 33.96px (v0.13 about 37px). Estimated head centre
errors relative to the source are reported per shot in head_center_errors.json.
Browser checkbox test verified that the alternate profile changes
the rendered face without changing mouth articulation or arm positions;
Web Audio clock advanced in the browser. This is not a physical
hardware flash/pip timing or live TTS generation test.

The v0.14 triple comparison uses the source and v0.13 panel from the
prior aligned comparison (re-encoded) and the new v0.14 replay with exact
captured face weights. Original audio from the package, 196 frames.
See reports/frame_space_v14.json for projection errors; the head now
moves with the captured pose and fitted frame-space offsets. See reports/profile_integrity.json
and browser_profiles.json for evidence. README_v0.13_baseline.txt and
README_v0.12_baseline.txt describe earlier, superseded experiments.
