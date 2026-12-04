PERFORMANCE SLAM v0.16 — CROSS-PERFORMER A/B
Architecture: Tom Dyer
Coding: ChatGPT (GPT-6.2)
ooRexx/Python bridge: Josep Maria Blasco (upstream python.cls)

Same 12 seconds of WrestleTalk audio (56–68 seconds of the supplied
WWE Counter Programming AEW Pac Tribute Show WWE Return Plans WW.mp4,
source SHA-256 fceb8b1a05dbadb90e668f6bcd945f0b898a2cdb44837f2ae2db4d9f8e1196d8).
No movement from that video is used. Both characters share all 27 jaw/mouth
channels, from the v0.9 plain audio-only articulation track. Source facial
channels other than jaw/mouth, head, torso, arms and hands come from the
independent captured gesture windows in the Adventures and Naps (an) and
user-attributed Phoebe reference (ph) corpora. Identities not independently
verified. The X Bot/Face Cap rig and camera remain unchanged between profiles.

This is a deterministic database retrieval/retarget test, not a trained
semantic gesture generator. It uses six 2s slots, relative RMS and pitch
variation for intensity, measured reference motion, observed hand coverage,
window duration and repeat penalty for selection; time-warped motion placed
near the loudest accent, with 320ms crossfades. Short windows can hold at their
ends; fingers may use bounded estimates when unavailable, and no collision
solver or object reconstruction is implemented. Head and upper face are
captured movement, not inferred independently from speech. PocketSphinx
acoustic phone-loop timings are approximate, not word forced alignment.

A&N: 4 accepted of 7 candidate clips; Phoebe: 16 of 22. Gate requires
continuous 80ms pose rows, both valid arms, paired 40ms face samples and
at least five consecutive pose rows. Candidate metadata, retargeted windows,
selected plans, shared audio features and completed tracks are included.
No full training DB or video sources are duplicated here. Software WebGL
render: 300 frames per profile at 25fps; all 8,100 jaw/mouth comparisons equal;
at least one wrist position differed by >1cm in all 300 output frame pairs.
No browser render error. This does not measure gesture appropriateness or
lip accuracy against a transcript.

Replay: extract this package beside the existing v0.14 upper-body package.
With configured ooRexx environment, run:
  sh prepare_player.sh /path/to/performance_slam_v0.14_upper_body
  cd player
  rexx serve.rex
Open http://127.0.0.1:8765/?profile=an or ?profile=ph .
Each track plays the same excerpt with its own movements. The MP4
side-by-side comparison was rendered separately. The package reuses your
existing rig/skin, renderer support files and dependencies instead of
duplicating them. Node/npm are needed for web renderer dependency install.
This preparation wrapper was not run on openSUSE in this session.

Recompose from bundled reference movement and audio-only data (from the
package root, ooRexx with json.cls available):
  rexx code/compose_trial.rex config/an_compose.json
  rexx code/compose_trial.rex config/ph_compose.json
Regenerate the reference corpus export using code/export_candidates.rex
with an explicit database/profile/outputDir/calibration/names/mapping/tag
JSON configuration and the existing v0.15 SQLite schema, then
code/retarget_reference.rex SPEC.json OUTPUT.json. DB extraction calls
sqlite3 and NumPy through Josep Maria's python.cls; use the estate's
r13704+ interpreter and established bridge environment. These files are
supplied for ongoing development, not a standalone full capture pipeline.
The audio feature and phone-provider C sources and ooRexx speech controller
are included for provenance. The provided audio/phones.tsv is acoustic
phone-loop output, normalized to the 12-second audio duration.
