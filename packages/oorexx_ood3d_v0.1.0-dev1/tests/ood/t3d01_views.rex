/* t3d01: two 3D views of one scene over two static controls of a UserDialog.
   Picks by node, hides a node, then shows the result in a static text.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  CPL 1.0. */
dlg = .View3D~new
if dlg~initCode \= 0 then do
  say "init failed" dlg~initCode
  return 1
end
dlg~create(30, 30, 270, 150, "ood3d views", "CENTER")
rc = dlg~execute("SHOWTOP")
say "execute returned" rc
return 0

::requires "ooDialog.cls"
::requires "ood3d.cls"

::class View3D subclass UserDialog
::attribute scene
::attribute front
::attribute top
::method defineDialog
  self~createStaticText(101, 5, 5, 170, 110, , "")
  self~createStaticText(102, 180, 5, 85, 70, , "")
  self~createStaticText(103, 5, 120, 200, 10, , "")
  self~createPushButton(IDOK, 215, 130, 50, 14, "DEFAULT", "OK")

::method initDialog
  expose scene front top
  scene = .OodScene3D~new
  boxMesh = scene~box(1, 1, 1)
  ballMesh = scene~sphere(0.6, 32, 24)
  floorMesh = scene~plane(12, 12)
  red = scene~material("lit", 0.9, 0.1, 0.1)
  blue = scene~material("lit", 0.1, 0.2, 0.9, 1, 64)
  green = scene~material("unlit", 0.1, 0.7, 0.1)
  box = scene~node(boxMesh, red)
  ball = scene~node(ballMesh, blue)
  floor = scene~node(floorMesh, green)
  scene~place(box, -1.2, 0, 0, 0, 30, 0)
  scene~place(ball, 1.2, 0, 0)
  scene~place(floor, 0, -0.7, 0)
  say "nodes" box ball floor

  front = .OodViewport3D~new(scene)
  front~showOn(self~newStatic(101))
  front~lookAt(0, 1, 5)
  front~perspective(45, 0.1, 100)
  front~background(1, 1, 1)

  top = .OodViewport3D~new(scene)
  top~showOn(self~newStatic(102))
  top~lookAt(0, 10, 0, 0, 0, 0, 0, 0, -1)
  top~orthographic(6, 0.1, 50)
  top~background(0, 0, 0)

  answer = scene~present(front, top)
  if answer == "" then say "present: ok"
  else say "present:" answer
  say "stats:" front~host~stats

  area = self~newStatic(101)
  r = area~clientRect
  w = r~right - r~left
  h = r~bottom - r~top
  say "pick on the box:" self~nodeAt(area, w * 0.3, h * 0.45)
  say "pick on the ball:" self~nodeAt(area, w * 0.7, h * 0.45)
  say "pick on the sky:" self~nodeAt(area, 3, 3)

  scene~hide(box)
  front~present
  say "pick where the box was:" self~nodeAt(area, w * 0.3, h * 0.45)
  scene~show(box)
  answer = scene~present(front, top)
  self~newStatic(103)~setText("3D ready:" answer~length "fault characters")

::method nodeAt
  expose front
  use strict arg control, x, y
  hit = front~pick(control, x~format(, 0), y~format(, 0))
  if hit == .nil then return "none"
  return hit~node
