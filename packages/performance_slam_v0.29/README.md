# Performance SLAM v0.29 — optional scene desktop

Architecture: Tom Dyer. Renderer extension: ChatGPT.

A human review of the new commentary cohort praised the pointing,
hand motion and conversational accuracy; the absence of a physical
desk made the fingers' intended relationship to the scene ambiguous.
Preserve the approved performance. A desk is world-space scene geometry,
not a modification of the captured wrists or fingers.

This is an additive renderer-only package. It does not change the
v0.27 production motion baseline, v0.28 private clips, articulation,
IK, body guards, timing, skin or hair. It does not infer contact from
estimated fingertips or classify a gesture semantically.

## Prepare

Use the already prepared v0.28 player (same locally authorised assets),
or the frozen v0.23 player for the regression fixture:

    sh prepare_player.sh
    # For the historic regression:
    # sh prepare_player.sh ../performance_slam_v0.23/performance_slam_v0.23_gesture_preparation/player

The output is a new player folder; the source player is never edited.
The normal player remains desk-free. To opt in, the scene author must
calibrate the upper desktop surface and footprint in the actual X Bot
world coordinate frame (centimetres) from an independently known scene.
Write a **local-only** `player/scene_desk.json`:

    {
      "schema": "performance-slam.scene-desk/1",
      "units": "cm",
      "source": "author-calibrated",
      "trackSha256": "<SHA256 of exact selected track JSON file>",
      "min": ["actual X min", "actual bottom Y", "actual Z min"],
      "max": ["actual X max", "actual top Y", "actual Z max"]
    }

Replace the placeholder values with numeric calibrated coordinates.
For `?profile=ph`, hash `player/ph.json`; for `trial=before`,
hash `player/ph_before.json`. Use `sha256sum` with the selected file.
Open `?profile=ph&desk=1` on the local player origin. A manifest
cannot be reused across different tracks; missing or mismatching data
leaves the normal performance intact. The diagnostic unsafe playback
cannot opt in.

## Qualification

The renderer uses the existing player to pose every actual displayed
frame, then checks the authored desktop volume against posed body
mesh triangles, including current skinning and morphs. A 0.05 cm
inset permits numerical surface contact. An intersection rejects the
entire desktop; the prop never appears, moves, or vanishes during a
take. The mesh is created only on complete clearance. The state is
exposed through `bodyPerformer.deskInspection()`.

This is a conservative **geometry clearance** gate, not a detector of
source contact, force, support, or visual occlusion. The tabletop
alone (no legs/seat) represents the upper-body shot. Do not assume
projected hands remain unoccluded simply because a tabletop does not
penetrate the mesh. Actual camera framing and source-aligned hand/desk
contact still need human review. Do not guess desk geometry from one
low point or force hands onto a plane. A furniture calibration is
exact-track specific and not appropriate for arbitrary sign-language
or free-standing performances.

## Retained cohort inspection

The 14 new clips (173 body frames, 251 observed hand sides) do not
retain a world-space tabletop calibration. Forward kinematics of the
lowest resting-looking episode showed that that side was missing and
estimated, not observed; a 2D desk edge/height or independently
measured 3D scene support plane is needed before claiming a faithful
desk reconstruction. The source-associated desk is deliberately not
activated. No private raw footage, profile identifier, clip IDs,
identity key, measurements or local manifest has been committed.

## Tests

Install the same Three.js version as in the prepared player. For the
unit tests make `node_modules` point to `player/node_modules`:

    ln -s player/node_modules node_modules
    node tests/test_desk.mjs

Run actual-browser qualification on the frozen v0.23 guarded track
with Playwright and Chromium:

    node tests/test_player.cjs player

Use `CHROMIUM_PATH` or `SPARTICUZ_MODULE` when necessary. The
desk dimensions in this test are synthetic clearance fixtures, not
recovered furniture dimensions or a replay of the new private cohort.
