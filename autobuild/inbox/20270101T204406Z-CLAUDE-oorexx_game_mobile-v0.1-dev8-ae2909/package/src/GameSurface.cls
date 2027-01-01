/* GameSurface.cls -- where a stage is shown.  Every surface has
     show(stage, ms)    the stage as it is now; ms to the next one
     fit(stage)         how the stage lies in it: whole, in the middle
     touch=             the GameTouch its fingers go to
     close
   GameRecordSurface is the surface of a test.  GameAndroidSurface is the fast one of a phone.
   The one for any ooDialog control is in GameDialog.cls.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */

::class GameFit public                   -- a stage whole in the middle of a surface, and back
::constant module_version "0.1-dev8"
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
::constant module_version "0.1-dev8"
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
::constant module_version "0.1-dev8"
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
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute view get unguarded
::attribute painted get unguarded        -- frames sent
::attribute caption unguarded            -- a line at the foot of the stage, "" for none
::method init
  expose view paused resumed painted known android control box count caption said
  use strict arg view, control = .nil    -- CONTROL: what it lies over, to follow when the phone is turned
  box = ""; count = 0; caption = ""; said = ""
  self~init:super
  paused = .nil; resumed = .nil; painted = 0; known = .set~new
  android = .context~package~loadPackage("android.cls")~findClass("ANDROID")
  view~on("touch", self, "fingers")
  view~on("pause", self, "left")
  view~on("resume", self, "back")
::method show unguarded
  expose view painted known android caption said
  use strict arg stage, ms
  do name over stage~pictures~allIndexes   -- (a new one goes over before the sprite that shows it)
    if known~hasIndex(name) then iterate
    known~put(name)
    if android~image(name, stage~pictures[name]) == .nil then say "GameAndroidSurface: the picture" name "cannot be read:" stage~pictures[name]
  end
  frame = stage~takeFrame
  if frame~items > 0 then if frame[1]~left(1) == "Z" then said = ""      -- (all of it is sent again: the line too)
  if caption \== said then do             -- sprite 0: no sprite of a stage has that number
    if said == "" then frame~~append("S 0 1000000 T 15 LEFT #ffffff" caption)~~append("J 0 6" (stage~height - 21) "0 15 0")
    else frame~append("S 0 1000000 T 15 LEFT #ffffff" caption)
    said = caption
  end
  if frame~items == 0 then do
    android~flush                          -- (a new place may be waiting)
    return
  end
  painted = painted + 1
  view~sendWith("frame", .array~of(ms)~~appendAll(frame))
/* Looked at every tenth time: the phone was turned, or the control moved.  The surface fits the stage
   to its new size itself, so nothing has to be sent again.                                      */
::method moved unguarded
  expose view control box count
  if control == .nil then return .false
  count = count + 1
  if count // 10 \== 0 then return .false
  now = control~box
  text = now[1] now[2] now[3] now[4]
  if text == box then return .false
  first = (box == "")
  box = text
  if first | now[3] < 1 | now[4] < 1 then return .false
  view~place(now[1], now[2], now[3], now[4])
  view~toFront
  return .false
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
/* close does nothing: the view is the renderer's (surfaceOver), which removes it with its window.
   Up to 0.1-dev6 it was removed here too, and oorexx_android 0.1-dev62 and 0.1-dev63, whose renderer
   does so, ended the program with "there is no view".                                           */

/* A phone whose app has no "surface" yet: a canvas of the game's own over the control.  One frame is
   one drawing operation, so a half-made picture is never seen.  Nothing goes through ooDialog's
   drawing or its mouse: the renderer's locks are not touched while the game runs, and so its
   drawing thread and a finger cannot wait for each other (seen on a phone, 1 January 2027).
   PARENT is the .Android view the control lies in; CONTROL answers box: x y width height in dp.  */
::class GameCanvasSurface public subclass GameSurface
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute view get unguarded
::attribute painted get unguarded
::attribute caption unguarded            -- a line under the stage, "" for none
::attribute pictureColour unguarded
::method init
  expose view control density box fit down painted caption pictureColour made count known android margin
  use strict arg parent, control
  self~init:super
  android = .context~package~loadPackage("android.cls")~findClass("ANDROID")
  density = android~density
  box = ""; fit = .nil; down = .false; painted = 0; caption = ""; pictureColour = "#808080"
  made = .table~new; count = 0; known = .directory~new; margin = 0
  view = android~view("canvas", parent)
  view~on("touch", self, "finger")
  self~place

