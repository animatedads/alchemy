# Multi-view feature triangulation — dev23

Dev23 supplies the inverse geometric half of dev22's camera-translation solve. dev22 can recover a camera centre when explicit 3-D world points are known. dev23 can recover an explicit persistent feature point when two or more calibrated camera poses are known.

`SurveyFeatureTrack` remains the identity authority for a feature observed in multiple photographs. `SurveyFeatureTriangulationSolver~solveTrack(track,cameras)` converts each tracked pixel to a world ray through `SurveyCameraGeometry~pixelRay()` and finds the weighted least-squares point nearest all rays:

`sum w (I - d d^T) P = sum w (I - d d^T) C`

where `C` is a camera centre and `d` its unit viewing direction. The 3x3 solve, vectors, dot products and square root remain ooRexx Maths operations. Photo Survey World owns feature identity, camera/image meaning, acceptance and any later world promotion.

The result is non-mutating. `SurveyTriangulatedPointSolution` reports the point hypothesis, weighted perpendicular-ray RMS, observation count, total weight, and minimum forward distance. Cheirality is fail-closed: a numeric intersection behind any contributing camera is returned as `REJECTED_CHEIRALITY`, not silently accepted. Converting an accepted solution to a `SurveyWorldPoint` is an explicit caller action.

This does not perform feature matching. Real room use still requires explicit persistent corner/edge bindings across photographs. In particular, dev23 does not invent the chimney-breast width, projection depth, alcove widths, doorway binding, or camera stations.
