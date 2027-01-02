/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution. A copy is also available at https://www.oorexx.org/license.html */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 2026-12-31.           */
/*----------------------------------------------------------------------------*/
/* oodnative.cls: ooDialog's renderer made of native Android views.
 *
 * ooDialog's layer (oodWeb.cls, unchanged) reaches a renderer through one
 * object and takes its events through one handler (the contract is written
 * down in the Qt6 lane's RENDERER_CONTRACT.md).  The page in the web view is
 * one such renderer; this class is another, written in ooRexx on the .Android
 * class (android.cls): Java holds no policy of it.
 *
 * Stage 1 (0.1-dev22): the dialog, static text, push button, check box, radio
 * button, group box, edit, list box, combo box, progress bar, the message
 * box, and their events.  What is not here yet answers as "nothing" and is
 * named once on the console, so a program still runs and the gap is seen.
 *
 * The state a program asks for (a text, a check, a selection, the items of a
 * list) is kept here in Rexx and kept current by the views' events, so asking
 * costs no crossing to Android.  What changes a view is posted and crosses
 * with the next batch.
 */

::requires "android.cls"
::requires "json.cls"
::requires "rxmath" LIBRARY

::class OodNativeRenderer public
::attribute handler get unguarded

::method init unguarded
  expose handler dialogs order events missing dirty
  dirty = .OodNativeBag~new        -- controls whose view must be filled again (a list-view, a tree-view)
  handler = .nil
  dialogs = .directory~new         -- by key
  order = .array~new               -- the keys, the top dialog last
  events = .queue~new              -- page events waiting for the pump
  missing = .set~new
  self~reset

::method module_version unguarded
  return "0.1-dev62"
::method module_lastChanged unguarded
  return "2027-01-01"

/* ---- what js.cls needs ----------------------------------------------------- */

::method setHandler unguarded
  expose handler
  use strict arg handler
  self~listen
  return "1"

/* The root's events come here.  Asked again whenever a dialog is made: .Android~clear
   (the console, after every line) forgets them, and a dialog made after that would
   not be laid out again on a turn, nor closed by Back (found in 0.1-dev27). */
::method listen unguarded
  .Android~onRoot("dialog", self, "boxAnswered")
  .Android~onRoot("resize", self, "rootResized")
  .Android~onRoot("back", self, "backPressed")
  .Android~onRoot("hwkey", self, "hardwareKey")
  .Android~post("device.keys", 1)

/* A key of a real keyboard (Bluetooth, or a key a soft keyboard sends as one): told as
   Android's key code and the letters S, C, A.  A Windows program is told the virtual key.
   The key still does in the focused view what it always does. */
::method hardwareKey unguarded
  use arg , extra
  parse var extra code mods .
  vk = self~virtualKey(code)
  if vk == 0 then return
  name = self~topDialog
  d = self~dialog(name)
  if d == .nil then return
  focus = d~focusId
  if d~subs~hasIndex("0.KEY") then self~fire(d~key, "KEY", vk, mods, focus)
  if vk == 112 & mods == "" then do      -- F1: the program's help, or its Help button
    if d~subs~hasIndex("0.HELP") then do
      parse value self~pointer with x y .
      self~fire(d~key, "WM", 0, "HELP", focus || "1F"x || x || "1F"x || y)
    end
    else self~fire(d~key, "CMD", 9, 0)
  end
  do member over self~family(d)    -- (the control may be in a dialog inside this one)
    focus = member~focusId
    if focus == 0 then iterate
    c = member~control(focus)
    if c \== .nil then c~keyDown(vk, mods)
    leave
  end

::method virtualKey unguarded               -- the Windows virtual key of an Android key code; 0 when none
  use strict arg code
  if \code~datatype("W") then return 0
  select
    when code >= 29 & code <= 54 then return code + 36      -- A to Z
    when code >= 7 & code <= 16 then return code + 41       -- 0 to 9
    when code >= 131 & code <= 142 then return code - 19    -- F1 to F12
    otherwise nop
  end
  pairs = "66 13 67 8 112 46 111 27 61 9 62 32 19 38 20 40 21 37 22 39 92 33 93 34 122 36 123 35 124 45"
  do i = 1 to pairs~words by 2
    if pairs~word(i) == code then return pairs~word(i + 1)
  end
  return 0

/* ---- sound: the page's four calls (layer 0.44.0), over Android's ------------------
   soundLoad(name, url)   a WAV file as a data URL; answers its length in milliseconds, 0 if it is none
   soundPlay(name, volume, pan, loop)   1, or 0 when no such name is loaded
   soundStop(name)        every sound of that name; "" all
   soundCount(name)       how many of that name are sounding, by the clock                     */
::method sounds unguarded
  expose sounds
  if \var("SOUNDS") then sounds = .OodNativeSounds~new
  return sounds
::method soundLoad unguarded
  use strict arg name, url
  name = name~string
  self~soundStop(name)
  self~sounds~forget(name)
  bytes = url~substr(url~pos(",") + 1)~decodeBase64
  ms = self~wavLength(bytes)
  if ms == 0 then return 0
  file = self~soundFolder || "/" || name~c2x || ".wav"
  stream = .stream~new(file)
  if stream~open("WRITE REPLACE") \== "READY:" then return 0
  stream~charOut(bytes)
  stream~close
  .Android~ask("sound.load", name, file)
  self~sounds~know(name, ms)
  return ms
::method soundPlay unguarded
  use strict arg name, volume = 1, pan = 0, loop = 0
  name = name~string
  if \self~sounds~knows(name) then return 0
  if \volume~datatype("N") then volume = 1
  if \pan~datatype("N") then pan = 0
  again = (loop == 1)
  .Android~ask(again~?("sound.loop", "sound.play"), name, max(0, min(1, volume)), max(-1, min(1, pan)))
  self~sounds~begun(name, again)
  return 1
::method soundStop unguarded
  use strict arg name = ""
  do one over self~sounds~names(name~string)
    .Android~ask("sound.stop", one)
    self~sounds~ended(one)
  end
  return 1
::method soundCount unguarded
  use strict arg name
  return self~sounds~count(name~string)
::method soundFolder unguarded
  expose soundFolder
  if \var("SOUNDFOLDER") then do
    folder = .Android~info["cacheDir"] || "/sounds"
    call SysMkDir folder
    soundFolder = folder
  end
  return soundFolder
/* how long a WAV file is, in milliseconds; 0 when it is none that can be played */
::method wavLength unguarded
  use strict arg bytes
  numeric digits 20
  if bytes~length < 44 | bytes~left(4) \== "RIFF" | bytes~substr(9, 4) \== "WAVE" then return 0
  at = 13
  rate = 0
  do while at + 7 <= bytes~length
    size = bytes~substr(at + 4, 4)~reverse~c2d
    if bytes~substr(at, 4) == "fmt " then do
      kind = bytes~substr(at + 8, 2)~reverse~c2d
      if kind == 65534 then kind = bytes~substr(at + 32, 2)~reverse~c2d
      channels = bytes~substr(at + 10, 2)~reverse~c2d
      rate = bytes~substr(at + 12, 4)~reverse~c2d
      bits = bytes~substr(at + 22, 2)~reverse~c2d
      if kind \== 1 & kind \== 3 then return 0
      if channels < 1 | rate < 3000 | "8 16 24 32"~wordPos(bits) == 0 then return 0
    end
    if bytes~substr(at, 4) == "data" then do
      if rate == 0 then return 0
      size = min(size, bytes~length - at - 7)
      if size < 1 then return 0
      return max(1, format(size * 1000 / (rate * channels * bits / 8), , 0))
    end
    at = at + 8 + size + size // 2
  end
  return 0

::method typeof unguarded
  use strict arg name
  if self~hasMethod(name) then return "function"
  return "undefined"

/* One event for the pump: views' events are taken and turned into the page
   events ooDialog's layer knows; .nil if none came in the time. */
::method nextEvent unguarded
  expose events handler pumpThread
  use arg seconds = 0
  pumpThread = .context~thread
  self~renderDirty
  self~gdiShow
  self~openEdit
  if events~items == 0 then do
    event = .Android~nextEvent(seconds)
    if event \== .nil then event~dispatch
  end
  fields = self~pull
  if fields == .nil then return .nil
  return .OodNativeEvent~new(handler, fields)

/* a label waiting to be edited: one at a time */
::method pendEdit unguarded
  expose pendingEdit
  use strict arg dialog, control, item
  pendingEdit = .array~of(dialog, control, item)

::method dropEdit unguarded       -- .true when this control had a label waiting
  expose pendingEdit
  use strict arg control
  if \var("pendingEdit") then return .false
  if pendingEdit == .nil then return .false
  if pendingEdit[2] \== control then return .false
  pendingEdit = .nil
  return .true

::method openEdit unguarded
  expose pendingEdit events
  if \var("pendingEdit") then return
  if pendingEdit == .nil | events~items > 0 then return
  waiting = pendingEdit
  pendingEdit = .nil
  dialog = waiting[1]
  if self~dialog(dialog~key) \== dialog then return    -- (closed meanwhile)
  waiting[2]~askLabel(waiting[3])

/* A control whose content changed is filled again once, before the next wait,
   however many rows went in: not once a row. */
::method soil unguarded
  expose dirty
  use strict arg control
  dirty~addNew(control)
::method renderDirty unguarded
  expose dirty
  if dirty~items == 0 then return
  do control over dirty~takeAll
    control~render
  end

::method pull unguarded
  expose events
  if events~items == 0 then return .nil
  return events~pull

::method fire unguarded
  expose events
  use strict arg key, kind, id, code, extra = ""
  events~queue(.array~of(key~string, kind, id~string, code~string, extra~string))

/* what is not made yet: said once, answered as nothing */
::method unknown unguarded
  expose missing
  use arg name, arguments
  self~notYet("message" name)
  return ""

::method notYet unguarded
  expose missing
  use strict arg what
  if missing~hasIndex(what) then return
  missing~put(what)
  say "[ooDialog native renderer: not made yet:" what"]"

/* ---- measures -------------------------------------------------------------- */

/* Every length here is in density-independent units (dp), not in the screen's
   own pixels: a program's "pixels" (a column's width, a control moved or sized)
   were written for a desktop's, and a phone's are two to three times finer.
   (0.1-dev22 used the screen's pixels: a 110-pixel column came out 42 dp wide.) */
::method rootDp unguarded
  size = .Android~rootSize
  density = .Android~density
  return .array~of(size[1] / density, size[2] / density)

/* the same, for a text asked about again and again (each measuring is a crossing to Java) */
::method measuredWidth unguarded
  expose widths
  use strict arg text, sp
  if \var("widths") then widths = .table~new
  if widths~items > 1000 then widths = .table~new
  key = (sp .Android~density) || "1F"x || text
  if widths[key] == .nil then widths[key] = self~measureDp(text, sp)[1]
  return widths[key]

/* (rootDp, measureDp, screen, spOf and unitsOf keep nothing and are unguarded: two threads that
   measured and laid out at once could wait for each other, seen in 0.1-dev59 on a slow device) */
::method measureDp unguarded
  use strict arg text, sp
  box = .Android~measure(text, sp)
  density = .Android~density
  return .array~of(box[1] / density, box[2] / density)

::method screen unguarded
  size = self~homeDp
  return format(size[1], , 0) format(size[2], , 0)

/* The screen without the keyboard: the greatest height seen at this width.  A dialog is
   sized and placed for this; the keyboard only hides a part of it. */
::method homeDp unguarded
  expose heights
  size = self~rootDp
  if \var("heights") then heights = .table~new
  across = format(size[1], , 0)
  if heights[across] == .nil then heights[across] = size[2]
  else if size[2] > heights[across] then heights[across] = size[2]
  return .array~of(size[1], heights[across])

/* the rotation, or the keyboard: every dialog is fitted and laid out again */
/* Android's Back key closes the top dialog, as its X does (IDCANCEL): on a phone that is
   what Back is for.  A dialog that cannot be closed stays. */
::method backPressed unguarded
  top = self~dialog(self~topDialog)
  if top \== .nil then top~closePressed

::method rootResized unguarded
  expose order homeWas
  size = self~homeDp
  home = size[1] size[2]
  /* the same screen, and only its height has changed: the keyboard came or went */
  keyboard = .false
  if var("homeWas") then keyboard = (homeWas == home)
  homeWas = home
  do key over order~copy           -- (a dialog comes before those inside it)
    d = self~dialog(key)
    if d == .nil then iterate
    if d~fills then d~fill           -- (a dialog that fills the screen keeps its units: its controls follow by their sizing rules)
    else if keyboard then do         -- (the size of the others is kept: what is covered is scrolled to.  Until
      if d~host == .nil then d~placeFrame      -- 0.1-dev50 the whole dialog was made smaller and moved)
    end
    else do
      d~fit
      d~layout
    end
  end
  /* The new places go to the screen now, before the program hears of the change: its answer
     may take seconds (ooPaint paints its whole picture again), and until 0.1-dev24 the old
     layout stood on the turned screen all that time. */
  .Android~flush
  top = self~dialog(self~topDialog)
  if top \== .nil then do member over self~family(top)
    if member~focusId == 0 then iterate
    c = member~control(member~focusId)
    if c \== .nil then c~nativeView~intoView      -- what is typed in is in sight
  end
  .Android~flush

/* nothing of a program that was halted is left: its dialogs are forgotten (their
   views go with .Android~clear, which the console calls after this) */
::method reset unguarded
  expose dialogs order events dirty images pointer capture cursor activeKey pumpThread
  pumpThread = 0
  activeKey = 0
  dialogs = .directory~new
  order = .array~new
  events = .queue~new
  dirty = .OodNativeBag~new
  images = .set~new
  pointer = "0 0 0"
  capture = ""
  cursor = "default"

/* the font size in sp for a size in points, as the page scales it (96/72, then 1.25) */
::method spOf unguarded
  use strict arg points
  if \points~datatype("N") then points = 8
  if points <= 0 then points = 8
  return format(points * 96 / 72 * 1.25, , 1)

/* the pixels of one dialog unit across and down, as Windows computes them from the font */
::method unitsOf unguarded
  use strict arg sp
  box = self~measureDp("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz", sp)
  fx = ((box[1] / 26 + 1) / 2)~trunc / 4
  fy = box[2] / 8
  if fx <= 0 then fx = 1
  if fy <= 0 then fy = 1
  return .array~of(fx, fy)

::method measure unguarded
  use strict arg text, fontName = "", fontSize = 8
  sp = self~spOf(fontSize)
  units = self~unitsOf(sp)
  box = self~measureDp(text, sp)
  lines = text~countStr("0a"x) + 1
  wide = box[1]; high = box[2] * lines
  return self~ceil(wide / units[1]) self~ceil(high / units[2]) self~ceil(wide) self~ceil(high) units[1] units[2]

/* a colour as the layer gives it (#rrggbb, or rgb(r, g, b)) as #rrggbb; "" for none */
::method colorOf unguarded
  use strict arg colour
  colour = colour~strip
  if colour~left(1) == "#" & colour~length == 7 then return colour
  if colour~left(4)~lower == "rgb(" then do
    parse var colour "(" red "," green "," blue ")"
    if red~strip~datatype("W") & green~strip~datatype("W") & blue~strip~datatype("W") then
      return "#" || red~strip~d2x(2)~lower || green~strip~d2x(2)~lower || blue~strip~d2x(2)~lower
  end
  return ""

::method ceil unguarded
  use strict arg number
  whole = number~trunc
  if number > whole then return whole + 1
  return whole

/* ---- dialogs --------------------------------------------------------------- */

::method create unguarded
  expose dialogs order homeWas
  use strict arg spec, controls = (.array~new)
  self~listen
  key = spec["key"]
  size = self~homeDp
  homeWas = size[1] size[2]
  d = .OodNativeDialog~new(key, self)
  opts = self~text(spec["opts"])~upper
  d~opts = opts
  d~modal = (self~text(spec["modeless"]) == "")
  d~points = self~text(spec["fontSize"])
  d~cx = spec["cx"]; d~cy = spec["cy"]
  d~specX = spec["x"]; d~specY = spec["y"]
  d~centred = opts~caselessPos("CENTER") > 0
  d~sizable = opts~caselessPos("THICKFRAME") > 0
  d~bar = 36

  /* A dialog inside another (a tab's page, a property sheet's page, a control dialog): a
     panel in the other one's client area, with no title and no shade, never the top dialog.
     Up to 0.1-dev46 it was a window of its own over its owner. */
  if self~text(spec["parent"]) \== "" then d~host = self~dialog(spec["parent"])
  if d~host \== .nil then do
    d~modal = .false
    d~sizable = .false
    d~bar = 0
    d~atX = self~number(spec["px"]) / d~host~fx
    d~atY = self~number(spec["py"]) / d~host~fy
  end

  /* the frame: a shade behind a modal dialog, the dialog's panel, its title and its client area */
  if d~modal then do
    d~shade = .Android~view("panel")
    d~shade~color("", "#66000000")
    d~shade~on("click", d, "shadePressed")   -- (it takes the touch: what lies under a modal dialog is out of play)
    d~shade~visible = .false
  end
  if d~host \== .nil then d~frame = .Android~view("panel", d~host~client)
  else d~frame = .Android~view("panel")
  d~frame~color("", "#f0f0f0")
  d~frame~visible = .false
  d~title = .Android~view("label", d~frame)
  d~title~color("#ffffff", "#1976d2")
  d~title~font(15, .true)
  d~title~compact(.Android~dp(10))
  d~title~gravity("left")                 -- (and in the middle of its height: until 0.1-dev59 it stood at the top)
  d~title~text = self~text(spec["title"])
  d~caption = self~text(spec["title"])
  d~closer = .Android~view("button", d~frame)
  d~closer~compact(0)
  d~closer~color("#ffffff", "#1976d2")
  d~closer~text = "X"
  d~closer~gravity("center")
  d~closer~on("click", d, "closePressed")
  if opts~caselessPos("NOMENU") > 0 | d~host \== .nil then d~closer~visible = .false
  if d~host \== .nil then d~title~visible = .false
  /* What does not fit the screen's height is scrolled: until 0.1-dev48 it was cut off, and a
     button at the bottom could not be reached.  With room for all, nothing scrolls. */
  if d~host == .nil then do
    d~scroller = .Android~view("scroll", d~frame)
    d~client = .Android~view("panel", d~scroller)
  end
  else d~client = .Android~view("panel", d~frame)
  d~client~on("long", d, "longPressed")     -- (the right button, on the dialog itself)
  d~fit

  dialogs[key] = d
  order~append(key)
  do control over controls
    d~addControl(control)
  end
  return d~fx d~fy d~wide (d~high + d~bar)

::method fromJSON unguarded                  -- (json.cls is loaded when it is first needed)
  expose json
  use strict arg text
  if \var("json") then json = .context~package~loadPackage("json.cls")~findClass("JSON")~new
  return json~fromJSON(text)
::method text unguarded                      -- a value that may be missing, as a string
  use strict arg value
  if value == .nil then return ""
  return value~string

::method number unguarded                    -- a number that may be missing, as a number
  use strict arg value
  if \self~text(value)~datatype("N") then return 0
  return value + 0

::method family unguarded          -- a dialog and those inside it, the outermost first
  expose order
  use strict arg d
  root = d
  do while root~host \== .nil
    root = root~host
  end
  found = .array~of(root)
  do key over order~copy
    other = self~dialog(key)
    if other == .nil | other == root then iterate
    up = other~host
    do while up \== .nil
      if up == root then do
        found~append(other)
        leave
      end
      up = up~host
    end
  end
  return found

::method keys unguarded                      -- the dialogs' keys, the top one last
  expose order
  return order~copy

::method dialog unguarded
  expose dialogs
  use strict arg key
  return dialogs[key~string]

::method addControl unguarded
  use strict arg key, control
  d = self~dialog(key)
  if d == .nil then return "0"
  d~addControl(control)
  return "1"

::method show unguarded
  use strict arg key, how = ""
  d = self~dialog(key)
  if d == .nil then return "0"
  hide = how~upper~pos("HIDE") > 0
  d~frame~visible = \hide
  if d~shade \== .nil then d~shade~visible = \hide
  d~shown = \hide
  if \hide then d~startFocus
  if \hide then self~activate(d, "ACTIVE")
  if \hide then d~fillIfSizing
  .Android~flush
  return "1"

::method destroy unguarded
  expose dialogs order activeKey
  use strict arg key
  d = self~dialog(key)
  if d == .nil then return "0"
  do other over order~copy         -- those inside it go with it
    inner = self~dialog(other)
    if inner \== .nil then if inner~host == d then self~destroy(other)
  end
  typedIn = .false                 -- the keyboard goes with the box it was for (until 0.1-dev61 it stayed up)
  do member over self~family(d)
    c = member~control(member~focusId)
    if c \== .nil then if "EDIT COMBO"~wordPos(c~kind) > 0 then typedIn = .true
  end
  d~discard
  if typedIn then .Android~post("device.keyboard", "hide")
  dialogs~remove(key~string)
  at = order~index(key)
  if at \== .nil then order~remove(at)
  order = order~makeArray
  if activeKey == key then do      -- the dialog now on top is the active one
    activeKey = 0
    next = self~dialog(self~topDialog)
    if next \== .nil then if next~shown then self~activate(next, "ACTIVE")
  end
  .Android~flush
  return "1"

/* One dialog is the active one: the last shown or touched.  A program that connected
   ACTIVATE is told: the one before first, then the new one.  A dialog inside another is
   part of that one and is never told. */
::method activate unguarded
  expose activeKey
  use strict arg d, how
  root = d
  do while root~host \== .nil
    root = root~host
  end
  if root \== d & how == "ACTIVE" then return
  if activeKey == root~key then return
  was = self~dialog(activeKey)
  wasKey = 0
  if was \== .nil then wasKey = was~key
  activeKey = root~key
  sep = "1F"x
  if was \== .nil then if was~subs~hasIndex("0.ACTIVATE") then
    self~fire(was~key, "WM", 0, "ACTIVATE", "INACTIVE" || sep || root~key || sep || was~focusId)
  if root~subs~hasIndex("0.ACTIVATE") then
    self~fire(root~key, "WM", 0, "ACTIVATE", how || sep || wasKey || sep || root~focusId)

::method topDialog unguarded
  expose order
  do i = order~items to 1 by -1     -- (a dialog inside another is part of that one)
    d = self~dialog(order[i])
    if d \== .nil then if d~host == .nil then return order[i]
  end
  return "0"

::method sub unguarded
  use strict arg key, id, code
  d = self~dialog(key)
  if d \== .nil then do
    d~subs~put(id"."code)
    if id == 0 & code == "RESIZE" & d~shown then d~fillIfSizing
  end
  return "1"

/* ---- the message box --------------------------------------------------------
   Android's own; its answer comes back as the root's event "dialog" and is
   passed on as the page event MSGBOX(token, the button's Windows value). */
::method msgBox unguarded
  expose boxes
  use strict arg token, text, title = "", buttons = "OK", icon = ""
  if \var("BOXES") then boxes = .directory~new
  sets = .directory~new
  sets["OK"] = .array~of("OK 1")
  sets["OKCANCEL"] = .array~of("OK 1", "Cancel 2")
  sets["YESNO"] = .array~of("Yes 6", "No 7")
  sets["YESNOCANCEL"] = .array~of("Yes 6", "No 7", "Cancel 2")
  sets["RETRYCANCEL"] = .array~of("Retry 4", "Cancel 2")
  sets["ABORTRETRYIGNORE"] = .array~of("Abort 3", "Retry 4", "Ignore 5")
  sets["CANCELTRYCONTINUE"] = .array~of("Cancel 2", "Try Again 10", "Continue 11")
  set = sets[buttons~upper~space(0)]
  if set == .nil then set = sets["OK"]
  names = .array~of("", "", "")
  values = .array~new
  do i = 1 to set~items
    names[i] = set[i]~subWord(1, set[i]~words - 1)
    values[i] = set[i]~word(set[i]~words)
  end
  boxes["m"token] = values
  .Android~post("device.dialog", "m"token, title, text, names[1], names[2], names[3])
  .Android~flush
  return "1"

::method boxAnswered unguarded
  expose boxes
  use arg , extra
  parse var extra name pressed .
  if \var("BOXES") then return
  values = boxes~remove(name)
  if values == .nil then return
  token = name~substr(2)
  value = values[1]
  if pressed~datatype("W") then do
    if pressed >= 1 & pressed <= values~items then value = values[pressed]
    else if values~hasItem(2) then value = 2          -- dismissed: Cancel where there is one
  end
  self~fire(-token, "MSGBOX", token, value)

/* ---- messages and operations of controls ----------------------------------- */

::method msg unguarded
  use strict arg key, id, message, wParam = 0, lParam = 0
  d = self~dialog(key)
  if d == .nil then return "0"
  c = d~control(id)
  if c == .nil then return "0"
  return c~message(message, wParam, lParam)

::method op unguarded
  use strict arg key, id, name, a = "", b = "", c = ""
  d = self~dialog(key)
  if d == .nil then return ""
  if id == 0 then return d~operation(name, a, b, c)
  control = d~control(id)
  if control == .nil then do
    if name == "exists" then return "0"
    if name == "tip.show" then do      -- a row's info tip, asked for by a long press
      if a \== "" then .Android~toast(a)
      return "1"
    end
    if name == "tip.maxWidth" | name == "tip.measure" then return d~tipSize(id, name~substr(5), a)
    return ""
  end
  return control~operation(name, a, b, c)

/* ---- what has no native form yet, answered so that programs run -------------- */
/* A menu bar: on a phone it is one button in the dialog's title, which opens
   the menus one inside the other.  Records: depth 1F id 1F text 1F flags, 1E
   between, depth first. */
::method setMenu unguarded
  use strict arg key, records = ""
  d = self~dialog(key)
  if d == .nil then return "0"
  d~menuTree = self~menuTree(records)
  d~showMenuButton
  return "1"

::method menuTree unguarded
  use strict arg records
  root = .OodNativeMenuItem~new(0, "", "")
  path = .array~of(root)
  do record over records~makeArray("1E"x)
    if record == "" then iterate
    parse var record depth "1F"x id "1F"x text "1F"x flags
    if \depth~datatype("W") then iterate
    item = .OodNativeMenuItem~new(id, text, flags)
    parent = path[depth + 1]
    if parent == .nil then parent = root
    parent~kids~append(item)
    path[depth + 2] = item
  end
  return root

/* The user goes through a menu: the id chosen, 0 for none.  ANCHOR is the view it pops up at. */
::method chooseFrom unguarded
  use strict arg menu, anchor = .nil
  do forever
    shown = .array~new
    names = .array~new
    do item over menu~kids
      if item~separator then iterate
      shown~append(item)
      names~append(item~shownText)
    end
    if names~items == 0 then return 0
    chosen = .Android~popupMenu(names, anchor)
    if chosen < 1 | chosen > shown~items then return 0
    item = shown[chosen]
    if item~grayed then return 0
    if item~kids~items == 0 then return item~id
    menu = item
  end

::method popupMenu unguarded
  use strict arg token, x = 0, y = 0, records = ""
  chosen = self~chooseFrom(self~menuTree(records))
  self~fire(-token, "MSGBOX", token, chosen)
  return "1"
/* ---- drawing, pictures and the mouse (stage 3) ------------------------------- */

