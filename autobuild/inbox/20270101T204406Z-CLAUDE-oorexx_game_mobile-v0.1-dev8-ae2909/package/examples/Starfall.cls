/* Starfall.cls -- example 1: the stage, the loop and a finger that drags.
   Catch the stars, miss the rocks.  Three rocks and it is over; a tap starts again.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
::requires "Game.cls"

::class Starfall public subclass Game
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute points get
::attribute lives get
::attribute over get
::attribute ship get
::attribute falling get

::method init
  self~init:super(360, 600, "#0b1026", 30)
::method setup
  expose ship score hearts notice falling
  stage = self~stage
  do i = 1 to 24                                   -- the sky: it never moves, so it is sent once
    stage~box(random(0, 358), random(0, 598), 2, 2, "#5060a0", -1)
  end
  ship = stage~box(155, 540, 50, 16, "#40c0ff", 2)
  falling = .array~new
  score = stage~text(10, 8, "", 22, "#ffffff", 5)
  hearts = stage~text(350, 8, "", 22, "#ff8080", 5, "RIGHT")
  notice = stage~text(180, 250, "", 28, "#ffe060", 5, "CENTER")
  self~sound~add("CATCH", .GameTone~sweep(700, 1400, 90, 0.4))
  self~sound~add("CRASH", .GameTone~crash(260, 0.8))
  self~sound~add("OVER", .GameTone~tune("E4 160 C4 160 A3 320"))
  self~touch~listen(self)
  self~begin
::method begin
  expose points lives over speed wait notice falling
  do thing over falling
    thing~remove
  end
  falling = .array~new
  points = 0; lives = 3; over = .false; speed = 150; wait = 0
  notice~text = ""
  self~tell
::method tell private
  expose points lives score hearts
  score~text = "Stars" points
  hearts~text = "Lives" lives

/* the fingers: anywhere on the stage; the ship goes as far as the finger does, so the thumb never covers it */
::method wants
  return .true
::method touched
  expose ship over lastX
  use strict arg event
  select case event~what
    when "DOWN" then do
      lastX = event~x
      if over then self~begin
    end
    when "MOVE" then do
      self~steer(event~x - lastX)
      lastX = event~x
    end
    otherwise nop
  end
::method steer
  expose ship
  use strict arg dx
  ship~moveTo(max(0, min(310, ship~x + dx)), ship~y)
::method key
  expose over
  use strict arg word
  if word == "FIRE" then if over then self~begin

::method tick
  expose ship points lives over speed wait notice falling
  use strict arg seconds
  if over then return
  if self~held~hasIndex("LEFT") then self~steer(-260 * seconds)
  if self~held~hasIndex("RIGHT") then self~steer(260 * seconds)
  wait = wait - seconds
  if wait <= 0 then do
    self~drop(random(1, 10) <= 4)
    wait = max(0.28, 0.8 - points * 0.01)
  end
  left = .array~new
  do thing over falling
    thing~moveBy(0, speed * thing~tag[2] * seconds)
    if thing~meets(ship) then do
      if thing~tag[1] == "STAR" then do
        points = points + 1
        self~tellMusic("event", "PICKUP", points)
        speed = min(420, speed + 3)
        self~sound~play("CATCH", 0.8, (ship~centreX - 180) / 200)
      end
      else do
        lives = lives - 1
        self~tellMusic("event", "HIT", lives)
        self~sound~play("CRASH", 1, (ship~centreX - 180) / 200)
        self~sound~buzz(60)
      end
      thing~remove
      self~tell
    end
    else if thing~y > 600 then thing~remove
    else left~append(thing)
  end
  falling = left
  if lives <= 0 then do
    over = .true
    notice~text = points "stars.  Tap to play again"
    self~sound~play("OVER")
    self~announce("OVER", points)
  end
::method musicState                      -- how near a rock is, above the ship and close to its line
  expose ship points lives over speed falling
  state = .directory~new
  state~scene = "PLAY"
  if over then state~scene = "OVER"
  state~health = lives / 3
  state~speed = (speed - 150) / 270
  state~progress = min(1, points / 90)
  rocks = 0; near = 0
  do thing over falling
    if thing~tag[1] \== "ROCK" then iterate
    rocks = rocks + 1
    near = max(near, max(0, min(1, thing~y / 540)) * (1 - min(1, abs(thing~centreX - ship~centreX) / 180)))
  end
  state~enemies = rocks
  state~danger = near
  return state
::method drop
  expose falling
  use strict arg rock, x = (random(0, 330))
  if rock then do
    thing = self~stage~box(x, -26, 26, 26, "#b06040", 1)
    thing~tag = .array~of("ROCK", random(90, 140) / 100)
  end
  else do
    thing = self~stage~oval(x, -20, 20, 20, "#ffe060", 1)
    thing~tag = .array~of("STAR", 1)
  end
  falling~append(thing)
  return thing
