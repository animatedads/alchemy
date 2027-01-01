/* Marble.cls -- example 4: a world in three dimensions.  Roll the marble, take the rings, mind
   the posts.  Where ood3d has a host (the browser, Linux with Qt6) the world is seen in 3D from
   behind the marble.  Where it has none yet (Android, 1 January 2027) the same world is seen from
   above on the stage: the rules are the same object and do not know which.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  3D renderer: Claude (Opus 5.5).  CPL 1.0. */
::requires "Game.cls"
::requires "rxmath" LIBRARY

/* the rules: a board of 20 by 20, the marble's radius 0.5 */
::class MarbleRules public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute x get
::attribute z get
::attribute taken get
::attribute seconds get
::attribute rings get                    -- .array of .array~of(x, z, there)
::attribute posts get                    -- .array of .array~of(x, z)
::attribute knock                        -- how hard it hit something in the last step, 0 for not
::method init
  expose x z vx vz taken seconds rings posts knock
  knock = 0; x = 0; z = 7; vx = 0; vz = 0; taken = 0; seconds = 0
  posts = .array~of(.array~of(-3, 2), .array~of(3, 2), .array~of(0, -2), .array~of(-6, -5), .array~of(6, -5), .array~of(-7, 5), .array~of(7, 5))
  rings = .array~new
  do place over .array~of("0 2", "-5 0", "5 0", "0 -5", "-8 -8", "8 -8", "-8 8", "8 8")
    parse var place rx rz
    rings~append(.array~of(rx, rz, .true))
  end
::method done
  expose taken rings
  return taken == rings~items
::method step                            -- pushX pushZ: -1 to 1
  expose x z vx vz taken seconds rings posts knock
  use strict arg pushX, pushZ, dt
  if self~done then return
  seconds = seconds + dt
  knock = 0
  vx = (vx + pushX * 22 * dt) * (1 - 0.9 * dt); vz = (vz + pushZ * 22 * dt) * (1 - 0.9 * dt)
  x = x + vx * dt; z = z + vz * dt
  if abs(x) > 9.5 then do
    knock = abs(vx)
    x = x~sign * 9.5; vx = -vx * 0.6
  end
  if abs(z) > 9.5 then do
    knock = max(knock, abs(vz))
    z = z~sign * 9.5; vz = -vz * 0.6
  end
  do post over posts                     -- off a post (radius 0.5) along the line between the middles
    dx = x - post[1]; dz = z - post[2]
    apart = dx * dx + dz * dz
    if apart >= 1 then iterate
    if apart = 0 then do
      dx = 0.01; apart = 0.0001
    end
    far = rxCalcSqrt(apart)
    nx = dx / far; nz = dz / far
    x = post[1] + nx; z = post[2] + nz
    into = vx * nx + vz * nz
    if into < 0 then do
      knock = max(knock, -into)
      vx = vx - 1.6 * into * nx; vz = vz - 1.6 * into * nz
    end
  end
  do ring over rings
    if \ring[3] then iterate
    if (x - ring[1]) ** 2 + (z - ring[2]) ** 2 < 0.9 then do
      ring[3] = .false
      taken = taken + 1
    end
  end

::class Marble public subclass Game
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute rules get
::attribute seen3D get
::method init
  expose seen3D
  seen3D = .false
  self~init:super(400, 400, "#203040", 30)
::method wantsStatus
  return .true
::method setup
  expose rules stick ballSprite ringSprites again
  rules = .MarbleRules~new
  stage = self~stage
  stage~box(0, 0, 400, 400, "#2c4a3c", 0)
  do post over rules~posts
    stage~oval(self~px(post[1]) - 10, self~px(post[2]) - 10, 20, 20, "#c05040", 1)
  end
  ringSprites = .array~new
  do ring over rules~rings
    ringSprites~append(stage~oval(self~px(ring[1]) - 9, self~px(ring[2]) - 9, 18, 18, "#f0c840", 1))
  end
  ballSprite = stage~oval(0, 0, 20, 20, "#70b0ff", 2)
  self~sound~add("RING", .GameTone~tune("E6 60 A6 180", 0.35))
  self~sound~add("KNOCK", .GameTone~crash(120, 0.7, 320))
  self~sound~add("WON", .GameTone~tune("C5 110 E5 110 G5 110 C6 300"))
  stick = .GameStick~new(0, 0, 400, 400, 60)
  self~touch~listen(stick)
  again = .GameSwipe~new(0, 0, 400, 400)
