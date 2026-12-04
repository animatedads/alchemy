PERFORMANCE SLAM v0.17 — PHOEBE WAVING HANDS
Architecture: Tom Dyer
Coding: ChatGPT (GPT-6.2)
ooRexx/Python bridge: Josep Maria Blasco (upstream python.cls)

Additive SQLite corpus from four user-supplied portrait clips, labelled
Phoebe by the user (source identity not independently verified). Actual
picture duration 258.466s. Native 608x1080 capture at 25fps face / 12.5fps
pose and hands; MediaPipe 0.10.32 and same three pinned task-file SHA256s
as v0.15. No source video files, detector binaries or rig assets included.
Native capture reports in report/capture_report.json; the database has
6,462 samples, 195 candidate gestures and 100 derived gesture_traits rows.
SQLite integrity and FK checks pass. Four-source import into a copy of
v0.15 was tested, repeat import no-op.

What changed:
- The old source-arm-direction retarget produced the right joint directions
  but wrong relative wrist endpoints on the differently proportioned X Bot.
  New two-bone geometric IK uses shoulder-centre and shoulder-width
  normalized captured wrist positions, preserves bone lengths and the
  captured elbow plane, and clamps targets to reachable extent. Full hand
  and individual observed finger direction retarget unchanged.
- Audits are forward-kinematics measurements, not motion-capture ground
  truth. Source hand shape coverage is actual matched hand-side landmarks,
  not an estimated pose. In the pilot, above-shoulder fraction rises from
  8.6% to the measured source 35.0%. In the new four-clip corpus, source
  and corrected rig both have 5.66% above shoulder frames, across all
  qualifying sequences; 36 sequences have at least one high-hand lateral
  reversal under the candidate heuristic. This is a subset label, not a
  verified wave classification. Finger observations 1,100/2,086 sides.
- Gesture traits stored in SQLite: height, wrist speed in shoulder widths
  per second, asymmetry, bend-change, high-hand reversal count, coverage,
  source/rig agreement. Frame-rate samples not independent statistical
  trials. Real angles estimated from MediaPipe, not measured externally.
- Selection mode expressly prioritizes lively raised-hand/reversal clips
  on accented audio slots. Coverage >=35%, clip duration 560–1600ms;
  54 eligible and 10 slots, no repeats if pool supports unique selection.
  Acoustic relative RMS and pitch variation do not imply emotion.
  Retargeted windows time-warps at near-native speed into 1.2s slots with
  160ms crossfade; exact per-source observations and estimated transitions
  remain distinguishable. Same audio-only jaw and mouth weights from
  v0.16, with independent captured facial upper-body sequences; no
  original WrestleTalk video movement. No collision solver, no semantic
  gesture prediction, torso shoulder-line model unchanged.
- Comparison changes both IK and the movement corpus/selection; it is
  not an isolated ablation of IK. Earlier pilot audit separately isolates
  the retarget change. Render and playback are software-tested, not on
  the user's specific openSUSE machine.

Reconstruction:
Extract beside performance_slam_v0.14_upper_body and
performance_slam_v0.16_cross_performer. With estate rexxenv.sh sourced:
  rexx code/compose_trial.rex config/pw_compose.json
  sh prepare_player.sh ../performance_slam_v0.14_upper_body ../performance_slam_v0.16_cross_performer
  cd player
  rexx serve.rex
Open http://127.0.0.1:8765/?profile=ph .
The preparation script reuses baseline assets (npm ci for Three.js).

To inspect: open corpus/phoebe_wave.sqlite, table gesture_traits.
Corpus import: back up existing DB, stop writers, adapt config/merge.example.json:
  rexx code/merge_reactions.rex config/merge.example.json
Paths relative to this package root; additive transaction, validates
complete passes and channel ordering, refuses profile/partial SHA overlap.
Replaying import into same destination with all sources present is no-op.
This merge is for the new shard containing gesture_traits.

To rerun extraction on the delivered capture DB: configure
config/export.example.json with correct baseline calibration/name/map paths,
then execute:
  rexx code/export_candidates.rex config/export.example.json
  rexx code/retarget_reference_ik.rex candidate_export/spec.json reference/pw_motion_ik.json
  rexx code/audit_motion.rex candidate_export/spec.json reference/pw_motion_ik.json candidate_export/candidates.json reference/pw_traits_ik.json
  rexx code/store_traits.rex corpus/phoebe_wave.sqlite reference/pw_traits_ik.json code/gesture_traits.sql
Source raw arrays are in SQLite, not duplicated in this ZIP.
For new capture, configure capture.example.json; run register.rex,
capture.rex, summarize.rex, profile_stats.rex with supplied schema from this
package root. Use Blasco python.cls with current ooRexx r13704+ and
MediaPipe 0.10.32; no separate Python controller.

Actual 12-second comparison result (v0.16 pilot versus v0.17):
- 300 frames each, 27 articulation channels, 8100 exact channel matches.
- Average selected source-clip observed-hand coverage 37.6% -> 84.0%.
- Rendered hand-side frames above shoulder line 3.5% -> 21.2%.
- Mean rendered wrist travel 1.687 -> 1.614 shoulder widths/second:
  travel speed did NOT increase in this particular passage.
- 6 -> 10 unique gesture selections, three of the four new videos represented.
- 298 unique revised JPG frames, zero browser page errors.
No physical hand-collision, fingertip-ground-truth or actual semantic
alignment claims. Raised hand and lateral reversals are kinematic evidence,
not subjective assessment of animation quality.
