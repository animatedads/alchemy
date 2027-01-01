/* GameStage.cls -- what a game shows: a stage in the game's own units and the sprites on it.
   It needs no dialog and no screen.  A surface (GameSurface.cls) takes what changed since the
   last frame, as commands, or reads the sprites and paints them all.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     stage  = .GameStage~new(360, 640, "#101830")
     ship   = stage~box(160, 580, 40, 24, "#40c0ff")       -- x y width height colour [z]
     star   = stage~oval(20, 0, 12, 12, "#ffe060")
     score  = stage~text(10, 8, "Score 0", 20, "#ffffff", 9)
     ship~moveTo(200, 580);  score~text = "Score 10";  star~remove

   Units: the stage's own, x to the right, y down.  Colours: #rrggbb or #aarrggbb.             */

::class GameStage public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::attribute width get unguarded
::attribute height get unguarded
::attribute background get unguarded
::attribute cameraX get unguarded
::attribute cameraY get unguarded
::attribute zoom get unguarded
::attribute pictures get unguarded       -- name -> file, for a surface that shows pictures
::attribute revision get unguarded      -- goes up at each change: a surface can tell a still picture

::method init
  expose width height background cameraX cameraY zoom sprites changed gone nextId ordered stageNew cameraNew revision pictures
  use strict arg width, height, background = "#000000"
  if \width~datatype("N") | \height~datatype("N") then raise syntax 93.900 array("A stage needs a width and a height")
  if width <= 0 | height <= 0 then raise syntax 93.900 array("A stage's width and height must be above 0")
  background = gameColour(background)
  sprites = .table~new; changed = .table~new; gone = .array~new
  nextId = 0; ordered = .nil; revision = 0
  cameraX = 0; cameraY = 0; zoom = 1
  stageNew = .true; cameraNew = .false; pictures = .directory~new

/* A picture file (PNG, JPEG, GIF, BMP, WebP) under a name for the sprites: one word. */
::method addPicture
  expose pictures
  use strict arg name, file
  if name == "" | name~pos(" ") > 0 then raise syntax 93.900 array("A picture's name is one word:" name)
  file = .File~new(file)~absolutePath
  if \SysFileExists(file) then raise syntax 93.900 array("There is no picture file" file)
  pictures[name] = file

::method "background="
  expose background stageNew revision
  use strict arg colour
  background = gameColour(colour)
  stageNew = .true; revision = revision + 1

/* ---- sprites: each answers a GameSprite ---- */
::method box
  use strict arg x, y, width, height, colour, z = 0
  return self~make("R", x, y, width, height, z, gameColour(colour))
::method oval
  use strict arg x, y, width, height, colour, z = 0
  return self~make("E", x, y, width, height, z, gameColour(colour))
/* name: a picture the surface knows; sx sy sw sh: the part of it (none: all of it) */
::method picture
  use strict arg name, x, y, width, height, z = 0, sx = 0, sy = 0, sw = 0, sh = 0
  if name~pos(" ") > 0 | name == "" then raise syntax 93.900 array("A picture's name is one word:" name)
  return self~make("I", x, y, width, height, z, name sx sy sw sh)
/* align LEFT, CENTER or RIGHT: where x is in the text; y is its top */
::method text
  use strict arg x, y, text, size = 16, colour = "#ffffff", z = 0, align = "LEFT"
  align = align~upper
  if wordpos(align, "LEFT CENTER RIGHT") == 0 then raise syntax 93.900 array("Align is LEFT, CENTER or RIGHT, not" align)
  sprite = self~make("T", x, y, 0, size, z, size align gameColour(colour))
  sprite~text = text
  return sprite

::method make private
  expose sprites nextId ordered
  use strict arg kind, x, y, width, height, z, look
  nextId = nextId + 1
  sprite = .GameSprite~new(self, nextId, kind, x, y, width, height, z, look)
  sprites[nextId] = sprite
  ordered = .nil
  self~touched(sprite)
  return sprite

