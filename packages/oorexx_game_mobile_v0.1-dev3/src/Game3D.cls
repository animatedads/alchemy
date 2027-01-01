/* Game3D.cls -- a game's world in three dimensions.  It says where things are; the drawing is
   ood3d's (lane oodialog-3d): OodScene3D and OodViewport3D, its public methods only.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  Renderer: Claude (Opus 5.5).  CPL 1.0.

     world = .GameWorld3D~new(.OodScene3D~new)
     red   = world~lit(0.9, 0.2, 0.2)
     ball  = world~add(world~ball(0.5), red, 0, 0.5, 0)       -- mesh material x y z
     ball~moveTo(1, 0.5, 0);  ball~roll(1, 0, 0.5)
     world~sync                                               -- what moved goes to the scene       */

::requires "ood3dScene.cls"
::requires "GameSurface.cls"

::class GameWorld3D public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::attribute scene get unguarded
::method init
  expose scene things moved meshes
  use strict arg scene
  things = .table~new; moved = .table~new; meshes = .directory~new
::method light                           -- a sun and the sky's light: a plain start
  expose scene
  scene~ambient(0.45, 0.45, 0.5)
  scene~light(1, "dir", 0.8, 0.8, 0.75, 0.4, -1, -0.5)
::method lit
  expose scene
  use strict arg red, green, blue
  return scene~material("lit", red, green, blue)
/* meshes: the same one is made once */
::method block
  expose scene meshes
  use strict arg width, height, depth
  key = "BOX" width height depth
  if \meshes~hasIndex(key) then meshes[key] = scene~box(width, height, depth)
  return meshes[key]
::method ball
  expose scene meshes
  use strict arg radius
  key = "BALL" radius
  if \meshes~hasIndex(key) then meshes[key] = scene~sphere(radius)
  return meshes[key]
::method post                            -- an upright cylinder
  expose scene meshes
  use strict arg radius, height
  key = "POST" radius height
  if \meshes~hasIndex(key) then meshes[key] = scene~cylinder(radius, height)
  return meshes[key]
::method ring
  expose scene meshes
  use strict arg radius, thickness
  key = "RING" radius thickness
  if \meshes~hasIndex(key) then meshes[key] = scene~torus(radius, thickness)
  return meshes[key]
::method add
  expose scene things
  use strict arg mesh, material, x = 0, y = 0, z = 0
  node = scene~node(mesh, material)
  thing = .GameThing3D~new(self, node, x, y, z)
  things[node] = thing
  return thing
::method thingAt                         -- what a pick's node stands for, or .nil
  expose things
  use strict arg node
  return things[node]
::method touched
  expose moved
  use strict arg thing
  moved[thing~node] = thing
::method dropped
  expose scene things moved
  use strict arg thing
  things~remove(thing~node); moved~remove(thing~node)
  scene~remove("node", thing~node)
::method sync                            -- answers how many things moved
  expose scene moved
  now = moved
  moved = .table~new
  do thing over now~allItems
    thing~placeIn(scene)
  end
  return now~items

::class GameThing3D public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::attribute node get unguarded
::attribute x get unguarded
::attribute y get unguarded
::attribute z get unguarded
::attribute visible get unguarded
::attribute tag unguarded
::method init
  expose world node x y z rx ry rz size visible tag
  use strict arg world, node, x, y, z
  rx = 0; ry = 0; rz = 0; size = 1; visible = .true; tag = .nil
  world~touched(self)
::method moveTo
  expose world x y z
  use strict arg newX, newY, newZ
  if newX = x then if newY = y then if newZ = z then return
  x = newX; y = newY; z = newZ
  world~touched(self)
::method turnTo                          -- degrees about x, y and z
  expose world rx ry rz
  use strict arg newRx, newRy, newRz
  rx = newRx; ry = newRy; rz = newRz
  world~touched(self)
::method roll                            -- a ball of this radius that moved by dx dz on the ground
  expose rx rz
  use strict arg dx, dz, radius
  turn = 57.2957795 / radius
  self~turnTo((rx + dz * turn) // 360, 0, (rz - dx * turn) // 360)
::method turnBy
  expose rx ry rz
  use strict arg dx, dy, dz
  self~turnTo((rx + dx) // 360, (ry + dy) // 360, (rz + dz) // 360)
::method "size="
  expose world size
  use strict arg size
  world~touched(self)
::method "visible="
  expose world visible
  use strict arg visible
  world~touched(self)
::method placeIn
  expose node x y z rx ry rz size visible
  use strict arg scene
  if \visible then do
    scene~hide(node)
    return
  end
  scene~place(node, x~format(, 3), y~format(, 3), z~format(, 3), rx~format(, 1), ry~format(, 1), rz~format(, 1), size)
  scene~show(node)
::method remove
  expose world
  if world \== .nil then world~dropped(self)
  world = .nil

/* A camera behind and above what it follows; it comes after it softly. */
::class GameChase3D public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::method init
  expose back up softness ahead atX atZ
  use strict arg back = 6, up = 5, softness = 0.15, ahead = 2     -- ahead: it looks that far in front
  atX = .nil; atZ = .nil
::method follow
  expose back up softness ahead atX atZ
  use strict arg view, thing
  if atX == .nil then do
    atX = thing~x; atZ = thing~z
  end
  atX = atX + (thing~x - atX) * softness
  atZ = atZ + (thing~z - atZ) * softness
  view~lookAt(atX~format(, 3), up, (atZ + back)~format(, 3), atX~format(, 3), 0, (atZ - ahead)~format(, 3))

/* A view of a world as a game's surface: shown with the stage's frame, which is not drawn. */
::class Game3DSurface public subclass GameSurface
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::attribute faults get unguarded         -- what the renderer refused, "" if nothing
::attribute view get unguarded
::method init
  expose world view control before faults
  use strict arg world, view, control, before = .nil      -- before: an object asked beforeFrame(view) at each frame
  self~init:super
  faults = ""
  view~showOn(control)
::method show unguarded
  expose world view before faults
  use strict arg stage, ms
  stage~takeFrame
  world~sync
  if before \== .nil then before~beforeFrame(view)
  faults = view~present
::method close unguarded
  expose view control
  view~hideFrom(control)
