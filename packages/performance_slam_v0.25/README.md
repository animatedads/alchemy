# Performance SLAM v0.25 — Phoebe short undercut

Architecture: Tom Dyer | Coding: ChatGPT.

Additive appearance overlay on the **frozen v0.23 gesture-preparation
player**. v0.24 is diagnostic/runtime recovery, not a replacement motion
track. No changes to the capture DBs, ooRexx controller, facial morph
weights, mounted head, camera calibration, body geometry, motion tracks,
collision guard, or audio clock.

The supplied `phoebe_short_hair_pack.zip` contains JPEG diffuse images and
three reference views, not a 3D hair model. Both supplied albedos have
identical bytes. The JPEG's checkerboard is baked in, not transparency.
The new Three.js module builds a short swept crop plus faded undercut
from ray intersections with the actual neutral Face Cap scalp. It crops
only interior hair pixels, uses a continuous crown UV field, a short-side
strip, roughness 0.72–0.74, and no metalness. It is a stylized first fitted
mesh, not a photorealistic strand groom.

## Parenting invariant

Actual recovered hierarchy (child to parent):

    PhoebeShortHair
      grp_transform
        grp_scale
          Empty
            Scene
              mixamorigHead

The hair root is attached directly to `grp_transform` with position
(0,0,0), quaternion (0,0,0,1), scale (1,1,1). All vertices are authored
in that group's native coordinates (+Y forward, −Z up). The existing
ooRexx-selected head quaternion is still applied to `mixamorigHead`.
No per-frame reparenting, world-space offset, or neck attachment. Only
`profile=ph` loads the asset; `hair=none` restores the unchanged look.
No other profile loads the texture.

## Restore and run

Use the private local/Library source archives listed in
`../performance_slam_v0.23/README.md`. From this directory:

    (cd ../performance_slam_v0.23 && sh hydrate_data.sh && sh restore_assets.sh /absolute/path/to/recovered_archives)
    sh prepare_player.sh /absolute/path/to/phoebe_short_hair_pack.zip
    cd player
    rexx serve.rex

The preparation script invokes v0.23 preparation if needed. It verifies
the original v0.23 player source hash and the supplied albedo hash, and
refuses to overwrite an existing prepared v0.25 player. Use the same
ooRexx runtime documented in `../performance_slam_v0.24/runtime/README.md`.

Use these relative URLs from the server's printed address:

- `?profile=ph` — hair enabled.
- `?profile=ph&shot=close` — close shot.
- `?profile=ph&hair=none` — baseline.
- `?profile=an` — existing Adventures and Naps profile, unchanged.

Original private pack SHA-256:
`cb7d4c88e23472f74b719d2f37082b10534341513899b16ae665520025022ff6`.
Required albedo SHA-256:
`d22c55253a3e7202174e94511a68a6525e89685d7af5bccb52dfb65b5aa4d2ee`.
Pack, raw textures, reference images, third-party GLB/FBX and private
capture assets are **not** committed. The prepared player is ignored.
Sources and qualification evidence are versioned.

## Qualification

`tests/qualify_hair.cjs` launches an offline loopback Chromium server
for the actual prepared player and uses Playwright. It does not replace
the production ooRexx server. Set NODE_PATH to the installed Playwright
module and CHROMIUM_PATH to a local Chromium executable, or
SPARTICUZ_MODULE to a local serverless Chromium module.

    node tests/qualify_hair.cjs player /absolute/path/to/private_test_output

See `evidence/qualification.json` (actual Chromium 158 / SwiftShader
run, 2026-12-05):

- 735/735 recorded Phoebe frames, hair on and hair off. SHA-256 of every
  frame's complete returned motion state and all Face Cap morph weights
  was identical between runs. No proxy body contacts; hands in frame.
- 6,912 triangles, 3,686 vertices. Head-relative matrix error at most
  4.27e-14 across the recorded take. Actual head rotation from the first
  frame reached 37.44 degrees.
- 12 forced rotations of the existing head bone (including yaw ±90°,
  rear 180°, pitch ±35°, roll ±30° and combined yaw/pitch/roll). The
  capture-only controller resets camera and head after each test; all
  relative transforms met tolerance. Visual front/profile/three-quarter
  and rear checks were performed. Synthetic rotations are geometry
  stress tests, not physically feasible body performances.
- 7 sampled Adventures and Naps frames unaffected; no hair texture load.
- No browser page or asset errors. No fresh live capture, audio latency,
  or ooRexx server rerun is claimed. Hair does not fix the pre-existing
  Face Cap rear neck opening exposed by an extreme rear turn.

Private rendered preview: `phoebe_v025_head_turns.jpg`.