::method camera                          -- x y: the stage point shown at the top left; zoom 1 is life size
  expose cameraX cameraY zoom cameraNew revision
  use strict arg x, y, scale = (zoom)
  if scale <= 0 then raise syntax 93.900 array("Zoom must be above 0")
  if x = cameraX then if y = cameraY then if scale = zoom then return
  cameraX = x; cameraY = y; zoom = scale
  cameraNew = .true; revision = revision + 1

::method items
  expose sprites
  return sprites~items

::method inOrder                         -- the sprites from the back to the front: by z, then by age
  expose sprites ordered
  if ordered == .nil then ordered = sprites~allItems~sortWith(.GameDepth~new)
  return ordered

::method clear                           -- every sprite off the stage
  expose sprites
  do sprite over sprites~allItems
    sprite~remove
  end

/* ---- for the sprites and the surfaces ---- */
::method touched                         -- a sprite says it changed
  expose changed revision
  use strict arg sprite
  changed[sprite~id] = sprite
  revision = revision + 1
::method reordered
  expose ordered
  ordered = .nil
::method dropped
  expose sprites changed gone ordered revision
  use strict arg sprite
  sprites~remove(sprite~id); changed~remove(sprite~id)
  if sprite~sent then gone~append(sprite~id)       -- (one the surface never saw need not be taken off it)
  ordered = .nil; revision = revision + 1

::method changedIds                      -- the sprites that changed since the last call, for a surface that paints all
  expose changed gone stageNew cameraNew
  ids = changed~allIndexes
  do sprite over changed~allItems
    sprite~settled
  end
  changed = .table~new; gone = .array~new
  stageNew = .false; cameraNew = .false
  return ids

/* what changed since the last call, as the surface's commands (see README, the surface contract) */
::method takeFrame
  expose width height background cameraX cameraY zoom changed gone stageNew cameraNew
  frame = .array~new
  if stageNew then frame~append("Z" width height background)
  do id over gone
    frame~append("D" id)
  end
  do sprite over changed~allItems
    sprite~addTo(frame)
  end
  if cameraNew then frame~append("C" cameraX~format(, 2) cameraY~format(, 2) zoom)
  gone = .array~new; changed = .table~new
  stageNew = .false; cameraNew = .false
  return frame

::method forgetSent                      -- the surface lost its picture: the next frame is all of it again
  expose sprites stageNew cameraNew gone
  gone = .array~new
  do sprite over sprites~allItems
    sprite~forgetSent
  end
  stageNew = .true; cameraNew = .true

/*----------------------------------------------------------------------------*/
::class GameSprite public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::attribute id get unguarded
::attribute kind get unguarded
::attribute x get unguarded
::attribute y get unguarded
::attribute width get unguarded
::attribute height get unguarded
::attribute angle get unguarded
::attribute z get unguarded
::attribute look get unguarded
::attribute visible get unguarded
::attribute text get unguarded
::attribute sent get unguarded
::attribute tag unguarded                -- the game's own: what this sprite stands for

::method init
  expose stage id kind x y width height angle z look visible text tag sent shaped moved jumped shown
  use strict arg stage, id, kind, x, y, width, height, z, look
  angle = 0; visible = .true; text = ""; tag = .nil
  sent = .false; shaped = .true; moved = .true; jumped = .true; shown = .false

::method moveTo                          -- seen moving there during the tick
  expose stage x y moved
  use strict arg newX, newY
  if newX = x then if newY = y then return
  x = newX; y = newY; moved = .true
  stage~touched(self)
::method moveBy
  expose x y
  use strict arg dx, dy
  self~moveTo(x + dx, y + dy)
::method jumpTo                          -- there at once: not seen crossing the stage
  expose x y jumped
  use strict arg newX, newY
  self~moveTo(newX, newY)
  jumped = .true
