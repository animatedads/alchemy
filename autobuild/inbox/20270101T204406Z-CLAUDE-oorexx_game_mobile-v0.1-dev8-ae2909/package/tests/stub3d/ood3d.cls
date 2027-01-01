/* ood3d.cls of the tests: the real scene (ood3dScene.cls), and a viewport that keeps the command
   text instead of drawing it.  It is found before the real one only in marble3d.rex's run.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
::requires "ood3dScene.cls"
::class OodViewport3D public
::attribute vp get
::attribute shownOn get
::attribute batches get
::method init
  expose scene vp batches shownOn
  use strict arg scene
  vp = scene~newViewId; batches = .array~new; shownOn = .nil
::method showOn
  expose shownOn
  use strict arg shownOn
::method hideFrom
  use strict arg control
::method lookAt
  expose scene vp
  use strict arg ex, ey, ez, tx = 0, ty = 0, tz = 0
  scene~send("lookat" vp ex ey ez tx ty tz 0 1 0)
::method perspective
  expose scene vp
  use strict arg fovy, near, far
  scene~send("persp" vp fovy near far)
::method background
  expose scene vp
  use strict arg r, g, b
  scene~send("clear" vp r g b 1)
::method present
  expose scene batches
  batches~append(scene~takeBatch)
  return ""
