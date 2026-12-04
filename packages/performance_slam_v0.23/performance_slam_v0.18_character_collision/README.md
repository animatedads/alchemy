# Performance SLAM v0.18 — Character parameters and collision qualification

Architecture: Tom Dyer  
Coding: ChatGPT  
Existing ooRexx/Python bridge: Josep Maria Blasco  
Written by: ChatGPT

This is an experimental extension to the v0.14 upper-body performer and v0.16 cross-performer packages. The eight character parameter sets are hypotheses, not measured archetype profiles. The same underlying gesture library and audio are used for comparison. The control layer remains ooRexx, the geometric distance/IK provider is C++17, and the display is the existing browser JavaScript. No new standalone Python program is required.

## Run on openSUSE

Extract this ZIP alongside the existing `performance_slam_v0.14_upper_body` and `performance_slam_v0.16_cross_performer` directories. The old packages supply the pinned rig, skin, audio, reference corpus and calibration; these are not duplicated here.

From the v0.18 directory, with the estate's ooRexx environment active (including its json.cls and python.cls for the existing server), and Node/npm installed:

    sh prepare_player.sh ../performance_slam_v0.14_upper_body ../performance_slam_v0.16_cross_performer
    cd player
    rexx serve.rex

Open http://127.0.0.1:8765/ and choose Adventures and Naps (regression) or any of the eight characters. All nine qualified sample tracks are included. The preparation script refuses to overwrite an existing player.

The URL parameter `?profile=an&audit=before` explicitly displays the uncorrected regression for diagnostics only; do not use it for ordinary playback.

## Generate qualified performances

Install a C++17 compiler (g++ on openSUSE) and build the small native geometry provider:

    sh build_kernel.sh
    rexx code/collision_filter.rex config/an_regression.json

For new character performances, edit `config/build_character.example.json` (character key and source reference an or ph; paths relative to working directory) and run:

    rexx code/build_character.rex config/build_character.example.json

The wrapper composes the track and qualifies it before writing the new output to its designated directory. The configuration contains the same eight profiles as the selector. Copy newly qualified JSON tracks into the prepared player if it already exists; reload the page. A failed qualification does not publish an unqualified replacement.

## Geometry and policy

Each display pose at 25 fps is evaluated against 22 body-attached boxes derived from the actual mounted X Bot rig: torso, pelvis, upper legs, neck and head. The algorithm compares finite arm, palm and finger capsules with the boxes in their local coordinate systems. The joint attachment zone (first 43% of each upper-arm segment) is exempt, because an arm must attach to its shoulder. Neck and waist envelopes are conservative estimates. All dimensions are in model centimetres.

Correction attempts alternative elbow solutions with the wrist in place first, then searches nearby feasible wrist positions. It preserves rigid bone lengths, finger local rotations and as much palm orientation as possible. Head and facial input are not changed by the collision layer. The display independently checks the actual posed world matrices before rendering; it blocks a failed pose. No character can disable this in normal playback. The explicit before-only diagnostic is separate.

This is a discrete-frame, proxy-volume qualification, not a full skinned-mesh/continuous-time collision certificate. It does not cover hand-hand collisions, props, or scene obstacles. Calibration is valid only for the tested rig, scale and attachment. Recalibrate and repeat regressions before using other models. All eight presets are starting configuration values, not trained character definitions.

## Tests

- Adventures and Naps: 300 frames; upper-arm/forearm/palm/finger proxy contact frames 300/282/192/173 before, all zero after.
- Browser-rendered comparison: 300 frames, 8,100 exact mouth-channel comparisons unchanged, identical head world orientations, negligible numerical difference in arm lengths; no browser errors.
- The conservative envelope displaced wrists by a mean 11.04 cm per side per frame, maximum 45 cm; this is significant and can alter gesture style. These figures are proxy contacts, not independently confirmed visible mesh penetrations.
- Eight profiles from the same cross-performer sample: 2,400 qualified browser frames, zero proxy contacts. A deliberately tampered track was rejected by the independent browser guard.
- The character builder was also exercised in ooRexx against the Lawyer preset.
- Reports and optional browser test source are included. Browser scripts were executed with software-rendered Chromium and Playwright; they require the corresponding local test dependencies and paths. They do not establish GPU performance or production latency.

## Next measurements

Record statistics of corrected wrist displacement and compare the original versus corrected gestures visually. If the guard removes too much of the performance, tighten the proxy fit and improve the solver without relaxing the physical rule. Use the character parameters independently of the rig calibration.