::method resize
  expose stage width height moved
  use strict arg newWidth, newHeight
  if newWidth = width then if newHeight = height then return
  width = newWidth; height = newHeight; moved = .true
  stage~touched(self)
::method "angle="                        -- degrees clockwise about its middle
  expose stage angle moved
  use strict arg degrees
  if degrees = angle then return
  angle = degrees; moved = .true
  stage~touched(self)
::method "z="
  expose stage z shaped
  use strict arg depth
  if depth = z then return
  z = depth; shaped = .true
  stage~reordered
  stage~touched(self)
::method "visible="
  expose stage visible shown
  use strict arg flag
  if flag == visible then return
  visible = flag; shown = .true
  stage~touched(self)
::method "colour="
  expose stage kind look shaped
  use strict arg colour
  colour = gameColour(colour)
  if kind == "I" then raise syntax 93.900 array("A picture has no colour to set")
  if kind == "T" then new = look~word(1) look~word(2) colour
  else new = colour
  if new == look then return
  look = new; shaped = .true
  stage~touched(self)
::method colour
  expose kind look
  if kind == "I" then return ""
  return look~word(look~words)
::method "text="
  expose stage kind text shaped
  use strict arg words
  if kind \== "T" then raise syntax 93.900 array("Only a text sprite has a text")
  if words == text then return
  text = words; shaped = .true
  stage~touched(self)
::method frame                           -- another part of its picture, or another picture: an animation's next cell
  expose stage kind look shaped
  use strict arg sx, sy, sw, sh, name = ""
  if kind \== "I" then raise syntax 93.900 array("Only a picture sprite has frames")
  if name == "" then name = look~word(1)
  if name sx sy sw sh == look then return
  look = name sx sy sw sh; shaped = .true
  stage~touched(self)
::method remove
  expose stage
  if stage == .nil then return
  stage~dropped(self)
  stage = .nil

::method holds                           -- is this point of the stage in it?
  expose x y width height
  use strict arg px, py
  if px < x then return .false
  if py < y then return .false
  if px >= x + width then return .false
  return py < y + height
::method meets                           -- do the two rectangles overlap?
  expose x y width height
  use strict arg other
  if other~x >= x + width then return .false
  if x >= other~x + other~width then return .false
  if other~y >= y + height then return .false
  return y < other~y + other~height
::method centreX
  expose x width
  return x + width / 2
::method centreY
  expose y height
  return y + height / 2

::method addTo                           -- its changes, as commands
  expose id kind x y width height angle z look text visible sent shaped moved jumped shown
  use strict arg frame
  if shaped then do
    line = "S" id z kind look
    if kind == "T" then line = line text
    frame~append(line)
  end
  if moved then do
    how = "P"
    if jumped | \sent then how = "J"
    frame~append(how id x~format(, 2) y~format(, 2) width height angle)
  end
  if shown then frame~append("V" id visible)
  sent = .true; shaped = .false; moved = .false; jumped = .false; shown = .false
::method settled                         -- a surface that paints all has seen it
  expose sent shaped moved jumped shown
  sent = .true; shaped = .false; moved = .false; jumped = .false; shown = .false
::method forgetSent
  expose stage visible shaped moved jumped shown
  shaped = .true; moved = .true; jumped = .true; shown = \visible
  stage~touched(self)

::class GameDepth public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::method compare
  use strict arg a, b
  if a~z < b~z then return -1
  if a~z > b~z then return 1
  return (a~id - b~id)~sign

/* #rrggbb or #aarrggbb, checked; answered in lower case */
::routine gameColour public
  use strict arg colour
  digits = colour~substr(2)
  good = .false
  if colour~left(1) == "#" then if digits~length == 6 | digits~length == 8 then good = digits~datatype("X")
  if good then good = (digits~pos(" ") == 0)
  if \good then raise syntax 93.900 array("A colour is #rrggbb or #aarrggbb, not" colour)
  return colour~lower
