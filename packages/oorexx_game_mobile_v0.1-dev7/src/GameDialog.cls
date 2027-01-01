/* GameDialog.cls -- a game in an ooDialog window: on a phone (ooRexx on Android), in the browser
   (ooDialog/WASM), on Linux (Qt6) and on Windows, by ooDialog's documented methods only.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     .GameWindow~new(.MyGame~new, "My game")~play

   In a form made with the ooDialog Designer: .GamePlayer~new(dialog, control, game)~start       */

/* The mouse's events go to methods of the control's dialog.  They are put on .UserDialog here, when
   this file is loaded, so that every dialog has them: also a form the ooDialog Designer made.   */
passing = .directory~of(.array~of("DOWN", "GAMEFINGERDOWN"), .array~of("MOVE", "GAMEFINGERMOVE"), .array~of("UP", "GAMEFINGERUP"))
do what over passing~allIndexes
  method = .Method~new(passing[what], .array~of("use arg state, point", "if self~gameShownOn \== .nil then self~gameShownOn~finger('"what"', state, point)", "return 0"))
  method~setUnguarded
  .UserDialog~define(passing[what], method)
end
method = .Method~new("GAMESHOWNON", .array~of("expose gameSurface", "if arg() > 0 then gameSurface = arg(1)", "if \var('GAMESURFACE') then return .nil", "return gameSurface"))
method~setUnguarded
.UserDialog~define("GAMESHOWNON", method)

::requires "ooDialog.cls"
::requires "Game.cls"

/*----------------------------------------------------------------------------*/
::class GameWindow public subclass UserDialog inherit ResizingAdmin
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::constant IDSTAGE 100
::constant IDLINE 101
::attribute player get unguarded

