# Performance SLAM v0.20: Y Bot geometry comparison

Architecture: Tom Dyer  
Coding: ChatGPT  
Existing ooRexx/Python bridge: Josep Maria Blasco

The supplied Y Bot FBX preserves all 65 distinct Mixamo bone names and
parent relationships of X Bot. Y Bot features 37.52 cm shoulder joint
spacing versus 30.33 cm, a 44.53 cm versus 38.57 cm chest-shell width, and
a separate waist shell. The supplied Y Bot file is not duplicated.

This trial uses identical v0.19 raw gesture clips, selected slot plan
and audio, with newly retargeted Y Bot endpoint IK using its own bind
matrices. Face Cap head scale and camera remain unchanged; head mount
moves to the Y Bot skull. All 15,300 face-channel weights match.
The head orientation incorporates the Y Bot rest rotation.

Y Bot Alpha geometry is calibrated separately, including chest, waist,
pelvis, thigh, neck and mounted head proxies. The first conservative
upper arm radius included the shoulder bulb (8.27 cm) and failed closed.
After checking only the arm beyond the same 43% socket exclusion used on
X Bot, the measured radial maximum is 6.508 cm; the upper radius is
rounded up to 6.6 cm. Forearm, palm and finger radii are also separately
estimated and rounded up. The neck box is a translated conservative
estimate. These are discrete-frame bounding-volume checks; they are
not skinned-mesh or continuous collision certificates, and do not
test hand-hand collision. Proxy contacts from two different geometries
are not equivalent to measured mesh penetrations.

300/300 final frames passed both native and independently evaluated
browser guard. Zero fallback sides; mean correction 3.46 cm vs 3.68 cm
in v0.19 X Bot; maximum 24 cm both. This package tests
only the single v0.19 cross-performer trial. Software WebGL render.

## Replay
Extract next to v0.14_upper_body, v0.18_character_collision and
v0.19_reverse_trial under their original directory names. Source the
estate's ooRexx environment. With npm installed:

    sh prepare_player.sh '/path/to/Y Bot.fbx'
    cd player
    rexx serve.rex

Open http://127.0.0.1:8765/?profile=ollie .
The wrapper pins the exact calibrated FBX by SHA-256 and declines
overwriting an existing prepared player. This wrapper was not exercised
on openSUSE. All motions and calibration data needed for replay are included;
audio and Face Cap resources are taken from the existing packages.

## Recompose
Build the adjacent v0.18 collision kernel with build_kernel.sh if needed.
From this package root:

    mkdir -p work
    rexx ../performance_slam_v0.19_reverse_trial/code/compose_audio_face.rex config/compose.json
    rexx ../performance_slam_v0.18_character_collision/code/collision_filter.rex config/guard.json

Copy the qualified track into the prepared player if desired.
The optional render harness works with a prepared player and Playwright/
Chromium installation. The inspection and calibration scripts are the
workspace test versions and retain their original relative paths, provided
as evidence and reusable source for future recalibration. The retargeted
source windows are included; v0.17's retarget_reference_ik.rex was used
with the Y Bot calibration and the original v0.14 clip specification.