::method px
  use strict arg place
  return 200 + place * 20

/* the 3D view, if this screen has one */
::method surfaceFor
  expose seen3D rules world ball ringThings chase
  use strict arg window, control
  if gamePhoneWithout3D() then return .nil
  signal on syntax name none
  package = .context~package
  three = package~loadPackage("ood3d.cls")
  game3 = package~loadPackage("Game3D.cls")
  classes = game3~publicClasses
  world = classes["GAMEWORLD3D"]~new(three~findClass("OodScene3D")~new)
  world~light
  world~add(world~block(20, 0.4, 20), world~lit(0.2, 0.45, 0.3), 0, -0.2, 0)
  red = world~lit(0.8, 0.3, 0.25); gold = world~lit(0.95, 0.8, 0.2)
  do post over rules~posts
    world~add(world~post(0.5, 1.6), red, post[1], 0.8, post[2])
  end
  ringThings = .array~new
  do ring over rules~rings
    thing = world~add(world~ring(0.45, 0.1), gold, ring[1], 0.7, ring[2])
    thing~turnTo(90, 0, 45)                         -- on its edge
    ringThings~append(thing)
  end
  ball = world~add(world~ball(0.5), world~lit(0.4, 0.65, 1), rules~x, 0.5, rules~z)
  chase = classes["GAMECHASE3D"]~new(7, 6)
  view = three~findClass("OodViewport3D")~new(world~scene)
  view~background(0.5, 0.7, 0.9)
  view~perspective(50, 0.1, 100)
  surface = classes["GAME3DSURFACE"]~new(world, view, control, self)
  seen3D = .true
  return surface
none:
  say "Marble: no 3D view here (rc" rc "line" sigl condition("C") condition("D")"), the map from above instead:" condition("O")~message
  seen3D = .false
  return .nil
::method beforeFrame
  expose chase ball
  use strict arg view
  chase~follow(view, ball)

::method key
  expose rules stick
  use strict arg word
  if word == "FIRE" then if rules~done then self~restart
::method musicState
  expose rules
  state = .directory~new
  state~scene = "PLAY"
  if rules~done then state~scene = "WON"
  state~progress = rules~taken / rules~rings~items
  state~danger = min(1, rules~knock / 8)
  return state
::method restart
  expose rules
  rules = .MarbleRules~new
::method tick
  expose rules stick ballSprite ringSprites seen3D ball ringThings
  use strict arg seconds
  if rules~done then if stick~takeFlick then self~restart
  pushX = stick~x; pushZ = stick~y
  if self~held~hasIndex("LEFT") then pushX = -1
  if self~held~hasIndex("RIGHT") then pushX = 1
  if self~held~hasIndex("UP") then pushZ = -1
  if self~held~hasIndex("DOWN") then pushZ = 1
  was = rules~done; had = rules~taken
  wasX = rules~x; wasZ = rules~z
  rules~step(pushX, pushZ, seconds)
  if rules~knock > 1 then self~sound~play("KNOCK", min(1, rules~knock / 8), rules~x / 12)
  if rules~taken > had then self~sound~play("RING", 1, rules~x / 12)
  ballSprite~moveTo(self~px(rules~x) - 10, self~px(rules~z) - 10)
  do counter n ring over rules~rings
    ringSprites[n]~visible = ring[3]
  end
  if seen3D then do
    ball~moveTo(rules~x, 0.5, rules~z)
    ball~roll(rules~x - wasX, rules~z - wasZ, 0.5)
    do counter n ring over rules~rings
      if ring[3] \== ringThings[n]~visible then ringThings[n]~visible = ring[3]
      if ring[3] then ringThings[n]~turnBy(0, 0, 90 * seconds)
    end
  end
  self~status = "Rings" rules~taken "of" rules~rings~items "  Time" rules~seconds~format(, 1)
  if rules~done then if \was then do
    self~sound~play("WON")
    self~announce("WON", rules~seconds~format(, 1))
  end
  if rules~done then self~status = "All rings in" rules~seconds~format(, 1) "seconds.  Flick up to roll again"

/* ooRexx on Android without an ood3d host (GameDialog.cls says it; a test has neither) */
::routine gamePhoneWithout3D
  if \.local~hasIndex("ALCHEMY.JS") then return .false
  if \.local["ALCHEMY.JS"]~hasMethod("NATIVE") then return .false
  if \.local["ALCHEMY.JS"]~native then return .false
  return \.local["ALCHEMY.JS"]~page~renderer~hasMethod("SURFACE3DOVER")
