# Photo Survey World sphere v0.1

Authoritative project-continuity sphere for ooRexx Photo Survey World.

## Authority and scope

Photo Survey World owns survey-world semantics: photographs as observations of one world, camera/rig observations, explicit survey constraints, image-to-world correspondence, room/street/area topology, derived-evidence promotion, and reconstruction state. It does not own reusable mathematics, physical simulation, Python runtime semantics, or third-party model truth.

The authority split is deliberate:

- **Maths** owns vectors, matrices, transforms, rays/planes, numerical solvers, precision/provider semantics and higher mathematics.
- **Physics World** owns physical-world semantics consumed by later coupled survey constraints. Photo World depends on Physics; Physics must not import Photo World.
- **Upstream ooRexxPython + the Alchemy adapter** own the supported Python bridge direction for new work. Macrospace v0.31.x remains historical qualification evidence for dev21, not an active competing native implementation.
- **Python providers** such as Depth Anything V2, GeoCLIP, PyMeshLab and the current OpenCV LSD structure probe may contribute derived evidence; they do not mutate `SurveyWorld` or decide geometry.
- **Photo Survey World** decides whether observations and derived evidence coexist in a plausible survey world.

## Current implementation state

The current development candidate is `oorexx_photo_world_v0.1-dev22.zip`, SHA-256 `bb8242c85da6ff39378b73a640da1401a9e1bcb0832e19899082bf897cd87787`. It is uploaded to Library and passes the standards enforcer (0 errors, the same 6 reviewed private-method warnings), ZIP integrity, and its 108-entry internal manifest. Its new native camera-translation regression is **NOT RUN** in the ChatGPT container because no ooRexx interpreter is installed there.

`oorexx_photo_world_v0.1-dev21.zip`, SHA-256 `ab63a8fcd453623cc371ccfda71f60588256260251d6f71deb338a6e85b97707`, remains the last fully native-qualified Photo World baseline.

Dev21 added Rexx-owned multi-view image geometry over its then-qualified Macrospace-delivered primitive segments. OpenCV/Python performs only LSD line detection. Accepted segments cross as live ooRexx objects; Photo World + Maths own vanishing-point consensus, weighted refinement, Manhattan/lens checks and all survey semantics.

Dev22 adds explicit persistent image-point identities (`SurveyFeatureTrack`) and a non-mutating Maths-backed camera-translation solve from known 3-D points and image pixels. Intrinsics and orientation remain explicit inputs; applying a solved translation to a camera is a separate domain action. Dev22 still does not invent real-room correspondences or unresolved chimney/alcove dimensions.

The six indoor views from dev21 produced 27 / 40 / 20 / 26 / 33 / 9 accepted segments and 3 / 3 / 2 / 2 / 3 / 1 vanishing families. The nominal XCover Pro main-lens prior is supported only where the orthogonality-quality gate is met; unresolved views remain unresolved instead of selecting a least-bad lens.

## Indoor-room authority correction

The room wall carrying the projector screen is an old chimney breast. The screen is mounted on the projecting breast face, with a recessed alcove on **both** sides. The authoritative wall topology is:

`LEFT_ALCOVE_REAR -> LEFT_RETURN -> CHIMNEY_BREAST_FACE -> RIGHT_RETURN -> RIGHT_ALCOVE_REAR`

Supplied metric observations remain in their original roles:

- left wall to doorway: 2.750 m, measured;
- opposite wall: 3.750 m, measured;
- long wall: approximately 5.000 m, estimated prior.

These measurements are not rectangle axes. The package must not invent chimney-breast width, projection depth, alcove widths, room area, or doorway/jamb binding until solved or measured.

## Current dependency note

Dev22 deliberately retains dev21's sealed dependency snapshots for reproducibility; it does not silently rewrite the qualified lock.

Current canonical GitHub source has moved:
- **Maths v0.20 candidate** is the current source; **v0.19** remains the last canonical qualified baseline recorded by this sphere. Photo World must execute its regressions against the chosen newer Maths before changing the sealed v0.14 lock.
- **Physics World v0.1-dev50.2** is current source. Photo World dev22 has no direct `.Physical*` dispatch, so the camera-translation delta does not acquire a Physics PASS by inheritance.
- **Alchemy upstream ooRexxPython adapter v0.2** is the supported Python bridge direction. The old Macrospace native development line is retired. Upstream thread qualification requires ooRexx 5.3.0 r13265+.
- **Grid emulator v0.1-dev8** was checked for applicability. It exercises MU/MI, RTO2/failover/residency and Fabric scenarios, not this solver-only delta; it is therefore not a substitute for native ooRexx execution of the dev22 regression.

## Near-term work

1. Execute the exact dev22 `tests/test_camera_translation.rex` on an estate ooRexx host and record the result without inheriting dev21 PASS.
2. Establish persistent wall-corner correspondences across the six indoor views.
3. Use those explicit correspondences plus accepted intrinsics/orientations to solve real camera translations/stations.
4. Solve the two alcove breakpoints and chimney projection depth against the authoritative topology.
5. Rebase the numerical layer only after Photo World qualification against the chosen canonical Maths release.
6. Reconcile future Photo World/Physics interfaces against Physics World dev50.2 without converting NOT RUN into PASS.
7. Move future Python-provider crossings to the Alchemy upstream ooRexxPython adapter. Depth Anything V2 remains soft depth evidence; GeoCLIP geographic candidates and PyMeshLab candidate mesh processing remain non-authoritative.
8. Continue running the ooRexx standards enforcer directly against final release ZIPs.

This sphere is documentation/project-continuity authority only. It grants no authority to alter measurements, promote model output into surveyed truth, or mutate external package authority.

## 12 December 2026 — Photo World dev26

Dev26 is the current development artifact (SHA-256 `8de4824b54f0175a6340c80a92aad80b814f99ac576ab89af8faa830c46f567e`). It retains the dev25 Grid Emulator dev17 three-view job adapter and UK-resident process-mode scenario and adds an explicit low-parallax rejection before the Maths solve. The exact user-supplied ooRexx 5.3.0 r13938 runtime passes 20/20 non-Python tests with sealed Maths v0.14; Maths Math3D passes 74 assertions. The Grid emulator scenario and estate Maths v0.21 qualification have **not** run in this container and must be gate-tested by Autobuilder. Real room correspondences and chimney/alcove dimensions remain unresolved. See `ref.photo.dev26-parallax-estate`.