::method init
  expose game player lineHeight
  use strict arg game, title = "Game"
  self~init:super
  player = .nil
  lineHeight = 0
  if game~wantsStatus then if \gameOnPhone() then lineHeight = 12    -- (a phone's surface writes the line itself)
  wide = 220                                       -- (a phone's width in dialog units)
  high = min(330, (wide * 0.92 * game~stage~height / game~stage~width)~format(, 0)) + lineHeight
  self~create(10, 10, wide, high, title, "CENTER THICKFRAME")

::method play
  expose player
  signal on any name broke               -- (the window's thread broke or was halted: its game ends with it)
  ended = self~execute("SHOWTOP")
  if player \== .nil then player~stop
  return ended
broke:
  if player \== .nil then player~loop~quit
  raise propagate

::method defineDialog
  expose lineHeight
  if gameOnPhone() then self~createPushButton(self~IDSTAGE, 0, 0, self~sizeX, self~sizeY, , "")
  else self~createPushButton(self~IDSTAGE, 0, 0, self~sizeX, self~sizeY - lineHeight, "OWNER", "")
  if lineHeight > 0 then self~createStaticText(self~IDLINE, 4, self~sizeY - lineHeight + 1, self~sizeX - 8, lineHeight - 2, , "")
  if \gameOnPhone() then self~connectDraw(self~IDSTAGE, "onStage")
  self~connectKeyPress("onGameKey", "13, 32, 37-40, 65, 68, 83, 87")

::method defineSizing
  expose lineHeight
  left = .array~of("STATIONARY", "LEFT"); top = .array~of("STATIONARY", "TOP")
  right = .array~of("STATIONARY", "RIGHT"); bottom = .array~of("STATIONARY", "BOTTOM")
  self~controlSizing(self~IDSTAGE, left, top, right, bottom)
  if lineHeight > 0 then self~controlSizing(self~IDLINE, left, bottom, right, .array~of("MYTOP", "TOP"))
  return 0

::method initDialog
  expose game player lineHeight
  player = .GamePlayer~new(self, self~newPushButton(self~IDSTAGE), game)
  if lineHeight > 0 then player~line = self~newStatic(self~IDLINE)
  player~start

::method onStage unguarded               -- the control has to be painted again
  expose player
  if player \== .nil then player~repaint
  return .true
::method onGameKey unguarded
  expose player
  use arg code
  if player \== .nil then player~keyCode(code)
  return 0
::method ok unguarded
  expose player
  if player \== .nil then player~stop
  return self~ok:super
::method cancel unguarded
  expose player
  if player \== .nil then player~stop
  return self~cancel:super

/*----------------------------------------------------------------------------*/
/* A game on a control of any dialog.                                          */
::class GamePlayer public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::attribute loop get unguarded
::attribute collisions get unguarded     -- frames drawn again because a touch and the drawing met
::attribute line unguarded
::attribute game get unguarded

::method init
  expose game surface loop line stale shownLine revision keyboard dialog seen collisions
  use strict arg dialog, control, game
  seen = .false; collisions = 0; line = .nil; stale = .true; shownLine = ""; revision = -1
  game~setup
  surface = game~surfaceFor(dialog, control)
  if surface == .nil then surface = gameSurfaceOn(dialog, control)
  else if \gameOnPhone() then dialog~gameShownOn(.GameFingers~new(control, game))    -- (a game's own surface, as of 3D, only shows)
  surface~touch = game~touch
  game~surface = surface
  if surface~hasMethod("onLeaving") then surface~onLeaving(self, "leaving", "returning")
  loop = .GameLoop~new(self, game~rate)
  keyboard = .nil
  if \gameOnPhone() then if \dialog~hasMethod("GAMEKEYSOFF") then keyboard = .Keyboard

::method start unguarded
  expose loop game
  game~sound~renderer = gameRenderer()    -- (here, on the window's thread: see there)
  loop~start
  self~findSound
::method findSound private unguarded    -- on a thread of its own: a Java machine takes a moment, the game does not wait
  expose game
  reply
  game~sound~openBest
  if \self~over then game~tellMusic("start", game)
::method over private unguarded
  expose closed
  return var("CLOSED") & closed == .true
::method stop unguarded
  expose loop surface closed game
  done = loop~stop
  if \done then return .false
  if \var("CLOSED") then closed = .false
  if \closed then do                     -- (once: a window's Cancel and its play both come here)
    surface~close
    closed = .true                       -- (before the music is told: it may not have begun yet)
    game~tellMusic("stop")
    game~sound~close
  end
  closed = .true
  return .true

/* the loop's two calls, on its thread */
::method tick unguarded
  expose game keyboard ticks
  use strict arg seconds
  if keyboard \== .nil then self~readKeys
  game~step(seconds)
  if \var("TICKS") then ticks = 0
  ticks = ticks + 1
  if ticks // 15 == 0 then game~sound~wake
/* A form may close without a word to its game: then the loop ends itself. */
::method draw unguarded
  expose game surface line stale shownLine revision dialog loop seen collisions
  use strict arg ms
  if dialog~isDialogActive then seen = .true
  else if seen then do
    loop~quit
    return
  end
  signal on syntax name closing
  if line == .nil then if game~wantsStatus then if surface~hasMethod("CAPTION=") then if surface~caption \== game~status then do
    surface~caption = game~status
    stale = .true
  end
  if surface~hasMethod("MOVED") then if surface~moved then stale = .true
  if game~stage~revision \== revision | stale then do
    revision = game~stage~revision
    stale = .false
    surface~show(game~stage, ms)
  end
  if line \== .nil then if game~status \== shownLine then do
    shownLine = game~status
    line~setText(shownLine)
  end
  return
closing:
  if \dialog~isDialogActive then do
    loop~quit
    return
  end
  /* ooRexx ends one side of a deadlock with error 98.  In ooDialog's native renderer for Android up
     to 0.1-dev79 a touch and a drawing thread can meet so: this frame is drawn again at the next tick. */
  if rc == 98 then if condition("O")~message~caselessPos("deadlock") > 0 then do
    collisions = collisions + 1
    stale = .true; revision = -1
    return
  end
  raise propagate                        -- (a real fault; the loop says it)
::method failed unguarded                -- the rules broke: said on the line, and on the console by the loop
  expose line
  use strict arg why
  if line \== .nil then line~setText("Stopped:" why)

::method repaint unguarded
  expose stale
  stale = .true
::method leaving unguarded
  expose loop game
  loop~pause
  game~touch~clear
  game~leaving
  game~tellMusic("paused")
::method returning unguarded
  expose loop game stale
  game~stage~forgetSent
  stale = .true
  game~returning
  game~tellMusic("resumed")
  loop~resume
::method keyCode unguarded
  expose game
  use strict arg code
  word = gameKeyWord(code)
  if word \== "" then game~touch~key(word)
::method readKeys private unguarded      -- a real keyboard's keys held down (not on a phone)
  expose game keyboard
  down = .set~new
  do code over .array~of(32, 37, 38, 39, 40, 65, 68, 83, 87)
    if keyboard~getAsyncKeyState(code) then down~put(gameKeyWord(code))
  end
  game~held = down

/* ooDialog's renderer, where ooDialog has one (not on Windows): for its sound calls.
   Only on the window's thread: .JS is guarded, and its NEXTEVENT holds it while the window waits, so that a
   thread of ours asking .JS for its page can deadlock with it (error 98.905, seen on the stand-in for
   oorexx_android 0.1-dev70).  Android has its own way to sound and is not asked.                  */
::routine gameRenderer
  if .local~hasIndex("ALCHEMY.JS") then return .nil
  signal on syntax name none
  page = .js~page["__ood"]
  if page~typeof("soundLoad") == "function" then return page
none:
  return .nil

::routine gameKeyWord public
  use strict arg code
  select case code
    when 37, 65 then return "LEFT"
    when 39, 68 then return "RIGHT"
    when 38, 87 then return "UP"
    when 40, 83 then return "DOWN"
    when 13, 32 then return "FIRE"
    otherwise return ""
  end

/* is this ooRexx on Android with ooDialog in Android's own views? */
::routine gameOnPhone public
  if \.local~hasIndex("ALCHEMY.JS") then return .false
  js = .local["ALCHEMY.JS"]
  if \js~hasMethod("NATIVE") then return .false
  return js~native

/* the best surface this screen has for a control */
::routine gameSurfaceOn public
  use strict arg dialog, control
  if gameOnPhone() then do
    renderer = .local["ALCHEMY.JS"]~page~renderer
    target = .oodn~target(control)
    native = renderer~dialog(target[1]~key)
    if renderer~hasMethod("SURFACEOVER") then return .GameAndroidSurface~new(renderer~surfaceOver(target), native~control(target[2]))
    return .GameCanvasSurface~new(native~client, native~control(target[2]))
  end
  return .GameDialogSurface~new(dialog, control)

/*----------------------------------------------------------------------------*/
/* The mouse or a finger on a control that a game's own surface covers (3D), told in stage units.
   That surface fills its control; a point beside the stage counts as one on its edge.           */
::class GameFingers
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::method init
  expose control game down
  use strict arg control, game
  down = .false
  mouse = .Mouse~new(control)
  mouse~connectEvent("LBUTTONDOWN", "GAMEFINGERDOWN", .true)
  mouse~connectEvent("MOUSEMOVE", "GAMEFINGERMOVE", .true)
  mouse~connectEvent("LBUTTONUP", "GAMEFINGERUP", .true)
::method finger unguarded
  expose control game down
  use strict arg what, state, point
  if what == "DOWN" then down = .true
  else if \down then return
  if what == "UP" then down = .false
  area = control~clientRect
  wide = area~right - area~left; high = area~bottom - area~top
  if wide < 2 | high < 2 then return
  stage = game~stage
  at = .GameFit~new(stage~width, stage~height, wide, high)~toStage(point~x, point~y)
  game~touch~post(what, 0, max(0, min(stage~width - 1, at[1])), max(0, min(stage~height - 1, at[2])))

/*----------------------------------------------------------------------------*/
/* Any control: the whole stage is painted at each frame with ooDialog's drawing.  Colours are
   solid, a turned sprite is drawn unturned, and a picture is a plain box (pictureColour).      */
::class GameDialogSurface public subclass GameSurface
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::attribute pictureColour unguarded
::attribute painted get unguarded        -- frames painted

::method init
  expose control brushes fonts noPen fit down pictureColour painted lastSize
  use strict arg dialog, control
  self~init:super
  brushes = .directory~new; fonts = .directory~new
  noPen = control~createPen(1, "NULL")
  fit = .nil; down = .false; pictureColour = "#808080"; painted = 0; lastSize = ""
  mouse = .Mouse~new(control)
  dialog~gameShownOn(self)
  mouse~connectEvent("LBUTTONDOWN", "GAMEFINGERDOWN", .true)
  mouse~connectEvent("MOUSEMOVE", "GAMEFINGERMOVE", .true)
  mouse~connectEvent("LBUTTONUP", "GAMEFINGERUP", .true)
::method finger unguarded
  expose fit down
  use strict arg what, state, point
  if self~touch == .nil | fit == .nil then return
  select case what
    when "DOWN" then down = .true
    when "MOVE" then if \down then return
    otherwise do
      if \down then return
      down = .false
    end
  end
  at = fit~toStage(point~x, point~y)
  self~touch~post(what, 0, at[1], at[2])

::method show unguarded
  expose control fit painted lastSize
  use strict arg stage, ms
  area = control~clientRect
  size = (area~right - area~left) (area~bottom - area~top)
  parse var size wide high
  if wide < 2 | high < 2 then return
  if size \== lastSize then do
    fit = .GameFit~new(stage~width, stage~height, wide, high)
    lastSize = size
  end
  stage~takeFrame                         -- (all of it is painted: what changed need not be known)
  dc = control~getDC
  if dc == 0 then return
  self~paint(dc, stage, wide, high)
  control~freeDC(dc)
  painted = painted + 1

::method paint private unguarded
  expose control brushes fonts noPen fit pictureColour
  use strict arg dc, stage, wide, high
  scale = fit~scale; zoom = scale * stage~zoom
  left = fit~left - stage~cameraX * zoom; top = fit~top - stage~cameraY * zoom
  control~objectToDC(dc, noPen)
  control~transparentText(dc)
  self~fill(dc, stage~background)
  control~rectangle(dc, 0, 0, wide, high, "FILL")
  do sprite over stage~inOrder
    if \sprite~visible then iterate
    x = (left + sprite~x * zoom)~format(, 0); y = (top + sprite~y * zoom)~format(, 0)
    if sprite~kind == "T" then do
      parse value sprite~look with size align colour
      self~write(dc, x, y, sprite~text, size * zoom, align, colour)
      iterate
    end
    right = (left + (sprite~x + sprite~width) * zoom)~format(, 0)
    bottom = (top + (sprite~y + sprite~height) * zoom)~format(, 0)
    if right <= 0 | bottom <= 0 | x >= wide | y >= high then iterate
    if sprite~kind == "I" then self~fill(dc, pictureColour)
    else self~fill(dc, sprite~look)
    if sprite~kind == "E" then control~drawPie(dc, x, y, right, bottom)
    else control~rectangle(dc, x, y, right, bottom, "FILL")
  end
  /* what hangs over the stage's edge is covered, as the stage is narrower or lower than its control */
  self~fill(dc, "#000000")
  if fit~left >= 1 then do
    control~rectangle(dc, 0, 0, fit~left~format(, 0), high, "FILL")
    control~rectangle(dc, (wide - fit~left)~format(, 0), 0, wide, high, "FILL")
  end
  if fit~top >= 1 then do
    control~rectangle(dc, 0, 0, wide, fit~top~format(, 0), "FILL")
    control~rectangle(dc, 0, (high - fit~top)~format(, 0), wide, high, "FILL")
  end

::method fill private unguarded
  expose control brushes
  use strict arg dc, colour
  if \brushes~hasIndex(colour) then brushes[colour] = control~createBrush(gameColorRef(colour))
  control~objectToDC(dc, brushes[colour])
::method write private unguarded
  expose control fonts
  use strict arg dc, x, y, text, size, align, colour
  points = max(4, (size * 0.75)~format(, 0))
  if \fonts~hasIndex(points) then fonts[points] = control~createFontEx("Arial", points)
  control~fontToDC(dc, fonts[points])
  control~fontColor(gameColorRef(colour), dc)
  control~setTextAlign(dc, "TOP" align)
  control~writeDirect(dc, x, y, text)
::method close unguarded
  expose control brushes fonts noPen
  do brush over brushes~allItems
    control~deleteObject(brush)
  end
  do font over fonts~allItems
    control~deleteFont(font)
  end
  control~deleteObject(noPen)
  brushes = .directory~new; fonts = .directory~new

/* #rrggbb (or #aarrggbb) as Windows' COLORREF; 1 to 19 are ooDialog's palette numbers, so a colour there gives way by a shade */
::routine gameColorRef public
  use strict arg colour
  digits = colour~right(6)
  number = digits~left(2)~x2d + digits~substr(3, 2)~x2d * 256 + digits~right(2)~x2d * 65536
  if number > 0 & number < 20 then return 20
  return number
