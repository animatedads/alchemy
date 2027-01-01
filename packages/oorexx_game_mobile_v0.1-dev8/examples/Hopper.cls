/* Hopper.cls -- example 3: a stick under the thumb, a camera, and Game Core's platform rules.
   Slide the thumb to run, flick it up to jump, hit the gold blocks from below, reach the flag.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  Platform rules (Platform.cls,
   GameCore.cls): ChatGPT (GPT-6.2), unchanged.  CPL 1.0.                                       */
::requires "Game.cls"
::requires "Platform.cls"

::class Hopper public subclass Game
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute coins get
::attribute falls get
::attribute won get
::attribute hero get                     -- its place: a GamePosition
::attribute stick get
::constant WORLD 1500

::method init
  self~init:super(360, 300, "#88c8f0", 30)
::method setup
  expose map blocks heroSprite label stick notice coins falls
  stage = self~stage
  map = .PlatformMap~new
  do piece over .array~of("0 260 420 40", "500 260 380 40", "960 260 540 40", "150 190 60 16", "560 180 90 16", "700 130 70 16", "1040 190 60 16", "1140 140 60 16")
    parse var piece x y w h
    map~add(.PlatformTile~new(.GameBounds~new(.GamePosition~new(x, y), w, h), "ground"))
    stage~box(x, y, w, h, "#4a9048", 1)
  end
  blocks = .table~new
  do piece over .array~of("250 190", "275 190", "610 105", "1060 115", "1085 115", "1250 190")
    parse var piece x y
    tile = .RewardTile~new(.GameBounds~new(.GamePosition~new(x, y), 24, 24))
    tile~rewarded~subscribe(self, "REWARD")
    map~add(tile)
    blocks[tile] = stage~box(x, y, 24, 24, "#f0c030", 1)
  end
  stage~box(1440, 180, 4, 80, "#f0f0f0", 1)
  stage~box(1444, 180, 30, 20, "#e04040", 1)
  heroSprite = stage~box(0, 0, 20, 28, "#3050c0", 3)
  label = stage~text(8, 6, "", 18, "#103050", 5)
  notice = stage~text(180, 90, "", 24, "#802020", 5, "CENTER")
  stick = .GameStick~new(0, 0, 360, 300, 36)       -- the whole stage: either thumb
  self~touch~listen(stick)
  self~sound~add("JUMP", .GameTone~sweep(300, 620, 110, 0.35))
  self~sound~add("GOLD", .GameTone~tune("B5 70 E6 200"))
  self~sound~add("FALL", .GameTone~sweep(420, 110, 320, 0.4))
  self~sound~add("FLAG", .GameTone~tune("G4 110 C5 110 E5 110 G5 300"))
  coins = 0; falls = 0
  self~begin
::method begin
  expose map hero velocity body coins falls won notice atX
  hero = .GamePosition~new(40, 200)
  velocity = .GameVelocity~new(0, 0)
  body = .PlatformBody~new(self, .GameBounds~new(hero, 20, 28), velocity, map, 900)
  won = .false; atX = 0
  notice~text = ""
::method reward
  expose coins blocks map
  coins = coins + 1
  self~sound~play("GOLD")
  do tile over blocks~allIndexes
    if tile~appearance == "spent" then blocks[tile]~colour = "#a08860"
  end
::method key
  expose jumpKey
  use strict arg word
  if word == "UP" | word == "FIRE" then jumpKey = .true
::method musicState
  expose hero velocity won
  state = .directory~new
  state~scene = "PLAY"
  if won then state~scene = "WON"
  state~progress = max(0, min(1, hero~x / 1420))
  state~speed = min(1, abs(velocity~x) / 170)
  state~danger = max(0, min(1, (hero~y - 260) / 80))       -- falling into a gap
  return state
::method tick
  expose hero velocity body heroSprite label stick jumpKey won falls coins notice atX
  use strict arg seconds
  way = stick~x
  if self~held~hasIndex("LEFT") then way = -1
  if self~held~hasIndex("RIGHT") then way = 1
  leap = stick~takeFlick
  if var("JUMPKEY") then if jumpKey then leap = .true
  jumpKey = .false
  if won then do
    if leap then self~begin
    else return
  end
  velocity~x = way * 170
  if leap then if body~jump(390) then self~sound~play("JUMP")
  do 2                                             -- two short steps: a fall never passes through a ledge
    body~tick(seconds / 2)
  end
  hero~x = max(0, min(self~WORLD - 20, hero~x))
  if hero~y > 340 then do
    falls = falls + 1
    self~sound~play("FALL")
    self~sound~buzz(80)
    hero~x = max(20, hero~x - 160); hero~y = 60; velocity~y = 0
    heroSprite~jumpTo(hero~x, hero~y)
  end
  heroSprite~moveTo(hero~x, hero~y)
  atX = max(0, min(self~WORLD - 360, hero~x - 150))
  self~stage~camera(atX, 0)
  label~moveTo(atX + 8, 6)                         -- (it stays on the glass while the world goes by)
  label~text = "Gold" coins "  Falls" falls
  if hero~x > 1420 then do
    won = .true
    notice~jumpTo(atX + 180, 90)
    notice~text = "The flag!  Flick up to run again"
    self~sound~play("FLAG")
    self~announce("WON", coins)
  end