::method place private unguarded
  expose view control density box fit wide high made
  now = control~box
  text = now[1] now[2] now[3] now[4]
  if text == box then return .false
  box = text; fit = .nil; made = .table~new
  wide = (now[3] * density)~format(, 0); high = (now[4] * density)~format(, 0)
  if wide < 2 | high < 2 then return .false
  view~place(now[1], now[2], now[3], now[4])
  view~toFront
  return .true
/* did the control move or change its size (the phone was turned)?  Looked at every tenth time. */
::method moved unguarded
  expose count
  count = count + 1
  if count // 10 \== 0 then return .false
  return self~place

::method show unguarded
  expose view density fit wide high made painted caption shownBackground lastCamera margin known android
  use strict arg stage, ms
  do name over stage~pictures~allIndexes
    if known~hasIndex(name) then iterate
    known[name] = android~image(name, stage~pictures[name])      -- (its width and height, or .nil)
  end
  if margin == 0 then if caption \== "" then do
    margin = (22 * density)~format(, 0)
    fit = .nil
  end
  if fit == .nil then do
    fit = .GameFit~new(stage~width, stage~height, wide, high - margin)
    made = .table~new
  end
  camera = stage~cameraX stage~cameraY stage~zoom
  if camera \== lastCamera then do        -- (everything is somewhere else)
    lastCamera = camera
    made = .table~new
  end
  do id over stage~changedIds            -- a sprite that did not change keeps its commands
    made~remove(id)
  end
  scale = fit~scale; zoom = scale * stage~zoom
  left = fit~left - stage~cameraX * zoom; top = fit~top - stage~cameraY * zoom
  frame = .array~of("Z 1", "C #" || stage~background~right(6), "F 0 0" wide high)
  do sprite over stage~inOrder
    if \sprite~visible then iterate
    commands = made[sprite~id]
    if commands == .nil then do
      commands = self~commandsOf(sprite, left, top, zoom)
      made[sprite~id] = commands
    end
    frame~appendAll(commands)
  end
  frame~append("C #000000")
  if fit~left >= 1 then frame~~append("F 0 0" fit~left~format(, 0) high)~~append("F" (wide - fit~left)~format(, 0) "0" fit~left~format(, 0) + 1 high)
  below = fit~top + stage~height * scale
  if fit~top >= 1 then frame~append("F 0 0" wide fit~top~format(, 0))
  if high - below >= 1 then frame~append("F 0" below~format(, 0) wide (high - below)~format(, 0) + 1)
  if caption \== "" then do
    frame~~append("C #ffffff")~~append("S" (14 * density)~format(, 0))~~append("G LEFT")~~append("J 1")~~append("K -")
    frame~append("T" (6 * density)~format(, 0) high - margin caption)
  end
  view~sendWith("draw", frame)
  android~flush
  painted = painted + 1

::method commandsOf private unguarded
  expose wide high pictureColour known
  use strict arg s, left, top, zoom
  x = (left + s~x * zoom)~format(, 0); y = (top + s~y * zoom)~format(, 0)
  if s~kind == "T" then do
    parse value s~look with size align colour
    return .array~of("C" colour, "S" (size * zoom)~format(, 0), "G" align, "J 1", "K -", "T" x y s~text)
  end
  w = (s~width * zoom)~format(, 0); h = (s~height * zoom)~format(, 0)
  if x + w <= 0 | y + h <= 0 | x >= wide | y >= high then return .array~new
  if s~kind == "E" then return .array~of("C" s~look, "E" x y w h)
  if s~kind == "R" then return .array~of("C" s~look, "F" x y w h)
  parse value s~look with name sx sy sw sh
  size = known[name]
  if size == .nil then return .array~of("C" pictureColour, "F" x y w h)
  if sw = 0 then sw = size[1]
  if sh = 0 then sh = size[2]
  /* the canvas draws a picture's part in its own size: scaled, by the unit Z, about its corner */
  if abs(w / sw - h / sh) > 0.02 then return .array~of("C" pictureColour, "F" x y w h)
  unit = w / sw
  return .array~of("Z" unit, "H" (x / unit)~format(, 2) (y / unit)~format(, 2) sx sy sw sh name, "Z 1")

::method finger unguarded                -- "down x y", "move x y x y ...", "up x y" in pixels of the view
  expose fit down
  use arg , extra
  if self~touch == .nil | fit == .nil then return
  parse var extra what rest
  if what == "hold" then return
  n = rest~words
  if n < 2 then return
  at = fit~toStage(rest~word(n - 1), rest~word(n))
  if what == "down" then down = .true
  else if \down then return
  self~touch~post(what, 0, at[1], at[2])
  if what == "up" then down = .false
::method close unguarded
  expose view
  view~remove
