/* GameSurface.cls -- where a stage is shown.  Every surface has
     show(stage, ms)    the stage as it is now; ms to the next one
     fit(stage)         how the stage lies in it: whole, in the middle
     touch=             the GameTouch its fingers go to
     close
   GameRecordSurface is the surface of a test.  GameAndroidSurface is the fast one of a phone.
   The one for any ooDialog control is in GameDialog.cls.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */

::class GameFit public                   -- a stage whole in the middle of a surface, and back
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute scale get
::attribute left get
::attribute top get
::method init
  expose scale left top
  use strict arg stageWidth, stageHeight, width, height
  scale = min(width / stageWidth, height / stageHeight)
  left = (width - stageWidth * scale) / 2
  top = (height - stageHeight * scale) / 2
::method toStage                         -- a point of the surface, as .array~of(x, y) of the stage
  expose scale left top
  use strict arg x, y
  return .array~of((x - left) / scale, (y - top) / scale)

::class GameSurface public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute touch unguarded
::method init
  expose touch
  touch = .nil
::method show abstract
::method close
::method name
  return self~class~id

::class GameRecordSurface public subclass GameSurface
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute frames get
::method init
  expose frames
  self~init:super
  frames = .array~new
::method show
  expose frames
  use strict arg stage, ms
  frames~append(stage~takeFrame)
::method last
  expose frames
  return frames[frames~last]

/* The phone's surface: the sprites are kept on Android's side and drawn by its own thread at the
   screen's rate; a frame is only what changed, in one crossing.  VIEW is a .Android view of the
   kind "surface" (contract: REQ-00018477 to lane oorexx-android).                               */
::class GameAndroidSurface public subclass GameSurface
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute view get unguarded
::attribute painted get unguarded        -- frames sent
::method init
  expose view paused resumed painted known android
  use strict arg view
  self~init:super
  paused = .nil; resumed = .nil; painted = 0; known = .set~new
  android = .context~package~loadPackage("android.cls")~findClass("ANDROID")
  view~on("touch", self, "fingers")
  view~on("pause", self, "left")
  view~on("resume", self, "back")
::method show unguarded
  expose view painted known android
  use strict arg stage, ms
  do name over stage~pictures~allIndexes   -- (a new one goes over before the sprite that shows it)
    if known~hasIndex(name) then iterate
    known~put(name)
    if android~image(name, stage~pictures[name]) == .nil then say "GameAndroidSurface: the picture" name "cannot be read:" stage~pictures[name]
  end
  frame = stage~takeFrame
  if frame~items == 0 then return
  painted = painted + 1
  view~sendWith("frame", .array~of(ms)~~appendAll(frame))
::method fingers unguarded               -- "what finger x y", one or more, apart by |
  use arg , extra
  if self~touch == .nil then return
  do one over extra~makeArray("|")
    parse var one what finger x y .
    self~touch~post(what, finger, x, y)
  end
::method onLeaving                       -- object and its two methods, for the app leaving and coming back
  expose paused resumed
  use strict arg object, leave, return
  paused = .array~of(object, leave); resumed = .array~of(object, return)
::method left unguarded
  expose paused
  if paused \== .nil then paused[1]~send(paused[2])
::method back unguarded
  expose resumed
  if resumed \== .nil then resumed[1]~send(resumed[2])
::method close
  expose view
  view~remove
