# Performance SLAM — v0.23 full engineering handover

Architecture: Tom Dyer
Coding: ChatGPT
ooRexx/Python bridge: Josep Maria Blasco
v0.23 review and author-cue proposal: Claude (Opus 5.5)

Rasen Falcon lane requested: **performance-slam** (engine and shared contract).
The Architect has directed a parallel learner/corpus work stream for Claude,
and continuing engine development by ChatGPT. This is the frozen v0.23
baseline, not permission to replace or merge either work stream unreviewed.

## What is here

Original versioned sources, configuration, archived numeric capture and
movement data, test fixtures, reports, full capture SQLite databases and
learned tracks for v0.14, v0.15r1, v0.16–v0.23. The original source layout
is preserved, including sibling-directory dependencies. The large data
files are split only for Git transport; the archive parts and every
unpacked file are SHA-256 pinned. Both SQLite databases are included
losslessly. No SDK, interpreter installation, node_modules, native build
outputs, raw source videos or rendered MP4s are in Git.

    sh hydrate_data.sh

This reconstructs the original data paths without replacing locally
modified files. The public repository omits stock FBX/GLB assets and
third-party reference audio/stills: LOCAL_ASSETS.sha256 identifies the
eight original files. The original downloaded trial packages contain them;
supply those archives locally if you need the historical previews:

    sh restore_assets.sh /path/to/previous/downloaded/packages

The v0.22 synthetic poem audio, derived facial track and its timing
fixtures are present. A complete v0.23 numeric/regression rebuild does
not require the withheld media. For browser playback restore the exact X
Bot and Face Cap models. Y Bot is separately supplied by the Architect
and checked by the v0.21/v0.20 scripts. No raw licensed models are
redistributed here.

## Developer entry points

* Learner: v0.15r1 and v0.17 `schema.sql`, `code/capture.rex`,
  `register.rex`, `summarize.rex`, `export_candidates.rex`,
  `retarget_reference_ik.rex`, `store_traits.rex`, and capture databases.
* Engine: v0.16 `perform.rex`, v0.18 native collision kernel and ooRexx
  coordinator, v0.21 rate-qualified trajectory planner and Director,
  v0.22 semantic composer, v0.23 author adapter and preparation composer.
* Shared learner/engine interface: LEARNER_HANDOVER.md.
* Test: source estate rexxenv.sh, install jq, C++17 compiler; then:

    cd performance_slam_v0.23_gesture_preparation
    sh test_author.sh
    sh ../performance_slam_v0.18_character_collision/build_kernel.sh
    sh ../performance_slam_v0.21_trajectory_director/build_kernel.sh
    sh rebuild.sh

See original READMEs for replay, requirements and limitations. Use
Josep Maria's `python.cls` for MediaPipe through ooRexx, not standalone
Python scripts or the old bridges. r13704 or later is the estate rule.
GPU placement uses the estate's supported providers, not mandatory GPU.

Baseline facts: 80 words, 14 cue spans, two 735-frame tracks. v0.22
Phoebe: 13 unique gestures, A&N: four candidates. v0.23 fills a 2.08 s
pre-stroke gap using an observed preparation clip; near-stationary
transitions 43/51 -> 3/51. 37,485 facial values unchanged. Both offline
tracks pass proxy collision and angular rate checks. True mesh contact,
continuous-time collision and live latency remain unqualified.
