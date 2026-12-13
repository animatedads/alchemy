/* ood3d.cls -- 3D viewports for ooDialog: the Rexx side of ood3d.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
 * Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.
 * This program and the accompanying materials are made available under the terms of the
 * Common Public License v1.0 (file LICENSE).  The embedded renderer includes sokol_gfx.h and
 * sokol_shape.h by Andre Weissflog, zlib licence (file NOTICE.md).
 *
 * The scene is owned here, by ooRexx.  OodScene3D keeps the ids and queues each change as
 * one line of the ood3d command language; a viewport's present sends what is queued as one
 * batch and draws.  The renderer keeps GPU copies only.  Matrices are column-major with
 * OpenGL clip conventions, on every platform.
 *
 * v0.1.0 runs on ooDialog/WASM (WebGL2).  The Qt6 (GL) and Windows (D3D11) hosts use the
 * same native core and are the next steps; on them Ood3DHost raises a clear error.
 *
 *   scene = .OodScene3D~new
 *   box   = scene~box(1, 1, 1)
 *   red   = scene~material("lit", 0.9, 0.1, 0.1)
 *   crate = scene~node(box, red)
 *   scene~place(crate, 0, 0, 0, 0, 30, 0)          -- x y z, then rotation in degrees
 *   view  = .OodViewport3D~new(scene)
 *   view~showOn(self~newStatic(IDC_VIEW))          -- any control: the view lies over it
 *   view~lookAt(0, 2, 6)
 *   view~present                                   -- "" or ERR lines
 *   hit = view~pick(self~newStatic(IDC_VIEW), x, y)  -- .nil, or an OodPick3D
 */

::requires "ooDialog.cls"
::requires "ood3dScene.cls"

/*============================================================================*/
::class OodViewport3D public
/*============================================================================*/
::method module_version class
  return "0.1.0"
::method module_lastChanged class
  return "2026-12-13"
::method module_version unguarded
  return self~class~module_version
::method module_lastChanged unguarded
  return self~class~module_lastChanged

::attribute scene get unguarded
::attribute vp get unguarded
::attribute host get unguarded

::method init
  expose scene vp host
  use strict arg scene
  vp = scene~newViewId
  host = .Ood3DHost~instance

::method showOn                    -- lay this view over a control of a shown dialog
  expose vp host
  use strict arg control
  host~attach(vp, control)

::method hideFrom
  expose host
  use strict arg control
  host~detach(control)

/* Camera: these go into the scene's queue, so they reach the renderer with the scene. */
::method lookAt
  expose scene vp
  use strict arg ex, ey, ez, tx = 0, ty = 0, tz = 0, ux = 0, uy = 1, uz = 0
  scene~send("lookat" vp ex ey ez tx ty tz ux uy uz)
::method perspective
  expose scene vp
  use strict arg fovy = 45, near = 0.1, far = 1000
  scene~send("persp" vp fovy near far)
::method orthographic              -- height: how much of the world the view shows, top to bottom
  expose scene vp
  use strict arg height, near = 0.1, far = 1000
  scene~send("ortho" vp height near far)
::method background
  expose scene vp
  use strict arg red, green, blue, alpha = 1
  scene~send("clear" vp red green blue alpha)
::method viewMatrix
  expose scene vp
  use strict arg m
  scene~send("viewm" vp m~makeString("L", " "))
::method projectionMatrix
  expose scene vp
  use strict arg m
  scene~send("projm" vp m~makeString("L", " "))

::method present                   -- the scene's changes, then this view.  "" or ERR lines.
  expose scene vp host
  return host~frame(scene~takeBatch, vp)

/* x, y: the control's client coordinates, as a mouse event gives them. */
::method pick
  expose vp host
  use strict arg control, x, y
  return host~pick(vp, control, x, y)

/*============================================================================*/
::class OodPick3D public           -- what pick found: the node and the point hit, in the world
/*============================================================================*/
::method module_version class
  return "0.1.0"
::method module_lastChanged class
  return "2026-12-13"
::method module_version unguarded
  return self~class~module_version
::method module_lastChanged unguarded
  return self~class~module_lastChanged
::attribute node unguarded
::attribute x unguarded
::attribute y unguarded
::attribute z unguarded
::method init
  expose node x y z
  use strict arg node, x, y, z
::method string
  expose node x y z
  return "node" node "at" x y z

/*============================================================================*/
::class Ood3DHost public           -- the platform's renderer; one for the process
/*============================================================================*/
::method module_version class
  return "0.1.0"
::method module_lastChanged class
  return "2026-12-13"
::method module_version unguarded
  return self~class~module_version
::method module_lastChanged unguarded
  return self~class~module_lastChanged

::method init class
  expose single
  single = .nil
::method instance class
  expose single
  if single == .nil then single = self~new
  return single

::method init
  expose h
  if \.local~hasIndex("OODN") then
    raise syntax 98.900 array("ood3d: no 3D host on this platform yet: v0.1.0 runs on ooDialog/WASM")
  h = self~webHost
  state = h~load
  do 200 while state == "loading" | state == "new"     -- 10 seconds at most
    call SysSleep 0.05
    state = h~status~word(1)
  end
  if state \== "ready" then
    raise syntax 98.900 array("ood3d: the renderer did not start:" h~status)

::method webHost                   -- the page's __ood3d, put there the first time
  signal on syntax name noHost
  page = .js~page
  if page["__ood3d"] == .js~undefined then
    page~js.invokeStrict("eval", .resources~ood3djs~makeString("L", "0a"x))
  h = page["__ood3d"]
  if h == .js~undefined then signal noHost
  return h
noHost:
  say "ood3d: webHost failed, rc" rc "line" sigl "condition" condition("C") condition("D")
  raise syntax 98.900 array("ood3d: no 3D host on this platform yet: v0.1.0 runs on ooDialog/WASM")

::method where                     -- (dialog key, control id) of a control
  use strict arg control
  t = .oodn~target(control)
  return .array~of(t[1]~key, t[2])

::method attach
  expose h
  use strict arg vp, control
  w = self~where(control)
  answer = h~attach(vp, w[1], w[2])
  if answer~left(3) == "ERR" then raise syntax 98.900 array("ood3d:" answer)

::method detach
  expose h
  use strict arg control
  w = self~where(control)
  h~detach(w[1], w[2])

::method frame
  expose h
  use strict arg batch, vps
  return h~frame(batch, vps)

::method pick
  expose h
  use strict arg vp, control, x, y
  r = control~clientRect
  answer = h~pick(vp, x, y, r~right - r~left, r~bottom - r~top)
  if answer~left(3) == "ERR" then raise syntax 98.900 array("ood3d:" answer)
  if answer == "0" then return .nil
  parse var answer node wx wy wz
  return .OodPick3D~new(node, wx, wy, wz)

::method stats
  expose h
  return h~stats

::resource ood3djs
@@OOD3DJS@@
::END
