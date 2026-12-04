# Performance SLAM v0.21 — trajectory qualification and Director

Architecture: Tom Dyer  
Coding: ChatGPT  
Existing ooRexx/Python bridge: Josep Maria Blasco

## Separation

The performer selects gestures and builds an articulated movement target.
v0.18's collision filter supplies a feasible pose sequence. This new
trajectory layer plans over that sequence rather than rate-limiting
independent frames and repairing them afterwards. Director receives
the same speech-performance material and planned gesture slots plus an
explicit editorial brief, and writes an independent timestamped camera
cut plan. Camera cuts do not affect facial, skeletal or audio clocks.

## Trajectory filter

ooRexx owns configuration, frame clock, serialization and qualification.
The C++17 provider reuses the tested v0.18 collision geometry. At each
40 ms display timestamp it builds candidates from short-arc quaternion
interpolations, temporal target neighborhoods, and centered Gaussian
weighted quaternion averages. The centered target has an 8-frame
(320 ms) half-window. Neighboring candidates are generated over a
wider neighborhood; this offline search has the complete performance
available and is not a demonstrated 320 ms latency live filter.

Each candidate preserves all other joints and is tested against the actual
torso, head and fingers of that time. Dynamic programming selects a
low-error complete path with hard local quaternion rate limits (degrees
per second): clavicle 180, upper arm 300, forearm 400, wrist 540.
It explicitly penalizes velocity-vector differences and deviation from
the original/candidate target and original wrist/elbow positions.
Acceleration is penalized, not hard-bounded; the method uses a finite
candidate lattice with a single retained predecessor per candidate, not
a proof of global optimality or complete feasibility. It fails closed
if no feasible path is found. Final collision and angular rate checks
are repeated after serializing both sides. The browser independently
checks rate caps and individual display pose geometry. It rejects
unsafe poses or mismatched rate metadata.

Same 12-second v0.19/v0.20 performance, audio and body-specific calibration.
X Bot peak shoulder/elbow rates 894.0/974.8 -> 238.4/359.7 deg/s;
Y Bot 673.4/654.5 -> 242.2/385.7 deg/s. Y Bot shoulder RMS angular
acceleration 3234.5 -> 710.4 deg/s². Mean wrist deviation after the new
trajectory layer: X 1.12 cm, Y 1.14 cm. Both peak wrist deviation < 7.1 cm.
Both 300-frame tracks pass the proxy collision checks and rate limits.
All 15,300 face channel comparisons per track and head orientations
are exact; noncontrolled joints unchanged. Browser negative test
rejects a deliberately overspeed joint at 3200 ms. No new body or
movement-corpus data is duplicated.

Collision tests inherit the original approximations (bone-local torso
boxes and arm/hand capsules, shoulder socket exclusion, no hand-hand
collision, no continuous-time or full triangle-mesh guarantee). Rates
refer to parent-local shortest-arc quaternion rotation, not physical
torque limits, and the current clavicles are static. The default
parameters are engineering test values, not measured human limits.
Tracking projected fingertip/wrist points is not an occlusion test.

## Director activity

The explicit **forPurpose** brief defines the shot sequence and what
the audience should see. Director's **cutPlan** selects time boundaries
near requested gesture-slot transitions using actual acoustic RMS and
silence evidence. No semantic shot inference or autonomous LLM choice
of framing in this pilot. The chosen cuts are 4.40 s (actual quiet
pause) and 9.88 s (low amplitude but not classified as silence).
The opening and closing shots are front-facing; the middle shot is a
three-quarter angle. An independent camera interpreter consumes the
plan with zero influence on movement. Browser verifies 300 camera-only
invariant poses; all 12 tracked hand points were within the camera
frustum in all 300 frames. Camera shot planning can later use transcript
semantics, intent, reaction timing, gesture coverage and multiple actors.

## Replay on openSUSE

Extract beside the original v0.14_upper_body, v0.18_character_collision,
v0.19_reverse_trial and v0.20_ybot_trial packages under their original
directory names. Activate the estate's ooRexx environment. With npm:

    sh prepare_player.sh xbot
    sh prepare_player.sh ybot '/path/to/Y Bot.fbx'

Choose one prepared directory, then run:

    cd player-ybot
    rexx serve.rex

Open http://127.0.0.1:8765/?profile=ollie for the fixed shot or
http://127.0.0.1:8765/?profile=ollie&director=1 for the cut plan.
This wrapper has not been exercised on openSUSE; the actual browser
qualification here used software WebGL, the supplied assets and the
same source scripts. New tracks and plans are included.

## Rebuild

From this package root:

    mkdir -p work
    sh build_kernel.sh
    rexx code/trajectory_filter.rex config/xbot.json
    rexx code/trajectory_filter.rex config/ybot.json
    rexx code/director.rex config/director.json

The first line builds intermediate scratch; no standalone Python.
Rebuild configuration paths are relative to this directory. Copy updated
track to the appropriate prepared player as ollie.json, and copy
tracks/director_plan.json if changed. Optional independent audit
measure_trajectory.cjs takes BEFORE AFTER CALIBRATION REPORT. The
render_audit.cjs script expects a test directory containing xbot-player
and ybot-player with the assets and tracks set up, plus Playwright and
CHROMIUM_PATH; reports are included.

Use a rolling trajectory horizon and buffered speech/motion plan for a
live version; measure actual scheduling latency and do not assume the
offline result guarantees a real-time response.
