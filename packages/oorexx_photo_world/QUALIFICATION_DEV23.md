# Photo Survey World v0.1-dev23 qualification

## Scope

Dev23 adds explicit persistent multi-view point triangulation using Photo Survey World camera rays and an ooRexx Maths 3x3 weighted normal solve. It does not discover image correspondences automatically and does not alter the authoritative chimney-breast/two-alcove topology.

## Runtime qualification in this increment

The exact dev22 Library ZIP was first rerun under the user-supplied Open Object Rexx 5.3.0 **r13938** build dated 10 December 2026. All 16 non-Python Photo World regressions passed, including `test_camera_translation.rex`. That is forward-runtime compatibility evidence for dev22; it does not rewrite the historical r13196 release identity.

Dev23's new `tests/test_feature_triangulation.rex` and the same 16 non-Python regressions are then run under r13938 against the bundled sealed Maths v0.14 snapshot. The package retains the old sealed dependency set for reproducibility; current estate source now includes Maths v0.21 and Physics World dev51; both remain separate requalification/integration lanes and do not silently replace the sealed release snapshots.

## Estate emulator applicability

The dev23 delta contains no MI/MU placement, Queue/Storage Fabric, XTP, LDAP, HTTPS, service/failover or inter-node communication path. `rexxos_grid_emulator` is therefore not an execution harness for the changed code. Native ooRexx geometry tests are the relevant gate.

## Acceptance

The synthetic triangulation regression uses three camera poses, projects one known 3-D point through Photo World's own projection implementation, reconstructs it from the three pixels, and requires sub-micrometre point error and perpendicular-ray RMS. It also requires positive forward distance from every camera before the solution is accepted.


## Executed result

Under the r13938 runtime, **17/17 non-Python Photo World regressions passed** against the bundled Maths v0.14 snapshot. The new triangulation regression passed, and the unchanged dev22 camera-translation regression also passed. The bundled Maths v0.14 `test_math3d.rex` suite passed all **74 assertions** under r13938.

The Python/Macrospace provider tests were not rerun in this increment because the estate has retired that native line for future development; their dev21 results remain historical evidence only. New Python-provider work targets the upstream ooRexxPython adapter.
