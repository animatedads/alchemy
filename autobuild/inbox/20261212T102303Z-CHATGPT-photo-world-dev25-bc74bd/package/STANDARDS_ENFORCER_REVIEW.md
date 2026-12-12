# Photo Survey World dev20 — ooRexx standards-enforcer review

Tool: `oorexx_standards_enforcer.py`

SHA-256: `978d0eb24cde13e014f2aeb61bccec1e6e6049792031c593e11407af17d545d8`

## dev15 findings repaired

The direct dev15 scan reported seven fatal findings. dev16 repairs all seven in source rather than suppressing them:

- `PhotoObservation.cls`: two `&` short-circuit assumptions replaced by explicit nested branches.
- `SurveyForeignProviders.cls`: depth-kind validation is an explicit `select`; metric-unit validation is nested; three locals named `result` are renamed to `foreignOutput`.

The affected regressions now exercise both branches that matter: cropped versus uncropped image dimensions and fail-closed invalid/metric depth construction.

## Remaining warnings

The enforcer reports six `PRIVATE_METHOD` warnings. These are reviewed and intentionally retained:

- `XCoverCameraSpecifications~buildCatalog`
- `XCoverCameraSpecifications~put`
- `SurveyAreaMap~pathStyle`
- `SurveyAreaMap~nodeFill`
- `SurveyAreaMap~esc`
- `SurveySvg~writeLines`

Every one is called synchronously from its owning class; none is sent as a `Message` activity. Source comments make that restriction explicit. Making them public only to achieve a warning-free strict scan would weaken encapsulation without improving the current execution path. If any future change sends one asynchronously, that change must first replace the private helper with an activity-safe public seam and add a crossing regression.

Dev17 retains those repairs and reruns the same enforcer against the release ZIP. Default policy passes with zero errors; the reviewed private-method warnings remain intentionally documented. Strict mode remains a useful deliberate audit mode and will flag those visibility warnings.


## dev20 final source delta

dev20 adds the corrected chimney-breast/two-alcove indoor topology.  The
standards enforcer reports no new findings in `SurveyIndoorRoom.cls` or the new
regression.  The release ZIP remains at zero errors and the same six previously
reviewed private-method warnings.


## dev21 source delta

`SurveyImageGeometry.cls`, the structured Macrospace collector test and the six-
view batch example add no standards-enforcer errors. The loop structure was
written so the enforcer's loop-invariance heuristic does not obscure genuine
findings. The final release gate remains zero errors plus the same six reviewed
`PRIVATE_METHOD` warnings inherited from earlier classes.

## dev23 source delta

`SurveyFeatureTriangulation.cls` and `test_feature_triangulation.rex` introduce no standards-enforcer finding. The initial synthetic test loop was unrolled after the heuristic correctly identified that its loop form obscured data dependence. The release gate returns zero errors and the same six previously reviewed `PRIVATE_METHOD` warnings inherited from earlier classes.

## dev24 warning review

Final source scan: zero errors; 11 warnings. Six historical synchronous private-method warnings remain. The five new LOOP_INVARIANT findings are false positives: delta and span depend on corner index i, feature depends on i, and photo and camera projection depend on j. No computation should be hoisted out of these loops.

## dev25

The new handed-job and fixture warnings are reviewed: a fresh observations array is required for each track, and the fixture camera, projection and assembled row depend on the inner view index. The inherited warnings are documented above. The duplicate-result negative test announces its caught syntax condition with rc, sigl, condition C and D. No standards warning is suppressed by altering the checker.
