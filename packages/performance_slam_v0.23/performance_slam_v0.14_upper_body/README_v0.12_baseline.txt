PERFORMANCE SLAM v0.12 — X Bot + Face Cap gesture trial
Architecture: Tom Dyer
Coding: ChatGPT (GPT-6.2)
X Bot: user-supplied Mixamo FBX; Grok suggested body pairing.
Face Cap: credited in the official Three.js r184 example; existing asset.
Surface maps / skin option 4: Grok, existing trial blend integration.
ooRexx/Python library bridge: Josep Maria Blasco.

This is a deliberately separate, runnable three.js trial. Existing performer
and flash/pip calibration are left unchanged. Original FBX unmodified.
No Blender merge or separate Python workload scripts. Three.js WebGL is
the renderer, ooRexx computes the local bone orientations and selects the
native frame times. No imitation of a specific person's visual identity.

BODY ATTACHMENT
The actual ASCII FBX is 8,081,153 bytes (cm units). It has 65 logical bones
and two continuous skinned meshes Beta_Surface and Beta_Joints. FBXLoader
also produces duplicated deform-node names, so bind lookup selects the
actual hierarchy rather than the duplicate leaf. The old head is not an
independent mesh. Loader welds position-equivalent triangle corners for
connected-island analysis ONLY, removes the single upper head shell
(1042 triangles), then indexes the remaining 27230 shell triangles.
All skinning attributes and all 20840 joint triangles retained. No changes
to source file, skeleton, neck joint or bind bone lengths.
Face Cap scene is attached whole to mixamorigHead, retaining original
grp_scale/axis transforms and eye and teeth hierarchy. Fit measured using
head-shell bounding boxes: scale 8.19059658 in FBX units, not an assumed
0.95. Face mesh has 2694 vertices; scene 4368 including teeth/eyes;
52 morph targets, 51 mapped active capture channels. Head skin option 4
unchanged. FBX color properties imported as invalid NaN; use intentionally
neutral slate robot surface and darker joint material, not a faux-human
body skin. Visible neck ball is intentional for this mechanical test.

CAPTURE REPLAY
Four selected intervals from v0.11 Ollie capture, trimmed to contiguous
reliable pose arms and detected faces:
  ollie-g31 173840–176000 ms
  ollie-g12 89440–91280 ms
  ollie-g28 162000–163840 ms
  ollie-g94 576320–578320 ms
196 actual 25 fps face frames, 98 alternate native pose frames at 12.5 fps,
7.84 s audio cut from source-aligned 16k PCM. No production video or full
original audio included. Source SHA in data/source_manifest.json.
Raw MediaPipe pose-world upper/forearm directions in camera space mapped
x,-y,-z to Three coordinates. Maintain X Bot bone length and convert to
local rotations via the parent world transform. Compute wrist palm length
and width basis, with explicit long-axis 180-degree roll correction.
Each observed hand finger drives its three segments using actual estimated
world directions. 36 local quaternions per body frame (two 2-bone arms,
two wrists, 30 finger segments); no skeleton scaling/translation.
144 observed hand-side frames; 26 held prior same-clip local hand pose;
26 bind/rest (missing before first observation). Missing hands are NOT
observations. No hold across clip boundaries; visual interpolation only
between consecutive observed hand poses and native body frames within a
single clip. Head, shoulders, spine and legs fixed at bind for this test,
facial morphs direct from capture (no emotion gain). Explicitly not a
trained TTS-to-gesture controller; no body collision / elbow / wrist limits
or desk IK yet. Camera-space pose estimates may jitter and not convey
true metric 3D position, particularly occluded fingers. Some hand or arm
poses can intersect the torso, and head seam/teeth are still provisional.
Future: calibrated torso rest, shoulder and head motion, arm collision and
finger limits, occlusion confidence, gesture timing and selection.

RUN ON OPENsUSE
Use the estate's normal rexxenv.sh (current ooRexx and upstream python.cls).
From unpacked directory:
  sh run.sh
Then open http://127.0.0.1:8765/
npm ci installs pinned Three.js 0.184.0 when absent (no large Blender
project). Use the prior node_modules/three installation if unavailable.
Run script invokes ooRexx static server (Python HTTP library via python.cls).
Controls: Play/Pause, seek, motion lead ms and device offset. The shared
Web Audio output clock drives the exact captured timeline. Default lead 0
because source is recorded, and reuses only a previously measured device
offset if present at the same origin. No new physical flash/pip measurement
performed; the previous player remains available for that.

REBUILD
From this directory with json.cls available:
  rexx code/retarget.rex spec.json player/body_motion.json
  node code/verify_retarget.cjs .
(The renderer QA harness is software-WebGL-only and expects Playwright,
Chromium and localhost static server on 8765. Set PLAYWRIGHT_MODULE and
CHROMIUM_PATH if necessary; create render/ first.)
  node code/render_xbot.cjs .
Code verification compared all 9996 exact facial weights, 144 palm
directions, 2160 actual finger directions. Browser verified 392 3D arm
bone directions, preserved lengths ~27.84/28.33cm, stable head anchor,
196 unique rendered frames and no page errors. Live Web Audio clock also
advanced in browser test. No hardware performance or physical A/V lag
claim. Separate comparison MP4 is 196 frames with 7.84s exact audio track.
