# Performance SLAM v0.22 — semantic performance

Architecture: Tom Dyer  
Coding: ChatGPT  
Existing ooRexx/Python bridge: Josep Maria Blasco

## Trial

One user-supplied synthetic voice reading the supplied poem, 29.4 seconds,
on the existing X Bot + Face Cap body and fixed camera. Two independently
selected movement profiles: Adventures and Naps, Phoebe. No source-video
replay, voice imitation, identity synthesis or new source-media training.
This experiment uses the existing measured reference motion libraries.

80 supplied words aligned using a transcript-constrained PocketSphinx
JSGF grammar. Token order is validated in ooRexx. Word boundaries are
acoustic estimates, not independent ground truth. The complete alignment,
transcript, grammar, pronunciation additions, and existing audio-derived
phoneme/feature/face tracks are included. The old-ABI native word provider
is included as source; the aligned data is supplied to avoid requiring
the decoder for replay or movement rebuild. Acoustic model and dictionary
were obtained from cmusphinx/pocketsphinx model commit recorded in report.
No standalone Python files are introduced.

The 14 contiguous lexical spans in config/semantic_cues.json describe
intended rhetorical affect, desired gesture category, target energy,
height/asymmetry, accented word, and facial blendshape deltas. These
interpretations are authored for this poem; they are NOT a trained
general-purpose semantic classifier. The reusable ooRexx composer
anchors them to aligned words, chooses from each profile's observed
motion candidates using normalized measured movement traits, hand-shape
category, coverage, duration, prior use and acoustic level, and retimes
the captured trajectories. The face preserves phonetic articulation;
smile/frown/dimple are expressive and are attenuated during articulation.
The body/head is driven by the selected reference movement, not the
speaker's likeness. The semantic face gains are profile-specific.
A controlled acoustic-only ablation uses identical audio and slots:
8 of 14 Adventures and Naps and 13 of 14 Phoebe choices differ.

The A&N source library has only four candidate windows, ten exact
desired hand-shape matches and four fallbacks. Phoebe has 100 candidate
windows and 14 category matches, with 13 unique selections. These
categories are heuristics, not a guarantee the original gesture conveyed
the poem's meaning. Neither selection count nor semantic agreement
guarantees naturalness.

## Motion constraints

The inherited v0.18 proxy collision correction and v0.21 trajectory
planner run on both 735-frame, 25 fps tracks. Hard per-step local
quaternion rate caps are 180/300/400/540 deg/s for clavicle, shoulder,
elbow and wrist. A&N uses an 8-frame centered smoothing half-window;
Phoebe requires 12 after the initial search failed at 22.88 s.
The offline candidate search uses full available track and wider
candidate neighborhoods; these are not demonstrated live latency figures.
Acceleration is penalized, not hard-limited. Clavicles are static.
Collision tests use proxy capsule/box geometry, not true continuous
mesh contact or hand-hand/self collision. No claim of perfect anatomical
hand or finger motion. The preview is rendered using software WebGL.

## Replay on openSUSE

Extract beside original v0.14_upper_body, v0.16_cross_performer,
v0.17_gesture_fidelity, v0.18_character_collision and
v0.21_trajectory_director under their original directory names.
Activate estate ooRexx environment (including json.cls). Ensure npm
is installed. From this package root:
    
    sh prepare_player.sh
    cd player
    rexx serve.rex

Open http://127.0.0.1:8765/?profile=an or
http://127.0.0.1:8765/?profile=ph. The fixed camera avoids confounding
the movement comparison. Director cut plans remain a separate activity.
Player source was exercised in the software-rendered trial; this
openSUSE preparation wrapper has not been exercised on the user's PC.

## Rebuild

Build the previous collision and trajectory native kernels using
their original packages' instructions. Then, with ooRexx environment:

    sh rebuild.sh

This rebuilds semantic plans from the supplied audio and aligned words,
the acoustic-only comparison, collision-corrected tracks and qualified
tracks. No re-download of source videos is necessary. All new tracks,
configuration, semantic plan reports, and source code are supplied.
Previous licensed rig and motion data are deliberately reused by reference.