/* a picture of the program, sent once as a data URL and kept by its name */
::method image unguarded
  expose images
  use strict arg name, url
  parse var url "data:" mime ";base64," data
  images~put(name)                   -- (known even if Android cannot read it: it is not sent again)
  if data == "" then return "1"
  if mime~pos("svg") > 0 then return "1"   -- (the desktop's icons for boxes and buttons: Android shows its own)
  if .Android~image(name, data, .true) == .nil then self~notYet("a picture Android cannot read:" mime)
  return "1"
::method hasImage unguarded
  expose images
  use strict arg name
  return images~hasIndex(name)
::method knowsImage unguarded
  expose images
  use strict arg name
  if name == .nil then return .false
  return images~hasIndex(name)

/* A game's fast screen over a control (lane game-mobile): a view of the kind "surface" of
   android.cls, in the control's place and following it.  TARGET is .oodn~target(control). */
::method surfaceOver unguarded
  use strict arg target
  d = self~dialog(target[1]~key)
  if d == .nil then raise syntax 93.900 array("surfaceOver: the dialog is not shown")
  c = d~control(target[2])
  if c == .nil then raise syntax 93.900 array("surfaceOver: the dialog has no control" target[2])
  return c~surface

/* drawing calls that answer nothing, many in one call: calls apart by 1E, a
   call's fields key, id, verb, values, style apart by 1D */
::method gdiBatch unguarded
  use strict arg batch
  done = 0
  do call over batch~makeArray("1E"x)
    parse var call key "1D"x id "1D"x verb "1D"x values "1D"x style
    d = self~dialog(key)
    if d == .nil then iterate
    layer = d~layerOf(id)
    if layer == .nil then iterate
    layer~gdi(verb, values, style)
    done = done + 1
  end
  return done

/* what was drawn appears: every layer drawn on sends its commands, all in one crossing */
/* A picture drawn by a thread of the program's own is shown when that thread says so (freeDC), not
   when the thread that waits for events happens to pass: that showed it half drawn, as a flicker
   (lane game-mobile, seen on the phone with 0.1-dev30).  One that thread leaves unfinished for a
   fifth of a second is shown as far as it is. */
::method gdiShow unguarded
  expose dialogs pumpThread
  passing = (.context~thread == pumpThread)
  shown = 0
  do d over dialogs~allItems
    shown = shown + d~showLayers(passing)
  end
  if shown > 0 then .Android~flush
  return shown

/* where the finger last was on the screen, and the buttons (1 left, 2 right) */
::method pointerAt unguarded
  expose pointer
  use strict arg x, y, buttons
  pointer = x y buttons
::method pointer unguarded
  expose pointer
  return pointer
/* The layer the finger went down on.  While a program waits inside an event for the finger to
   move (dragDetect), nothing takes the events: what has come is taken when it asks where the
   finger is.  The events for the program stay in their order. */
::method fingerOn unguarded
  expose underFinger
  use strict arg layer
  underFinger = layer
::method takeMoves unguarded
  expose underFinger
  if \var("underFinger") then return
  if underFinger \== .nil then underFinger~takeWaiting
::method captureBy unguarded                   -- the new holder ("key id" or ""); the answer is the one before
  expose capture
  use strict arg holder
  old = capture
  capture = holder
  return old
::method capture unguarded
  expose capture
  return capture
::method cursorTo unguarded
  expose cursor
  use strict arg name
  old = cursor
  if name \== "" then cursor = name
  return old

/* the window at a point of the screen: "key id" (id 0 the dialog itself), "" where there is
   none.  The top dialog first; what lies under a modal dialog is still found, as in Windows. */
::method windowAt unguarded
  expose order
  use strict arg x, y
  if \x~datatype("N") | \y~datatype("N") then return ""
  do i = order~items to 1 by -1
    d = self~dialog(order[i])
    if d == .nil then iterate
    if d~host \== .nil & \d~shown then iterate
    if x < d~screenLeft | x >= d~screenLeft + d~wide | y < d~screenTop | y >= d~screenTop + d~bar + d~high then iterate
    id = 0
    if y >= d~screenTop + d~bar then id = d~childAt(x - d~screenLeft, y - d~screenTop - d~bar)
    if id == "" then id = 0
    return d~key id
  end
  return ""
::method keyDown unguarded;   return "0"
::method keysDown unguarded;  return ""
::method deliver unguarded;   return "0"
::method dropName unguarded;  return ""
::method dropSize unguarded;  return "0"
::method dropFile unguarded;  return ""
::method dropPath unguarded;  return ""
::method dropFree unguarded;  return "1"
::method clipboard unguarded
  use strict arg operation, text = ""
  select case operation~lower
    when "get" then return .Android~clipboard
    when "set" then do; .Android~clipboard = text; return "0"; end     -- 0: it went, as the page answers
    when "empty" then do; .Android~clipboard = ""; return "0"; end
    when "has" then return (.Android~clipboard \== "")
    otherwise return ""
  end


/* A dialog on the Native tab. */
::class OodNativeDialog public
::attribute key get unguarded
::attribute opts unguarded
::attribute modal unguarded
::attribute sp unguarded
::attribute fx unguarded
::attribute fy unguarded
::attribute cx unguarded
::attribute cy unguarded
::attribute left unguarded
::attribute top unguarded
::attribute wide unguarded
::attribute high unguarded
::attribute bar unguarded
::attribute shade unguarded
::attribute frame unguarded
::attribute title unguarded
::attribute caption unguarded
::attribute closer unguarded
::attribute client unguarded
::attribute scroller unguarded               -- the view the client area is scrolled in; .nil inside another dialog
::attribute shown unguarded
::attribute host unguarded                   -- the dialog this one is inside, or .nil
::attribute atX unguarded                    -- its place in that one, in that one's dialog units
::attribute atY unguarded
::attribute subs get unguarded
::attribute group unguarded
::attribute defaultId unguarded
::attribute enabled unguarded
::attribute menuTree unguarded
::attribute points unguarded
::attribute specX unguarded
::attribute specY unguarded
::attribute centred unguarded
::attribute sizable unguarded                -- made with a sizing border (THICKFRAME)
::attribute fills unguarded                  -- it fills the screen: a dialog with sizing rules (ResizingAdmin)

/* The dialog's size and place for the screen as it is now: its font (smaller,
   down to six tenths, for a dialog wider than the screen), the dialog units,
   and where its frame, title and client area go.  Called when it is made and
   whenever the screen changes (a rotation, the keyboard). */
::method fit unguarded
  expose menuButton
  renderer = self~renderer
  h = self~host
  if h \== .nil then do             -- inside another: as much smaller as that one is
    sp = format(renderer~spOf(self~points) * h~sp / renderer~spOf(h~points), , 1)
    /* the units in exactly the other's proportion: rounded by themselves they made a page a
       little wider than the tab it is in */
    own = renderer~unitsOf(renderer~spOf(self~points)); its = renderer~unitsOf(renderer~spOf(h~points))
    self~sp = sp; self~fx = own[1] * h~fx / its[1]; self~fy = own[2] * h~fy / its[2]
    self~left = format(self~atX * h~fx, , 1); self~top = format(self~atY * h~fy, , 1)
    self~wide = format(self~cx * self~fx, , 1); self~high = format(self~cy * self~fy, , 1)
    self~placeFrame
    return
  end
  root = renderer~homeDp
  sp = renderer~spOf(self~points)
  units = renderer~unitsOf(sp)
  need = 1
  if self~cx * units[1] > root[1] & root[1] > 0 then need = root[1] / (self~cx * units[1])
  /* And the height: a dialog that can be sized is made to fit it, for it will fill the screen
     and what is under the edge could not be reached.  Another is made smaller by a quarter at
     the most, so that its text can still be read; what is left over is scrolled. */
  room = root[2] - self~bar
  if self~cy * units[2] > room & room > 0 then do
    fits = room / (self~cy * units[2])
    if self~sizable \== .true then fits = max(0.75, fits)
    need = min(need, fits)
  end
  if need < 1 then do
    sp = format(max(sp * 0.6, sp * need), , 1)
    units = renderer~unitsOf(sp)
  end
  self~sp = sp; self~fx = units[1]; self~fy = units[2]
  /* the units of a font are in quarters: they can still be a little too wide */
  if self~cx * self~fx > root[1] & root[1] > 0 then self~fx = root[1] / self~cx
  over = self~cy * self~fy - room
  if over > 0 & room > 0 & over < room * 0.08 then self~fy = room / self~cy
  wide = format(self~cx * self~fx, , 1); high = format(self~cy * self~fy, , 1)
  bar = self~bar
  left = max(0, (root[1] - wide) / 2)
  top = max(0, (root[2] - high - bar) / 3)              -- (0 for one that is scrolled)
  if \self~centred then do
    left = min(self~specX * self~fx, max(0, root[1] - wide))
    top = min(self~specY * self~fy, max(0, root[2] - high - bar))
  end
  self~left = format(left, , 1); self~top = format(top, , 1); self~wide = wide; self~high = high
  if self~shade \== .nil then self~shade~place(0, 0, root[1] + 1, root[2] + 1)
  self~placeFrame

/* where the dialog is on the screen: left and top are in the dialog it is inside, if any */
::method screenLeft unguarded
  if self~host == .nil then return self~left
  return self~host~screenLeft + self~left
::method screenTop unguarded
  if self~host == .nil then return self~topNow
  return self~host~screenTop + self~host~bar + self~top

/* its top edge: higher up than its place while the keyboard leaves no room for it there */
::method topNow unguarded
  if self~host \== .nil | self~fills == .true then return self~top
  root = self~renderer~rootDp
  return max(0, min(self~top, format(root[2] - self~bar - self~viewHigh, , 1)))

/* a page of a tab under the sizing rules takes the tab's room */
::method takeRoom unguarded
  expose ra
  use strict arg left, top, right, bottom
  self~left = left; self~top = top
  self~wide = max(0, right - left); self~high = max(0, bottom - top)
  self~atX = left / self~host~fx; self~atY = top / self~host~fy
  self~placeFrame
  if ra \== .nil then self~raLayout

::method viewHigh unguarded        -- how much of the dialog's height shows at once
  if self~host \== .nil then return self~high
  root = self~renderer~rootDp
  if root[2] <= self~bar then return self~high
  return min(self~high, format(root[2] - self~bar, , 1))

::method placePages unguarded
  expose all
  do c over all
    if c~pageKeys == .nil then iterate
    parse value c~tabOp("rect", "", "", "") with left top right bottom .
    do key over c~pageKeys
      page = self~renderer~dialog(key)
      if page \== .nil then if page~host \== .nil then page~takeRoom(left, top, right, bottom)
    end
  end

::method placeFrame unguarded
  expose menuButton
  wide = self~wide; bar = self~bar
  self~frame~place(self~left, self~topNow, wide, self~viewHigh + bar)
  self~closer~place(wide - bar, 0, bar, bar)
  if menuButton \== .nil then do
    menuButton~place(wide - 2 * bar - 28, 0, bar + 28, bar)
    self~title~place(0, 0, wide - 2 * bar - 28, bar)
  end
  else self~title~place(0, 0, wide - bar, bar)
  if self~scroller == .nil then self~client~place(0, bar, wide, self~high)
  else do
    self~scroller~place(0, bar, wide, self~viewHigh)
    self~client~place(0, 0, wide, self~high)
  end
  if self~layerOf(0, .false) \== .nil then self~layerOf(0)~place

/* every control takes its place again from its dialog units */
::method layout unguarded
  expose all
  do c over all
    c~layout
  end

::method init unguarded
  expose key renderer controls all subs group shade shown defaultId enabled closable menuTree menuButton layer mouseSubs ra fills sizable
  self~host = .nil; self~atX = 0; self~atY = 0; self~scroller = .nil
  layer = .nil
  mouseSubs = .set~new
  ra = .nil
  fills = .false
  sizable = .false
  menuTree = .nil
  menuButton = .nil
  use strict arg key, renderer
  controls = .directory~new        -- by id, the controls with an id above 0
  all = .array~new
  subs = .set~new
  group = 0
  shade = .nil
  shown = .false
  defaultId = 1
  enabled = .true
  closable = .true

::method renderer unguarded
  expose renderer
  return renderer

::method control unguarded
  expose controls
  use strict arg id
  return controls[id~string]

::method all unguarded
  expose all
  return all

::method addControl unguarded
  expose controls all group
  use strict arg spec
  opts = self~renderer~text(spec["opts"])~upper
  if opts~wordPos("GROUP") > 0 then group = group + 1
  c = .OodNativeControl~new(self, spec, group)
  all~append(c)
  if c~id > 0 then controls[c~id~string] = c
  return c

/* a notification of a control goes to Rexx if the program asked for it, or always */
::method command unguarded
  expose key subs
  use strict arg c, code, always = .false
  if always | subs~hasIndex(c~id"."code) | subs~hasIndex(c~id".*") | subs~hasIndex("*."code) | subs~hasIndex("*.*") then
    self~renderer~fire(key, "CMD", c~id, code)

/* a notification (WM_NOTIFY) goes to Rexx only if the program connected it */
::method note unguarded
  expose key subs
  use strict arg c, event, extra = ""
  if subs~hasIndex(c~id"."event) then self~renderer~fire(key, "NOTIFY", c~id, event, extra)

::method waitsOpen unguarded        -- the program takes the second touch as a double click
  expose subs
  use strict arg c
  return subs~hasIndex(c~id".DBLCLK") | subs~hasIndex(c~id".ACTIVATE")

::method focusId unguarded          -- the control that has the focus, 0 when none has
  expose focusOn
  if \var("focusOn") then return "0"
  if focusOn == .nil then return "0"
  return focusOn~id

/* the control at a point of the client area: the last made that shows there; 0 where
   there is none, "" outside the dialog */
::method childAt unguarded
  expose all
  use strict arg px, py
  if \px~datatype("N") | \py~datatype("N") then return ""
  if px < 0 | py < 0 | px >= self~wide | py >= self~high then return ""
  found = "0"
  do c over all
    if c~id <= 0 then iterate
    if \c~isShown then iterate
    box = c~box
    if px >= box[1] & px < box[1] + box[3] & py >= box[2] & py < box[2] + box[4] then found = c~id
  end
  return found

/* Which control has the focus.  An Android button or list does not take it from an edit
   box when touched; a Windows program expects it to, so the dialog keeps its own. */
::method takeFocus unguarded
  expose focusOn
  use strict arg c
  self~renderer~activate(self, "CLICKACTIVE")
  if var("focusOn") then if focusOn \== .nil then do
    if focusOn == c then return
    old = focusOn
    focusOn = .nil
    old~focusNotice(.false)
  end
  do member over self~renderer~family(self)     -- one focus for a dialog and those inside it
    if member \== self then member~loseFocus
  end
  focusOn = c
  c~focusNotice(.true)

/* The size a tip of a text would take, "w h", and the widest it may be (0: as the dialog). */
::method tipSize unguarded
  expose tipWidths
  use strict arg id, name, a
  if \var("tipWidths") then tipWidths = .directory~new
  widest = tipWidths[id~string]
  if name == "maxWidth" then do
    tipWidths[id~string] = a
    if widest == .nil | widest == 0 then return "-1"
    return widest
  end
  if \widest~isA(.String) then widest = self~wide
  else if \widest~datatype("W") | widest <= 0 then widest = self~wide
  across = 0; lines = 0
  do line over a~makeArray
    long = self~renderer~measureDp(line, self~sp)[1]
    across = max(across, min(long, widest))
    lines = lines + max(1, (long / widest)~ceiling)
  end
  return format(across + 12, , 0) format(max(1, lines) * self~sp * 1.35 + 8, , 0)

/* A dialog just shown has the focus on its first control that can have it, as in Windows, unless
   the program gave it to another.  Only what the program is told: an edit box gets Android's
   own focus, and the keyboard, when it is touched. */
::method startFocus unguarded
  expose focusOn
  do member over self~renderer~family(self)
    if member~focusId \== 0 then return
  end
  if self~host \== .nil then if self~host~shown then return     -- (that one's focus is the one)
  all = self~focusables
  if all~items == 0 then return
  focusOn = all[1]
  focusOn~focusNotice(.true)

::method focusables unguarded                 -- the controls the Tab key would go to, in their order
  found = .array~new
  kinds = .set~of("BUTTON", "CHECK", "RADIO", "EDIT", "LIST", "COMBO", "LISTVIEW", "TREEVIEW", "TAB", "TRACKBAR", "MONTHCALENDAR", "DATETIMEPICKER")
  do c over self~all
    if kinds~hasIndex(c~kind) then if c~canPress & \c~has("NOTAB") then found~append(c)
  end
  return found

::method loseFocus unguarded
  expose focusOn
  if \var("focusOn") then return
  if focusOn == .nil then return
  self~dropFocus(focusOn)

::method dropFocus unguarded
  expose focusOn
  use strict arg c
  if \var("focusOn") then return
  if focusOn \== c then return
  focusOn = .nil
  c~focusNotice(.false)

::method menuButton unguarded
  expose menuButton
  return menuButton

::method showMenuButton unguarded
  expose menuButton
  if menuButton \== .nil then return
  menuButton = .Android~view("button", self~frame)
  menuButton~compact(0)
  menuButton~color("#ffffff", "#1565c0")
  menuButton~text = "Menu"
  menuButton~gravity("center")
  menuButton~on("click", self, "menuPressed")
  self~placeFrame

::method menuPressed unguarded
  expose key menuTree menuButton
  if menuTree == .nil then return
  chosen = self~renderer~chooseFrom(menuTree, menuButton)
  if chosen \== 0 then self~renderer~fire(key, "CMD", chosen, 0)

/* a touch beside a modal dialog: it goes nowhere (0.1-dev22 let it through to the dialog
   under it: seen on the phone, ooPaint's menu opened over its New picture dialog) */
::method shadePressed unguarded
  nop

/* A long press is the right button: the dialog's context menu (WM_CONTEXTMENU), told with
   the control pressed (0 the dialog itself) and its place. */
::method longPressed unguarded
  use arg
  self~contextAt(0, 0, 0)

::method contextAt unguarded      -- .true when the program has a context menu
  expose key subs
  use strict arg id, x, y
  if \subs~hasIndex("0.CTX") then do     -- (inside another dialog: that one may have a menu)
    if self~host == .nil then return .false
    return self~host~contextAt(0, self~left + x, self~top + self~bar + y)
  end
  self~renderer~fire(key, "CTX", id, format(self~screenLeft + x, , 0), format(self~screenTop + self~bar + y, , 0))
  return .true

::method closePressed unguarded
  expose key closable
  if closable then self~renderer~fire(key, "CMD", 2, 0)

/* the dialog's own operations (a control id of 0) */
::method operation unguarded
  expose key closable ra
  use strict arg name, a, b, c
  select case name
    when "exists" then return "1"
    when "getText" then return self~caption
    when "setText" then do
      self~caption = a
      self~title~text = a
      return "1"
    end
    when "show", "hide" then do
      self~shown = (name == "show")
      self~frame~visible = self~shown
      if self~shade \== .nil then self~shade~visible = self~shown
      return "1"
    end
    when "isVisible" then return self~shown
    when "enable" then do; self~enabled = (a \== "0"); return "1"; end
    when "isEnabled" then return self~enabled
    when "focus", "top", "reposition" then return "1"
    when "focusId" then return self~focusId
    when "tab" then do                 -- the focus to the next control (a 1) or the one before
      all = self~focusables
      if all~items == 0 then return "1"
      at = 0
      do i = 1 to all~items
        if all[i]~id == self~focusId then at = i
      end
      if a == "1" then at = at // all~items + 1
      else at = (max(at, 1) + all~items - 2) // all~items + 1
      all[at]~nativeView~focus
      self~takeFocus(all[at])
      return "1"
    end
    when "childAt" then return self~childAt(a, b)
    when "rect" then return format(self~screenLeft, , 0) format(self~screenTop, , 0) format(self~screenLeft + self~wide, , 0) format(self~screenTop + self~high + self~bar, , 0)
    when "clientRect" then return "0 0" format(self~wide, , 0) format(self~high, , 0)
    when "origin" then return format(self~screenLeft, , 0) format(self~screenTop + self~bar, , 0) "1.000000"
    when "move" then do
      if a~datatype("N") & b~datatype("N") then do
        self~left = format(a, , 1); self~top = format(b, , 1)
        if self~host \== .nil then do     -- (kept in units: it moves with the other dialog)
          self~atX = a / self~host~fx; self~atY = b / self~host~fy
        end
        self~placeFrame
      end
      return "1"
    end
    when "size" then do
      if a~datatype("N") & b~datatype("N") then do
        self~wide = format(a, , 1); self~high = max(0, format(b, , 1) - self~bar)
        if self~host \== .nil then do
          self~cx = self~wide / self~fx; self~cy = self~high / self~fy
          if ra \== .nil then self~raLayout
        end
        self~placeFrame
      end
      return "1"
    end
    when "closeBox" then do
      closable = (a \== "0")
      self~closer~enabled = closable
      return "1"
    end
    when "default" then do; self~defaultId = a; return "1"; end
    when "color" then do
      if a \== "" then self~client~color("", self~renderer~colorOf(a))
      return "1"
    end
    when "backdrop" then do            -- a picture behind the controls
      if \self~renderer~knowsImage(a) then return "0"
      how = "behind"
      if b == "" | b~caselessPos("TILE") > 0 then how = "behindtile"
      if b~caselessPos("STRETCH") > 0 then how = "behindfit"
      self~client~picture(a, how)
      return "1"
    end
    when "gdi" then return self~layerOf(0)~gdi(a, b, c)
    when "mouseSub" then do
      self~wantMouse(a)
      self~layerOf(0)
      return "1"
    end
    when "mouse" then return self~mouseOp(0, a, b)
    when "ra.init" then return self~raInit(a)
    when "ra.limits" then return "1"   -- (on a phone the dialog fills the screen, whatever its limits)
    when "dropFiles" then return "1"
    otherwise
      self~renderer~notYet("the dialog's operation" name)
      return ""
  end

/* ---- drawing and the mouse ---- */

/* the drawing layer of the client area (id 0) or of a control; made when first asked for */
::method layerOf unguarded
  expose layer
  use strict arg id, make = .true
  if id == 0 then do
    if layer == .nil & make then layer = .OodNativeLayer~new(self, .nil)
    return layer
  end
  c = self~control(id)
  if c == .nil then return .nil
  return c~layer(make)

::method showLayers unguarded
  expose layer all
  use strict arg passing = .false
  shown = 0
  if layer \== .nil then shown = shown + layer~show(passing)
  do c over all
    own = c~layer(.false)
    if own \== .nil then shown = shown + own~show(passing)
  end
  return shown

::method wantMouse unguarded
  expose mouseSubs
  use strict arg name
  mouseSubs~put(name~upper)
::method wantsMouse unguarded
  expose mouseSubs
  use strict arg name
  return mouseSubs~hasIndex(name)

/* the contract's op "mouse" for the dialog (id 0) or a control */
::method mouseOp unguarded
  expose key
  use strict arg id, verb, value
  renderer = self~renderer
  select case verb
    when "capture" then return renderer~captureBy(key id)
    when "release" then return renderer~captureBy("")
    when "getCapture" then return renderer~capture
    when "state" then do
      renderer~takeMoves                -- (a program that waits in a loop for the finger, as dragDetect does)
      return renderer~pointer
    end
    when "cursor" then return renderer~cursorTo(value)
    otherwise
      renderer~notYet("the mouse call" verb)
      return ""
  end

/* ---- sizing rules (ResizingAdmin) -----------------------------------------------
   On a phone a dialog that can be sized fills the screen, and is sized again
   when the screen turns or the keyboard comes; its controls follow by the
   program's rules, as the page works them out (its raLayout).  The rules:
   {"def": 4 edges, "ctrls": [[id, 4 edges] ...], "ended": 0|1}; an edge is
   [how, the edge pinned to, of which control (0: the dialog)]. */
::method raInit unguarded
  expose ra all fills
  use strict arg spec
  rules = .json~fromJSON(spec)
  ra = .directory~new
  ra~orig = .array~of(0, 0, self~wide + 0, self~high + 0)
  ra~ended = (rules["ended"] == 1)
  ra~rows = .array~new
  seen = .set~new
  do row over rules["ctrls"]
    c = self~control(row[1])
    if c == .nil | seen~hasIndex(row[1]) then iterate
    seen~put(row[1])
    ra~rows~append(.array~of(c, row~section(2), c~edges, c~edges))
  end
  do c over all
    if c~id <= 0 | seen~hasIndex(c~id) then iterate
    seen~put(c~id)
    ra~rows~append(.array~of(c, rules["def"], c~edges, c~edges))
  end
  fills = .true
  self~fill
  return "1"

/* A dialog with a sizing border whose program follows its size itself (it asked for
   RESIZE) fills the screen too, from when it is shown: on a phone a window that can be
   sized is as large as the screen.  (Until 0.1-dev25 only a dialog with sizing rules did;
   the designer's studio, 480 by 320 dialog units, stood wider than the screen upright and
   higher than it turned.) */
::method fillIfSizing unguarded
  expose fills subs
  if fills | self~sizable \== .true then return
  if \subs~hasIndex("0.RESIZE") then return
  fills = .true
  self~fill

/* A dialog too wide for the screen has its text made smaller, down to six tenths, so that the
   places it was designed with fit.  A program that has then put every control it shows at a
   place of its own, in pixels of the screen as it is, does not need that: its text gets the
   size it has beside those pixels on a desktop (8 points: 10.7), and the program is told its
   size again, for it may have measured its texts.  (The designer's studio from v0.96, one pane
   at a time on a phone: its text was 8 sp.) */
::method laidOutByProgram unguarded
  expose all ra key grown
  if grown == .true | ra \== .nil | self~host \== .nil then return
  size = format(self~renderer~spOf(self~points) * 0.8, , 1)
  if self~sp >= size then do
    grown = .true
    return
  end
  do c over all
    if c~placedByProgram | \c~isShown then iterate
    its = c~box
    if its[3] > 3 & its[4] > 3 then return         -- (one of a dot or so is not for the eye)
  end
  grown = .true
  self~sp = size
  self~layout
  self~renderer~fire(key, "WM", 0, "RESIZE", format(self~wide, , 0) || "1F"x || format(self~high, , 0))

/* the dialog takes the whole screen; its controls follow, and the program is told */
::method fill unguarded
  expose ra key subs shown
  if self~host \== .nil then do      -- inside another: it has the room it was given
    if ra \== .nil then self~raLayout
    return
  end
  root = self~renderer~rootDp
  wide = format(root[1], , 1); high = format(max(0, root[2] - self~bar), , 1)
  changed = (wide \= self~wide | high \= self~high)
  self~left = 0; self~top = 0; self~wide = wide; self~high = high
  if self~shade \== .nil then self~shade~place(0, 0, root[1] + 1, root[2] + 1)
  self~placeFrame
  if ra \== .nil then self~raLayout
  if \changed then return
  if subs~hasIndex("0.RESIZE") then self~renderer~fire(key, "WM", 0, "RESIZE", format(wide, , 0) || "1F"x || format(high, , 0))
  if subs~hasIndex("0.SIZEMOVEENDED") then self~renderer~fire(key, "WM", 0, "SIZEMOVEENDED", "")
  if ra \== .nil then if ra~ended then self~renderer~fire(key, "WM", 0, "RASIZEENDED", "")

::method raLayout unguarded
  expose ra
  cur = .array~of(0, 0, self~wide + 0, self~high + 0)
  do item over ra~rows
    now = .array~new(4)
    do side = 1 to 4                 -- left, top, right, bottom
      edge = item[2][side]
      was = ra~orig; is = cur
      if edge[3] \== .nil then if edge[3] \== 0 then do other over ra~rows
        if other[1]~id == edge[3] then do
          was = other[3]; is = other[4]
          leave
        end
      end
      how = edge[1]
      select case how
        when "S" then now[side] = item[3][side] - self~raCoord(edge[2], was) + self~raCoord(edge[2], is)
        when "ML" then now[side] = now[1] + (item[3][3] - item[3][1])
        when "MT" then now[side] = now[2] + (item[3][4] - item[3][2])
        otherwise                    -- proportional: the same edge of the window it is pinned to
          span = was[4] - was[2]
          spanNow = is[4] - is[2]
          if side == 1 | side == 3 then do
            span = was[3] - was[1]; spanNow = is[3] - is[1]
          end
          if span == 0 then span = 1
          now[side] = is[side] + (item[3][side] - was[side]) * (spanNow / span)
      end
      now[side] = now[side]~trunc
    end
    item[4] = .array~of(now[1], now[2], now[3], now[4])
    item[1]~moveTo(now[1], now[2], max(0, now[3] - now[1]), max(0, now[4] - now[2]))
  end
  self~placePages

::method raCoord private unguarded
  use strict arg edge, r             -- r: left, top, right, bottom
  select case edge
    when "LEFT" then return r[1]
    when "TOP" then return r[2]
    when "RIGHT" then return r[3]
    when "BOTTOM" then return r[4]
    when "XCENTER" then return (r[1] + r[3]) / 2
    when "YCENTER" then return (r[2] + r[4]) / 2
    otherwise return 0
  end

::method discard unguarded
  expose all menuButton layer
  if layer \== .nil then layer~discard
  do c over all
    c~discard
  end
  if menuButton \== .nil then menuButton~remove
  self~client~remove
  if self~scroller \== .nil then self~scroller~remove
  self~closer~remove
  self~title~remove
  self~frame~remove
  if self~shade \== .nil then self~shade~remove

::method module_version unguarded
  return "0.1-dev62"
::method module_lastChanged unguarded
  return "2027-01-01"


/* A control of a dialog: its view or views, and what the program may ask of it. */
::class OodNativeControl public
::attribute id get
::attribute kind get
::attribute opts get
::attribute group get
::attribute view get            -- (the Android view; tests inject events on it)

::method init
  expose dialog id kind opts group view extras text items selected checked value low high step,
         visible enabled modified cue x y wide tall radio st
  use strict arg dialog, spec, group
  st = .directory~new              -- what the larger controls keep (a tab's tabs, a list-view's rows ...)
  renderer = dialog~renderer
  kind = renderer~text(spec["kind"])
  id = spec["id"]
  if \id~datatype("W") then id = -1
  opts = renderer~text(spec["opts"])~upper
  text = renderer~text(spec["text"])
  items = .array~new
  selected = 0                     -- the selected item, counted from 1; 0 none
  checked = 0
  value = 0; low = 0; high = 100; step = 10
  visible = .true; enabled = .true; modified = .false; cue = ""
  extras = .array~new
  radio = .false
  st~du = .array~of(spec["x"], spec["y"], spec["cx"], spec["cy"])    -- its rectangle in dialog units
  do i = 1 to 4                     -- (a tool bar or status bar may be made with no rectangle: it docks)
    if st~du[i] == .nil then st~du[i] = 0
    else if \st~du[i]~datatype("N") then st~du[i] = 0
  end
  x = 0; y = 0; wide = 0; tall = 0
  parent = dialog~client
  pad = .Android~dp(4)             -- (compact takes the screen's pixels)
  select case kind
    when "BUTTON" then do
      view = .Android~view("button", parent)
      view~compact(.Android~dp(2))
      /* one line, cut off where the button ends: a word too long for a narrow button was
         broken in two (seen on the phone: "Comme" over "nt") */
      if \self~has("MULTILINE") then view~lines(1, "clip")
      view~text = self~plain(text)
      view~on("click", self, "clicked")
      view~on("long", self, "longPressed")
      if self~has("DEFAULT") then dialog~defaultId = id
    end
    when "CHECK", "RADIO" then do
      radio = (kind == "RADIO")
      if radio then view = .Android~view("radio", parent)
      else view = .Android~view("check", parent)
      view~compact(0)
      rows = 1                         -- (as many lines as its rectangle has rows: a longer text is cut, not run on into the row below)
      if st~du[4]~datatype("N") then rows = max(1, st~du[4] % 9)
      view~lines(rows)
      view~text = self~plain(text)
      view~on("change", self, "toggled")
      if self~has("LTEXT") then view~markSide("right")
    end
    when "GROUP" then do
      /* Android has no group box: four thin panels are its frame, a label its text */
      do 4
        line = .Android~view("panel", parent)
        line~color("", "#a0a0a0")
        extras~append(line)
      end
      view = .Android~view("label", parent)
      view~compact(pad)
      view~color("", "#f0f0f0")
      view~text = self~plain(text)
    end
    when "STATIC" then do
      view = .Android~view("label", parent)
      view~compact(0)
      across = "left"
      if self~has("CENTER") then across = "center"
      else if self~has("RIGHT") then across = "right"
      down = "top"
      if spec["cy"] <= 12 | self~has("CENTERIMAGE") then down = "middle"
      view~gravity(across, down)
      view~text = self~plain(text)
      if self~has("BORDER") then view~outline("#7a7a7a")
      if self~has("NOTIFY") then view~on("click", self, "clicked")
      view~on("long", self, "longPressed")
    end
    when "EDIT" then do
      if self~has("MULTILINE") then view = .Android~view("memo", parent)
      else view = .Android~view("edit", parent)
      view~compact(pad)
      view~color("", "#ffffff")
      view~text = text
      view~on("change", self, "typed")
      view~on("focus", self, "focused")
      view~on("click", self, "tapped")
      view~edit("quiet", 1)                -- (the text the program sets does not come back as typing)
      if self~has("MULTILINE") then nop
      else if self~has("PASSWORD") then view~edit("password", 1)      -- dots, and the keyboard learns nothing of it
      else if self~has("NUMBER") then view~edit("number", 1)
      if self~has("UPPER") then view~edit("upper", 1)
      if self~has("LOWER") then view~edit("lower", 1)
      if self~has("CENTER") then view~gravity("center", self~has("MULTILINE")~?("top", "middle"))
      else if self~has("RIGHT") then view~gravity("right", self~has("MULTILINE")~?("top", "middle"))
      if self~has("MULTILINE") then if self~has("HSCROLL") | self~has("AUTOSCROLLH") then view~edit("wrap", 0)
      if self~has("READONLY") then view~edit("readonly", 1)     -- (it still scrolls, and its text can be selected)
      if \self~has("MULTILINE") | self~has("NOWANTRETURN") then do      -- Enter presses the default button
        view~edit("enter", 1)
        view~on("enter", self, "entered")
      end
      st~hidden = self~has("PASSWORD") & \self~has("MULTILINE")
      st~margins = "0 0"
      st~typing = .false
    end
    when "LIST" then do
      st~multi = self~has("MULTI")          -- LBS_MULTIPLESEL: a touch turns a line's mark
      st~marks = .array~new
      st~caret = 0
      view = .Android~view("list", parent)
      view~color("", "#ffffff")
      view~on("select", self, "chosen")
      view~on("long", self, "longPressed")
    end
    when "COMBO" then do
      /* A drop-down list is Android's spinner.  A combo box that takes any text (no LIST) is
         an edit box with an arrow beside it that opens the lines as a menu. */
      st~typed = \self~has("LIST")
      if st~typed then do
        view = .OodNativeComboField~new(parent)
        view~edit("quiet", 1)
        if self~has("UPPER") then view~edit("upper", 1)
        if self~has("LOWER") then view~edit("lower", 1)
        view~edit("enter", 1)
        view~on("enter", self, "entered")
        view~on("change", self, "fieldTyped")
        view~on("focus", self, "focused")
        view~on("click", self, "tapped")
        view~arrow~on("click", self, "linesAsked")
      end
      else do
        view = .Android~view("combo", parent)
        view~on("select", self, "chosen")
      end
    end
    when "PROGRESS" then do
      view = .Android~view("progress", parent)
      if self~has("VERTICAL") then view~turn(270)        -- (it fills from the bottom)
    end
    when "TRACKBAR" then do
      view = .Android~view("slider", parent)
      view~on("change", self, "slid")
      view~on("release", self, "slidEnd")
      view~ownKeys(.false)
      if self~has("VERTICAL") then view~turn(90)         -- (its least value is at the top, as in Windows)
    end
    when "UPDOWN" then do
      /* Two arrows too small for a finger become a minus and a plus beside the buddy,
         which gives up the room for them. */
      st~buddy = 0
      st~setInt = self~has("BUDDYINT")
      st~wrap = self~has("WRAP")
      if self~has("AUTOBUDDY") & dialog~all~items > 0 then st~buddy = dialog~all[dialog~all~items]~id
      view = .Android~view("panel", parent)
      minus = .Android~view("button", view)
      minus~compact(0); minus~text = "-"; minus~gravity("center")
      minus~on("click", self, "steppedDown")
      plus = .Android~view("button", view)
      plus~compact(0); plus~text = "+"; plus~gravity("center")
      plus~on("click", self, "steppedUp")
      minus~repeats; plus~repeats
      extras~append(minus); extras~append(plus)
    end
    when "DATETIMEPICKER" then do
      st~date = date("S")~left(4)"-"date("S")~substr(5, 2)"-"date("S")~right(2)"T"time()
      st~date = st~date~left(19)
      st~dmin = ""; st~dmax = ""
      st~std = "SHORT"
      if self~has("TIME") then st~std = "TIME"
      if self~has("LONG") then st~std = "LONG"
      st~format = ""
      st~valid = .true
      st~showNone = self~has("SHOWNONE")
      st~canParse = self~has("CANPARSE")
      st~upDown = self~has("UPDOWN")
      st~fieldTexts = .table~new        -- the texts of the program's own fields
      st~queried = .false
      st~asked = ""
      view = .Android~view("button", parent)
      view~compact(pad)
      view~lines(1, "clip")
      view~on("click", self, "datePressed")
      view~text = self~dateShown
    end
    when "MONTHCALENDAR" then do
      /* A month of small days is no use to a finger: the chosen date is shown, and a touch
         opens Android's own date dialog.  The state the program asks about is kept here. */
      st~sel = self~isoToday
      st~today = st~sel
      st~month = st~sel~left(8)"01"
      st~dmin = ""; st~dmax = ""
      st~first = 6                      -- (Sunday, as the page starts; 0 is Monday)
      st~mode = "month"
      st~delta = 1
      st~bold = .directory~new
      st~isBold = .false
      view = .Android~view("button", parent)
      view~on("click", self, "calendarPressed")
      self~showDay
    end
    when "TAB" then do
      st~tabs = .array~new
      st~cur = -1
      st~buttons = .array~new
      view = .Android~view("panel", parent)
    end
    when "LISTVIEW" then do
      st~cols = .array~new
      st~rows = .array~new
      st~uid = 0
      st~focus = -1
      st~ex = .set~new
      st~single = self~has("SINGLESEL")
      st~edits = self~has("EDIT")          -- LVS_EDITLABELS
      st~view = "ICON"                     -- (Windows' own, when the program names none)
      do word over .array~of("LIST", "SMALLICON", "REPORT")
        if self~has(word) then st~view = word
      end
      view = .Android~view("table", parent)
      view~color("", "#ffffff")
      view~on("select", self, "rowTapped")
      view~on("check", self, "boxTapped")
      view~on("long", self, "longPressed")
      view~on("header", self, "headerTapped")
    end
    when "TREEVIEW" then do
      st~nodes = .directory~new
      st~roots = .array~new
      st~nextH = 0
      st~selH = 0
      st~shown = .array~new
      st~edits = self~has("EDIT")          -- TVS_EDITLABELS
      view = .Android~view("list", parent)
      view~color("", "#ffffff")
      view~on("select", self, "nodeTapped")
      view~on("long", self, "longPressed")
    end
    when "FRAME" then do
      /* createBlackRect, createGrayFrame and the like: a filled rectangle, or its outline.
         A canvas with no handler: a touch on it goes on to what lies under it. */
      view = .Android~view("canvas", parent)
      st~frameColor = "#000000"
      if self~has("WHITE") then st~frameColor = "#ffffff"
      else if self~has("GRAY") then st~frameColor = "#a0a0a0"
      else if self~has("ETCHED") then st~frameColor = "#d5d5d5"
      renderer~soil(self)
    end
    when "IMAGE" then do
      /* createStaticImage: nothing of its own; its picture is drawn on its layer (op image) */
      view = .Android~view("label", parent)
      if self~has("SUNKEN") | self~has("BORDER") then view~outline("#a0a0a0")
    end
    when "STATUSBAR" then do
      /* a bar along the bottom of the dialog, in parts: a panel with a label for each part.
         A part's edge is its right edge in the bar; -1 is "to the end of the bar". */
      view = .Android~view("panel", parent)
      view~color("", "#e0e0e0")
      st~parts = .array~of(self~newPart(-1))
      st~simple = .false; st~simpleText = ""; st~partViews = .array~new
      renderer~soil(self)
    end
    when "REBAR" then do
      /* bands along the top of the dialog, side by side; a band starts a new row at
         BREAK, or when it does not fit; each has its words and the control it holds */
      view = .Android~view("panel", parent)
      view~color("", "#e0e0e0")
      view~toBack
      st~bands = .array~new; st~bandViews = .array~new
      st~fg = ""
      renderer~soil(self)
    end
    when "TOOLBAR" then do
      /* a row of buttons along the top of the dialog (the bottom, made with BOTTOM) */
      view = .Android~view("panel", parent)
      view~color("", "#ececec")
      if self~has("ADJUSTABLE") then view~on("long", self, "barHeld")
      st~buttons = .array~new; st~buttonViews = .array~new
      renderer~soil(self)
    end
    when "SCROLLBAR" then do
      /* A scroll bar drawn here on a canvas: a track and a thumb a finger can take.
         The thumb's place is the program's (sb.pos); while it is dragged it follows the finger. */
      st~sbLow = 0; st~sbHigh = 100; st~sbPos = 0; st~sbDrag = .nil
      st~vertical = self~has("VERTICAL")
      view = .Android~view("canvas", parent)
      view~on("touch", self, "barTouched")
      renderer~soil(self)
    end
    otherwise
      renderer~notYet("the control" kind)
      view = .Android~view("label", parent)
      view~compact(pad)
      view~color("#607d8b", "#eceff1")
      view~text = "["kind~lower"]"
  end
  self~layout
  if self~has("HIDDEN") then do
    visible = .false
    view~visible = .false
  end
  if self~has("DISABLED") then do
    enabled = .false
    view~enabled = .false
  end

::method has
  expose opts
  use strict arg word
  return opts~pos(word) > 0

/* a text without its accelerator mark: && is an ampersand */
::method plain unguarded
  use strict arg text
  out = .mutableBuffer~new
  i = 1
  do while i <= text~length
    ch = text~subChar(i)
    if ch == "&" then do
      if text~subChar(i + 1) == "&" then do
        out~append("&")
        i = i + 1
      end
    end
    else out~append(ch)
    i = i + 1
  end
  return out~string

::method dialog
  expose dialog
  return dialog

::method discard
  expose view extras st
  if st~layer \== .nil then st~layer~discard
  if st~surface \== .nil then st~surface~remove
  do extra over extras
    extra~remove
  end
  view~remove

/* The control's place and size from its dialog units and the dialog's units as
   they are now: when it is made, and again when the screen changes. */
::method layout
  expose dialog kind view extras text x y wide tall st
  if st~own \== .true then do       -- (a control placed by a sizing rule or by the program keeps that place)
    du = st~du
    x = format(du[1] * dialog~fx, , 1); y = format(du[2] * dialog~fy, , 1)
    wide = format(du[3] * dialog~fx, , 1); tall = format(du[4] * dialog~fy, , 1)
  end
  if st~fontPoints \== .nil then view~font(dialog~renderer~spOf(st~fontPoints) * dialog~sp / dialog~renderer~spOf(8), st~fontBold, st~fontFixed)   -- a font of its own (pointFont)
  else if .set~of("GROUP", "EDIT", "DATETIMEPICKER", "MONTHCALENDAR")~hasIndex(kind) then view~font(dialog~sp)
  st~fontNow = .nil
  if kind == "MONTHCALENDAR" then if st~isBold == .true then view~font(dialog~sp, .true)
  if .set~of("BUTTON", "STATIC")~hasIndex(kind) then self~fitText
  if .set~of("LIST", "COMBO", "LISTVIEW", "TREEVIEW")~hasIndex(kind) then self~rowFont
  select case kind
    when "GROUP" then do
      half = dialog~fy * 4
      edge = 1
      extras[1]~place(x, y + half, wide, edge)
      extras[2]~place(x, y + tall - edge, wide, edge)
      extras[3]~place(x, y + half, edge, tall - half)
      extras[4]~place(x + wide - edge, y + half, edge, tall - half)
      box = dialog~renderer~measureDp(self~plain(text), dialog~sp)
      view~place(x + 8, y, min(wide - 16, box[1] + 8), dialog~fy * 8)
    end
    when "COMBO" then view~place(x, y, wide, max(dialog~fy * 13, dialog~sp * 2.2))   -- (the shown line only: cy is the list's height)
    when "TRACKBAR", "PROGRESS" then do
      if self~has("VERTICAL") then      -- turned about its middle: laid out as it is before the turn
        view~place(x + (wide - tall) / 2, y + (tall - wide) / 2, tall, wide)
      else view~place(x, y, wide, tall)
    end
    when "CHECK", "RADIO" then do
      /* Android's box is as high as it is: in a lower rectangle its top and bottom were cut off
         (seen on the phone as "( )").  Until 0.1-dev48 the view was made higher than its row:
         it then lay over the rows beside it, and a touch in one could choose the next.  Now it
         is made as high as it needs and drawn smaller, its text at the size it should have. */
      if tall < 26 & tall > 0 then do
        each = tall / 26
        st~scale = each
        self~fitText
        view~scale(each)
        view~place(x, y, wide / each, 26)
      end
      else do
        st~scale = 1
        self~fitText
        view~scale(1)
        view~place(x, y, wide, tall)
      end
    end
    when "UPDOWN" then do
      /* a minus and a plus inside the buddy's own rectangle, at its right: never over
         the control beside it (0.1-dev22 put the plus under the track bar) */
      buddy = dialog~control(st~buddy)
      each = 28
      if buddy \== .nil then do
        place = buddy~makeRoom
        x = place[1]; y = place[2]; tall = place[3]; each = place[4]
      end
      wide = 2 * each
      view~place(x, y, wide, tall)
      extras[1]~place(0, 0, each, tall)
      extras[2]~place(each, 0, each, tall)
    end
    when "TAB" then do
      view~place(x, y, wide, tall)
      dialog~renderer~soil(self)
    end
    when "REBAR" then do                  -- docked along the top; as tall as its bands
      tall = 1; wide = dialog~wide
      x = 0; y = 0
      view~place(x, y, wide, tall)
      dialog~renderer~soil(self)
    end
    when "STATUSBAR" then do              -- docked: along the bottom, as wide as the dialog
      tall = format(max(dialog~sp * 2, 20), , 1); wide = dialog~wide
      x = 0; y = format(dialog~high - tall, , 1)
      view~place(x, y, wide, tall)
      dialog~renderer~soil(self)
    end
    when "TOOLBAR" then do                -- docked: along the top, or the bottom
      tall = format(max(dialog~sp * 2.8, 30), , 1); wide = dialog~wide
      x = 0; y = 0
      if self~has("BOTTOM") then y = format(dialog~high - tall, , 1)
      view~place(x, y, wide, tall)
      dialog~renderer~soil(self)
    end
    when "FRAME" then do
      view~place(x, y, wide, tall)
      dialog~renderer~soil(self)
    end
    otherwise view~place(x, y, wide, tall)
  end
  if st~surface \== .nil then st~surface~place(x, y, wide, tall)
  if st~layer \== .nil then do
    st~layer~place
    if st~boxed \== .nil then do       -- a centred or stretched picture follows its place
      st~layer~gdi("clear", "", "")
      st~layer~boxed(word(st~boxed, 1), wide, tall, st~boxed~subWord(2))
    end
  end
  if kind == "SCROLLBAR" then dialog~renderer~soil(self)

/* its rectangle in the dialog's client area: left, top, width, height */
::method box
  expose x y wide tall
  return .array~of(x + 0, y + 0, wide + 0, tall + 0)

::method edges                     -- left, top, right, bottom
  expose x y wide tall
  return .array~of(x + 0, y + 0, x + wide, y + tall)

/* placed by a sizing rule: left, top, width, height */
::method moveTo
  expose x y wide tall st
  use strict arg x, y, wide, tall
  st~own = .true
  self~layout

/* the game's surface over the control (OodNativeRenderer~surfaceOver) */
::method surface
  expose st dialog x y wide tall visible
  if st~surface == .nil then do
    st~surface = .Android~view("surface", dialog~client)
    st~surface~place(x, y, wide, tall)
    st~surface~toFront
    if \visible then st~surface~visible = .false
  end
  return st~surface
/* the drawing layer over the control; made when first asked for */
::method layer
  expose st dialog visible
  use strict arg make = .true
  if st~layer == .nil & make then do
    st~layer = .OodNativeLayer~new(dialog, self)
    if \visible then st~layer~visible = .false
  end
  return st~layer

/* the program draws the control itself: it shows no text of its own */
::method ownerDrawn
  expose st view kind
  if st~ownerDraw == .true then return
  st~ownerDraw = .true
  if kind == "BUTTON" | kind == "STATIC" then view~text = ""

/* The font of a label, a button, a check box or a radio button: the dialog's, or its own.
   Android's letters are wider than those the dialog was drawn for, so a text that does not
   fit is written smaller, by a quarter at the most and never under 7 sp; what still does not
   fit is cut, as before. */
::method fitText
  expose dialog kind view text wide tall st
  size = dialog~sp
  own = (st~fontPoints \== .nil)
  if own then size = dialog~renderer~spOf(st~fontPoints) * dialog~sp / dialog~renderer~spOf(8)
  each = 1
  if st~scale \== .nil then each = st~scale
  shown = self~plain(text)
  room = wide - 2
  lines = 1
  select case kind
    when "BUTTON" then room = wide - 6
    when "CHECK", "RADIO" then room = wide - 32 * each          -- (Android's box or ring)
    otherwise nop
  end
  if kind == "STATIC" | self~has("MULTILINE") then lines = max(1, (tall / (size * 1.35))~trunc)
  smallest = min(size, max(7, size * 0.75))
  if shown \== "" & room > 0 & \st~hasIndex("BMP") & shown~pos("0A"x) == 0 then do
    /* a text that surely fits is not measured: no letter is wider than its size */
    if shown~length * size > room * lines then do
      if lines > 1 then room = room * 0.9                       -- (lines end at words)
      need = dialog~renderer~measuredWidth(shown, format(size, , 1))
      if need > room * lines then size = max(smallest, size * room * lines / need)
    end
  end
  size = format(size, , 1)
  if st~fontNow == size then return
  st~fontNow = size
  view~font(format(size / each, , 1), st~fontBold == .true, st~fontFixed == .true)
::method fittedSize                -- (for a test: the size its text is written in, in sp)
  expose st
  return st~fontNow
::method rowFont                   -- the rows of a list: the dialog's font, or the program's own
  expose dialog view st kind
  size = dialog~sp
  if st~fontPoints \== .nil then size = format(dialog~renderer~spOf(st~fontPoints) * dialog~sp / dialog~renderer~spOf(8), , 1)
  if kind == "COMBO" then view~itemFont(size)
  else view~itemFont(size, st~fontFixed == .true)
::method unitBox                   -- (for a test: the place the program gave, in dialog units; .nil if it moved it since)
  expose st
  if st~own == .true then return .nil
  return st~du
::method fontPoints                -- (for a test: the size of a font of its own, "" if it has the dialog's)
  expose st
  if st~fontPoints == .nil then return ""
  return st~fontPoints
::method wantsMouse
  expose st
  use strict arg name
  if st~mouse == .nil then return .false
  return st~mouse~hasIndex(name)

/* -- status bar */
::method newPart private
  use strict arg edge
  part = .directory~new
  part~edge = edge; part~text = ""; part~tip = ""; part~icon = ""
  return part

/* the parts as labels in the bar: made again when the parts or the bar's size change */
::method renderParts
  expose view st wide tall dialog
  do old over st~partViews
    old~remove
  end
  st~partViews = .array~new
  if wide < 1 | tall < 1 then return
  shown = st~parts
  if st~simple then do
    only = self~newPart(-1)
    only~text = st~simpleText
    shown = .array~of(only)
  end
  left = 0
  do i = 1 to shown~items
    part = shown[i]
    right = part~edge
    if right < 0 | right > wide then right = wide
    label = .Android~view("label", view)
    label~compact(.Android~dp(3))
    label~lines(1)
    label~font(dialog~sp)
    label~gravity("left", "middle")
    label~text = part~text
    label~place(left + 1, 1, max(0, right - left - 2), tall - 2)
    label~on("click", self, "partTapped")
    st~partViews~append(label)
    left = right
    if left >= wide then leave
  end

::method partTapped unguarded          -- NM_CLICK: the part (from 1) and the point
  expose st dialog
  use arg tapped
  do i = 1 to st~partViews~items
    if st~partViews[i] == tapped then dialog~note(self, "SBCLICK", i || self~sep || "0 0")
  end

::method statusOp
  expose st dialog
  use strict arg name, a, b
  i = -1
  if a~datatype("W") then i = a
  part = .nil
  if i >= 0 & i < st~parts~items then part = st~parts[i + 1]
  select case name
    when "setParts" then do
      edges = a~space
      if edges == "" then return "0"
      fresh = .array~new
      do k = 1 to edges~words
        if \edges~word(k)~datatype("W") then return "0"
        made = self~newPart(edges~word(k))
        if k <= st~parts~items then do
          made~text = st~parts[k]~text; made~tip = st~parts[k]~tip; made~icon = st~parts[k]~icon
        end
        fresh~append(made)
      end
      st~parts = fresh
    end
    when "parts" then do
      edges = ""
      do each over st~parts
        edges = edges each~edge
      end
      return edges~strip
    end
    when "setText" then do
      if i == 255 | (st~simple & a == "") then st~simpleText = b
      else do
        if part == .nil then return "0"
        part~text = b
      end
    end
    when "text" then do
      if i == 255 then return st~simpleText
      if part == .nil then return ""
      return part~text
    end
    when "has" then return (part \== .nil | i == 255)~?("1", "0")
    when "setTip" then do
      if part == .nil then return "0"
      part~tip = b
      return "1"
    end
    when "tip" then do
      if part == .nil then return ""
      return part~tip
    end
    when "icon" then do
      if part == .nil then return "0"
      part~icon = b
      if b \== "" then dialog~renderer~notYet("a status bar part's picture")
      return "1"
    end
    when "simple" then do
      was = st~simple
      st~simple = (a == "1")
      if was \== st~simple then dialog~note(self, "SIMPLEMODECHANGE", "")
    end
    when "isSimple" then return st~simple~?("1", "0")
    when "rect" then do
      if part == .nil then return ""
      box = self~box
      left = 0
      if i > 0 then if st~parts[i]~edge >= 0 then left = st~parts[i]~edge
      right = part~edge
      if right < 0 then right = box[3]
      return format(left, , 0) 0 format(right, , 0) format(box[4], , 0)
    end
    when "minHeight" then return "1"
    when "bk" then return ""
    otherwise
      dialog~renderer~notYet("the status bar's operation" name)
      return ""
  end
  dialog~renderer~soil(self)
  return "1"

/* -- tool bar: its buttons are directories: cmd, text, style and state (sets of words), image */
::method renderButtons
  expose view st wide tall dialog
  do old over st~buttonViews
    old[1]~remove
  end
  st~buttonViews = .array~new
  if wide < 1 | tall < 1 then return
  left = 2
  icons = .array~new
  if st~hasIndex("ICONS") then icons = st~icons
  do button over st~buttons
    if button~state~hasIndex("HIDDEN") then iterate
    if button~style~hasIndex("SEP") then do
      left = left + 8
      iterate
    end
    label = button~text
    icon = .nil
    if button~image~datatype("W") then if button~image >= 0 & icons~items > button~image then icon = icons[button~image + 1]
    if label == "" & icon == .nil then do    -- (no picture for it: its number stands for it)
      label = "[" || button~image || "]"
      if st~hasIndex("ICONS") then dialog~renderer~notYet("a tool bar picture the image list does not have (its number is shown)")
    end
    made = .Android~view("button", view)
    made~compact(.Android~dp(2))
    made~lines(1, "clip")
    made~font(dialog~sp)
    made~text = label
    width = dialog~renderer~measureDp(label, dialog~sp)[1] + 20
    if icon \== .nil then do           -- the picture over the whole button, or before its words
      if label == "" then do
        made~icon(icon[1], icon[2], icon[3], icon[4], icon[5], icon[6], "center")
        width = max(icon[4] + 16, 36)
      end
      else do
        made~icon(icon[1], icon[2], icon[3], icon[4], icon[5], icon[6], "left")
        width = width + icon[4] + 4
      end
    end
    made~place(left, 2, width, tall - 4)
    made~enabled = button~state~hasIndex("ENABLED")
    if button~state~hasIndex("CHECKED") | button~state~hasIndex("PRESSED") then made~color("", "#b0c4de")
    made~on("click", self, "toolPressed")
    made~on("long", self, "toolHeld")
    st~buttonViews~append(.array~of(made, button, left + width / 2))
    left = left + width + 2
  end

/* a button of the bar: a check button turns, one of a check group takes the mark from
   its neighbours; then the button's command, and the bar's notices as Windows orders them */
::method toolPressed unguarded
  expose st dialog
  use arg pressed
  button = .nil
  do pair over st~buttonViews
    if pair[1] == pressed then button = pair[2]
  end
  if button == .nil then return
  at = 0
  do i = 1 to st~buttons~items
    if st~buttons[i] == button then at = i
  end
  if button~style~hasIndex("CHECKGROUP") then do
    low = at
    do while low > 1
      if \st~buttons[low - 1]~style~hasIndex("CHECKGROUP") then leave
      low = low - 1
    end
    high = at
    do while high < st~buttons~items
      if \st~buttons[high + 1]~style~hasIndex("CHECKGROUP") then leave
      high = high + 1
    end
    do k = low to high
      st~buttons[k]~state~remove("CHECKED")
    end
    button~state~put("CHECKED")
    dialog~renderer~soil(self)
  end
  else if button~style~hasIndex("CHECK") then do
    if button~state~hasIndex("CHECKED") then button~state~remove("CHECKED")
    else button~state~put("CHECKED")
    dialog~renderer~soil(self)
  end
  dialog~note(self, "RELEASED", "")
  dialog~renderer~fire(dialog~key, "CMD", button~cmd, 0)
  dialog~note(self, "TBCLICK", button~cmd || self~sep || self~toolPoint(pressed))

/* A long press on a CCS_ADJUSTABLE tool bar beside its buttons opens its Customize Toolbar
   dialog, as the double click does on a desktop. */
::method barHeld unguarded
  expose dialog
  dialog~renderer~fire(dialog~key, "NOTIFY", self~id, "TBCUSTOMIZE", "")

::method toolHeld unguarded          -- a long press is the right button
  expose st dialog
  use arg pressed
  do pair over st~buttonViews
    if pair[1] == pressed then dialog~note(self, "TBRCLICK", pair[2]~cmd || self~sep || self~toolPoint(pressed))
  end

::method toolPoint                   -- the middle of a button, on the screen
  expose st dialog x y tall
  use strict arg pressed
  across = 0
  do pair over st~buttonViews
    if pair[1] == pressed then across = pair[3]
  end
  return format(dialog~screenLeft + x + across, , 0) format(dialog~screenTop + dialog~bar + y + tall / 2, , 0)

::method words private
  use strict arg text
  found = .set~new
  do word over text~upper~makeArray(" ")
    if word \== "" then found~put(word)
  end
  return found

::method showButton private
  use strict arg button
  return button~cmd || self~sep || button~text || self~sep || button~style~makeArray~sort~makeString("L", " ") || self~sep || button~state~makeArray~sort~makeString("L", " ") || self~sep || button~image

::method toolOp
  expose st dialog tall
  use strict arg name, a, b, c
  found = .nil                        -- by its command
  do each over st~buttons
    if each~cmd == a & \each~style~hasIndex("SEP") then do
      found = each
      leave
    end
  end
  select case name
    when "insert" then do             -- insert(index or -1, cmd SEP text SEP style SEP state SEP image)
      parts = b~makeArray(self~sep)
      button = .directory~new
      button~cmd = 0; button~text = ""; button~image = -1
      if parts~items > 0 then if parts[1]~datatype("W") then button~cmd = parts[1] + 0
      if parts~items > 1 then button~text = parts[2]
      styles = "BUTTON"
      if parts~items > 2 then if parts[3] \== "" then styles = parts[3]
      button~style = self~words(styles)
      states = ""
      if parts~items > 3 then states = parts[4]
      button~state = self~words(states)
      if parts~items > 4 then if parts[5]~datatype("W") then button~image = parts[5] + 0
      at = -1
      if a~datatype("W") then at = a
      if at < 0 | at >= st~buttons~items then st~buttons~append(button)
      else if at == 0 then st~buttons~insert(button, .nil)
      else st~buttons~insert(button, at)        -- (after the item at AT from 1: before the one at AT from 0)
    end
    when "delete" then do
      if \a~datatype("W") then return "0"
      if a < 0 | a >= st~buttons~items then return "0"
      st~buttons~delete(a + 1)
    end
    when "count" then return st~buttons~items
    when "indexOf" then do
      do i = 1 to st~buttons~items
        if st~buttons[i] == found then return i - 1
      end
      return -1
    end
    when "get" then do
      if \a~datatype("W") then return ""
      if a < 0 | a >= st~buttons~items then return ""
      return self~showButton(st~buttons[a + 1])
    end
    when "byCmd" then do
      if found == .nil then return ""
      return self~showButton(found)
    end
    when "setText" then do
      if found == .nil then return "0"
      found~text = b
    end
    when "setImage" then do
      if found == .nil then return "0"
      if b~datatype("W") then found~image = b + 0
    end
    when "setState" then do
      if found == .nil then return "0"
      if c == "1" then found~state~put(b~upper)
      else found~state~remove(b~upper)
    end
    when "has" then do
      if found == .nil then return "0"
      return found~state~hasIndex(b~upper)~?("1", "0")
    end
    when "height" then return format(tall, , 0)
    otherwise
      dialog~renderer~notYet("the tool bar's operation" name)
      return ""
  end
  dialog~renderer~soil(self)
  return "1"

/* Tool tips: a finger does not hover, so none is shown.  The operations answer as a tip
   that is never up would, and a program that only adds and sets tips runs on. */
::method tipOp
  expose dialog id
  use strict arg name, a = ""
  if name == "maxWidth" | name == "measure" then return dialog~tipSize(id, name, a)
  select case name
    when "shown", "active" then return "0"
    when "text", "title", "pos", "toolRect", "tree" then return ""
    otherwise return "1"
  end

/* -- scroll bar */
::method drawBar
  expose view st wide tall
  if wide < 1 | tall < 1 then return   -- (a canvas with no size has nothing to draw on)
  view~draw("Z" .Android~density)
  long = wide
  if st~vertical then long = tall
  pos = st~sbPos
  if st~sbDrag \== .nil then pos = st~sbDrag
  range = st~sbHigh - st~sbLow
  thumb = max(24, long / 5)
  at = 0
  if range > 0 then at = (long - thumb) * (pos - st~sbLow) / range
  at = format(max(0, min(long - thumb, at)), , 1)
  if st~vertical then view~draw("C #e0e0e0", "F 0 0" wide tall, "C #757575", "F 1" at max(1, wide - 2) format(thumb, , 1))
  else view~draw("C #e0e0e0", "F 0 0" wide tall, "C #757575", "F" at "1" format(thumb, , 1) max(1, tall - 2))

/* the finger on the bar: where it is along the track is a position.  While it is down
   the program is told SB_THUMBTRACK (5); when it lifts, SB_THUMBPOSITION (4) and SB_ENDSCROLL (8). */
::method barTouched unguarded
  expose dialog st wide tall id
  use arg , extra
  parse var extra what rest
  n = rest~words
  if n < 2 then return
  density = .Android~density
  along = rest~word(n - 1) / density; long = wide
  if st~vertical then do; along = rest~word(n) / density; long = tall; end
  thumb = max(24, long / 5)
  share = 0
  if long > thumb then share = max(0, min(1, (along - thumb / 2) / (long - thumb)))
  pos = format(st~sbLow + share * (st~sbHigh - st~sbLow), , 0)
  renderer = dialog~renderer
  if what == "down" | what == "move" then do
    if st~sbDrag == pos then return
    st~sbDrag = pos
    renderer~fire(dialog~key, "SB", id, 5, pos)
  end
  else if what == "up" then do
    st~sbDrag = .nil
    renderer~fire(dialog~key, "SB", id, 4, pos)
    renderer~fire(dialog~key, "SB", id, 8, 0)
  end
  else return
  renderer~soil(self)

/* An up-down takes room at the right of its buddy, which is made narrower: each
   of its two buttons a third of the buddy's width, between 22 and 32 dp.  The
   answer: where the up-down goes (left, top, height) and a button's width. */
::method makeRoom
  expose view x y wide tall
  each = min(32, max(22, wide / 3))
  wide = max(wide - 2 * each, 20)
  view~place(x, y, wide, tall)
  return .array~of(x + wide, y, tall, each)

/* ---- the larger controls ---------------------------------------------------- */

::method sep
  return "1F"x

/* fill the view again from what is kept here (called once before the next wait) */
::method render
  expose kind view st dialog x y wide tall
  select case kind
    when "SCROLLBAR" then self~drawBar
    when "FRAME" then do
      if wide >= 1 & tall >= 1 then do
        if self~has("RECT") then view~draw("Z" .Android~density, "N", "C" st~frameColor, "F 0 0" wide tall)
        else view~draw("Z" .Android~density, "N", "C" st~frameColor, "W 1", "R 0.5 0.5" wide - 1 tall - 1)
      end
    end
    when "STATUSBAR" then self~renderParts
    when "TOOLBAR" then self~renderButtons
    when "REBAR" then self~renderBands
    when "LISTVIEW" then do
      titles = .array~new
      widths = .array~new
      boxes = st~ex~hasIndex("CHECKBOXES")
      do col over st~cols
        titles~append(col[1])
        widths~append(max(32, col[2]))
      end
      /* The icon, small icon and list views have no columns: on a phone each is one list of
         the names, as wide as the control, with the picture of that view and no titles. */
      report = (st~view == "REPORT")
      if \report | titles~items == 0 then do
        titles = .array~of("")
        widths = .array~of(wide)
      end
      else if self~noTitles then do i = 1 to titles~items
        titles[i] = ""
      end
      rows = .array~new
      ticks = .array~new             -- (Android's own check boxes, one in each row; until 0.1-dev60 "[x]" was written there)
      chosen = 0
      do i = 1 to st~rows~items
        row = st~rows[i]
        if report then cells = row~cells~copy
        else do
          first = row~cells[1]
          if first == .nil then first = ""
          cells = .array~of(first)
        end
        if boxes then ticks~append(row~checked == .true)
        rows~append(cells)
        if row~selected & chosen == 0 then chosen = i
      end
      view~columns(titles, widths)
      icons = .nil                   -- (a list-view in report view draws from the small list)
      if st~hasIndex("SMALLICONS") then if st~smallIcons~items > 0 then icons = st~smallIcons
      if icons == .nil | st~view == "ICON" then if st~hasIndex("NORMALICONS") then if st~normalIcons~items > 0 then icons = st~normalIcons
      if icons \== .nil | st~hasIndex("DREWPICTURES") then do
        specs = .array~new
        do i = 1 to st~rows~items
          index = ""
          if st~hasIndex("ROWICONS") then index = st~rowIcons[st~rows[i]~uid]
          specs~append(self~pictureSpec(icons, index))
        end
        view~rowPictures(specs)
        st~drewPictures = .true
      end
      view~rows = rows
      if boxes | st~hadTicks == .true then view~rowChecks(ticks)
      st~hadTicks = boxes
      view~keepSelected(chosen)
      self~revealNow
      self~askColors
    end
    when "TREEVIEW" then do
      st~shown = .array~new
      lines = .array~new
      do h over st~roots
        self~showNode(h, 0, lines)
      end
      icons = .nil
      if st~hasIndex("NORMALICONS") then if st~normalIcons~items > 0 then icons = st~normalIcons
      if icons == .nil then if st~hasIndex("SMALLICONS") then if st~smallIcons~items > 0 then icons = st~smallIcons
      if icons \== .nil | st~hasIndex("DREWPICTURES") then do
        specs = .array~new
        do h over st~shown
          index = ""
          if st~hasIndex("NODEICONS") then do
            pair = st~nodeIcons[h]
            if pair \== .nil then index = word(pair, 1 + (h == st~selH))
          end
          specs~append(self~pictureSpec(icons, index))
        end
        view~rowPictures(specs)
        st~drewPictures = .true
      end
      view~items = lines
      if st~revealNode \== .nil then do
        parse value st~revealNode with h how
        st~revealNode = .nil
        at = st~shown~index(h + 0)
        if at \== .nil then st~reveal = at how
      end
      row = st~shown~index(st~selH)
      if row == .nil then row = 0
      view~keepSelected(row)
      self~revealNow
      self~askColors
    end
    when "TAB" then do
      do button over st~buttons
        button~remove
      end
      st~buttons = .array~new
      count = st~tabs~items
      if count == 0 then return
      each = wide / count
      strip = min(tall, max(32, dialog~fy * 14))
      do i = 1 to count
        button = .Android~view("button", view)
        button~place((i - 1) * each, 0, each, strip)
        button~compact(.Android~dp(2))
        button~font(dialog~sp)
        button~text = self~plain(st~tabs[i])
        button~gravity("center")
        if i - 1 == st~cur then button~color("#ffffff", "#1976d2")
        else button~color("#263238", "#cfd8dc")
        if st~hasIndex("ICONS") & st~tabIcons \== .nil then do
          index = st~tabIcons[i]
          if index \== .nil & index~datatype("W") then if index >= 0 & index < st~icons~items then do
            icon = st~icons[index + 1]
            button~icon(icon[1], icon[2], icon[3], icon[4], icon[5], icon[6], "left")
          end
        end
        button~on("click", self, "tabPressed")
        st~buttons~append(button)
      end
    end
    otherwise nop
  end

/* A row to be brought into view is remembered until the rows are on the screen: "near" (as
   little as shows it whole) or "top".  A drawing alone moves nothing. */
::method reveal
  expose dialog st
  use strict arg row, how = "near"
  st~reveal = row how
  dialog~renderer~soil(self)
::method revealNow private
  expose view st
  if st~reveal == .nil then return
  parse value st~reveal with row how
  st~reveal = .nil
  if row > 0 then view~reveal(row, how)

/* a tree item: those it is in are opened, and it is brought into view */
::method revealNode
  expose st kind
  use strict arg h, how = "near"
  node = st~nodes[h]
  if node == .nil then return .false
  up = st~nodes[node~parent]
  do while up \== .nil
    up~open = .true
    up = st~nodes[up~parent]
  end
  st~revealNode = h how
  self~dialog~renderer~soil(self)
  return .true

::method noTitles unguarded       -- a list-view whose column titles are not shown
  expose st
  return st~view \== "REPORT" | self~has("NOHEADER")

::method showNode private
  expose st
  use strict arg h, level, lines
  node = st~nodes[h]
  if node == .nil then return
  mark = "   "
  if node~kids~items > 0 then do
    if node~open then mark = "- "
    else mark = "+ "
  end
  if st~dropH == h then mark = "E296B6"x" "       -- (a drop target: a small triangle)
  st~shown~append(h)
  lines~append(copies("    ", level) || mark || node~text)
  if node~open then do kid over node~kids
    self~showNode(kid, level + 1, lines)
  end

/* -- track bar */
::method slid unguarded
  expose dialog value low
  use arg , extra
  value = low + extra
  dialog~note(self, "TRACK", value || self~sep || "DRAG")

::method slidEnd unguarded       -- the finger left the track bar: where it was left, then the end
  expose dialog value
  dialog~note(self, "TRACK", value || self~sep || "POSITION")
  dialog~note(self, "TRACK", value || self~sep || "ENDTRACK")

/* -- up-down */
::method steppedUp unguarded
  self~stepBy(1)
::method steppedDown unguarded
  self~stepBy(-1)
::method stepBy
  expose dialog value low high st
  use strict arg delta
  next = value + delta
  if next > high then do
    if st~wrap then next = low
    else next = high
  end
  if next < low then do
    if st~wrap then next = high
    else next = low
  end
  dialog~note(self, "DELTAPOS", value || self~sep || (next - value))
  self~setPosition(next)
::method setPosition
  expose dialog value low high st
  use strict arg position
  value = min(high, max(low, position))
  buddy = dialog~control(st~buddy)
  if buddy \== .nil then if st~setInt & buddy~kind == "EDIT" then buddy~operation("setText", value, "", "")

/* -- date and time picker */
/* The text follows the program's format string (setFormat), or the style: SHORT, CENTURY,
   LONG and TIME, written as the phone's locale has it (en-US, or day first and 24 hours).
   A touch opens Android's date dialog, its time dialog, or both, as the format has fields.
   What Windows does with the keyboard is in a small menu that opens first when there is
   more to do than choose: type the text (CANPARSE), no date (SHOWNONE), and up and down
   for the fields the program fills itself (X, XX ...). */
::method dateFormat                -- the format string in force
  expose st
  if st~format \== "" then return st~format
  us = .Android~locale~caselessEquals("en-US")
  select case st~std
    when "TIME" then return us~?("h:mm:ss tt", "HH:mm:ss")
    when "LONG" then return us~?("dddd, MMMM d, yyyy", "dddd, d MMMM yyyy")
    otherwise return us~?("M/d/yyyy", "dd/MM/yyyy")
  end

::method dateTokens                -- the format in pieces: "F" and a field, or "L" and words to show
  use strict arg format
  pieces = .array~new
  i = 1
  do while i <= format~length
    ch = format~substr(i, 1)
    if ch == "'" then do             -- '...' is shown as it is, '' in it is a quote
      words = ""
      i = i + 1
      empty = .true
      do while i <= format~length
        ch = format~substr(i, 1)
        if ch == "'" then do
          if format~substr(i + 1, 1) \== "'" | (empty & words == "") then leave
          i = i + 1
        end
        words = words || ch
        empty = .false
        i = i + 1
      end
      if empty then words = "'"
      pieces~append(.array~of("L", words))
      i = i + 1
      iterate
    end
    if "dMyhHmstXg"~pos(ch) > 0 then do
      stop = format~verify(ch, "N", i)
      if stop == 0 then stop = format~length + 1
      pieces~append(.array~of("F", format~substr(i, stop - i)))
      i = stop
      iterate
    end
    pieces~append(.array~of("L", ch))
    i = i + 1
  end
  return pieces

::method dateField                 -- one field's text
  expose st
  use strict arg f
  parse value st~date with year "-" month "-" day "T" hour ":" minute ":" second
  n = f~length
  select case f~left(1)
    when "d" then do
      if n == 1 then return day + 0
      if n == 2 then return day
      name = date("W", year || month || day, "S")
      if n == 3 then return name~left(3)
      return name
    end
    when "M" then do
      if n == 1 then return month + 0
      if n == 2 then return month
      name = date("M", year || month || day, "S")
      if n == 3 then return name~left(3)
      return name
    end
    when "y" then do
      if n == 1 then return year~right(1)
      if n == 2 then return year~right(2)
      return year
    end
    when "h" then do
      twelve = (hour + 11) // 12 + 1
      if n > 1 then return twelve~right(2, 0)
      return twelve
    end
    when "H" then if n > 1 then return hour; else return hour + 0
    when "m" then if n > 1 then return minute; else return minute + 0
    when "s" then if n > 1 then return second~left(2); else return second~left(2) + 0
    when "t" then return (hour < 12)~?("AM", "PM")~left(min(n, 2))
    when "X" then do
      if st~fieldTexts[f] == .nil then return ""
      return st~fieldTexts[f]
    end
    otherwise return ""                -- (g: the era, not shown)
  end

::method dateShown
  expose st
  if \st~valid then return (st~std == "TIME" & st~format == "")~?("(no time)", "(no date)")
  shown = ""
  do piece over self~dateTokens(self~dateFormat)
    if piece[1] == "L" then shown = shown || piece[2]
    else shown = shown || self~dateField(piece[2])
  end
  return shown

::method ownFields                 -- the fields the program fills (X, XX ...), each once
  found = .array~new
  do piece over self~dateTokens(self~dateFormat)
    if piece[1] == "F" then if piece[2]~left(1) == "X" then if \found~hasItem(piece[2]) then found~append(piece[2])
  end
  return found

/* the program is asked for the texts of its own fields: once for a date and a format */
::method askFields
  expose dialog st
  fields = self~ownFields
  if fields~items == 0 then return
  names = fields~makeString("L", " ")
  if \st~queried then do
    st~queried = .true
    dialog~note(self, "FORMATQUERY", names)
  end
  if st~asked == st~date then return
  st~asked = st~date
  dialog~note(self, "FORMAT", st~date || self~sep || names)

::method stampOf                   -- any stamp as yyyy-mm-ddThh:mm:ss; "" if it is not one
  use strict arg stamp
  if stamp~length < 10 then return ""
  stamp = stamp~left(19)~translate("T", " ")
  if stamp~strip~length < 19 then return stamp~left(10)"T00:00:00"
  return stamp

::method inRange                   -- a stamp, brought into the range the program set
  expose st
  use strict arg stamp
  if st~dmin \== "" then if stamp~left(10) << st~dmin~left(10) then return st~dmin~left(10)"T00:00:00"
  if st~dmax \== "" then if stamp~left(10) >> st~dmax~left(10) then return st~dmax~left(10)"T23:59:59"
  return stamp

/* the user, or the program's answer to the user, changes the date */
::method userDate
  expose dialog st view
  use strict arg stamp
  stamp = self~inRange(stamp)
  changed = (stamp \== st~date) | \st~valid
  st~date = stamp
  st~valid = .true
  view~text = self~dateShown
  if changed then dialog~note(self, "DATETIMECHANGE", st~date || self~sep || "1")
  self~askFields

::method noDate
  expose dialog st view
  if \st~showNone | \st~valid then return
  st~valid = .false
  view~text = self~dateShown
  dialog~note(self, "DATETIMECHANGE", st~date || self~sep || "0")

::method datePressed unguarded
  expose dialog st view
  dialog~takeFocus(self)
  letters = ""
  do piece over self~dateTokens(self~dateFormat)
    if piece[1] == "F" then letters = letters || piece[2]~left(1)
  end
  wantsTime = letters~verify("hHms", "M") > 0
  wantsDate = letters~verify("dMy", "M") > 0 | \wantsTime
  names = .array~of(wantsDate~?("Choose the date", "Choose the time"))
  acts = .array~of("choose")
  if st~canParse then do
    names~append("Type it"); acts~append("type")
  end
  do f over self~ownFields
    shown = self~dateField(f)
    if shown == "" then shown = f
    names~append(shown "up"); acts~append("key 38" f)
    names~append(shown "down"); acts~append("key 40" f)
  end
  if st~showNone & st~valid then do
    names~append(wantsDate~?("No date", "No time")); acts~append("none")
  end
  act = "choose"
  if names~items > 1 then do
    chosen = .Android~popupMenu(names, view)
    if chosen < 1 | chosen > acts~items then return
    act = acts[chosen]
  end
  select case act~word(1)
    when "none" then self~noDate
    when "type" then do
      text = .Android~askText(self~dateShown)
      if text \== .nil then dialog~note(self, "USERSTRING", st~date || self~sep || text)
    end
    when "key" then dialog~note(self, "WMKEYDOWN", act~word(3) || self~sep || st~date || self~sep || act~word(2))
    otherwise self~chooseDate(wantsDate, wantsTime)
  end

::method chooseDate
  expose dialog st
  use strict arg wantsDate, wantsTime
  stamp = st~date
  if wantsDate then do
    if \st~upDown then dialog~note(self, "DROPDOWN")
    picked = .Android~pickDate(stamp~left(10), st~dmin~left(10)~strip, st~dmax~left(10)~strip)
    if \st~upDown then dialog~note(self, "CLOSEUP")
    if picked == "" then return
    stamp = picked || stamp~substr(11)
  end
  if wantsTime then do
    picked = .Android~pickTime(stamp~substr(12, 5))
    if picked \== "" then stamp = stamp~left(11) || picked":00"     -- (Android's dialog has no seconds)
    else if \wantsDate then return
  end
  self~userDate(stamp)

::method isoToday                   -- today, as the calendar's dates are kept: yyyy-mm-ddT00:00:00
  now = date("S")
  return now~left(4)"-"now~substr(5, 2)"-"now~right(2)"T00:00:00"

::method isoDay                     -- any stamp that starts yyyy-mm-dd, as a day; "" if it is not one
  use strict arg stamp
  if stamp~length < 10 then return ""
  return stamp~left(10)"T00:00:00"

::method calendarShown
  expose st
  parse value st~sel with year "-" month "-" day "T" .
  if .Android~locale~caselessEquals("en-US") then return month + 0"/"day + 0"/"year
  return day + 0"/"month + 0"/"year

/* The user chose a day in Android's dialog: outside the range nothing changes, as a
   day outside it cannot be touched on a desktop. */
::method calendarPressed unguarded
  expose dialog st view
  picked = .Android~pickDate(st~sel~left(10))
  if picked == "" then return
  day = self~isoDay(picked)
  if st~dmin \== "" then if day << st~dmin then return
  if st~dmax \== "" then if day >> st~dmax then return
  st~sel = day
  moved = (st~month \== day~left(8)"01")
  st~month = day~left(8)"01"
  self~showDay
  if moved & self~has("DAYSTATE") then
    dialog~note(self, "GETDAYSTATE", self~firstShown~isoDate~left(8)"01T00:00:00" || self~sep || 3)
  dialog~note(self, "SELCHANGE", day || self~sep || day)
  dialog~note(self, "SELECT", day || self~sep || day)
  dialog~note(self, "RELEASED", "")

/* the date as the button shows it: with its week for WEEKNUMBERS, bold on a day the program made bold */
::method showDay
  expose st view dialog
  shown = self~calendarShown
  parse value st~sel with year "-" month "-" day "T" .
  if self~has("WEEKNUMBERS") then shown = shown "(week" .DateTime~new(year, month, day)~weekNumber")"
  view~text = shown
  numeric digits 12
  mask = st~bold[year * 12 + month - 1]
  bold = .false
  if mask \== .nil then bold = (mask % 2 ** (day - 1) // 2 == 1)
  if bold \== st~isBold then do
    st~isBold = bold
    view~font(dialog~sp, bold)
  end

::method dayIsBold                  -- (for a test)
  expose st
  return st~isBold
::method canPress                   -- neither disabled nor hidden
  expose enabled visible
  return enabled \== .false & visible \== .false

::method firstShown                 -- the first day of the six weeks a month is shown in
  expose st
  parse value st~month with year "-" month "-" day "T" .
  first = .DateTime~new(year, month, day)
  return first~addDays(-((first~weekDay - 1 - st~first + 7) // 7))    -- (weekDay: Monday 1; st~first: Monday 0)

/* A part of the calendar (getGridInfo): rectangle, first and last day, name, chosen.  The days
   are those of the month.  The phone shows the date alone, so a rectangle is where the part
   has its place when the month is laid out in the control: a line for the title, one for the
   days' names, six weeks, and today's line.  "" when there is no such part. */
::method calendarPart
  expose st wide tall
  use strict arg part, at
  if st~mode \== "month" then return ""
  parse var at row col .
  from = self~firstShown
  parse value st~month with year "-" month "-" .
  first = .DateTime~new(year, month, 1)
  last = first~addDays(first~daysInMonth - 1)
  rows = 9 - self~has("NOTODAY")
  high = tall / rows
  each = wide / 7
  left = 0; top = 0; right = wide; bottom = tall
  start = ""; finish = ""; name = ""; chosen = 0
  select case part
    when "CONTROL" then do; start = from; finish = from~addDays(41); end
    when "PREV" then do; right = each; bottom = high; end
    when "NEXT" then do; left = wide - each; bottom = high; end
    when "FOOTER" then do
      if self~has("NOTODAY") then return ""
      top = tall - high
    end
    when "CALENDAR", "HEADER" then do
      start = first; finish = last
      name = first~monthName year
      if part == "HEADER" then bottom = high
    end
    when "BODY" then do
      start = from; finish = from~addDays(41)
      top = 2 * high; bottom = 8 * high
    end
    when "ROW" then do
      if row < 0 | row > 5 then return ""
      start = from~addDays(row * 7); finish = start~addDays(6)
      top = (2 + row) * high; bottom = top + high
    end
    when "CELL" then do
      if row < 0 | row > 5 | col < 0 | col > 6 then return ""
      start = from~addDays(row * 7 + col); finish = start
      top = (2 + row) * high; bottom = top + high
      left = col * each; right = left + each
      name = start~day
      chosen = (start~isoDate~left(10) == st~sel~left(10)) + 0
    end
    otherwise return ""
  end
  if start \== "" then do
    start = start~isoDate~left(19); finish = finish~isoDate~left(19)
  end
  box = format(left, , 0) format(top, , 0) format(right, , 0) format(bottom, , 0)
  return box || self~sep || start || self~sep || finish || self~sep || name || self~sep || chosen

::method calendarOp                 -- ooDialog's mc.* operations, answered from the kept state
  expose dialog st view wide tall
  use strict arg name, a, b
  select case name
    when "get" then return st~sel
    when "set" then do
      day = self~isoDay(a)
      if day == "" then return "0"
      st~sel = day
      st~month = day~left(8)"01"
      self~showDay
      return "1"
    end
    when "today" then do
      if a \== "" then st~today = self~isoDay(a)
      return st~today
    end
    when "range" then do
      st~dmin = self~isoDay(a); st~dmax = self~isoDay(b)
      if st~dmin \== "" then if st~sel << st~dmin then st~sel = st~dmin
      if st~dmax \== "" then if st~sel >> st~dmax then st~sel = st~dmax
      st~month = st~sel~left(8)"01"
      self~showDay
      return "1"
    end
    when "getRange" then return st~dmin || self~sep || st~dmax
    when "months" then do             -- the first and last day shown, and the months they touch
      parse value st~month with year "-" month "-" day "T" .
      first = .DateTime~new(year, month, day)
      if a == "P" then do             -- with the days of the months before and after: six weeks
        from = self~firstShown
        to = from~addDays(41)
        count = (to~year - from~year) * 12 + to~month - from~month + 1
      end
      else do
        from = first
        if month == 12 then to = .DateTime~new(year + 1, 1, 1)~addDays(-1)
        else to = .DateTime~new(year, month + 1, 1)~addDays(-1)
        count = 1
      end
      return from~isoDate~left(19) || self~sep || to~isoDate~left(19) || self~sep || count
    end
    when "firstDay" then do
      if a~datatype("W") then st~first = a // 7
      return st~first
    end
    when "view" then do
      if a == "" then return st~mode
      if "month year decade century"~wordPos(a) == 0 then return "0"
      old = st~mode
      st~mode = a
      if old \== a then dialog~note(self, "VIEWCHANGE", a || self~sep || old)
      return "1"
    end
    when "minRect" then return format(wide, , 0) format(tall, , 0)
    when "todayWidth" then do          -- (NOTODAY: there is no such line)
      if self~has("NOTODAY") then return "0"
      return format(wide, , 0)
    end
    /* the bold days, a mask for each month: the date shown is bold on one of them */
    when "dayState", "dayStateFrom" then do
      if name == "dayState" then do
        from = self~firstShown
        masks = a
      end
      else do
        from = .DateTime~fromIsoDate(self~isoDay(a)".000000")
        masks = b
      end
      year = from~year; month = from~month
      do mask over masks~makeArray(" ")
        if mask~datatype("W") then st~bold[year * 12 + month - 1] = mask
        month = month + 1
        if month > 12 then do; month = 1; year = year + 1; end
      end
      self~showDay
      return "1"
    end
    when "grid" then return self~calendarPart(a, b)
    otherwise
      dialog~renderer~notYet("operation mc."name "of a month calendar")
      return ""
  end

::method partViews                  -- (for a test: a status bar's parts)
  expose st
  return st~partViews
::method buttonViews                -- (for a test: a tool bar's buttons and their views)
  expose st
  return st~buttonViews

::method showBitmap                 -- the button's picture as it is now: the disabled one while disabled
  expose st view enabled kind
  if kind \== "BUTTON" then return
  name = st~bmp
  if enabled == .false & st~bmpOff \== "" then name = st~bmpOff
  if st~bmpStretch then view~picture(name, "fit")
  else if st~hasIndex("BMPAT") then view~picture(name, "at", word(st~bmpAt, 1), word(st~bmpAt, 2))
  else view~picture(name, "center")

::method iconRows                   -- an image list's rows, from ooDialog's text of them:
  use strict arg json                -- [["name",x,y,width,height,"r,g,b"],...]
  rows = .array~new
  if json~length < 4 then return rows
  rest = json~substr(3, json~length - 3)         -- (the last row keeps its own bracket: until 0.1-dev59 its mask ended in a quote mark)
  do while rest \== ""
    parse var rest '"' name '",' x ',' y ',' width ',' height ',"' mask '"]' rest
    name = name~changeStr('\"', '"')~changeStr('\\', '\')
    rows~append(.array~of(name, x, y, width, height, mask))
    if rest~left(2) == ",[" then rest = rest~substr(3)
    else rest = ""
  end
  return rows

/* A button's image list: the first picture, the fourth while it is disabled; a list of one
   serves both.  (Those for a mouse over it, a press and the focus are not shown.) */
::method showIcon
  expose st view enabled text
  if \st~hasIndex("ICONS") then return
  icons = st~icons
  if icons~items == 0 then return
  icon = icons[1]
  if enabled == .false & icons~items > 3 then icon = icons[4]
  side = "left"
  if st~iconSide \== .nil then if "left right top bottom center"~wordPos(st~iconSide) > 0 then side = st~iconSide
  if self~plain(text)~strip == "" then side = "center"
  view~icon(icon[1], icon[2], icon[3], icon[4], icon[5], icon[6], side)

/* Custom draw: after a list-view or tree-view is drawn the program is asked for the colours of
   its rows ("CD"), one question at a time; its answer (cd.paint) is laid on them.  A phone's
   list tells no scrolling, so the rows are asked for all at once, the first 300. */
::method askColors
  expose st kind dialog id
  if st~custom \== .true then return
  if st~customBusy == .true then do
    st~customAgain = .true
    return
  end
  if kind == "LISTVIEW" then do
    last = min(300, st~rows~items) - 1
    if last < 0 then return
    rows = 0 last
  end
  else do
    rows = ""
    do i = 1 to min(300, st~shown~items)
      level = 0
      up = st~nodes[st~nodes[st~shown[i]]~parent]
      do while up \== .nil
        level = level + 1
        up = st~nodes[up~parent]
      end
      rows = rows st~shown[i]":"level
    end
    if rows == "" then return
  end
  st~customBusy = .true
  dialog~renderer~fire(dialog~key, "CD", id, "ROWS", rows~strip)

::method customPaint
  expose st kind dialog view
  use strict arg answer
  renderer = dialog~renderer
  if st~colors == .nil then st~colors = .table~new
  do row over renderer~fromJSON(answer)
    if kind == "LISTVIEW" then do
      spec = ""
      do cell over row[2]
        spec = spec"|"cell[1]","self~paintOf(cell[2], cell[3], cell[4])
      end
      st~colors[row[1]~string] = spec~substr(2)
    end
    else st~colors[row[1]~string] = "-1,"self~paintOf(row[2], row[3], row[4])
  end
  specs = .array~new
  if kind == "LISTVIEW" then do row over st~rows
    specs~append(renderer~text(st~colors[row~uid~string]))
  end
  else do h over st~shown
    specs~append(renderer~text(st~colors[h~string]))
  end
  view~rowColors(specs)
  st~customBusy = .false
  if st~customAgain == .true then do
    st~customAgain = .false
    self~askColors
  end
  return "1"

::method paintOf private
  expose dialog
  use strict arg fg, bg, font
  style = ""
  if font~caselessPos("bold") > 0 then style = "B"
  if font~caselessPos("italic") > 0 then style = style"I"
  if fg \== "" then fg = dialog~renderer~colorOf(fg)
  if bg \== "" then bg = dialog~renderer~colorOf(bg)
  return fg","bg","style

::method pictureSpec                -- one row's picture for view~rowPictures; "" for none
  use strict arg icons, index
  if icons == .nil | index == .nil then return ""
  if \index~datatype("W") then return ""
  if index < 0 | index >= icons~items then return ""
  return icons[index + 1]~makeString("L", "09"x)

/* -- re-bar: a band is a directory: id, text (as written in its JSON), style, child, cx, fg, bg */
::method bandField
  use strict arg json, name, otherwise
  p = json~pos('"'name'":')
  if p == 0 then return otherwise
  rest = json~substr(p + name~length + 3)
  if rest~left(1) \== '"' then do
    stop = verify(rest, ",}", "M")
    if stop == 0 then return rest
    return rest~left(stop - 1)
  end
  i = 2
  do while i <= rest~length
    ch = rest~substr(i, 1)
    if ch == "\" then i = i + 2
    else if ch == '"' then leave
    else i = i + 1
  end
  return rest~substr(2, i - 2)

::method bandFrom                   -- a band with what the JSON says, the rest from OLD (or nothing)
  use strict arg json, old = .nil
  band = .directory~new
  do name over .array~of("id", "text", "style", "child", "cx", "fg", "bg")
    before = ""
    if old \== .nil then before = old[name]
    else if "id child cx"~wordPos(name) > 0 then before = 0
    band[name] = self~bandField(json, name, before)
  end
  return band

::method bandHeight
  expose dialog
  return format(max(dialog~sp * 2.8, 30), , 1) + 0

::method shownBands                 -- the places (from 1) of the bands that are not hidden
  expose st
  shown = .array~new
  do i = 1 to st~bands~items
    if st~bands[i]["style"]~upper~wordPos("HIDDEN") == 0 then shown~append(i)
  end
  return shown

::method bandLayout                 -- the shown bands: (place from 1, left, top, width, row from 1)
  expose st dialog wide
  places = .array~new
  high = self~bandHeight
  left = 0; row = 1
  do i over self~shownBands
    band = st~bands[i]
    words = self~bandTitle(band)
    least = 60
    if words \== "" then least = least + dialog~renderer~measureDp(words, dialog~sp)[1]
    across = band["cx"]
    if across <= 0 then across = least + 40
    across = min(wide, max(across, least))
    if left > 0 then if band["style"]~upper~wordPos("BREAK") > 0 | left + across > wide then do
      left = 0
      row = row + 1
    end
    places~append(.array~of(i, left, (row - 1) * high, across, row))
    left = left + across
  end
  do n = 1 to places~items          -- the last band of a row reaches the end of the bar
    last = n == places~items
    if \last then last = places[n + 1][5] \== places[n][5]
    if last then places[n][4] = wide - places[n][2]
  end
  return places

::method bandRows
  places = self~bandLayout
  if places~items == 0 then return 0
  return places[places~items][5]

::method bandTitle                  -- a band's words as they show; none with HIDETITLE
  use strict arg band
  if band["style"]~upper~wordPos("HIDETITLE") > 0 then return ""
  return self~plain(band["text"]~changeStr('\"', '"')~changeStr('\\', '\'))

::method renderBands
  expose st view dialog wide tall x y
  do old over st~bandViews
    old~remove
  end
  st~bandViews = .array~new
  high = self~bandHeight
  places = self~bandLayout
  tall = max(1, high * self~bandRows)
  view~place(x, y, wide, tall)
  do place over places
    band = st~bands[place[1]]
    left = place[2]; top = place[3]; across = place[4]
    text = self~bandTitle(band)
    used = 4
    if text \== "" then do
      label = .Android~view("label", view)
      label~lines(1, "clip")
      label~font(dialog~sp)
      label~text = text
      words = dialog~renderer~measureDp(text, dialog~sp)[1] + 12
      label~place(left + 4, top + 4, words, high - 8)
      if band["bg"] \== "" | band["fg"] \== "" then label~color(band["fg"], band["bg"])
      st~bandViews~append(label)
      used = used + words
    end
    held = .nil
    if band["child"] > 0 then held = dialog~control(band["child"])
    if held \== .nil then do                    -- the control it holds is put into the band
      held~operation("move", x + left + used, y + top + 2, "")
      held~operation("size", max(1, across - used - 4), high - 4, "")
    end
  end

/* the control a band holds goes and comes with its band; one the program hid itself stays so */
::method bandChild
  expose st dialog
  use strict arg band, flag
  if band["child"] == .nil | band["child"] == 0 then return
  held = dialog~control(band["child"])
  if held == .nil then return
  if st~bandHid == .nil then st~bandHid = .set~new
  if flag then do
    if st~bandHid~hasItem(band["child"]) then held~operation("show", "", "", "")
    st~bandHid~remove(band["child"])
  end
  else if held~isShown then do
    held~operation("hide", "", "", "")
    st~bandHid~put(band["child"])
  end

::method rebarOp                    -- ooDialog's rb.* operations
  expose st view dialog wide
  use strict arg name, a, b
  i = -1
  if a~datatype("W") then i = a + 0
  band = .nil
  if i >= 0 then band = st~bands[i + 1]
  high = self~bandHeight
  select case name
    when "insert" then do
      new = self~bandFrom(b)
      if i < 0 | i >= st~bands~items then st~bands~append(new)
      else st~bands = self~inserted(st~bands, i + 1, new)
    end
    when "del" then do
      if band == .nil then return "0"
      self~bandChild(band, .false)      -- (a control whose band is gone is hidden)
      st~bands = self~without(st~bands, i + 1)
    end
    when "set" then do
      if band == .nil then return "0"
      new = self~bandFrom(b, band)
      if new["child"] \== band["child"] then self~bandChild(band, .false)
      st~bands[i + 1] = new
    end
    when "move" then do
      if band == .nil | \b~datatype("W") then return "0"
      if b < 0 | b >= st~bands~items then return "0"
      st~bands = self~inserted(self~without(st~bands, i + 1), b + 1, band)
    end
    when "show" then do
      if band == .nil then return "0"
      words = band["style"]~upper
      at = words~wordPos("HIDDEN")
      if b == "1" & at > 0 then band["style"] = words~delWord(at, 1)~strip
      else if b \== "1" & at == 0 then band["style"] = (words "HIDDEN")~strip
      self~bandChild(band, b == "1")
    end
    when "colors" then do
      if a \== "" then view~color("", a)
      return "1"
    end
    when "count" then return st~bands~items
    when "get" then do
      if band == .nil then return ""
      return '{"id":'band["id"]',"text":"'band["text"]'","style":"'band["style"]'","child":'band["child"]',"cx":'band["cx"]',"fg":"'band["fg"]'","bg":"'band["bg"]'"}'
    end
    when "indexOf" then do
      do k = 1 to st~bands~items
        if st~bands[k]["id"] == a then return k - 1
      end
      return -1
    end
    when "rect" then do
      do place over self~bandLayout
        if place[1] == i + 1 then return format(place[2], , 0) format(place[3], , 0) format(place[2] + place[4], , 0) format(place[3] + high, , 0)
      end
      return ""
    end
    when "height" then return format(high * self~bandRows, , 0)
    when "rows" then return self~bandRows
    when "hit" then do                -- x, y in the bar: the band (from 0) and the part
      if \a~datatype("N") | \b~datatype("N") then return "-1 NOWHERE"
      do place over self~bandLayout
        if a >= place[2] & a < place[2] + place[4] & b >= place[3] & b < place[3] + high then do
          text = self~bandTitle(st~bands[place[1]])
          part = "CLIENT"
          if text \== "" then if a < place[2] + dialog~renderer~measureDp(text, dialog~sp)[1] + 16 then part = "CAPTION"
          return (place[1] - 1) part
        end
      end
      return "-1 NOWHERE"
    end
    otherwise
      dialog~renderer~notYet("operation rb."name "of a REBAR")
      return ""
  end
  dialog~renderer~soil(self)
  return "1"

/* -- tab */
::method lastButton                -- (for a test: the last tab's button)
  expose st
  return st~buttons[st~buttons~items]
/* For tests and scripts: the part of this control that shows TEXT is touched, as a finger
   would (a button pressed, a check box turned, a tab, a row, a node, a line, a tool bar's
   button, a status bar's part).  .true if there was such a part.  ACT .false only looks. */
::method touch unguarded            -- (for a test: a touch on the control, whatever its words)
  expose text
  return self~touchText(self~plain(text), .true)

::method touchText unguarded
  expose kind text st items checked enabled visible view
  use strict arg wanted, act = .true
  /* (the touch is an event put into the queue, as the view would send it: the program's own
     thread delivers it.  Calling the handlers from a test's thread deadlocks.) */
  if \visible then return .false
  android = .local~alchemy.android
  select case kind
    when "BUTTON", "CHECK", "RADIO", "STATIC", "GROUP" then do
      if self~plain(text)~caselessPos(wanted) == 0 then return .false
      if \act | kind == "GROUP" | \enabled then return .true
      if kind == "BUTTON" | kind == "STATIC" then android~inject(view, "click")
      else if kind == "CHECK" then android~inject(view, "change", 1 - (checked == 1))
      else android~inject(view, "change", 1)
      return .true
    end
    when "TAB" then do
      do i = 1 to st~tabs~items
        if self~plain(st~tabs[i])~caselessPos(wanted) > 0 then do
          if act then if st~buttons[i] \== .nil then android~inject(st~buttons[i], "click")
          return .true
        end
      end
    end
    when "LISTVIEW" then do
      do i = 1 to st~rows~items
        do cell over st~rows[i]~cells
          if cell~string~caselessPos(wanted) > 0 then do
            if act then android~inject(view, "select", i)
            return .true
          end
        end
      end
    end
    when "TREEVIEW" then do
      do i = 1 to st~shown~items
        if st~nodes[st~shown[i]]~text~caselessPos(wanted) > 0 then do
          if act then android~inject(view, "select", i)
          return .true
        end
      end
    end
    when "LIST" then do
      do i = 1 to items~items
        if items[i]~string~caselessPos(wanted) > 0 then do
          if act then android~inject(view, "select", i)
          return .true
        end
      end
    end
    when "TOOLBAR" then do
      do pair over st~buttonViews
        if pair[2]~text~caselessPos(wanted) > 0 then do
          if act then if pair[2]~state~hasIndex("ENABLED") then android~inject(pair[1], "click")
          return .true
        end
      end
    end
    when "STATUSBAR" then do
      do i = 1 to st~parts~items
        if st~parts[i]~text~caselessPos(wanted) > 0 then do
          if act then if i <= st~partViews~items then android~inject(st~partViews[i], "click")
          return .true
        end
      end
    end
    otherwise nop
  end
  return .false

::method nativeView                -- the control's own view (for tests and scripts: .Android~inject)
  expose view
  return view
::method shownText                 -- (for a test: the control's words as they show)
  expose text
  return self~plain(text)
::method isShown                   -- visible, whatever the dialog is
  expose visible
  return visible
::method hasBitmap                 -- (for a test: a button that shows a picture)
  expose st
  return st~hasIndex("BMP")
::method boxTapped unguarded       -- a finger on a row's check box: "row 1|0" (from 1); the row is not chosen by it
  expose dialog
  use arg , extra
  dialog~takeFocus(self)
  self~boxTouch(extra~word(1) - 1)
::method boxTouch
  expose dialog st
  use strict arg i
  row = st~rows[i + 1]
  if row == .nil then return .false
  row~checked = \row~checked
  dialog~note(self, "CHECK", i || self~sep || (row~checked~?("CHECKED", "UNCHECKED")))
  dialog~renderer~soil(self)
  return .true
::method titleIndex                -- (for a test: a list-view's column with this title, from 1; 0 none)
  expose st
  use strict arg title
  if \st~hasIndex("COLS") then return 0
  do i = 1 to st~cols~items
    if st~cols[i][1] == title then return i
  end
  return 0
::method tabButton                 -- (for a test: the view of a tab's Nth title, from 1, or .nil)
  expose st
  use strict arg n
  return st~buttons[n]
::method pageKeys unguarded         -- the dialogs that are pages of this tab under the sizing rules, or .nil
  expose st
  return st~raPages
::method placedByProgram unguarded   -- moved or sized by the program since its dialog fills the screen
  expose st
  return st~placed == .true
::method rowCount                   -- (for a test: how many rows a list-view has)
  expose st
  return st~rows~items
::method itemList                  -- (for a test: a list's or combo's lines)
  expose items
  return items
::method extraView
  expose extras
  use strict arg index
  return extras[index]
::method tabPressed unguarded
  expose dialog st
  use arg button
  at = st~buttons~index(button)
  if at == .nil then return
  dialog~takeFocus(self)
  if at - 1 == st~cur then return
  dialog~note(self, "SELCHANGING", "")
  st~cur = at - 1
  dialog~renderer~soil(self)
  dialog~note(self, "SELCHANGE", "")

/* -- list-view */
::method headerTapped unguarded   -- a column's title was touched (from 1)
  expose dialog
  use arg , extra
  dialog~takeFocus(self)
  dialog~note(self, "COLUMNCLICK", extra - 1)

::method rowTapped unguarded
  expose dialog st
  use arg , extra
  dialog~takeFocus(self)
  i = extra - 1
  row = st~rows[i + 1]
  if row == .nil then return
  /* A touch of the row already chosen opens it: a list-view's double click and its
     ACTIVATE (0.1-dev27).  A finger has no double click a program can count on; the first
     touch chooses, as before, so a program's own Open button still works on one touch. */
  /* The second touch of a label that may be edited edits it, as a click on it does in
     Windows, unless the program waits for that touch as its double click. */
  if row~selected & st~edits == .true then if \dialog~waitsOpen(self) then do
    self~editLabel(i)
    return
  end
  if row~selected then do
    dialog~note(self, "DBLCLK", i || self~sep || 0 || self~sep)
    dialog~note(self, "ACTIVATE", i)
    return
  end
  do k = 1 to st~rows~items
    if k \== i + 1 then self~rowSelect(k - 1, .false)
  end
  self~rowSelect(i, .true)
  self~rowFocus(i)
  dialog~note(self, "CLICK", i || self~sep || 0 || self~sep)
::method rowSelect
  expose dialog st
  use strict arg i, on
  row = st~rows[i + 1]
  if row == .nil then return
  if row~selected == on then return
  dialog~note(self, "CHANGING", i)
  row~selected = on
  dialog~renderer~soil(self)
  dialog~note(self, "SEL", i || self~sep || (on~?("SELECTED", "UNSELECTED")))
::method rowFocus
  expose dialog st
  use strict arg i
  if st~focus == i then return
  old = st~focus
  st~focus = i
  if old >= 0 & old < st~rows~items then dialog~note(self, "FOC", old || self~sep || "UNFOCUSED")
  if i >= 0 then dialog~note(self, "FOC", i || self~sep || "FOCUSED")

::method listViewOp
  expose dialog st view
  use strict arg name, a, b, c
  i = -1
  if a~datatype("W") then i = a
  rows = st~rows; cols = st~cols
  select case name
    when "insCol" then do
      parse var b text (self~sep) width (self~sep) align
      if \width~datatype("N") then width = 80
      if align == "" then align = "left"
      at = i
      if at < 0 | at > cols~items then at = cols~items
      st~cols = self~inserted(cols, at + 1, .array~of(text, width, align))
      do row over rows
        if row~cells~items > at then row~cells = self~inserted(row~cells, at + 1, "")
      end
      dialog~renderer~soil(self)
      return at
    end
    when "delCol" then do
      if cols[i + 1] == .nil then return "0"
      st~cols = self~without(cols, i + 1)
      do row over rows
        row~cells = self~without(row~cells, i + 1)
      end
      dialog~renderer~soil(self)
      return "1"
    end
    when "colCount" then return cols~items
    when "colInfo" then do
      col = cols[i + 1]
      if col == .nil then return ""
      return col[1] || self~sep || col[2] || self~sep || col[3]
    end
    when "setColWidth" then do
      if cols[i + 1] == .nil then return "0"
      if b~datatype("N") then cols[i + 1][2] = b
      dialog~renderer~soil(self)
      return "1"
    end
    when "setCol" then do
      col = cols[i + 1]
      if col == .nil then return "0"
      parts = b~makeArray(self~sep)
      if parts[1] \== .nil then if parts[1] \== "" then col[1] = parts[1]
      if parts[2] \== .nil then if parts[2]~datatype("N") then col[2] = parts[2]
      if parts[3] \== .nil then if parts[3] \== "" then col[3] = parts[3]
      dialog~renderer~soil(self)
      return "1"
    end
    when "insRow" then do
      at = i
      if at < 0 | at > rows~items then at = rows~items
      st~uid = st~uid + 1
      row = .OodNativeRow~new(self~cellsOf(b), st~uid)
      st~rows = self~inserted(rows, at + 1, row)
      if st~focus >= at then st~focus = st~focus + 1
      dialog~note(self, "INSERTED", at)
      dialog~renderer~soil(self)
      if c == "U" then return at st~uid
      return at
    end
    when "setCell" then do
      row = rows[i + 1]
      if row == .nil | \b~datatype("W") then return "0"
      row~cells[b + 1] = c
      dialog~renderer~soil(self)
      return "1"
    end
    when "cell" then do
      row = rows[i + 1]
      if row == .nil | \b~datatype("W") then return ""
      cell = row~cells[b + 1]
      if cell == .nil then return ""
      return cell
    end
    when "del" then do
      if rows[i + 1] == .nil then return "0"
      dialog~note(self, "DELETE", i)
      st~rows = self~without(rows, i + 1)
      if st~focus == i then st~focus = -1
      else if st~focus > i then st~focus = st~focus - 1
      dialog~renderer~soil(self)
      return "1"
    end
    when "clear" then do
      dialog~note(self, "DELETEALL", "")
      st~rows = .array~new
      st~focus = -1
      dialog~renderer~soil(self)
      return "1"
    end
    when "next" then do
      back = b~pos("PREV") > 0
      step = 1
      if back then step = -1
      k = i + step
      do while k >= 0 & k < rows~items
        row = rows[k + 1]
        ok = .true
        if b~pos("SELECTED") > 0 then if \row~selected then ok = .false
        if b~pos("FOCUSED") > 0 then if k \== st~focus then ok = .false
        if ok then return k
        k = k + step
      end
      return -1
    end
    when "state" then do
      if rows[i + 1] == .nil then return "0"
      if b == "SELECT" then do
        if st~single then do k = 1 to rows~items
          if k \== i + 1 then self~rowSelect(k - 1, .false)
        end
        self~rowSelect(i, .true)
      end
      else if b == "DESELECT" then self~rowSelect(i, .false)
      else self~rowFocus(i)
      return "1"
    end
    when "itemState" then do
      row = rows[i + 1]
      if row == .nil then return ""
      words = ""
      if row~selected then words = "SELECTED"
      if i == st~focus then words = words "FOCUSED"
      return words~strip
    end
    when "deselAll" then do
      do k = 1 to rows~items
        self~rowSelect(k - 1, .false)
      end
      return "1"
    end
    when "check" then do
      do k = 1 to rows~items
        row = rows[k]
        if (i < 0 | k == i + 1) & row~checked \== (b == "1") then do
          row~checked = (b == "1")
          dialog~note(self, "CHECK", (k - 1) || self~sep || (row~checked~?("CHECKED", "UNCHECKED")))
        end
      end
      dialog~renderer~soil(self)
      return "1"
    end
    when "isChecked" then do
      row = rows[i + 1]
      if row == .nil then return "0"
      return row~checked
    end
    when "ex" then do
      if a == "GET" then return st~ex~makeArray~makeString("L", " ")
      do word over b~makeArray(" ")
        if word == "" then iterate
        if a == "ADD" then st~ex~put(word)
        else st~ex~remove(word)
      end
      dialog~renderer~soil(self)
      return "1"
    end
    when "view" then do
      if a == "" then return st~view
      st~view = a~upper
      dialog~renderer~soil(self)
      return "1"
    end
    when "order" then do               -- the rows in a new order: their own numbers, apart by blanks
      byUid = .table~new
      do row over rows
        byUid[row~uid] = row
      end
      held = .nil
      if st~focus >= 0 then held = rows[st~focus + 1]
      sorted = .array~new
      do uid over a~makeArray(" ")
        if byUid~hasIndex(uid) then sorted~append(byUid~remove(uid))
      end
      do row over rows                 -- (any not named stay, at the end)
        if byUid~hasIndex(row~uid) then sorted~append(row)
      end
      st~rows = sorted
      if held \== .nil then do i = 1 to sorted~items
        if sorted[i] == held then st~focus = i - 1
      end
      dialog~renderer~soil(self)
      return "1"
    end
    when "uid" then do                 -- the row's own number, however it moves; 0 for no such row
      if rows[i + 1] == .nil | i < 0 then return "0"
      return rows[i + 1]~uid
    end
    when "uids" then do
      all = ""
      do row over rows
        all = all row~uid
      end
      return all~strip
    end
    when "find" then do                -- a text, after row B, flags C: P a start is enough, W wrap
      wanted = a~lower; n = rows~items
      start = -1
      if b~datatype("W") then start = b
      partial = (c~pos("P") > 0); wrap = (c~pos("W") > 0)
      do k = 1 to n
        j = start + k
        if j >= n then do
          if \wrap then leave
          j = j - n
        end
        have = dialog~renderer~text(rows[j + 1]~cells[1])~lower
        if partial then do
          if have~abbrev(wanted) then return j
        end
        else if have == wanted then return j
      end
      return "-1"
    end
    when "hit" then do                 -- the row and column at a point: "row col", row -1 for none
      parse value self~rowAt(a, b) with row col .
      if row < 1 | row > rows~items then return "-1 0"
      return (row - 1) col
    end
    when "rect" then do                -- the row's rectangle, or with a column that cell's: "l t r b" in the control
      if rows[i + 1] == .nil | i < 0 then return ""
      place = view~rowPlace(i + 1)
      if place \== "" then parse var place top high
      else do                                           -- (out of sight: about where it would be)
        high = max(dialog~sp * 2.2, 20)~format(, 0)
        top = (i + 1 - self~noTitles) * high             -- (the titles, if shown, are the first line)
      end
      left = 0; right = 0
      do k = 1 to cols~items
        if b~datatype("W") then if b >= 0 then if k - 1 < b then left = left + cols[k][2]
        right = right + cols[k][2]
      end
      if b~datatype("W") then if b >= 0 then do
        if cols[b + 1] == .nil then return ""
        right = left + cols[b + 1][2]
      end
      return left~format(, 0) top (right~format(, 0)) (top + high)
    end
    when "icon" then do                -- the place of the row's picture in the image list: kept (pictures are not drawn yet)
      if rows[i + 1] == .nil | i < 0 then return "0"
      if st~rowIcons == .nil then st~rowIcons = .table~new
      st~rowIcons[rows[i + 1]~uid] = b
      dialog~renderer~soil(self)
      return "1"
    end
    otherwise
      dialog~renderer~notYet("operation lv."name "of a list-view")
      return ""
  end

::method cellsOf
  use strict arg text
  cells = .array~new
  from = 1
  do forever
    at = text~pos(self~sep, from)
    if at == 0 then do
      cells~append(text~substr(from))
      leave
    end
    cells~append(text~substr(from, at - from))
    from = at + 1
  end
  return cells

::method inserted                 -- a copy of an array with one item put in at a place
  use strict arg list, at, item
  out = .array~new
  count = list~last
  if count == .nil then count = 0
  do k = 1 to count
    if k == at then out~append(item)
    if list~hasIndex(k) then out~append(list[k])
    else out~append("")
  end
  if at > count then out~append(item)
  return out

::method without                  -- a copy of an array with one place left out
  use strict arg list, at
  out = .array~new
  count = list~last
  if count == .nil then count = 0
  do k = 1 to count
    if k == at then iterate
    if list~hasIndex(k) then out~append(list[k])
    else out~append("")
  end
  return out

/* -- tree-view */
::method nodeTapped unguarded
  expose dialog st
  use arg , extra
  dialog~takeFocus(self)
  h = st~shown[extra]
  if h == .nil then return
  node = st~nodes[h]
  if st~selH == h & st~edits == .true & node~kids~items == 0 then if \dialog~waitsOpen(self) then do
    self~editLabel(h)
    return
  end
  if node~kids~items > 0 then self~nodeOpen(h, "TOGGLE")
  self~nodeSelect(h, "MOUSE")
/* In-place label editing (LVM_EDITLABEL, TVM_EDITLABEL).  On a telephone the label is
   edited in a small box with OK and Cancel.  BEGINEDIT is sent first; the box opens at the
   next wait, so a handler that says no (operation editCancel) has been heard by then. */
::method editLabel
  expose dialog kind st
  use strict arg item
  if kind == "LISTVIEW" then found = st~rows[item + 1]
  else found = st~nodes[item]
  if found == .nil then return .false
  dialog~note(self, "BEGINEDIT", item)
  dialog~renderer~pendEdit(dialog, self, item)
  return .true

::method askLabel unguarded
  expose dialog kind st
  use strict arg item
  if kind == "LISTVIEW" then do
    row = st~rows[item + 1]
    if row == .nil then return
    old = row~cells[1]
  end
  else do
    node = st~nodes[item]
    if node == .nil then return
    old = node~text
  end
  if old == .nil then old = ""
  new = .Android~askText(old)
  if new == .nil then dialog~note(self, "ENDEDIT", item || self~sep || "0" || self~sep)
  else dialog~note(self, "ENDEDIT", item || self~sep || "1" || self~sep || new)

/* A long press on a control is the right button on it.  On a row of a list or a tree the
   row is chosen first; with no context menu the program may give the row's info tip. */
::method longPressed unguarded
  expose dialog kind selected st
  use arg , extra
  dialog~takeFocus(self)
  item = .nil
  if kind == "LISTVIEW" then do
    if st~rows[extra] == .nil then return
    item = extra - 1
    do k = 1 to st~rows~items
      if k \== extra then self~rowSelect(k - 1, .false)
    end
    self~rowSelect(item, .true)
    self~rowFocus(item)
  end
  else if kind == "TREEVIEW" then do
    item = st~shown[extra]
    if item == .nil then return
    self~nodeSelect(item, "MOUSE")
  end
  else if kind == "LIST" & st~multi \== .true & extra~datatype("W") then if extra > 0 then do
    if selected \== extra then do
      selected = extra
      dialog~command(self, 1)          -- LBN_SELCHANGE
    end
  end
  dialog~note(self, "NM_RCLICK")
  box = self~box
  /* the place told is in the middle of the row that was pressed: a program may ask the control
     which row is there (until 0.1-dev58 it was the control's corner) */
  across = 0; down = 0
  if "LISTVIEW TREEVIEW LIST"~wordPos(kind) > 0 & extra~datatype("W") then if extra > 0 then do
    parse value self~rowMiddle(extra) with across down .
    across = min(across, box[3] - 1); down = min(down, box[4] - 1)
  end
  if dialog~contextAt(self~id, box[1] + across, box[2] + down) then return
  if item \== .nil then dialog~note(self, "GETINFOTIP", item)

::method keyDown unguarded        -- a key while this control has the focus
  expose dialog kind st selected value low high
  use strict arg vk, mods = ""
  info = vk || "1F"x || (mods~pos("S") > 0) (mods~pos("C") > 0) (mods~pos("A") > 0) || "1F"x || "numOff capsOff"
  if mods~pos("S") > 0 then info = info "lShift"
  if mods~pos("C") > 0 then info = info "lControl"
  if mods~pos("A") > 0 then info = info "lAlt"
  info = info "scrollOff"
  if kind == "TRACKBAR" then do        -- as Windows' own: left and up go down by a line, right and down up by it
    line = 1
    if st~line \== .nil then line = st~line
    page = max(1, (high - low) % 5)
    if st~page \== .nil then page = st~page
    select case vk
      when 37, 38 then do; what = "UP"; to = value - line; end
      when 39, 40 then do; what = "DOWN"; to = value + line; end
      when 33 then do; what = "PAGEUP"; to = value - page; end
      when 34 then do; what = "PAGEDOWN"; to = value + page; end
      when 36 then do; what = "TOP"; to = low; end
      when 35 then do; what = "BOTTOM"; to = high; end
      otherwise return
    end
    value = max(low, min(high, to))
    self~showValue
    dialog~note(self, "TRACK", value || self~sep || what)
    dialog~note(self, "TRACK", value || self~sep || "ENDTRACK")
  end
  else if kind == "TAB" then dialog~note(self, "KEYDOWN", vk)
  else if kind == "LIST" then do       -- WM_VKEYTOITEM: the key and the chosen line, from 0
    if self~has("KEYINPUT") then dialog~note(self, "VKEYTOITEM", vk || "1F"x || max(0, st~multi~?(st~caret, selected) - 1))
  end
  else if kind == "TREEVIEW" then do
    dialog~note(self, "KEYDOWN", vk)
    dialog~note(self, "KEYDOWNEX", info)
    if vk == 113 & st~edits == .true & st~selH \== 0 then self~editLabel(st~selH)     -- F2
  end
  else if kind == "LISTVIEW" then do
    to = -1
    if vk == 40 then to = min(st~rows~items - 1, st~focus + 1)       -- down and up go from row to row
    else if vk == 38 then to = max(0, st~focus - 1)
    if to >= 0 & to < st~rows~items then do
      do i = 1 to st~rows~items
        if i - 1 \== to then self~rowSelect(i - 1, .false)
      end
      self~rowSelect(to, .true)
      self~rowFocus(to)
      self~reveal(to + 1)
    end
    dialog~note(self, "KEYDOWN", vk)
    dialog~note(self, "KEYDOWNEX", info)
    if vk \== 113 | st~edits \== .true then return
    do i = 1 to st~rows~items
      if st~rows[i]~selected then do
        self~editLabel(i - 1)
        return
      end
    end
  end

::method nodeSelect
  expose dialog st
  use strict arg h, action
  if st~selH == h then do
    dialog~renderer~soil(self)
    return
  end
  old = st~selH
  dialog~note(self, "SELCHANGING", old || self~sep || h || self~sep || action)
  st~selH = h
  dialog~renderer~soil(self)
  dialog~note(self, "SELCHANGED", old || self~sep || h || self~sep || action)
::method nodeOpen
  expose dialog st
  use strict arg h, how
  node = st~nodes[h]
  if node == .nil then return .false
  open = (how == "EXPAND")
  if how == "TOGGLE" then open = \node~open
  if node~open == open then return .true
  word = open~?("EXPANDED", "COLLAPSED")
  dialog~note(self, "EXPANDING", h || self~sep || word)
  node~open = open
  dialog~renderer~soil(self)
  dialog~note(self, "EXPANDED", h || self~sep || word)
  return .true

::method treeViewOp
  expose dialog st view
  use strict arg name, a, b, c
  h = 0
  if a~datatype("W") then h = a + 0
  node = st~nodes[h]
  select case name
    when "ins" then do
      parse var c text (self~sep) options
      st~nextH = st~nextH + 1
      id = st~nextH
      new = .OodNativeNode~new(id, text, 0)
      new~open = options~pos("EXPANDED") > 0
      new~bold = options~pos("BOLD") > 0
      if node \== .nil then do
        new~parent = h
        list = node~kids
      end
      else list = st~roots
      at = list~items + 1
      if b == "FIRST" then at = 1
      else if b == "SORT" then do
        at = 1
        do while at <= list~items
          if st~nodes[list[at]]~text~caselessCompareTo(text) > 0 then leave
          at = at + 1
        end
      end
      else if b~datatype("W") then do
        after = list~index(b + 0)
        if after \== .nil then at = after + 1
      end
      list = self~inserted(list, at, id)
      if node \== .nil then node~kids = list
      else st~roots = list
      st~nodes[id] = new
      dialog~renderer~soil(self)
      return id
    end
    when "del" then do
      if node == .nil then return "0"
      self~dropNode(h)
      dialog~renderer~soil(self)
      return "1"
    end
    when "modify" then do              -- b: the flags (T text, O options), the label, the options
      if node == .nil then return "0"
      parse var b flags (self~sep) label (self~sep) options
      if flags~pos("T") > 0 then node~text = label
      if flags~pos("O") > 0 then do
        if options~wordPos("BOLD") > 0 then node~bold = .true
        if options~wordPos("NOTBOLD") > 0 then node~bold = .false
      end
      dialog~renderer~soil(self)
      return "1"
    end
    when "clear" then do
      st~nodes = .directory~new
      st~roots = .array~new
      st~selH = 0
      dialog~renderer~soil(self)
      return "1"
    end
    when "expand" then return self~nodeOpen(h, b)
    when "rel" then do
      if node == .nil then return "0"
      if b == "CHILD" then do
        if node~kids~items == 0 then return "0"
        return node~kids[1]
      end
      if b == "PARENT" then return node~parent
      if b~right(7) == "VISIBLE" then list = st~shown
      else do
        parent = st~nodes[node~parent]
        if parent == .nil then list = st~roots
        else list = parent~kids
      end
      at = list~index(h)
      if at == .nil then return "0"
      if b~left(4) == "NEXT" then other = list[at + 1]
      else other = list[at - 1]
      if other == .nil then return "0"
      return other
    end
    when "kids" then do
      if node == .nil then return st~roots~makeString("L", " ")
      return node~kids~makeString("L", " ")
    end
    when "top" then return self~revealNode(h, "top")     -- makeFirstVisible
    when "hit" then do                 -- what is at a point: "handle LOCATION"
      row = self~rowAt(a, b)~word(1)
      found = .nil
      if row > 0 then found = st~shown[row]
      if found == .nil then return "0 NOWHERE"
      return found "ONITEM ONLABEL"
    end
    when "find" then do                -- a node by its text, after node B (0 from the first), C 1: a start is enough
      wanted = a~lower
      go = (b == 0)
      do node over self~nodeOrder(st~roots, .array~new)
        if \go then do
          go = (node == b)
          iterate
        end
        have = st~nodes[node]~text~lower
        if have == wanted | (c == "1" & have~abbrev(wanted)) then return node
      end
      return "0"
    end
    when "drop" then do                -- the item drawn as a drop target, 0 for none
      if h \== 0 & node == .nil then return "0"
      st~dropH = h
      dialog~renderer~soil(self)
      return "1"
    end
    when "special" then do
      if a == "ROOT" then do
        if st~roots~items == 0 then return "0"
        return st~roots[1]
      end
      if a == "SELECTED" then return st~selH
      if a == "DROPHIGHLIGHTED" then do
        if st~dropH == .nil then return "0"
        return st~dropH
      end
      if a == "FIRSTVISIBLE" then do
        dialog~renderer~renderDirty
        at = st~shown[view~topRow]
        if at \== .nil then return at
        if st~roots~items == 0 then return "0"
        return st~roots[1]
      end
      return "0"
    end
    when "info" then do
      if node == .nil then return ""
      words = ""
      if node~open then words = "EXPANDED"
      if node~bold then words = words "BOLD"
      if h == st~selH then words = words "SELECTED"
      if h == st~dropH then words = words "INDROP"
      return node~text || self~sep || node~kids~items || self~sep || words~space
    end
    when "text" then do
      if node == .nil then return ""
      return node~text
    end
    when "select" then do
      if h \== 0 & node == .nil then return "0"
      if node \== .nil then do
        up = st~nodes[node~parent]
        do while up \== .nil
          up~open = .true
          up = st~nodes[up~parent]
        end
      end
      self~nodeSelect(h, "UNKNOWN")
      if h \== 0 then self~revealNode(h)        -- (as TVM_SELECTITEM)
      return "1"
    end
    when "state" then do               -- the item's state picture: kept (pictures are not drawn yet)
      if node == .nil then return "0"
      if st~nodeStates == .nil then st~nodeStates = .table~new
      st~nodeStates[h] = b
      return "1"
    end
    otherwise
      dialog~renderer~notYet("operation tv."name "of a tree-view")
      return ""
  end

/* a point in a row (from 1) of a list: a little way in, half way down */
::method rowMiddle private
  expose view kind dialog
  use strict arg row
  parse value view~rowPlace(row) with top high .
  if high == "" then do                -- (Android cannot say: about where it is)
    high = max(dialog~sp * 2.2, 20)~format(, 0)
    top = (row - 1) * high
    if kind == "LISTVIEW" then top = (row - self~noTitles) * high
  end
  return 20 format(top + high / 2, , 0)
/* the row (from 1, 0 none) and column (from 0) at a point: asked of Android; worked out where it cannot say */
::method rowAt private
  expose view st kind dialog
  use strict arg x, y
  if \x~datatype("N") | \y~datatype("N") then return "0 0"
  found = view~rowAt(x, y)
  if found \== "" then return found
  high = max(dialog~sp * 2.2, 20)~format(, 0)
  row = y % high + 1
  col = 0
  if kind == "LISTVIEW" then do
    row = row - 1 + self~noTitles
    edge = 0
    do k = 1 to st~cols~items
      edge = edge + st~cols[k][2]
      if x < edge then do; col = k - 1; leave; end
    end
  end
  return row col
::method nodeOrder                  -- every node, from the top down, open or not
  expose st
  use strict arg list, found
  do h over list
    found~append(h)
    self~nodeOrder(st~nodes[h]~kids, found)
  end
  return found
::method dropNode                   -- (TVN_DELETEITEM for the item and each below it, those first)
  expose st dialog
  use strict arg h
  node = st~nodes[h]
  if node == .nil then return
  do kid over node~kids~copy
    self~dropNode(kid)
  end
  dialog~note(self, "DELETE", h)
  parent = st~nodes[node~parent]
  if parent == .nil then st~roots = self~without(st~roots, st~roots~index(h))
  else parent~kids = self~without(parent~kids, parent~kids~index(h))
  st~nodes~remove(h)
  if st~selH == h then st~selH = 0

/* -- tab */
::method tabOp
  expose dialog st x y wide tall
  use strict arg name, a, b, c
  i = -1
  if a~datatype("W") then i = a
  tabs = st~tabs
  select case name
    when "ins" then do
      at = i
      if at < 0 | at > tabs~items then at = tabs~items
      st~tabs = self~inserted(tabs, at + 1, b)
      if st~tabIcons == .nil then st~tabIcons = .array~new
      do k = tabs~items to at + 1 by -1        -- (the pictures move with their titles)
        st~tabIcons[k + 1] = st~tabIcons[k]
      end
      st~tabIcons[at + 1] = -1
      if st~cur < 0 then st~cur = 0
      else if at <= st~cur then st~cur = st~cur + 1
      dialog~renderer~soil(self)
      return at
    end
    when "text" then do
      if tabs[i + 1] == .nil then return ""
      return tabs[i + 1]
    end
    when "icon" then do                -- the place of a title's picture in the image list, -1 none
      if i < 0 | tabs[i + 1] == .nil then return "0"
      if st~tabIcons == .nil then st~tabIcons = .array~new
      st~tabIcons[i + 1] = b
      dialog~renderer~soil(self)
      return "1"
    end
    when "itemRect" then do            -- a title's rectangle in the control: "l t r b"
      if i < 0 | tabs[i + 1] == .nil then return ""
      each = wide / tabs~items
      strip = min(tall, max(32, dialog~fy * 14))
      return format(i * each, , 0) 0 format((i + 1) * each, , 0) format(strip, , 0)
    end
    when "setText" then do
      if tabs[i + 1] == .nil then return "0"
      tabs[i + 1] = b
      dialog~renderer~soil(self)
      return "1"
    end
    when "selectText" then do
      do k = 1 to tabs~items
        if tabs[k]~caselessEquals(a) | self~plain(tabs[k])~caselessEquals(a) then do
          st~cur = k - 1
          dialog~renderer~soil(self)
          return k - 1
        end
      end
      return -1
    end
    when "outer" then return format(x, , 0) format(y, , 0) format(x + wide, , 0) format(y + tall, , 0)
    when "rect" then do
      strip = min(tall, max(32, dialog~fy * 14))
      return format(x + 2, , 0) format(y + strip + 2, , 0) format(x + wide - 2, , 0) format(y + tall - 2, , 0)
    end
    otherwise
      dialog~renderer~notYet("operation tab."name "of a tab")
      return ""
  end

/* ---- the views' events ------------------------------------------------------ */

::method clicked unguarded
  expose dialog kind
  if kind \== "STATIC" then dialog~takeFocus(self)
  if kind == "STATIC" then dialog~note(self, "NM_CLICK")     -- (if the program connected it)
  dialog~command(self, 0, .true)

::method toggled unguarded
  expose dialog checked radio group view
  use arg , extra
  if radio then do
    if extra \== 1 then do          -- a radio button is not put out by pressing it
      if checked == 1 then view~checked = .true
      return
    end
    do other over dialog~all
      if other \== self then other~radioOut(group)
    end
  end
  if \radio & self~has("3STATE") then do   -- off, on, neither, off ...
    if \checked~datatype("W") then checked = 0
    checked = (checked + 1) // 3
    view~checked = checked
  end
  else checked = extra
  dialog~takeFocus(self)
  dialog~command(self, 0, .true)

::method radioOut                  -- another radio button of the group was chosen
  expose radio group checked view
  use strict arg ofGroup
  if radio & group == ofGroup & checked == 1 then do
    checked = 0
    view~checked = .false
  end

/* Enter in an entry field of one line (or one of several made with NOWANTRETURN): the default
   button is pressed, as on a desktop: this dialog's own, or that of the one it is in.
   Without any it is OK. */
::method entered unguarded
  expose dialog
  d = dialog
  do forever
    b = d~control(d~defaultId)
    if b \== .nil then if b~kind == "BUTTON" then do
      if b~canPress then b~clicked
      return
    end
    if d~host == .nil then leave
    d = d~host
  end
  dialog~renderer~fire(d~key, "CMD", 1, 0)

::method typed unguarded
  expose dialog text modified opts view st
  use arg , extra
  if extra == text then return     -- the program's own setText comes back as a change
  /* one level of undo: the text before this run of typing (a letter more or less at a time) */
  run = abs(extra~length - text~length) <= 1
  if \run | st~typing \== .true then st~undo = text
  st~typing = run
  text = extra
  modified = .true
  dialog~command(self, 1024)       -- EN_UPDATE
  dialog~command(self, 768)        -- EN_CHANGE

::method focused unguarded        -- Android: an edit box gained or lost the focus
  expose dialog st
  use arg , extra
  if extra == "1" then dialog~takeFocus(self)
  else do
    st~typing = .false
    dialog~dropFocus(self)
  end

::method tapped unguarded         -- (an edit box that still had Android's own focus)
  expose dialog
  dialog~takeFocus(self)

::method focusNotice unguarded    -- the focus came (.true) or went: the notices of the kind
  expose dialog kind
  use strict arg came
  if came then dialog~note(self, "NM_SETFOCUS")     -- (connectNotifyEvent GOTFOCUS)
  else dialog~note(self, "NM_KILLFOCUS")
  select case kind                                  -- and the kind's own command codes
    when "EDIT" then codes = "256 512"              -- EN_SETFOCUS EN_KILLFOCUS
    when "BUTTON", "CHECK", "RADIO" then codes = "6 7"   -- BN_
    when "LIST" then codes = "4 5"                  -- LBN_
    when "COMBO" then codes = "3 4"                 -- CBN_
    otherwise return
  end
  dialog~command(self, codes~word(2 - came))

::method chosen unguarded
  expose dialog kind selected st
  use arg , extra
  dialog~takeFocus(self)
  if kind == "LIST" & st~multi == .true then do
    st~caret = extra
    self~markLine(extra, st~marks[extra] \== .true)
    self~showMarks
    dialog~command(self, 1)          -- LBN_SELCHANGE
    return
  end
  if kind == "LIST" & selected == extra then do
    dialog~command(self, 2)          -- LBN_DBLCLK: a touch of the line already chosen (0.1-dev27)
    return
  end
  selected = extra
  if kind == "COMBO" then do
    dialog~command(self, 9)        -- CBN_SELENDOK
    dialog~command(self, 1)        -- CBN_SELCHANGE
  end
  else dialog~command(self, 1)     -- LBN_SELCHANGE

/* ---- the Windows messages a program sends ------------------------------------ */

::method message
  expose dialog kind view checked items selected value low high step modified st tall
  use strict arg message, w, l
  if \w~datatype("N") then w = 0
  if \l~datatype("N") then l = 0
  select
    when kind == "BUTTON" | kind == "CHECK" | kind == "RADIO" then select case message
      when 245 then do             -- BM_CLICK
        if kind \== "BUTTON" then self~setCheck(1 - (checked == 1))
        dialog~command(self, 0, .true)
        return "0"
      end
      when 240 then return checked -- BM_GETCHECK
      when 241 then do             -- BM_SETCHECK
        self~setCheck(w)
        return "0"
      end
      when 242 then return (checked == 1)   -- BM_GETSTATE
      when 243 then return "0"     -- BM_SETSTATE
      otherwise nop
    end
    when kind == "EDIT" then select case message
      when 184 then return modified         -- EM_GETMODIFY
      when 185 then do; modified = (w \= 0); return "0"; end   -- EM_SETMODIFY
      when 186 then return self~text~countStr("0a"x) + 1        -- EM_GETLINECOUNT
      when 207 then do; view~edit("readonly", w \= 0); return "1"; end    -- EM_SETREADONLY
      when 177 then do                       -- EM_SETSEL: from W to L; L -1 is the end
        whole = self~text~length
        if l < 0 | l > whole then l = whole
        view~selectText(max(0, min(w, whole)), l)
        return "1"
      end
      when 197 then do; view~edit("limit", max(0, w)); return "0"; end     -- EM_LIMITTEXT: for what is typed
      when 204 then do                       -- EM_SETPASSWORDCHAR: 0 shows the text (Android has its own dot)
        if self~has("MULTILINE") then return "0"
        st~hidden = (w \= 0)
        view~edit("password", st~hidden)
        return "0"
      end
      when 210 then return st~hidden~?("42", "0")               -- EM_GETPASSWORDCHAR
      when 198 then return (st~undo \== .nil)                   -- EM_CANUNDO
      when 199 then do                       -- EM_UNDO: one level, as Windows: a second one does it again
        if st~undo == .nil then return "0"
        was = self~text
        back = st~undo
        self~retyped(back)
        st~undo = was
        view~selectText(back~length, back~length)
        return "1"
      end
      when 183 then do; view~scrollText("caret"); return "0"; end          -- EM_SCROLLCARET
      when 182 then do                       -- EM_LINESCROLL: L lines down
        if \self~has("MULTILINE") then return "0"
        view~scrollText("lines", l)
        return "1"
      end
      when 181 then do                       -- EM_SCROLL: line up, line down, page up, page down
        if \self~has("MULTILINE") then return "0"
        before = view~firstLine
        if w == 0 | w == 1 then view~scrollText("lines", 2 * w - 1)
        else view~scrollText("pages", 2 * w - 5)
        return 65536 + view~firstLine - before
      end
      when 206 then do                       -- EM_GETFIRSTVISIBLELINE
        if \self~has("MULTILINE") then return "0"
        return view~firstLine
      end
      when 211 then do                       -- EM_SETMARGINS: W 1 left, 2 right; L both
        parse value st~margins with left right
        if w = 65535 | (w = 0 & l = 65535) then do; left = 0; right = 0; end
        else do
          if w // 2 == 1 then left = l // 65536
          if w % 2 // 2 == 1 then right = l % 65536 // 65536
        end
        st~margins = left right
        view~edit("margins", left right)
        return "0"
      end
      when 212 then return st~margins~word(2) * 65536 + st~margins~word(1)      -- EM_GETMARGINS
      /* Cut, copy, paste and clear work on what is selected in Android's box, by the
         program (EM_SETSEL) or by a finger; paste goes where the caret is. */
      when 768, 769, 771 then do             -- WM_CUT, WM_COPY, WM_CLEAR
        parse value self~selection with from to
        if to <= from then return "0"
        whole = self~text
        if message \== 771 then do
          if st~hidden then return "0"       -- (a password is not copied, as in Windows)
          .Android~clipboard = whole~substr(from + 1, to - from)
        end
        if message \== 769 then do
          self~retyped(whole~left(from) || whole~substr(to + 1))
          view~selectText(from, from)
        end
        return "0"
      end
      when 770 then do                       -- WM_PASTE
        pasted = .Android~clipboard
        if pasted \== "" then self~replaceSelection(pasted)
        return "0"
      end
      otherwise nop
    end
    when kind == "LIST" & st~multi == .true & wordpos(message, "389 390 391 392 400 411") > 0 then select case message
      when 389 then do             -- LB_SETSEL: w on or off, l the line (from 0), -1 all
        if l < 0 then do i = 1 to items~items
          self~markLine(i, w \= 0)
        end
        else do
          if l >= items~items then return "-1"
          self~markLine(l + 1, w \= 0)
          st~caret = l + 1
        end
        self~showMarks
        return "0"
      end
      when 411 then do             -- LB_SELITEMRANGE: from the low word to the high word of l
        do i = (l // 65536) + 1 to (l % 65536) + 1
          self~markLine(i, w \= 0)
        end
        self~showMarks
        return "0"
      end
      when 390 then return "-1"    -- LB_SETCURSEL is an error on such a list
      when 391 then return (st~marks[w + 1] == .true)
      when 392 then return st~caret - 1
      when 400 then return self~marked~words
      otherwise nop
    end
    when kind == "LIST" then select case message
      when 411 then return "0"      -- LB_SELITEMRANGE: a list here has one chosen line
      when 417 then do              -- LB_GETITEMHEIGHT: a row's text and the room about it
        size = dialog~sp
        if st~fontPoints \== .nil then size = dialog~renderer~spOf(st~fontPoints) * dialog~sp / dialog~renderer~spOf(8)
        return format(max(1, size * 1.95), , 0)
      end
      when 386 then do             -- LB_DELETESTRING
        if w < 0 | w >= items~items then return "-1"
        self~removeItem(w + 1)
        return items~items
      end
      when 388 then do; self~setItems(.array~new); return "0"; end   -- LB_RESETCONTENT
      when 390 then do             -- LB_SETCURSEL
        self~select(w + 1)
        return selected - 1
      end
      when 392 then return selected - 1     -- LB_GETCURSEL
      when 391 then return (selected == w + 1)   -- LB_GETSEL
      when 395 then return items~items      -- LB_GETCOUNT
      when 400 then return (selected > 0)   -- LB_GETSELCOUNT
      when 389 then do             -- LB_SETSEL
        if w \= 0 then self~select(l + 1)
        else if l < 0 | selected == l + 1 then self~select(0)
        return "0"
      end
      when 398 then return view~topRow - 1        -- LB_GETTOPINDEX
      when 407 then do                            -- LB_SETTOPINDEX
        if w < 0 | w >= items~items then return "-1"
        view~reveal(w + 1, "top")
        return "0"
      end
      when 404, 403, 405 then return "0"
      otherwise nop
    end
    when kind == "COMBO" then select case message
      when 324 then do             -- CB_DELETESTRING
        if w < 0 | w >= items~items then return "-1"
        self~removeItem(w + 1)
        return items~items
      end
      when 326 then return items~items      -- CB_GETCOUNT
      when 327 then return selected - 1     -- CB_GETCURSEL
      when 331 then do; self~setItems(.array~new); return "0"; end   -- CB_RESETCONTENT
      when 334 then do             -- CB_SETCURSEL
        self~select(w + 1)
        return selected - 1
      end
      when 335 then do                      -- CB_SHOWDROPDOWN: as a touch of the arrow
        if w \= 0 then do
          if st~typed == .true then .Android~inject(view~arrow, "click")
          else view~click
        end
        return "1"
      end
      when 322 then do                      -- CB_SETEDITSEL: from the low word to the high word of L; 65535 is the end
        if st~typed == .true then do
          to = l % 65536 // 65536
          if to = 65535 | to > self~text~length then to = self~text~length
          view~selectText(min(l // 65536, to), to)
        end
        return "1"
      end
      when 350 then do; st~extent = max(0, w); return "0"; end             -- CB_SETHORIZONTALEXTENT: kept
      when 349 then do; if st~extent == .nil then return "0"; return st~extent; end
      when 343, 347 then return "0"
      otherwise nop
    end
    when kind == "PROGRESS" then select case message
      when 1025 then do; low = l // 65536; high = l % 65536; self~showValue; return "0"; end   -- PBM_SETRANGE: the low word, the high word
      when 1030 then do; low = w; high = l; self~showValue; return "0"; end   -- PBM_SETRANGE32
      when 1031 then do; if w \= 0 then return low; return high; end           -- PBM_GETRANGE
      when 1026 then do; old = value; value = w; self~showValue; return old; end        -- PBM_SETPOS
      when 1027 then do; old = value; value = value + w; self~showValue; return old; end -- PBM_DELTAPOS
      when 1028 then do; old = step; step = w; return old; end                 -- PBM_SETSTEP
      when 1029 then do            -- PBM_STEPIT
        old = value
        value = value + step
        if value > high then value = low + (value - high)
        self~showValue
        return old
      end
      when 1032 then return value  -- PBM_GETPOS
      otherwise return "0"
    end
    when kind == "TRACKBAR" then select case message
      when 1024 then return value            -- TBM_GETPOS
      when 1025 then return low              -- TBM_GETRANGEMIN
      when 1026 then return high             -- TBM_GETRANGEMAX
      when 1029 then do; value = l; self~showValue; return "0"; end                         -- TBM_SETPOS
      when 1030 then do; low = l // 65536; high = l % 65536; self~showValue; return "0"; end -- TBM_SETRANGE
      when 1031 then do; low = l; self~showValue; return "0"; end                            -- TBM_SETRANGEMIN
      when 1032 then do; high = l; self~showValue; return "0"; end                           -- TBM_SETRANGEMAX
      /* tics, the selection and the step sizes are kept and answered; Android's slider shows none of them */
      when 1045 then do                      -- TBM_SETPAGESIZE: the size before
        old = max(1, (high - low) % 5)
        if st~page \== .nil then old = st~page
        st~page = l
        return old
      end
      when 1046 then do                      -- TBM_GETPAGESIZE: a fifth of the range until set, as Windows
        if st~page \== .nil then return st~page
        return max(1, (high - low) % 5)
      end
      when 1047 then do                      -- TBM_SETLINESIZE
        old = 1
        if st~line \== .nil then old = st~line
        st~line = l
        return old
      end
      when 1048 then do                      -- TBM_GETLINESIZE
        if st~line \== .nil then return st~line
        return "1"
      end
      when 1027 then do                      -- TBM_GETTIC: the tic W set by TBM_SETTIC, in order
        if st~tics == .nil then return "-1"
        sorted = st~tics~copy~sortWith(.NumericComparator~new)
        if w < 0 | w >= sorted~items then return "-1"
        return sorted[w + 1]
      end
      when 1028 then do                      -- TBM_SETTIC
        if l < low | l > high then return "0"
        if st~tics == .nil then st~tics = .array~new
        st~tics~append(l)
        return "1"
      end
      when 1033 then do; st~tics = .array~new; return "0"; end               -- TBM_CLEARTICS
      when 1034 then do; st~selStart = l // 65536; st~selEnd = l % 65536; return "0"; end   -- TBM_SETSEL
      when 1035 then do; st~selStart = l; return "0"; end                    -- TBM_SETSELSTART
      when 1036 then do; st~selEnd = l; return "0"; end                      -- TBM_SETSELEND
      when 1041 then do; if st~selStart == .nil then return "0"; return st~selStart; end   -- TBM_GETSELSTART
      when 1042 then do; if st~selEnd == .nil then return "0"; return st~selEnd; end       -- TBM_GETSELEND
      when 1043 then do; st~selStart = 0; st~selEnd = 0; return "0"; end     -- TBM_CLEARSEL
      when 1044 then do; st~freq = w; return "0"; end                        -- TBM_SETTICFREQ
      when 1040 then do                      -- TBM_GETNUMTICS
        if st~freq \== .nil then if st~freq > 0 then return (high - low) % st~freq + 1
        if st~tics == .nil then return "2"
        return 2 + st~tics~items
      end
      otherwise nop
    end
    when kind == "MONTHCALENDAR" then select case message
      when 4099 then return "1"              -- MCM_GETMAXSELCOUNT: one day
      when 4100 then return (w == 1)         -- MCM_SETMAXSELCOUNT: one day is all that is chosen
      when 4115 then return st~delta         -- MCM_GETMONTHDELTA
      when 4116 then do                      -- MCM_SETMONTHDELTA
        old = st~delta
        st~delta = max(0, w)
        return old
      end
      when 4117 then return self~calendarOp("todayWidth", "", "")   -- MCM_GETMAXTODAYWIDTH
      otherwise nop
    end
    when kind == "DATETIMEPICKER" then select case message
      when 4105 then do; st~mcFont = w; return "0"; end                               -- DTM_SETMCFONT: kept for DTM_GETMCFONT
      when 4106 then do; if st~mcFont == .nil then return "0"; return st~mcFont; end
      otherwise nop
    end
    when kind == "UPDOWN" then select case message
      when 1137 then do; old = value; self~setPosition(l); return old; end                  -- UDM_SETPOS32
      when 1138 then return value            -- UDM_GETPOS32
      when 1135 then do; low = min(w, l); high = max(w, l); self~setPosition(value); return "0"; end -- UDM_SETRANGE32
      when 1134, 1133 then return "10"       -- UDM_GETBASE, UDM_SETBASE
      otherwise nop
    end
    when kind == "TAB" then select case message
      when 4868 then return st~tabs~items    -- TCM_GETITEMCOUNT
      when 4875, 4911 then return st~cur     -- TCM_GETCURSEL, TCM_GETCURFOCUS
      when 4876 then do                      -- TCM_SETCURSEL
        old = st~cur
        if w >= 0 & w < st~tabs~items then do
          st~cur = w
          dialog~renderer~soil(self)
        end
        return old
      end
      when 4912 then do                      -- TCM_SETCURFOCUS: with the two notices, as Windows
        if w >= 0 & w < st~tabs~items & w \== st~cur then do
          dialog~note(self, "SELCHANGING", "")
          st~cur = w
          dialog~renderer~soil(self)
          dialog~note(self, "SELCHANGE", "")
        end
        return "0"
      end
      when 4872 then do                      -- TCM_DELETEITEM
        if w < 0 | w >= st~tabs~items then return "0"
        st~tabs = self~without(st~tabs, w + 1)
        if st~tabIcons \== .nil then st~tabIcons = self~without(st~tabIcons, w + 1)
        if st~cur >= st~tabs~items then st~cur = st~tabs~items - 1
        dialog~renderer~soil(self)
        return "1"
      end
      when 4873 then do; st~tabs = .array~new; st~cur = -1; dialog~renderer~soil(self); return "1"; end   -- TCM_DELETEALLITEMS
      when 4908 then return "1"              -- TCM_GETROWCOUNT
      when 4913 then do                      -- TCM_SETMINTABWIDTH: kept; the titles share the width of the tab
        old = -1
        if st~minTab \== .nil then old = st~minTab
        st~minTab = l
        return old
      end
      otherwise nop
    end
    when kind == "LISTVIEW" then select case message
      when 4100 then return st~rows~items    -- LVM_GETITEMCOUNT
      when 4146 then do                      -- LVM_GETSELECTEDCOUNT
        count = 0
        do row over st~rows
          if row~selected then count = count + 1
        end
        return count
      end
      when 4125 then do                      -- LVM_GETCOLUMNWIDTH
        col = st~cols[w + 1]
        if col == .nil then return "0"
        return col[2]
      end
      when 4115 then do                      -- LVM_ENSUREVISIBLE: the row W
        if w < 0 | w >= st~rows~items then return "0"
        self~reveal(w + 1)
        return "1"
      end
      when 4135 then do                      -- LVM_GETTOPINDEX
        dialog~renderer~renderDirty
        return max(0, view~topRow - 1)
      end
      when 4119, 4214 then do                -- LVM_EDITLABEL: row W; -1 ends the edit
        if w < 0 then do; dialog~renderer~dropEdit(self); return "0"; end
        return self~editLabel(w)
      end
      when 4136 then return max(1, (tall / max(dialog~sp * 2.2, 20))~trunc - 1)   -- LVM_GETCOUNTPERPAGE: the rows that fit under the titles
      when 4167 then do                      -- LVM_SETHOVERTIME: kept; -1 is the system's
        old = -1
        if st~hover \== .nil then old = st~hover
        st~hover = l
        return old
      end
      when 4168 then do; if st~hover == .nil then return "-1"; return st~hover; end   -- LVM_GETHOVERTIME
      when 4147 then return (dialog~sp * 2.2)~trunc * 65536 + tall~trunc     -- LVM_GETITEMSPACING: across and down
      when 8199 then do                      -- CCM_SETVERSION: kept; the answer is the one before
        old = 6
        if st~version \== .nil then old = st~version
        st~version = w
        return old
      end
      when 8198 then return "1"              -- CCM_GETUNICODEFORMAT
      when 4143, 4138, 4117 then return "0"
      otherwise nop
    end
    when kind == "TREEVIEW" then select case message
      when 4357 then return st~nodes~items   -- TVM_GETCOUNT
      when 4358 then do; if st~indent == .nil then return "19"; return st~indent; end   -- TVM_GETINDENT: 19 a level, as Windows
      when 4359 then do; st~indent = max(0, w); return "0"; end                         -- TVM_SETINDENT (kept; the rows are indented by the font)
      when 4368 then return max(1, (tall / max(dialog~sp * 2.2, 20))~trunc)             -- TVM_GETVISIBLECOUNT
      when 4372 then return self~revealNode(l)       -- TVM_ENSUREVISIBLE: the item L
      when 4371 then do                      -- TVM_SORTCHILDREN: L the item (the top level if none), W the levels below too
        top = st~nodes[l]
        if top == .nil then st~roots = self~sortedNodes(st~roots, w \= 0)
        else top~kids = self~sortedNodes(top~kids, w \= 0)
        dialog~renderer~soil(self)
        return "1"
      end
      when 4366, 4417 then return self~editLabel(l)        -- TVM_EDITLABEL: the item L
      when 4374 then return dialog~renderer~dropEdit(self)  -- TVM_ENDEDITLABELNOW
      otherwise nop
    end
    otherwise nop
  end
  dialog~renderer~notYet("message" message "of a" kind)
  return "0"

::method setCheck
  expose checked view
  use strict arg state
  checked = state
  if state == 2 & self~has("3STATE") then view~checked = 2      -- (neither on nor off)
  else view~checked = (state == 1)

::method showValue
  expose view value low high
  view~max = max(1, high - low)
  view~value = min(max(value - low, 0), max(1, high - low))

::method setItems
  expose items view selected st
  use strict arg items
  if st~multi == .true then do
    if items~items == 0 then st~marks = .array~new
    self~showMarks
    return
  end
  if selected > items~items then selected = 0
  view~items = items
  if selected > 0 then view~keepSelected(selected)

::method removeItem
  expose items selected st
  use strict arg index
  if st~optUids \== .nil then do      -- (the lines' own numbers move with them)
    do i = index to items~items
      st~optUids[i] = st~optUids[i + 1]
    end
  end
  if st~multi == .true then do
    do i = index to items~items
      st~marks[i] = st~marks[i + 1]
    end
  end
  kept = .array~new
  do i = 1 to items~items
    if i \== index then kept~append(items[i])
  end
  if selected == index then selected = 0
  else if selected > index then selected = selected - 1
  self~setItems(kept)

::method insertItem
  expose items selected st
  use strict arg at, itemText
  if at < 1 & self~has("SORT") then do       -- a sorted list: after the last line that is not greater
    at = 1
    do while at <= items~items
      if items[at]~caselessCompareTo(itemText) > 0 then leave
      at = at + 1
    end
  end
  if at < 1 | at > items~items then do
    kept = items~copy
    kept~append(itemText)
    at = kept~items
  end
  else do
    kept = .array~new
    do i = 1 to items~items
      if i == at then kept~append(itemText)
      kept~append(items[i])
    end
    if selected >= at then selected = selected + 1
    if st~optUids \== .nil then do i = items~items to at by -1
      st~optUids[i + 1] = st~optUids[i]
      st~optUids[i] = .nil
    end
  end
  if st~multi == .true then do
    do i = items~items to at by -1
      st~marks[i + 1] = st~marks[i]
    end
    st~marks[at] = .false
  end
  self~setItems(kept)
  return at

::method showMarks                 -- a multiple-selection list: each line with its mark
  expose items view st
  lines = .array~new
  do i = 1 to items~items
    if st~marks[i] == .true then lines~append("E29891"x items[i])     -- U+2611, a ticked box
    else lines~append("E29890"x items[i])                            -- U+2610
  end
  view~items = lines

::method markLine                  -- (from 1) chosen or not
  expose items st
  use strict arg i, on
  if i < 1 | i > items~items then return
  st~marks[i] = (on == .true)

::method marked                    -- the chosen lines' numbers (from 1), apart by blanks
  expose items st
  all = ""
  do i = 1 to items~items
    if st~marks[i] == .true then all = all i
  end
  return all~strip

::method isMarked                  -- (for a test)
  expose st
  use strict arg i
  return st~marks[i] == .true

::method isMulti
  expose st
  return st~multi == .true

::method select
  expose items selected view kind st text
  use strict arg index
  if st~multi == .true then do
    self~markLine(index, .true)
    st~caret = index
    self~showMarks
    return
  end
  if index < 1 | index > items~items then index = 0
  selected = index
  if st~typed == .true then do
    text = ""
    if index > 0 then text = items[index]
    view~text = text
    return
  end
  view~selected = index

/* what stands in the field of a combo box that takes any text, and the line it is, if any */
::method setField
  expose text items selected view st
  use strict arg new, shown = .false
  text = new
  selected = 0
  do i = 1 to items~items
    if items[i] == new then do
      selected = i
      leave
    end
  end
  if \shown then view~text = new

::method fieldTyped unguarded
  expose dialog text
  use arg , extra
  if extra == text then return
  self~setField(extra, .true)
  dialog~command(self, 6)            -- CBN_EDITUPDATE
  dialog~command(self, 5)            -- CBN_EDITCHANGE

::method linesAsked unguarded        -- the arrow: the lines as a menu
  expose dialog items view
  dialog~takeFocus(self)
  if items~items == 0 then return
  dialog~command(self, 7)            -- CBN_DROPDOWN
  chosen = .Android~popupMenu(items, view~arrow)
  if chosen >= 1 & chosen <= items~items then do
    self~select(chosen)
    dialog~command(self, 9)          -- CBN_SELENDOK
    dialog~command(self, 1)          -- CBN_SELCHANGE
  end
  dialog~command(self, 8)            -- CBN_CLOSEUP

/* Tree items (their handles) in the order of their texts, and their children if asked. */
::method sortedNodes
  expose st
  use strict arg list, deep
  texts = .array~new
  do h over list
    texts~append(st~nodes[h]~text~lower || "00"x || h)
  end
  out = .array~new
  do entry over texts~sort
    h = entry~substr(entry~lastPos("00"x) + 1) + 0
    out~append(h)
    if deep then st~nodes[h]~kids = self~sortedNodes(st~nodes[h]~kids, deep)
  end
  return out

/* The program changed an entry field's text by a message: shown, kept, marked changed. */
::method retyped
  expose text view modified st
  use strict arg new
  st~undo = text
  st~typing = .false
  text = new
  view~text = new
  modified = 1

::method selection                 -- an edit box's selection as Android has it: from and to, in characters from 0
  expose text view
  parse value view~textSelection with from to
  if \from~datatype("W") then return "0 0"
  from = min(from, text~length)
  to = min(to, text~length)
  if to < from then return to from
  return from to

::method replaceSelection
  expose text view
  use strict arg new
  parse value self~selection with from to
  self~retyped(text~left(from) || new || text~substr(to + 1))
  view~selectText(from + new~length, from + new~length)

::method fromJSON                   -- (json.cls is loaded when it is first needed)
  expose json
  use strict arg text
  if \var("json") then json = .context~package~loadPackage("json.cls")~findClass("JSON")~new
  return json~fromJSON(text)
::method text
  expose text kind items selected st
  if kind == "LIST" | (kind == "COMBO" & st~typed \== .true) then do
    if selected > 0 then return items[selected]
    return ""
  end
  return text

/* ---- the operations of ooDialog's layer -------------------------------------- */

::method operation
  expose dialog kind view text items selected visible enabled modified cue x y wide tall checked extras st low high id
  use strict arg name, a, b, c
  if name~left(3) == "sb." & kind == "STATUSBAR" then return self~statusOp(name~substr(4), a, b)
  if name~left(3) == "mc." & kind == "MONTHCALENDAR" then return self~calendarOp(name~substr(4), a, b)
  if name~left(3) == "rb." & kind == "REBAR" then return self~rebarOp(name~substr(4), a, b)
  if name~left(3) == "tb." & kind == "TOOLBAR" then return self~toolOp(name~substr(4), a, b, c)
  if name == "icons" & (kind == "LISTVIEW" | kind == "TREEVIEW") then do
    which = b                       -- an image list: NORMAL, SMALL or STATE (state pictures are not drawn)
    if which == "" then which = "NORMAL"
    if which == "NORMAL" then st~normalIcons = self~iconRows(a)
    else if which == "SMALL" then st~smallIcons = self~iconRows(a)
    else return "1"
    dialog~renderer~soil(self)
    return "1"
  end
  if name == "editCancel" then do       -- the BEGINEDIT handler said no: the box never opens
    dialog~renderer~dropEdit(self)
    return "1"
  end
  if name == "tv.icon" & kind == "TREEVIEW" then do    -- a node's picture and its picture when selected
    if st~nodeIcons == .nil then st~nodeIcons = .table~new
    st~nodeIcons[a + 0] = b
    dialog~renderer~soil(self)
    return "1"
  end
  if name == "icons" & kind == "TOOLBAR" then do    -- an image list: its pictures go on the buttons
    if b == "" | b == "NORMAL" then do
      st~icons = self~iconRows(a)
      self~renderButtons
    end
    return "1"
  end
  if name == "icons" & (kind == "BUTTON" | kind == "TAB") then do    -- a button's pictures for its states; a tab's for its titles
    if b == "" | b == "NORMAL" then do
      st~icons = self~iconRows(a)
      if kind == "TAB" then dialog~renderer~soil(self)
      else self~showIcon
    end
    return "1"
  end
  if name == "ilAlign" & kind == "BUTTON" then do
    st~iconSide = a~lower
    self~showIcon
    return "1"
  end
  if name == "cd.on" & (kind == "LISTVIEW" | kind == "TREEVIEW") then do
    st~custom = .true
    dialog~renderer~soil(self)
    return "1"
  end
  if name == "cd.paint" & st~custom == .true then return self~customPaint(a)
  if name~left(4) == "tip." then return self~tipOp(name~substr(5), a)
  if name~left(3) == "lv." & kind == "LISTVIEW" then return self~listViewOp(name~substr(4), a, b, c)
  if name~left(3) == "tv." & kind == "TREEVIEW" then return self~treeViewOp(name~substr(4), a, b, c)
  if name~left(4) == "tab." & kind == "TAB" then return self~tabOp(name~substr(5), a, b, c)
  select case name
    when "pointFont" then do               -- a font of its own: its size in points, B for bold
      if b~datatype("N") then do
        st~fontPoints = b                  -- kept: the control is laid out again when the screen turns
        st~fontBold = c~pos("B") > 0
        st~fontFixed = (a~caselessPos("Courier") + a~caselessPos("Mono") + a~caselessPos("Consol") + a~caselessPos("Fixed") > 0)
        if "BUTTON STATIC CHECK RADIO"~wordPos(kind) > 0 then do
          st~fontNow = .nil
          self~fitText
        end
        else view~font(dialog~renderer~spOf(b) * dialog~sp / dialog~renderer~spOf(8), st~fontBold, st~fontFixed)
        if .set~of("LIST", "COMBO", "LISTVIEW", "TREEVIEW")~hasIndex(kind) then self~rowFont
      end
      return "1"
    end
    when "gdi" then return self~layer~gdi(a, b, c)
    when "mouseSub" then do
      if "MOUSEWHEEL MOUSEHOVER MOUSELEAVE"~wordPos(a~upper) > 0 then return "1"     -- (a finger never does these)
      if "LISTVIEW TREEVIEW LIST"~wordPos(kind) > 0 then do      -- a finger that rests on a row takes hold of it
        if st~mouse == .nil then st~mouse = .set~new
        st~mouse~put(a~upper)
        if st~drag == .nil then st~drag = .OodNativeDrag~new(dialog, self)
        return "1"
      end
      if kind \== "BUTTON" & kind \== "STATIC" then do
        dialog~renderer~notYet("the mouse on a" kind)
        return "0"
      end
      if st~mouse == .nil then st~mouse = .set~new
      st~mouse~put(a~upper)
      self~layer
      return "1"
    end
    when "mouse" then return dialog~mouseOp(id, a, b)
    when "image" then do               -- a static picture: drawn on the control's layer
      if \dialog~renderer~knowsImage(a) then return "0"
      self~layer~gdi("clear", "", "")
      if kind == "IMAGE" & (b~caselessPos("STRETCH") > 0 | self~has("CENTERIMAGE")) then do
        how = "C"
        if b~caselessPos("STRETCH") > 0 then how = "S"
        st~boxed = how a
        self~layer~boxed(how, wide, tall, a)
        return "1"
      end
      self~layer~gdi("image", a || "1F"x || "0" || "1F"x || "0" || "1F"x || "0" || "1F"x || "0" || "1F"x || "0" || "1F"x || "0", "")
      return "1"
    end
    /* an entry field's lines (EM_LINEFROMCHAR, EM_LINEINDEX, EM_LINELENGTH); with no
       number, the caret's line */
    when "lineOf", "lineStart", "lineLen" then do
      lines = text~makeArray("0A"x)
      if text == "" then lines = .array~of("")
      if text~right(1) == "0A"x then lines~append("")
      if name == "lineOf" then do
        at = -1
        if a~datatype("W") then at = min(a, text~length)
        if at < 0 then at = self~selection~word(1)
        return text~left(at)~countStr("0A"x)
      end
      n = -1
      if a~datatype("W") then n = a
      if n < 0 then n = text~left(self~selection~word(1))~countStr("0A"x)
      if n >= lines~items then return (name == "lineLen")~?("0", "-1")
      if name == "lineLen" then return lines[n + 1]~length
      start = 0
      do i = 1 to n
        start = start + lines[i]~length + 1
      end
      return start
    end
    when "tabSize", "tabStop", "grandChild", "editCancel" then return "1"   -- (nothing to do on a phone: no Tab key, no tab stops)
    when "isDropList" then return (kind == "COMBO" & self~has("LIST"))~?("1", "0")
    when "rowHeight" then return format(max(dialog~sp * 2.2, 20), , 0)
    when "pad" then do                 -- the margins of a button's text: set as top right bottom left, told as left top right bottom
      if a~words == 4 then if a~space(0)~verify("0123456789.-") == 0 then do
        st~pad = a~word(4) a~word(1) a~word(2) a~word(3)
        view~compact(.Android~dp(max(0, a~word(4))))     -- (Android's one padding: the left one, half of it above)
      end
      if st~pad == .nil then return "0 0 0 0"
      return st~pad
    end
    when "idealSize" then do
      box = dialog~renderer~measureDp(self~plain(text), dialog~sp)
      return dialog~renderer~ceil(box[1] + 16) dialog~renderer~ceil(box[2] + 8)
    end
    when "sb.range" then do
      if a~datatype("N") & b~datatype("N") then do
        st~sbLow = a + 0; st~sbHigh = b + 0
        st~sbPos = min(st~sbHigh, max(st~sbLow, st~sbPos))
        dialog~renderer~soil(self)
      end
      return "1"
    end
    when "sb.getRange" then return st~sbLow st~sbHigh
    when "sb.pos" then do
      if a~datatype("N") then do
        st~sbPos = min(st~sbHigh, max(st~sbLow, a + 0))
        dialog~renderer~soil(self)
      end
      return "1"
    end
    when "sb.getPos" then return st~sbPos
    when "ud.range" then return low high
    when "ud.accel" then return "1"
    when "ud.buddy" then do
      old = st~buddy
      if a~datatype("W") then st~buddy = a
      return old
    end
    when "dtp.get" then return st~date
    when "dtp.set" then do
      stamp = self~stampOf(a)
      if stamp \== "" then do
        st~date = self~inRange(stamp)
        st~valid = .true
        view~text = self~dateShown
        self~askFields
      end
      return "1"
    end
    when "dtp.setUser" then do         -- the program's answer to WMKEYDOWN or USERSTRING
      if a == "NONE" then self~noDate
      else if self~stampOf(a) \== "" then self~userDate(self~stampOf(a))
      return "1"
    end
    when "dtp.valid" then return st~valid
    when "dtp.none" then do
      if st~showNone then do
        st~valid = .false
        view~text = self~dateShown
      end
      return "1"
    end
    when "dtp.range" then do
      st~dmin = a; st~dmax = b
      st~date = self~inRange(st~date)
      view~text = self~dateShown
      self~askFields
      return "1"
    end
    when "dtp.getRange" then return st~dmin || self~sep || st~dmax
    when "dtp.format" then do          -- "" is the style's own again
      st~format = a
      st~fieldTexts = .table~new
      st~queried = .false
      st~asked = ""
      view~text = self~dateShown
      self~askFields
      return "1"
    end
    when "dtp.cb" then do              -- the text of one of the program's own fields
      st~fieldTexts[a] = b
      view~text = self~dateShown
      return "1"
    end
    when "dtp.cbSize", "dtp.close" then return "1"     -- (the text takes the room it needs; Android closes its own dialog)
    when "exists" then return "1"
    when "kind" then return kind
    when "getText" then return self~text
    when "setText" then do
      if st~typed == .true then do
        self~setField(a)
        return "1"
      end
      if kind == "LIST" | kind == "COMBO" then return "1"
      text = a
      if kind == "EDIT" then do
        st~undo = .nil                 -- (as Windows: a new text has nothing to undo)
        st~typing = .false
        view~text = a
        dialog~command(self, 1024)
        dialog~command(self, 768)
      end
      else view~text = self~plain(a)
      if "BUTTON STATIC CHECK RADIO"~wordPos(kind) > 0 then self~fitText
      return "1"
    end
    when "show" then do
      visible = .true
      view~visible = .true
      if st~layer \== .nil then st~layer~visible = .true
      if st~surface \== .nil then st~surface~visible = .true
      do extra over extras; extra~visible = .true; end
      return "1"
    end
    when "hide" then do
      visible = .false
      view~visible = .false
      if st~layer \== .nil then st~layer~visible = .false
      if st~surface \== .nil then st~surface~visible = .false
      do extra over extras; extra~visible = .false; end
      return "1"
    end
    when "isVisible" then return visible
    when "enable" then do
      enabled = (a \== "0")
      view~enabled = enabled
      if kind == "BUTTON" & st~hasIndex("ICONS") then self~showIcon
      if st~hasIndex("BMP") then self~showBitmap
      return "1"
    end
    when "isEnabled" then return enabled
    when "bitmap" then do             -- a button's picture: a = its name, b = focused SEP selected SEP disabled, c = style
      sep = self~sep
      parse var b . (sep) . (sep) off
      st~bmp = a
      st~bmpOff = off
      st~bmpStretch = (c~upper~wordPos("STRETCH") > 0)
      if kind == "BUTTON" then do
        view~text = ""                -- (the picture is the button's face, as on Windows)
        self~showBitmap
      end
      return "1"
    end
    when "bitmapPos" then do          -- where the picture sits, from the upper left
      st~bmpAt = (a + 0) (b + 0)
      if st~hasIndex("BMP") then self~showBitmap
      return "1"
    end
    when "focus" then do
      view~focus
      dialog~takeFocus(self)        -- (the program's own setFocus is told like a touch)
      return "1"
    end
    when "focusId" then return "0"
    when "setParent" then do           -- shown on another control, and placed in it
      under = dialog~control(a)
      if under == .nil then return "0"
      st~under = under
      view~toFront
      return "1"
    end
    when "rect" then do
      ox = dialog~screenLeft + x; oy = dialog~screenTop + dialog~bar + y
      return format(ox, , 0) format(oy, , 0) format(ox + wide, , 0) format(oy + tall, , 0)
    end
    when "clientRect" then return "0 0" format(wide, , 0) format(tall, , 0)
    when "move" then do
      if a~datatype("N") & b~datatype("N") then do
        if st~under \== .nil then do       -- (a child of another control: in that one's place)
          box = st~under~box
          a = a + box[1]; b = b + box[2]
        end
        x = format(a, , 1); y = format(b, , 1)
        st~own = .true; st~placed = dialog~fills
        self~layout
      end
      return "1"
    end
    when "size" then do
      if a~datatype("N") & b~datatype("N") then do
        wide = format(a, , 1); tall = format(b, , 1)
        st~own = .true; st~placed = dialog~fills
        self~layout
        if dialog~fills then dialog~laidOutByProgram
      end
      return "1"
    end
    when "color" then do
      view~color(dialog~renderer~colorOf(b), dialog~renderer~colorOf(a))
      return "1"
    end
    when "cue" then do; cue = a; view~hint = a; return "1"; end
    when "getCue" then return cue
    when "add" then return self~insertItem(0, a) - 1
    when "insert" then do
      at = 0
      if a~datatype("W") then at = a + 1
      return self~insertItem(at, b) - 1
    end
    when "itemText" then do
      if \a~datatype("W") then return ""
      found = items[a + 1]
      if found == .nil then return ""
      return found
    end
    when "find" then do
      from = 0
      if b~datatype("W") then from = b + 1
      do pass = 1 to 2
        do i = from + 1 to items~items
          if c == "1" then do
            if items[i]~caselessEquals(a) then return i - 1
          end
          else if items[i]~caselessAbbrev(a) then return i - 1
        end
        from = 0
      end
      return -1
    end
    when "selItems" then do
      if st~multi == .true then return self~marked
      if selected > 0 then return selected
      return ""
    end
    when "sel" then do
      if kind \== "EDIT" & st~typed \== .true then return "1 1"
      parse value self~selection with from to
      return (from + 1) (to + 1)
    end
    when "replaceSel" then do
      if kind == "EDIT" | st~typed == .true then self~replaceSelection(a)
      return "1"
    end
    when "line" then do
      lines = text~makeArray
      if \a~datatype("W") then return ""
      found = lines[a]
      if found == .nil then return ""
      return found
    end
    when "top", "tab", "default", "tabStops", "gbAlign", "font" then return "1"
    when "textSize" then do
      box = dialog~renderer~measureDp(a, dialog~sp)
      return format(box[1], , 0) format(box[2], , 0)
    end
    when "selectText" then do          -- a list or combo: the line with this text chosen; a combo's field takes any text
      found = 0
      do k = 1 to items~items
        if items[k]~caselessEquals(a) then do; found = k; leave; end
      end
      if found = 0 then do k = 1 to items~items
        if items[k]~caselessAbbrev(a) then do; found = k; leave; end
      end
      if st~typed == .true & found = 0 then self~setField(a)
      else if found > 0 | kind == "LIST" | self~has("DROPDOWNLIST") then self~select(found)
      return found - 1
    end
    when "optUid" then do              -- a line's own number, however the lines move
      if \a~datatype("W") then return "0"
      if a < 0 | a >= items~items then return "0"
      if st~optUids == .nil then st~optUids = .array~new
      if st~optUids[a + 1] == .nil then do
        if st~optUid == .nil then st~optUid = 0
        st~optUid = st~optUid + 1
        st~optUids[a + 1] = st~optUid
      end
      return st~optUids[a + 1]
    end
    when "optAt" then do               -- the line nearest a point of the control, and is the point in it: "index inside"
      if items~items == 0 then return "-1 0"
      if \a~datatype("N") | \b~datatype("N") then return "-1 0"
      high = max(dialog~sp * 2.2, 20)
      inside = (a >= 0 & a < wide & b >= 0 & b < tall)
      return (min(items~items - 1, max(0, (b / high)~trunc))) inside
    end
    when "ra.page" then do             -- a tab's page dialog under the resizing rules: kept
      if st~raPages == .nil then st~raPages = .array~new
      st~raPages~append(a)
      dialog~placePages
      return "1"
    end
    otherwise
      dialog~renderer~notYet("operation" name "of a" kind)
      return ""
  end

::method module_version
  return "0.1-dev62"
::method module_lastChanged
  return "2027-01-01"


/* A page event for the pump: dispatch gives it to ooDialog's layer. */
::class OodNativeEvent public
::method init unguarded
  expose handler fields
  use strict arg handler, fields
::method dispatch unguarded
  expose handler fields
  if handler == .nil then return
  handler~target~sendWith(handler~message, fields)
::method module_version unguarded
  return "0.1-dev62"
::method module_lastChanged unguarded
  return "2027-01-01"


/* The view of a combo box that takes any text: an edit box, and an arrow that opens the
   lines.  What is not said here is the edit box's own. */
::class OodNativeComboField public
::attribute arrow get unguarded
::attribute field get unguarded
::method init unguarded
  expose field arrow
  use strict arg parent
  field = .Android~view("edit", parent)
  field~compact(.Android~dp(4))
  field~color("", "#ffffff")
  arrow = .Android~view("button", parent)
  arrow~compact(0)
  arrow~gravity("center")
  arrow~text = "E296BE"x               -- U+25BE, a small triangle down
::method id unguarded
  expose field
  return field~id
::method place unguarded
  expose field arrow
  use strict arg x, y, wide, tall
  each = min(40, wide / 3)
  field~place(x, y, wide - each, tall)
  arrow~place(x + wide - each, y, each, tall)
  return self
::method itemFont unguarded
  expose field arrow
  use strict arg sp
  field~font(sp)
  arrow~font(sp)
::method "items=" unguarded                      -- (the control keeps the lines; the menu is made when it is asked for)
  use strict arg lines
::method "selected=" unguarded                   -- (the control writes the line's text)
  use strict arg index
::method keepSelected unguarded
  use strict arg index
::method "visible=" unguarded
  expose field arrow
  use strict arg flag
  field~visible = flag
  arrow~visible = flag
::method "enabled=" unguarded
  expose field arrow
  use strict arg flag
  field~enabled = flag
  arrow~enabled = flag
::method remove unguarded
  expose field arrow
  field~remove
  arrow~remove
::method unknown unguarded
  expose field
  use strict arg name, arguments
  forward to (field) message (name) arguments (arguments)
::method module_version unguarded
  return "0.1-dev46"
::method module_lastChanged unguarded
  return "2027-01-01"

/* A row of a list-view. */
::class OodNativeRow public
::attribute cells
::attribute selected
::attribute checked
::attribute uid get
::method init
  expose cells selected checked uid
  use strict arg cells, uid
  selected = .false
  checked = .false
::method module_version
  return "0.1-dev62"
::method module_lastChanged
  return "2027-01-01"

/* An item of a tree-view. */
::class OodNativeNode public
::attribute handle get unguarded
::attribute text unguarded
::attribute parent unguarded
::attribute kids unguarded
::attribute open unguarded
::attribute bold unguarded
::method init unguarded
  expose handle text parent kids open bold
  use strict arg handle, text, parent
  kids = .array~new
  open = .false
  bold = .false
::method module_version unguarded
  return "0.1-dev62"
::method module_lastChanged unguarded
  return "2027-01-01"

/* An entry of a menu. */
::class OodNativeMenuItem public
::attribute id get unguarded
::attribute text get unguarded
::attribute flags get unguarded
::attribute kids get unguarded
::method init unguarded
  expose id text flags kids
  use strict arg id, text, flags
  kids = .array~new
  flags = " "flags" "
::method separator unguarded
  expose flags
  return flags~pos(" SEPARATOR ") > 0
::method grayed unguarded
  expose flags
  return flags~pos(" GRAYED ") > 0 | flags~pos(" DISABLED ") > 0
/* as a phone's menu shows it: no accelerator mark, a tick if checked, brackets if it cannot be chosen */
::method shownText unguarded
  expose text flags kids
  shown = text~changeStr("&&", "00"x)~changeStr("&", "")~changeStr("00"x, "&")~changeStr("09"x, "   ")
  if flags~pos(" CHECKED ") > 0 then shown = "e29c93"x shown
  if kids~items > 0 then shown = shown "  >"
  if self~grayed then shown = "("shown")"
  return shown
::method module_version unguarded
  return "0.1-dev62"
::method module_lastChanged unguarded
  return "2027-01-01"


/* The finger on a list-view, a tree-view or a list box as the mouse: a finger that rests on a
   row for half a second is the left button going down there, and what follows is the mouse with
   the button held: a row can be dragged.  A finger that moves at once scrolls, as ever. */
::class OodNativeDrag subclass OodNativeLayer
::method init unguarded
  use strict arg dialog, control
  self~init:super(dialog, control, .true)
  control~nativeView~on("drag", self, "touched")
::method eventName unguarded;  return "drag"
::method lifted private unguarded

/* ---- drawing and the mouse (stage 3, 0.1-dev22) ------------------------------
   A drawing layer: a transparent canvas over a control, or behind the controls
   of a dialog (its client area).  ooDialog's drawing calls (the contract's op
   "gdi") become the canvas's commands, in the program's own units: the canvas
   is told the screen's density once (command Z) and scales every number.  The
   commands are kept and sent in one piece when the drawing is shown (gdiShow,
   or before the next wait), so a frame appears whole.
   The layer also takes the finger: it is the mouse of its control or dialog. */
::class OodNativeLayer public
::attribute view get unguarded
::method init unguarded
  expose dialog control view waiting density downAt downSent swallowed lastDown sized lastAt foreign
  use strict arg dialog, control, held = .false     -- control .nil: the dialog's client area
  waiting = .OodNativeBag~new; foreign = .false      -- held: no layer, the finger on the control's own view
  density = .Android~density
  downAt = .nil; downSent = .false; swallowed = .false; lastAt = .nil
  lastDown = .array~of(0, -100, -100)
  sized = .false
  if held then do
    view = control~nativeView
    return
  end
  view = .Android~view("canvas", dialog~client)
  view~on("touch", self, "touched")
  self~place

/* where the layer is: over its control, or all of the client area, behind the controls */
::method place unguarded
  expose dialog control view sized density
  if control == .nil then do
    box = .array~of(0, 0, dialog~wide, dialog~high)
    view~place(0, 0, box[3], box[4])
    view~toBack
  end
  else do
    box = control~box
    view~place(box[1], box[2], box[3], box[4])
    if \sized then view~toFront      -- (above the button it lies on: a button is drawn over plain views)
  end
  if \sized & box[3] >= 1 & box[4] >= 1 then do   -- (a canvas with no size has no picture to draw on)
    sized = .true
    view~draw("Z" density, "N")
  end

::method "visible=" unguarded
  expose view
  use strict arg flag
  view~visible = flag

::method discard unguarded
  expose view
  view~remove

/* What was drawn since the last time goes to the screen: 1 if there was anything.  PASSING: it is
   the thread that waits for events that asks; what another thread is drawing is left to that one. */
::method show unguarded
  expose view waiting sized foreign
  use strict arg passing = .false
  if waiting~items == 0 then return 0
  if \passing then foreign = .true
  else if foreign & waiting~age < 200000 then return 0
  todo = waiting~takeAll
  if \sized | todo~items == 0 then return 0
  view~sendWith("draw", todo)
  return 1

::method size unguarded
  expose dialog control
  if control == .nil then return format(dialog~wide, , 0) format(dialog~high, , 0)
  box = control~box
  return format(box[3], , 0) format(box[4], , 0)

/* a number of the call, 0 for what is not one */
::method n private unguarded
  use strict arg values, i
  v = values[i]
  if v == .nil then return 0
  if \v~datatype("N") then return 0
  return v + 0

/* the pen: its colour, width and dashes; .false for the null pen */
::method pen private unguarded
  use strict arg style, part
  if style[3] == "NULL" then return .false
  stroke = self~colour(style[1], "#000000")
  width = 1
  if style[2] \== .nil then if style[2]~datatype("N") then width = max(1, style[2])
  dash = "D"
  select case style[3]
    when "DASH" then dash = "D" 6 * width 3 * width
    when "DOT" then dash = "D" width 2 * width
    when "DASHDOT" then dash = "D" 6 * width 3 * width width 3 * width
    when "DASHDOTDOT" then dash = "D" 6 * width 3 * width width 3 * width width 3 * width
    otherwise nop
  end
  part~~append("C" stroke)~~append("W" width)~~append(dash)
  return .true

/* the brush: its colour; .false for none.  A hatched brush is filled plain. */
::method brush private unguarded
  expose dialog
  use strict arg style, part
  fill = style[4]
  if fill == .nil | fill == "" then return .false
  if fill~left(6) == "hatch:" then do
    dialog~renderer~notYet("a hatched brush (it is filled plain)")
    parse var fill ":" . ":" fill
  end
  part~append("C" self~colour(fill, "#000000"))
  return .true

/* a colour as the layer gives it (#rrggbb or rgb(r, g, b)) as Android reads it; what is not one is the default */
::method colour private unguarded
  expose dialog
  use strict arg value, default
  if value == .nil then return default
  found = dialog~renderer~colorOf(value)
  if found == "" then return default
  return found

/* a CSS font of the layer, [italic] [bold] Npt "Name", as .array~of(size, "bold italic mono"); none: the dialog's */
::method fontOf unguarded
  expose dialog
  use strict arg css
  /* a size in points stands to the dialog's own font as it does on a desktop: the dialog's
     font may be smaller here than its points say (a dialog fitted to the screen), and what a
     program draws must shrink with what it is drawn beside (seen on the phone: the designer's
     property grid, drawn at its full size in a dialog at six tenths) */
  renderer = dialog~renderer
  scale = dialog~sp / renderer~spOf(dialog~points)
  if css == .nil | css == "" then return .array~of(dialog~sp, "0 0 0")
  bold = css~caselessWordPos("bold") > 0
  italic = css~caselessWordPos("italic") > 0
  size = 8
  do word over css~makeArray(" ")
    if word~right(2) == "pt" then if word~left(word~length - 2)~datatype("N") then size = word~left(word~length - 2)
  end
  mono = css~caselessPos("courier") > 0 | css~caselessPos("mono") > 0 | css~caselessPos("consolas") > 0 | css~caselessPos("fixed") > 0
  return .array~of(format(renderer~spOf(size) * scale, , 1), bold italic mono)

/* an angle in degrees, clockwise on the screen from 3 o'clock, of a point about a centre (radii rx, ry) */
::method angle private unguarded
  use strict arg x, y, cx, cy, rx, ry
  dx = (x - cx) / rx; dy = (y - cy) / ry
  if dx = 0 then do
    if dy >= 0 then return 90
    return 270
  end
  a = rxCalcArcTan(dy / dx, 12, "D")
  if dx < 0 then a = a + 180
  if a < 0 then a = a + 360
  return a

/* One drawing call: the contract's verbs.  Its commands (a pen and its line) go in together. */
::method gdi unguarded
  expose waiting
  use strict arg verb, joined, styleText
  part = .array~new
  answer = self~gdiPart(verb, joined, styleText, part)
  if part~items > 0 then waiting~addAll(part)
  return answer
::method gdiPart private unguarded
  expose dialog control view waiting density
  use strict arg verb, joined, styleText, part
  values = joined~makeArray("1F"x)
  style = styleText~makeArray("1F"x)
  select case verb
    when "line" then do
      if self~pen(style, part) then part~append("L" self~n(values, 1) self~n(values, 2) self~n(values, 3) self~n(values, 4))
      return "1"
    end
    when "rect", "fillRect" then do
      x = min(self~n(values, 1), self~n(values, 3)); y = min(self~n(values, 2), self~n(values, 4))
      w = abs(self~n(values, 3) - self~n(values, 1)); h = abs(self~n(values, 4) - self~n(values, 2))
      if verb == "fillRect" | values[5] == "1" then if self~brush(style, part) then part~append("F" x y w h)
      if verb == "rect" then if self~pen(style, part) then part~append("R" x y w h)
      return "1"
    end
    when "arc" then do
      l = min(self~n(values, 1), self~n(values, 3)); t = min(self~n(values, 2), self~n(values, 4))
      w = abs(self~n(values, 3) - self~n(values, 1)); h = abs(self~n(values, 4) - self~n(values, 2))
      if w <= 0 | h <= 0 then return "0"
      pie = (values[9] == "1")
      whole = (self~n(values, 5) = self~n(values, 7) & self~n(values, 6) = self~n(values, 8))
      if whole then do
        if pie then if self~brush(style, part) then part~append("E" l t w h)
        if self~pen(style, part) then part~append("O" l t w h)
        return "1"
      end
      cx = l + w / 2; cy = t + h / 2
      a1 = self~angle(self~n(values, 5), self~n(values, 6), cx, cy, w / 2, h / 2)
      a2 = self~angle(self~n(values, 7), self~n(values, 8), cx, cy, w / 2, h / 2)
      if values[10] == "CLOCKWISE" then do
        sweep = a2 - a1
        if sweep <= 0 then sweep = sweep + 360
      end
      else do                          -- counter-clockwise, as Arc() and Pie() go
        sweep = a2 - a1
        if sweep >= 0 then sweep = sweep - 360
      end
      a1 = format(a1, , 3); sweep = format(sweep, , 3)
      if pie then if self~brush(style, part) then part~append("A" l t w h a1 sweep 2)
      if self~pen(style, part) then part~append("A" l t w h a1 sweep pie)
      return "1"
    end
    when "angleArc" then do
      x = self~n(values, 1); y = self~n(values, 2); r = max(0, self~n(values, 3))
      start = self~n(values, 4); sweep = self~n(values, 5)
      endX = x + r * rxCalcCos(start + sweep, 12, "D"); endY = y - r * rxCalcSin(start + sweep, 12, "D")
      if self~pen(style, part) then do
        if values[6] \== .nil then if values[6] \== "" then
          part~append("L" self~n(values, 6) self~n(values, 7) format(x + r * rxCalcCos(start, 12, "D"), , 2) format(y - r * rxCalcSin(start, 12, "D"), , 2))
        if r > 0 then part~append("A" x - r y - r 2 * r 2 * r (-start) (-sweep) 0)
      end
      return format(endX, , 0) format(endY, , 0)
    end
    when "pixel" then do
      part~~append("C" self~colour(values[3], "#000000"))~~append("F" self~n(values, 1) self~n(values, 2) 1 1)
      return "1"
    end
    when "getPixel" then do
      self~show
      x = self~n(values, 1); y = self~n(values, 2)
      parse value self~size with wide high
      if x < 0 | y < 0 | x >= wide | y >= high then return "-1"
      colour = view~pixel(format(x * density, , 0), format(y * density, , 0))
      if colour~length \== 9 then return "-1"
      if colour~substr(2, 2) == "00" then return "-1"
      return colour~substr(4, 2)~x2d + colour~substr(6, 2)~x2d * 256 + colour~substr(8, 2)~x2d * 65536
    end
    when "clear" then do
      if values~items == 0 then do
        waiting~reset("N")             -- (what waited to be drawn is under the clearing: it need not go)
        return "1"
      end
      x = min(self~n(values, 1), self~n(values, 3)); y = min(self~n(values, 2), self~n(values, 4))
      part~append("M" x y abs(self~n(values, 3) - self~n(values, 1)) abs(self~n(values, 4) - self~n(values, 2)))
      return "1"
    end
    when "extent" then do
      font = self~fontOf(style[5])
      text = values[1]
      if text == .nil then text = ""
      box = .Android~measure(text, font[1], font[2], "dp")
      return dialog~renderer~ceil(box[1] / density) dialog~renderer~ceil(box[2] / density)
    end
    when "text" then do
      font = self~fontOf(style[5])
      words = ""
      if style[9] \== .nil then words = style[9]
      align = "LEFT"
      if words~wordPos("CENTER") > 0 then align = "CENTER"
      else if words~wordPos("RIGHT") > 0 then align = "RIGHT"
      vertical = 1
      if words~wordPos("BASELINE") > 0 then vertical = 0
      else if words~wordPos("BOTTOM") > 0 then vertical = 2
      back = "-"
      if style[7] == "O" then do
        back = self~colour(style[8], "#ffffff")
      end
      colour = self~colour(style[6], "#000000")
      text = ""
      if values[3] \== .nil then text = values[3]
      part~~append("S" font[1])~~append("B" font[2])~~append("G" align)~~append("J" vertical)~~append("K" back)~~append("C" colour)
      part~append("T" self~n(values, 1) self~n(values, 2) text)
      return "1"
    end
    when "flood" then do
      if \self~brush(style, part) then return "0"
      part~append("Q" self~n(values, 1) self~n(values, 2) self~colour(values[3], "#000000"))
      return "1"
    end
    when "image" then do
      if \dialog~renderer~knowsImage(values[1]) then return "0"
      part~append("H" self~n(values, 2) self~n(values, 3) self~n(values, 4) self~n(values, 5) self~n(values, 6) self~n(values, 7) values[1])
      return "1"
    end
    when "scroll" then do
      if values~items >= 6 then part~append("V" self~n(values, 1) self~n(values, 2) self~n(values, 3) self~n(values, 4) self~n(values, 5) self~n(values, 6))
      else part~append("V" self~n(values, 1) self~n(values, 2))
      return "1"
    end
    when "ownerDraw" then do
      if control \== .nil then control~ownerDrawn
      return "1"
    end
    when "size" then return self~size
    otherwise
      dialog~renderer~notYet("the drawing call" verb)
      return ""
  end

/* a picture in a box from the layer's corner: how S stretched to it, C in its middle */
::method boxed unguarded
  expose waiting
  use strict arg how, wide, tall, name
  waiting~append("Y" how wide tall name)

/* ---- the finger as the mouse ---------------------------------------------------
   down, move and up are the left button.  A finger that rests where it came
   down (Android's long press) is the right button, pressed and let go, for a
   host that connected a right-button event; for such a host the left button's
   press is held back until the finger moves or lifts, so that a long press
   paints nothing first.  A second press within 450 ms and 24 units of the
   first is LBUTTONDBLCLK, in Windows' order (down up dblclk up).
   The finger's path (0.1-dev23): every point Android gathered is taken, and the
   moves that already wait are taken with this one.  The path is then thinned to
   the points that give its shape (a straight run is its two ends, a curve keeps
   its bends), and each is one MOUSEMOVE.  A program that is slow to answer a move
   so gets fewer of them and still the shape the finger drew; one that keeps up
   gets them all.  (0.1-dev22 sent the last point of each of Android's events, as
   late as the program was: seen on the phone, ooPaint fell behind the finger.) */
::method touched unguarded
  expose view
  use arg , extra
  batch = .Android~takeWaiting(view, self~eventName)
  path = .array~new
  self~touch(extra, path)
  do more over batch
    self~touch(more, path)
  end
  self~walk(path)

::method eventName unguarded;  return "touch"
::method lifted private unguarded              -- the finger left the control it came down on: a click
  expose control
  control~clicked
::method takeWaiting unguarded
  expose view
  path = .array~new
  do more over .Android~takeWaiting(view, self~eventName)
    self~touch(more, path)
  end
  self~walk(path)

/* one touch event: a move's points join the path; anything else ends the path so far and is done */
::method touch private unguarded
  expose dialog control density downAt downSent swallowed
  use strict arg extra, path
  parse var extra what rest
  n = rest~words
  if n < 2 then return
  if what == "move" then do
    if downAt == .nil | swallowed then return
    do i = 1 to n - 1 by 2
      path~append(.array~of(format(rest~word(i) / density, , 0), format(rest~word(i + 1) / density, , 0)))
    end
    return
  end
  self~walk(path)
  path~empty
  x = format(rest~word(n - 1) / density, , 0); y = format(rest~word(n) / density, , 0)
  select case what
    when "down" then do
      dialog~renderer~fingerOn(self)
      downAt = .array~of(x, y)
      swallowed = .false
      downSent = \self~wants("RBUTTONDOWN", "RBUTTONUP", "RBUTTONDBLCLK")
      if downSent then self~press(x, y)
    end
    when "hold" then do
      if downAt == .nil | downSent | swallowed then return
      swallowed = .true
      self~mouse("RBUTTONDOWN", "rButton", x, y)
      self~mouse("RBUTTONUP", "None", x, y)
    end
    when "up" then do
      if downAt == .nil then return
      if \swallowed then do
        if \downSent then self~press(downAt[1], downAt[2])
        self~mouse("LBUTTONUP", "None", x, y)
        if control \== .nil then do
          box = control~box
          if x >= 0 & y >= 0 & x <= box[3] & y <= box[4] then self~lifted
        end
      end
      downAt = .nil
    end
    otherwise nop
  end

/* the moves of a path go out: thinned, each point a MOUSEMOVE */
::method walk private unguarded
  expose downAt downSent lastAt
  use strict arg path
  if path~items == 0 | downAt == .nil then return
  if \downSent then do              -- a held-back press goes when the finger has left where it came down
    from = 0
    do i = 1 to path~items
      if abs(path[i][1] - downAt[1]) >= 6 | abs(path[i][2] - downAt[2]) >= 6 then do
        from = i
        leave
      end
    end
    if from == 0 then return
    downSent = .true
    self~press(downAt[1], downAt[2])
    path = path~section(from)
  end
  if lastAt == .nil then lastAt = downAt
  tolerance = 1
  if path~items > 60 then tolerance = 2    -- (far behind: a little coarser)
  do point over self~thin(path, lastAt, tolerance)
    self~mouse("MOUSEMOVE", "lButton", point[1], point[2])
    lastAt = point
  end

/* The points of a path that give its shape (Ramer, Douglas and Peucker): from the
   point before it, a point is kept when it lies further than the tolerance from
   the straight line between the points kept on either side.  The last point is
   always kept; a path that only stays where the last one ended gives nothing. */
::method thin private unguarded
  use strict arg path, before, tolerance
  n = path~items
  points = .array~new(n + 1)
  points[1] = before
  do i = 1 to n
    points[i + 1] = path[i]
  end
  keep = .array~new(n + 1)
  keep[n + 1] = .true
  spans = .queue~new
  spans~queue(.array~of(1, n + 1))
  do while spans~items > 0
    span = spans~pull
    a = span[1]; b = span[2]
    if b - a < 2 then iterate
    ax = points[a][1]; ay = points[a][2]
    dx = points[b][1] - ax; dy = points[b][2] - ay
    long = dx * dx + dy * dy
    worst = 0; at = 0
    do i = a + 1 to b - 1
      px = points[i][1] - ax; py = points[i][2] - ay
      if long == 0 then far = px * px + py * py
      else do
        cross = px * dy - py * dx
        far = cross * cross / long
      end
      if far > worst then do
        worst = far; at = i
      end
    end
    if worst > tolerance * tolerance then do
      keep[at] = .true
      spans~queue(.array~of(a, at))
      spans~queue(.array~of(at, b))
    end
  end
  out = .array~new
  do i = 2 to n + 1
    if keep[i] == .true then out~append(points[i])
  end
  if out~items == 1 then if out[1][1] == before[1] & out[1][2] == before[2] then return .array~new
  return out

::method press private unguarded
  expose lastDown lastAt
  use strict arg x, y
  lastAt = .array~of(x, y)
  numeric digits 20                  -- (the time is 17 digits: at the usual 9 every difference came out 0; see 0.1-dev23 in the README)
  now = .DateTime~new~fullDate
  if now - lastDown[1] < 450000 & abs(x - lastDown[2]) <= 24 & abs(y - lastDown[3]) <= 24 then do
    lastDown = .array~of(0, -100, -100)
    self~mouse("LBUTTONDBLCLK", "lButton", x, y)
  end
  else do
    lastDown = .array~of(now, x, y)
    self~mouse("LBUTTONDOWN", "lButton", x, y)
  end

/* does the control, or the dialog it is in, want one of these events? */
::method wants private unguarded
  expose dialog control
  do name over arg(1, "A")
    if control \== .nil then if control~wantsMouse(name) then return .true
    if dialog~wantsMouse(name) then return .true
  end
  return .false

/* one mouse event, to the control and to its dialog, whichever connected it */
::method mouse private unguarded
  expose dialog control
  use strict arg name, state, x, y
  renderer = dialog~renderer
  ox = 0; oy = 0
  if control \== .nil then do
    box = control~box
    ox = format(box[1], , 0); oy = format(box[2], , 0)
    if control~wantsMouse(name) then renderer~fire(dialog~key, "MOUSE", control~id, name, state x y 0)
  end
  if dialog~wantsMouse(name) then renderer~fire(dialog~key, "MOUSE", 0, name, state (x + ox) (y + oy) 0)
  buttons = 0
  if state == "lButton" then buttons = 1
  if state == "rButton" then buttons = 2
  renderer~pointerAt(format(dialog~screenLeft + x + ox, , 0), format(dialog~screenTop + dialog~bar + y + oy, , 0), buttons)

::method module_version unguarded
  return "0.1-dev62"
::method module_lastChanged unguarded
  return "2027-01-01"

/* A queue that several threads use: it only holds, and calls nothing that could wait.  It and a
   control are all in this file that locks; the renderer, its dialogs and its layers do not.
   (Until 0.1-dev61 they did, and each called the others: a program's thread that drew and the
   thread with the finger took two of those locks in opposite order, and ooRexx ended one of them
   with "Deadlock detected".  Lane game-mobile, REQ-00018541.) */
::class OodNativeSounds
/* what is loaded and until when it sounds; guarded, and it calls nothing (see OodNativeBag) */
::method init
  expose lengths ends
  lengths = .directory~new
  ends = .directory~new
::method know
  expose lengths
  use strict arg name, ms
  lengths[name] = ms
::method knows
  expose lengths
  use strict arg name
  return lengths~hasIndex(name)
::method forget
  expose lengths ends
  use strict arg name
  lengths~remove(name)
  ends~remove(name)
::method names
  expose lengths
  use strict arg name
  if name == "" then return lengths~allIndexes
  if lengths~hasIndex(name) then return .array~of(name)
  return .array~new
::method begun
  expose lengths ends
  use strict arg name, again
  numeric digits 20
  if \ends~hasIndex(name) then ends[name] = .array~new
  if again then ends[name]~append(0)
  else ends[name]~append(time("F") + lengths[name] * 1000)
::method ended
  expose ends
  use strict arg name
  ends~remove(name)
::method count
  expose ends
  use strict arg name
  numeric digits 20
  if \ends~hasIndex(name) then return 0
  now = time("F")
  left = .array~new
  do moment over ends[name]
    if moment == 0 | moment > now then left~append(moment)
  end
  ends[name] = left
  return left~items

::class OodNativeBag
::method init
  expose held last
  held = .array~new; last = 0
::method items
  expose held
  return held~items
::method append
  expose held last
  use strict arg item
  held~append(item); last = self~now
::method addNew
  expose held last
  use strict arg item
  if \held~hasItem(item) then held~append(item)
  last = self~now
::method addAll
  expose held last
  use strict arg more
  held~appendAll(more); last = self~now
::method reset
  expose held last
  use strict arg item
  held = .array~of(item); last = self~now
::method takeAll
  expose held
  all = held
  held = .array~new
  return all
::method age                         -- microseconds since something was put in
  expose last
  numeric digits 20
  return self~now - last
::method now private unguarded
  return time("F")
