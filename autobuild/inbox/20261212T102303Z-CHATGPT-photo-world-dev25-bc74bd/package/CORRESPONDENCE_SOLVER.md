# Persistent correspondences and camera translation — dev22

Dev22 implements the first metric step after dev21's orientation evidence. It does **not** discover correspondences automatically. A persistent point identity is represented by `SurveyFeatureTrack`; every per-photo observation remains explicit and carries its own source and weight.

`SurveyCameraTranslationSolver` solves only camera translation. Intrinsics and yaw/pitch/roll are assumed already supplied by the camera hypothesis. For each known 3-D point `P` and its image pixel, `SurveyCameraGeometry~pixelRay()` supplies the unit world-frame viewing direction `d`. The camera centre `C` is fitted by minimising perpendicular point-to-ray distances:

`sum w (I - d d^T) C = sum w (I - d d^T) P`

The 3x3 normal system is solved through ooRexx Maths. Photo Survey World owns the correspondence semantics; Maths owns matrix/vector arithmetic and the solve.

The solver is deliberately non-mutating. `SurveyCameraTranslationSolution~applyTo(camera)` is an explicit domain action. A solver result therefore cannot silently move a camera merely because a least-squares computation completed.

## Current-room use

This is infrastructure for the next indoor gate. The six room photographs still need explicit persistent corner/edge bindings to the corrected chimney-breast/two-alcove topology. Dev22 does not invent those bindings from line detections and does not assign metres to the unresolved alcove/chimney dimensions.

## Qualification status

The package includes `tests/test_camera_translation.rex`, which synthesises four world points from a known XCover Pro camera station, projects them with the existing Photo World projection code, resets the solve camera translation, and requires the new Maths-backed solver to recover the station to sub-micrometre tolerance. The same regression also proves one persistent feature can carry observations from two independent photographs.

In this ChatGPT execution container no ooRexx interpreter is installed, so the native dev22 regression is packaged as **NOT_RUN here** rather than being reported as a PASS. The final ZIP is still subjected to the standards enforcer and archive/manifest integrity checks. Native execution is requested separately through the Rasen Falcon Photo Survey World lane.
