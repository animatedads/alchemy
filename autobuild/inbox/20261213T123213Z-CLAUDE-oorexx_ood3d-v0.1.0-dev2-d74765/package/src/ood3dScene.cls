/* ood3dScene.cls -- the 3D scene, owned by ooRexx: ids, and each change queued as one line
 * of the ood3d command language.  It needs no ooDialog and no renderer: a viewport
 * (ood3d.cls) takes the queued batch when it presents.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
 * Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0 (file LICENSE). */

/*============================================================================*/
::class OodScene3D public
/*============================================================================*/
::method module_version class
  return "0.1.0"
::method module_lastChanged class
  return "2026-12-13"
::method module_version unguarded
  return self~class~module_version
::method module_lastChanged unguarded
  return self~class~module_lastChanged

::method init
  expose pending nextId nextView
  pending = .array~new
  nextId = 0
  nextView = 0

::method newId                     -- meshes, materials and nodes share one counter
  expose nextId
  nextId = nextId + 1
  return nextId

::method newViewId
  expose nextView
  nextView = nextView + 1
  return nextView

::method send                      -- queue one command line
  expose pending
  use strict arg line
  pending~append(line)

::method takeBatch                 -- everything queued, as one batch; the queue is emptied
  expose pending
  if pending~items == 0 then return ""
  batch = pending~makeString("L", "0a"x)
  pending = .array~new
  return batch

/* Meshes.  Each answers the mesh's id. */
::method box
  use strict arg width = 1, height = 1, depth = 1
  id = self~newId
  self~send("box" id width height depth)
  return id
::method sphere
  use strict arg radius = 0.5, slices = 24, stacks = 16
  id = self~newId
  self~send("sphere" id radius slices stacks)
  return id
::method plane
  use strict arg width = 1, depth = 1
  id = self~newId
  self~send("plane" id width depth)
  return id
::method cylinder
  use strict arg radius = 0.5, height = 1, slices = 24
  id = self~newId
  self~send("cylinder" id radius height slices)
  return id
::method torus
  use strict arg radius = 0.5, ringRadius = 0.2, sides = 16, rings = 32
  id = self~newId
  self~send("torus" id radius ringRadius sides rings)
  return id
::method mesh                      -- vertices: 6 numbers each (x y z nx ny nz); indices: triangles
  use strict arg vertices, indices
  if vertices~items // 6 \= 0 then
    raise syntax 93.900 array("ood3d: mesh vertices come six numbers to a vertex: x y z nx ny nz")
  if indices~items // 3 \= 0 then
    raise syntax 93.900 array("ood3d: mesh indices come three to a triangle")
  id = self~newId
  count = vertices~items % 6
  self~send("mesh" id count indices~items vertices~makeString("L", " ") indices~makeString("L", " "))
  return id

/* Materials: kind is unlit, lit or wire; colour parts 0 to 1. */
::method material
  use strict arg kind, red, green, blue, alpha = 1, shininess = 32
  kind = kind~lower
  if wordpos(kind, "unlit lit wire") == 0 then
    raise syntax 93.900 array("ood3d: material kind must be unlit, lit or wire, not" kind)
  id = self~newId
  self~send("mat" id kind red green blue alpha shininess)
  return id

/* Nodes: one mesh drawn with one material. */
::method node
  use strict arg mesh, material
  id = self~newId
  self~send("node" id mesh material)
  return id
::method place                     -- move, then rotate about X, Y, Z (degrees), then scale
  use strict arg node, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, sx = 1, sy = "", sz = ""
  if sy == "" then sy = sx
  if sz == "" then sz = sx
  self~send("trs" node x y z rx ry rz sx sy sz)
::method matrix                    -- a whole model matrix: 16 numbers, column-major
  use strict arg node, m
  if m~items \= 16 then raise syntax 93.900 array("ood3d: a matrix has 16 numbers")
  self~send("xform" node m~makeString("L", " "))
::method show
  use strict arg node
  self~send("show" node 1)
::method hide
  use strict arg node
  self~send("show" node 0)
::method remove                    -- what: node, mesh or mat
  use strict arg what, id
  self~send("del" what~lower id)

/* Lights 1 to 4: kind dir (x y z is the direction it shines) or point (x y z is where). */
::method light
  use strict arg n, kind, red = 1, green = 1, blue = 1, x = 0, y = "", z = 0
  if y == "" then y = -1           -- straight down; a default in use arg cannot be negative
  if kind~lower == "off" then self~send("light" n "off")
  else self~send("light" n kind~lower red green blue x y z)
::method ambient
  use strict arg red, green, blue
  self~send("ambient" red green blue)

/* Draw several viewports of this scene: its changes go once, then each view is drawn. */
::method present
  views = arg(1, "A")
  if views~items == 0 then return ""
  vps = ""
  do v over views
    vps = vps v~vp
  end
  return views[1]~host~frame(self~takeBatch, vps~strip)
