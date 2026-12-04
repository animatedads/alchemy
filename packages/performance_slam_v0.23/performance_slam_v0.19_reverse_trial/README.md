# Performance SLAM reverse experiment v0.19

Architecture: Tom Dyer  
Coding: ChatGPT  
Existing ooRexx/Python bridge: Josep Maria Blasco

12 seconds of actual audio (00:00–00:12) from the user-provided
THINGS THAT DONT SIT RIGHT WITH ME AS A WOMAN fyp menvswomen wom.mkv.
User attribution Phoebe, not independently identified.
SHA-256 f9529216aaf75d110d29a0d5bd94ef1911b35333827705905a9f7210192a9be6.
Audio extracted as 16 kHz PCM16 mono.

Body motion comes exclusively from four measured v0.14 WrestleTalk/Ollie
gesture clips, retargeted with v0.17 endpoint IK (98 sampled body poses,
196 face/head samples). All four original clip IDs appear in the output
selection plan; one repeats. The five slots use relative audio RMS and F0
variation, source motion, reported hand coverage and duration. Source audio
descriptors were not stored with the four original clips and are explicitly
null. This is conditional retrieval and time warping, not semantic
gesture synthesis. No Phoebe video pose or landmark data was used in
this render. All 51 face weights come from newly computed audio-only
performance channels, jaw/mouth from plain articulation, remaining channels
from the v0.9 audio expression predictor. Articulation based on approximate
acoustic PocketSphinx phones, not transcript alignment. Models from upstream
PocketSphinx commit f20ff1b7a5db64c5e892a798479e20df86e79a35.

v0.18 collision qualification: 300 frames guarded; 0 remaining proxy
contacts; 0 fallback sides, peak wrist correction 24 cm. Browser rendered
all 300 at 25 fps; 15,300 exact audio-controlled weight comparisons; zero
browser errors or proxy collision hits. This is discrete capsule/box
qualification, not a mesh or continuous-time collision proof.

## Replay
Extract alongside v0.14_upper_body and v0.18_character_collision packages
under their original directory names. From this directory, with the estate's
ooRexx environment and npm available:

    sh prepare_player.sh
    cd player
    rexx serve.rex

Open http://127.0.0.1:8765/?profile=ollie .
The package includes the qualified track and 12-second audio excerpt;
no need to repeat extraction or capture.

## Recompose
Build the native kernel in the adjacent v0.18 directory once using its
build_kernel.sh. From this package root:

    mkdir -p work
    rexx code/compose_audio_face.rex config/compose.json
    rexx ../performance_slam_v0.18_character_collision/code/collision_filter.rex config/guard.json

Input audio performance data and retargeted reference windows are included.
Copy updated tracks/ollie.json into the prepared player to replay.
The render-only harness is included for optional software WebGL regression.
The original source audio feature/phone tools and expression model belong
to v0.16, and source-capture retarget code to v0.17.

This trial has been rendered here with software WebGL. The openSUSE
replay wrapper has not been exercised there.
