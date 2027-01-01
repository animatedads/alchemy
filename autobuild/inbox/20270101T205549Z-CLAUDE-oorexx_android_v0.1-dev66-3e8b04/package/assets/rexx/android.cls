/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution. A copy is also available at https://www.oorexx.org/license.html */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 2026-12-31.           */
/*----------------------------------------------------------------------------*/
/* android.cls: the device and its native views, for ooRexx in the Android app.
 *
 *   .Android~toast("Hello")                  the device: toast, title, clipboard,
 *   say .Android~locale .Android~density     locale, screen, folders (.Android~info)
 *
 *   label  = .Android~view("label")          native views: label, button, edit,
 *   button = .Android~view("button")         memo, check, radio, list, combo,
 *                                            progress, slider, image, panel,
 *                                            scroll, canvas, table
 *   tabs = .AndroidTabs~new                  made here in Rexx from those views:
 *   tree = .AndroidTree~new                  tabs, and a tree
 *   button~text = "Greet"
 *   button~place(16, 80, 120, 48)            in dp; ~placePx in pixels
 *   button~on("click", self, "onGreet")      events come back as messages
 *   .Android~pump                            takes events until .Android~stop
 *
 * Design (Tom Dyer, 31 Dec 2026): fixed view primitives, not a reflective
 * bridge to Java.  Android allows view work only on its screen thread, so the
 * operations are not sent one by one: an operation that needs no answer waits
 * in a list, and the list crosses to the screen thread in ONE call, when an
 * answer is needed, when events are waited for, or on ~flush.  That batch is
 * the performance lever of everything built on this (ooDialog's native
 * renderer is to be).
 *
 * The wire (AndroidBatch): records apart by 1E, fields by 1F, the operation's
 * name first; one answer a record comes back, 1E between.  A 1F inside a
 * value travels as 1D and a 1E as a blank.  An answer that starts with 01 is
 * an error of that operation and is raised here as SYNTAX 98.900.
 */

::class Android public

::method init class
  expose pending views nextId deviceInfo stopped rootHandlers backlog nextToken
  pending = .array~new
  views = .directory~new
  nextId = 0
  deviceInfo = .nil
  stopped = .false
  rootHandlers = .directory~new
  backlog = .queue~new
  nextToken = 0
  .local~alchemy.android = self      -- for a host (the app's console) that must clear up after a halted program

::method module_version class
  return "0.1-dev31"
::method module_lastChanged class
  return "2026-12-31"

/* ---- the batch ----------------------------------------------------------- */

/* one operation as a record */
::method record class
  use strict arg fields
  out = .array~new
  count = fields~last
  if count == .nil then count = 0
  do i = 1 to count
    if fields~hasIndex(i) then out~append(fields[i]~string~changeStr("1F"x, "1D"x)~changeStr("1E"x, " "))
    else out~append("")
  end
  return out~makeString("L", "1F"x)

/* an operation that needs no answer: it waits for the next crossing */
::method post class
  expose pending
  pending~append(self~record(arg(1, "A")))
  return self

/* an operation whose answer is wanted now: everything waiting goes with it */
::method ask class
  expose pending
  pending~append(self~record(arg(1, "A")))
  answers = self~send
  return answers[answers~items]

/* what waits crosses now */
::method flush class
  expose pending
  if pending~items > 0 then self~send
  return self

/* how many operations wait */
::method waiting class
  expose pending
  return pending~items

/* the crossing: one call for the whole list; the answers, one a record */
::method send class
  expose pending
  batch = pending
  pending = .array~new
  raw = AndroidBatch(batch~makeString("L", "1E"x))
  answers = .array~new
  from = 1
  do forever
    at = raw~pos("1E"x, from)
    if at == 0 then do
      answers~append(raw~substr(from))
      leave
    end
    answers~append(raw~substr(from, at - from))
    from = at + 1
  end
  position = 0
  do answer over answers
    position = position + 1
    if answer~left(1) == "01"x then do
      operation = "?"
      if position <= batch~items then operation = batch[position]~makeArray("1F"x)[1]
      raise syntax 98.900 array ("Android:" operation":" answer~substr(2))
    end
  end
  return answers

/* ---- the device ---------------------------------------------------------- */

/* what the device says of itself: a directory (sdk, release, model, manufacturer,
   abi, locale, density, widthPx, heightPx, timezone, filesDir, cacheDir) */
::method info class
  expose deviceInfo
  if deviceInfo == .nil then do
    deviceInfo = .directory~new
    do line over self~ask("device.info")~makeArray("0a"x)
      parse var line name "=" value
      if name \== "" then deviceInfo[name] = value
    end
  end
  return deviceInfo

::method value class
  use strict arg name
  found = self~info[name]
  if found == .nil then return ""
  return found

::method locale class;   return self~value("locale")
::method model class;    return self~value("model")
::method sdk class;      return self~value("sdk")
::method density class
  density = self~value("density")
  if \density~datatype("N") then return 1
  return density
::method widthPx class;  return self~value("widthPx")
::method heightPx class; return self~value("heightPx")

/* density-independent units to pixels, and back */
::method dp class
  use strict arg units
  return format(units * self~density, , 0)
::method toDp class
  use strict arg pixels
  return format(pixels / self~density, , 0)

::method toast class
  use strict arg text
  self~post("device.toast", text)~flush

::method title class
  use strict arg text
  self~post("device.title", text)~flush

::method clipboard class
  return self~ask("clipboard.get")
::method "clipboard=" class
  use strict arg text
  self~post("clipboard.set", text)~flush

/* the size of a text in pixels at a font size in sp: an array, width and height */
::method measure class
  use strict arg text, size = 14, face = "", unit = ""    -- face: "bold italic mono", each 1 or 0; unit "dp": the size is in dp, not sp
  parse value self~ask("text.measure", size, text, face, unit) with width height
  return .array~of(width, height)

/* A picture kept by a name, for a canvas's command H: from a file, or from the
   bytes of a PNG, JPEG, GIF, BMP or WebP file in base64.  The answer is an
   array, its width and height, or .nil if it could not be read. */
::method image class
  use strict arg name, source, base64 = .false
  if base64 then source = "base64:"source
  parse value self~ask("image.put", name, source) with ok width height
  if ok \== "1" then return .nil
  return .array~of(width, height)
::method hasImage class
  use strict arg name
  return self~ask("image.has", name) == "1"

/* the soft keyboard: shown for a view (or for the Native tab), or hidden */
::method showKeyboard class
  use strict arg view = .nil
  id = 0
  if view \== .nil then id = view~id
  self~post("device.keyboard", "show", id)~flush
::method hideKeyboard class
  self~post("device.keyboard", "hide")~flush

/* A message box with one to three buttons.  It waits for the answer: the
   button's number, 0 if the box was dismissed.  Events of views that arrive
   meanwhile are kept and delivered afterwards, in their order. */
::method messageBox class unguarded
  use strict arg text, title = "", first = "OK", second = "", third = ""
  token = self~newToken
  self~post("device.dialog", token, title, text, first, second, third)
  parse value self~waitForRoot("dialog", token) with pressed .
  if \pressed~datatype("W") then return 0
  return pressed

/* A box with a line of text to change, OK and Cancel.  It waits for the answer: the
   line as it then is, .nil if the box was cancelled or dismissed. */
::method askText class unguarded
  use strict arg initial = "", title = ""
  token = self~newToken
  self~post("device.dialog", token, title, "", "OK", "Cancel", "", "="initial)
  answer = self~waitForRoot("dialog", token)
  parse var answer pressed .
  if pressed \== "1" then return .nil
  at = answer~pos(" ")
  if at == 0 then return ""
  return answer~substr(at + 1)

/* Android's file picker.  The chosen file is copied into the app's cache and
   the copy's path is the answer; "" if nothing was chosen.  MIME is a type
   such as text/plain or image/png; the default is any file. */
::method pickFile class unguarded
  use strict arg mime = "*/*"
  token = self~newToken
  self~post("device.pick", token, mime)
  return self~waitForRoot("picked", token)~strip

/* Intents are a class of their own since 0.1-dev29: ::requires "intent.cls", .Intent
   (0.1-dev28 had them here as ~intent, ~intentForResult, ~open, ~share, ~dial). */

/* The program's own entries in the app's menu (the three dots); an empty
   array takes them away, and so does ~clear.  A choice is the root's event
   "menu": "number title"  (.Android~onRoot("menu", target, message)).
   "back": the Back key, for a program that asked for it (.Android~onRoot("back", ...));
   until the views are cleared the key then does nothing else while they are shown. */
::method menu class
  use strict arg items
  fields = .array~of("device.menu")
  do item over items
    fields~append(item)
  end
  self~sendWith("post", fields)
  self~flush

/* A menu that pops up at a view (or on the Native tab).  It waits for the
   choice: the entry's number, 0 for none. */
::method popupMenu class unguarded
  use strict arg items, view = .nil
  id = 0
  if view \== .nil then id = view~id
  token = self~newToken
  fields = .array~of("view.popup", id, token)
  do item over items
    fields~append(item)
  end
  self~sendWith("post", fields)
  parse value self~waitForRoot("popup", token) with chosen .
  if \chosen~datatype("W") then return 0
  return chosen

/* Android's date picker, starting at a date (yyyy-mm-dd; today if none).  It
   waits for the answer: the date chosen as yyyy-mm-dd, "" if none was. */
::method pickDate class unguarded
  use strict arg start = "", low = "", high = ""     -- (low, high: the first and last day that can be chosen)
  token = self~newToken
  self~post("device.date", token, start, low, high)
  return self~waitForRoot("date", token)~strip

/* Android's time picker, starting at a time (hh:mm, 24 hours; now if none).  It waits for
   the answer: the time chosen as hh:mm, "" if none was. */
::method pickTime class unguarded
  use strict arg start = ""
  token = self~newToken
  self~post("device.time", token, start)
  return self~waitForRoot("time", token)~strip

::method newToken class
  expose nextToken
  nextToken = nextToken + 1
  return "t"nextToken

/* waits for the root's event NAME that carries TOKEN; what else arrives is kept */
::method waitForRoot class unguarded
  expose backlog
  use strict arg name, token
  self~flush
  do forever
    record = AndroidEvent(250)
    if record == "" then iterate
    parse var record id "1F"x eventName "1F"x extra
    if id == 0 & eventName == name & extra~word(1) == token then return extra~subWord(2)
    backlog~queue(record)
  end

/* the Native tab itself: its size in pixels, its colour, its events (resize:
   "width height" in pixels, after a rotation or when the keyboard comes or goes) */
::method rootSize class
  parse value self~ask("root.size") with width height
  return .array~of(width, height)
::method rootColor class
  use strict arg color
  self~post("root.color", color)
::method onRoot class
  expose rootHandlers
  use strict arg name, target, message
  rootHandlers[name~lower] = .array~of(target, message)
  if name~lower == "back" then self~post("device.back", 1)   -- (the Back key is the program's while its views are shown)
::method rootHandler class
  expose rootHandlers
  use strict arg name
  return rootHandlers[name~lower]

/* ---- views --------------------------------------------------------------- */

/* a new view of a kind (see the top of this file); in a panel or a scroll, or on the Native tab */
::method view class
  expose views nextId
  use strict arg kind, parent = .nil
  nextId = nextId + 1
  parentId = 0
  if parent \== .nil then parentId = parent~id
  view = .AndroidView~new(nextId, kind~lower)
  views[nextId] = view
  self~post("view.new", nextId, kind~lower, parentId)
  return view

/* Every view goes, and every event of them that still waits.  A program calls
   this when it ends, and may call it when it starts: a program before it that
   was halted leaves its views and their events behind. */
::method clear class
  expose views rootHandlers backlog
  views~empty
  rootHandlers~empty
  backlog~empty
  self~post("root.clear")~flush
  do while AndroidEvent(0) \== ""
    nop
  end

::method forget class
  expose views
  use strict arg id
  views~remove(id)

/* Wait up to SECONDS for an event of a view; .nil, or the event.  What waits
   crosses first, so the screen is as the program left it while it waits. */
::method nextEvent class unguarded
  expose views backlog
  use arg seconds = 0
  self~flush
  if backlog~items > 0 then record = backlog~pull
  else record = AndroidEvent(trunc(seconds * 1000))
  if record == "" then return .nil
  parse var record id "1F"x name "1F"x extra
  return .AndroidEvent~new(views[id], name, extra)

/* The events of one kind that one view has waiting now, in order, up to the first
   waiting event that is something else: their extras, an array (empty if none).
   For a handler that is behind: a finger's moves can be taken together. */
::method takeWaiting class unguarded
  expose backlog
  use strict arg view, name
  found = .array~new
  do forever
    if backlog~items > 0 then record = backlog~pull
    else record = AndroidEvent(0)
    if record == "" then leave
    parse var record id "1F"x eventName "1F"x extra
    if id == view~id & eventName == name~lower then found~append(extra)
    else do
      backlog~push(record)
      leave
    end
  end
  return found

/* An event as if the view had sent it: it is delivered by the next ~nextEvent,
   on the thread that pumps, like a real one.  For tests and for scripts that
   work a program's screen. */
::method inject class unguarded
  expose backlog
  use strict arg view, name, extra = ""
  id = 0
  if view \== .nil then id = view~id
  backlog~queue(id || "1F"x || name~lower || "1F"x || extra)

/* take events and deliver them until ~stop */
::method pump class unguarded
  expose stopped
  stopped = .false
  do while \stopped
    event = self~nextEvent(0.2)
    if event \== .nil then event~dispatch
  end
  self~flush

::method stop class unguarded
  expose stopped
  stopped = .true


::class AndroidView public
::attribute id get
::attribute kind get

::method init
  expose id kind handlers
  use strict arg id, kind
  handlers = .directory~new

::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-31"

/* its place in its parent: left, top, width, height in dp */
::method place
  expose id
  use strict arg left, top, width, height
  .Android~post("view.place", id, .Android~dp(left), .Android~dp(top), .Android~dp(width), .Android~dp(height))
  return self
::method placePx
  expose id
  use strict arg left, top, width, height
  .Android~post("view.place", id, left, top, width, height)
  return self

::method "text="
  expose id
  use strict arg text
  .Android~post("view.text", id, text)
::method text
  expose id
  return .Android~ask("view.get", id, "text")

::method checked
  expose id
  return .Android~ask("view.get", id, "checked") == 1
/* set by the program: no change event comes of it */
::method "checked="
  expose id
  use strict arg flag
  .Android~post("view.check", id, flag)

/* a list's or a combo's items: an array, or any collection of strings */
::method "items="
  expose id
  use strict arg items
  fields = .array~of("view.items", id)
  do item over items
    fields~append(item)
  end
  .Android~sendWith("post", fields)
/* the selected item's number, 0 for none; set by the program, no select event comes of it */
::method selected
  expose id
  return .Android~ask("view.get", id, "selected")
::method "selected="
  expose id
  use strict arg index
  .Android~post("view.select", id, index)
/* the same, when a list is filled again: the rows stay where the user has them */
::method keepSelected
  expose id
  use strict arg index
  .Android~post("view.select", id, index, "keep")
  return self
/* brings a row (from 1) of a list or a table into view: "near", as little as shows it whole,
   or "top".  topRow is the first row that shows. */
::method reveal
  expose id
  use strict arg index, how = "near"
  .Android~post("view.reveal", id, index, how)
  return self
::method topRow
  expose id
  return .Android~ask("view.get", id, "toprow")

/* A table's columns: an array of titles, and an array of widths in dp (120 where
   none is given).  Its rows: an array of arrays of cells. */
::method columns
  expose id
  use strict arg titles, widths = (.array~new)
  fields = .array~of("view.columns", id)
  do i = 1 to titles~items
    width = widths[i]
    if width == .nil then width = 120
    fields~append(titles[i]~string~changeStr("09"x, " ") || "09"x || .Android~dp(width))
  end
  .Android~sendWith("post", fields)
  return self
::method "rows="
  expose id
  use strict arg rows
  fields = .array~of("view.rows", id)
  do row over rows
    cells = .array~new
    do cell over row
      cells~append(cell~string~changeStr("09"x, " "))
    end
    fields~append(cells~makeString("L", "09"x))
  end
  .Android~sendWith("post", fields)

/* a progress bar's or a slider's value, and its largest value */
::method value
  expose id
  return .Android~ask("view.get", id, "value")
::method "value="
  expose id
  use strict arg value
  .Android~post("view.value", id, value)
::method "max="
  expose id
  use strict arg max
  .Android~post("view.value", id, 0, max)

/* what an empty edit shows */
::method "hint="
  expose id
  use strict arg text
  .Android~post("view.hint", id, text)

/* an image view's picture: a PNG, JPEG, GIF, BMP or WebP file */
::method "image="
  expose id
  use strict arg path
  .Android~post("view.image", id, path)

::method focus
  expose id
  .Android~post("view.focus", id)

/* where its text sits: left, center or right; and top, middle or bottom */
/* scrolled into sight, if it is in something that scrolls (an edit box: its caret) */
::method intoView
  expose id
  .Android~post("view.intoview", id)
  return self
/* drawn larger or smaller (1 is as it is), from its upper left corner: its place is that
   before it, and a touch falls where it is seen */
::method scale
  expose id
  use strict arg factor
  .Android~post("view.scale", id, factor)
  return self
/* turned about its middle, in degrees to the right: its place is that before the turn */
/* .false: a real keyboard's keys do nothing in this view of themselves (the program answers them) */
::method ownKeys
  expose id
  use strict arg flag
  .Android~post("view.keys", id, flag)
  return self
/* a thin line round the view, as #rrggbb; "" takes it away */
::method outline
  expose id
  use strict arg colour
  .Android~post("view.outline", id, colour)
  return self
/* the side of its text a check box or a radio button has its mark on: left or right */
::method markSide
  expose id
  use strict arg side
  .Android~post("view.side", id, side)
  return self
::method turn
  expose id
  use strict arg degrees
  .Android~post("view.turn", id, degrees)
  return self
::method gravity
  expose id
  use strict arg across, down = "middle"
  .Android~post("view.gravity", id, across~lower, down~lower)
  return self
/* the text size, in sp, of the rows of a list, a combo or a table: they are then
   on one line each, with little padding */
::method itemFont
  expose id
  use strict arg size, fixed = .false      -- (fixed: every letter as wide as the others)
  .Android~post("view.itemfont", id, size, fixed)
  return self
/* a picture kept by .Android~image, over the view: "center", "fit" (stretched to it)
   or "at" (x y dp from its upper left); "" as the name takes it off.  Under what the view
   holds: "behind", "behindfit" or "behindtile" */
::method picture
  expose id
  use strict arg name, mode = "center", x = 0, y = 0
  .Android~post("view.picture", id, name, mode, x, y)
  return self
/* one cell of a kept picture (an image list's strip), with the pixels of the colour
   mask ("r,g,b") made transparent: "center" over the view, or "left" of its words */
::method icon
  expose id
  use strict arg name, x, y, width, height, mask = "", side = "center"
  .Android~post("view.icon", id, name, x, y, width, height, mask, side)
  return self
/* a list's or a table's pictures, one for each row: "name TAB x TAB y TAB width TAB
   height TAB mask" (a cell of a kept picture, as icon) or "" for none */
::method rowPictures
  expose id
  use strict arg specs
  fields = .array~of("view.rowpictures", id)
  do spec over specs
    fields~append(spec)
  end
  .Android~sendWith("post", fields)
  return self
/* a table's check boxes, one before the first cell of each row: .true, .false, or "" for a row
   without one; an empty array takes them away.  A finger on one is the event "check": "row 1|0",
   the row from 1 and what the box would now be.  The box itself stays: the program answers by
   giving the boxes again. */
::method rowChecks
  expose id
  use strict arg ticks
  fields = .array~of("view.rowchecks", id)
  do tick over ticks
    fields~append(tick)
  end
  .Android~sendWith("post", fields)
  return self
/* a list's or a table's colours, one text for each row: parts apart by "|", each
   "column,text,back,style" (column from 0, -1 the whole row; style of B and I); "" for none */
::method rowColors
  expose id
  use strict arg specs
  fields = .array~of("view.rowcolors", id)
  do spec over specs
    fields~append(spec)
  end
  .Android~sendWith("post", fields)
  return self
::method rowAt                      -- the row (from 1, 0 none) and column (from 0) at a point of the view
  expose id
  use strict arg x, y
  return .Android~ask("view.get", id, "rowat", x, y)
::method rowPlace                   -- a row (from 1) on the screen: "top height" in the view, "" when out of sight
  expose id
  use strict arg row
  return .Android~ask("view.get", id, "rowplace", row)
::method rowPictureNames            -- (the names given, one for each row, "|" between)
  expose id
  return .Android~ask("view.picturename", id)
::method pictureName                -- the picture it was last given ("name mode x y")
  expose id
  return .Android~ask("view.picturename", id)
/* for a view in a small rectangle: no least size of its own, and this padding in pixels */
::method compact
  expose id
  use strict arg padding = 0
  .Android~post("view.compact", id, padding)
  return self

/* A canvas keeps its picture; each command paints into it (pixels):
     "C #rrggbb" colour     "W n" line width     "S n" text size     "X" fill all
     "L x1 y1 x2 y2" line   "P x y x y ..." lines through points
     "R x y w h" "F x y w h" rectangle, outline and filled
     "O x y w h" "E x y w h" oval, outline and filled      "T x y text"
   Any number of commands in one call; they wait for the next crossing like the rest. */
::method draw
  expose id
  fields = .array~of("canvas.draw", id)
  do command over arg(1, "A")
    fields~append(command)
  end
  .Android~sendWith("post", fields)
  return self
/* A game's screen (kind "surface"): one tick, MS long, and what changed in it; see GameScene.java */
::method frame
  expose id
  use arg ms
  fields = .array~of("surface.frame", id, ms)
  do command over arg(2, "A")
    fields~append(command)
  end
  .Android~sendWith("post", fields)
  .Android~flush
  return self
::method frameStats                      -- "pictures mean worst": microseconds to draw one
  expose id
  return .Android~ask("surface.stats", id)
/* the picture as a PNG file */
::method savePicture
  expose id
  use strict arg path
  .Android~ask("canvas.save", id, path)
/* one pixel of a canvas as #aarrggbb */
::method pixel
  expose id
  use strict arg x, y
  return .Android~ask("view.get", id, "pixel", x, y)

/* its size as laid out, in pixels: an array, width and height */
::method size
  expose id
  parse value .Android~ask("view.get", id, "size") with width height
  return .array~of(width, height)

/* An edit box or a memo.  edit(what, value): "password" 1 or 0, "number", "upper", "lower",
   "readonly", "quiet" (the text the program sets is no change event),
   "limit" (the most characters that can be typed, 0 for no limit) and
   "margins" (left and right, in dp).  selectText and textSelection count characters of the
   Rexx string from 0.  scrollText("lines" or "pages", how many down) and
   scrollText("caret") move a memo; firstLine is the first line that shows, from 0. */
::method edit
  expose id
  use strict arg what, value
  .Android~post("view.edit", id, what, value)
  return self
::method selectText
  expose id
  use strict arg from, to = (from)
  .Android~post("view.edit", id, "selection", from to)
  return self
::method textSelection
  expose id
  return .Android~ask("view.get", id, "selection")
::method scrollText
  expose id
  use strict arg unit, count = 0
  .Android~post("view.edit", id, "scroll", unit count)
  return self
::method firstLine
  expose id
  return .Android~ask("view.get", id, "firstline")
::method "enabled="
  expose id
  use strict arg flag
  .Android~post("view.enable", id, flag)
::method "visible="
  expose id
  use strict arg flag
  .Android~post("view.show", id, flag)

/* size in sp; bold and monospace, .true or .false */
::method font
  expose id
  use strict arg size, bold = .false, monospace = .false
  .Android~post("view.font", id, size, bold, monospace)
  return self

/* colours as #rrggbb; "" leaves one as it is */
::method color
  expose id
  use strict arg foreground, background = ""
  .Android~post("view.color", id, foreground, background)
  return self

/* An event of this view becomes MESSAGE to TARGET, with this view and the
   event's extra as arguments.  Events: click; change (an edit: its text; a
   check or radio: 1 or 0; a slider: its value); select (a list or combo: the
   item's number); touch ("down x y", "move x y x y ...", "up x y", pixels in
   the view); key ("code character": Android's key code and what it types). */
::method on
  expose id handlers
  use strict arg name, target, message
  handlers[name~lower] = .array~of(target, message)
  .Android~post("view.on", id, name~lower)
  return self

/* held down, a button is pressed again and again (its "click", ten times a second) */
::method repeats
  expose id
  .Android~post("view.on", id, "repeat")
  return self

::method handlerFor
  expose handlers
  use strict arg name
  return handlers[name~lower]

/* as if it were pressed */
::method click
  expose id
  .Android~post("view.click", id)

/* the most lines its text is shown in; what does not fit ends in an ellipsis */
::method lines
  expose id
  use strict arg count, how = ""      -- how "clip": cut off as it is, no ellipsis
  .Android~post("view.lines", id, count, how)
  return self

/* behind its parent's other views, or before them */
::method toBack
  expose id
  .Android~post("view.order", id, "back")
  return self
::method toFront
  expose id
  .Android~post("view.order", id, "front")
  return self

::method remove
  expose id
  .Android~post("view.remove", id)
  .Android~forget(id)


/* ---- made in Rexx from the views above ------------------------------------- */

/* Tabs: a strip of buttons and a panel for each.  ~add(title) gives the panel
   to put views in; ~place sets where the whole thing is (dp); ~select shows a
   tab; ~on("select", target, message) tells of a tab the user chose (the tabs
   and the tab's number are the arguments). */
::class AndroidTabs public
::attribute selected get
::method init
  expose container buttons panels titles selected handler left top wide high
  use strict arg parent = .nil
  container = .Android~view("panel", parent)
  buttons = .array~new
  panels = .array~new
  titles = .array~new
  selected = 0
  handler = .nil
  left = 0; top = 0; wide = 0; high = 0
::method add
  expose container buttons panels titles selected
  use strict arg title
  button = .Android~view("button", container)
  button~text = title
  button~on("click", self, "pressed")
  buttons~append(button)
  panel = .Android~view("panel", container)
  panel~visible = .false
  panels~append(panel)
  titles~append(title)
  self~layout
  if selected == 0 then self~select(1)
  return panel
::method place
  expose container left top wide high
  use strict arg left, top, wide, high
  container~place(left, top, wide, high)
  self~layout
  return self
::method layout private
  expose buttons panels wide high selected
  if wide <= 0 | buttons~items == 0 then return
  each = wide / buttons~items
  do i = 1 to buttons~items
    buttons[i]~place((i - 1) * each, 0, each, 44)
    panels[i]~place(0, 44, wide, max(high - 44, 0))
  end
::method select
  expose buttons panels selected
  use strict arg index
  if index < 1 | index > panels~items then return self
  selected = index
  do i = 1 to panels~items
    panels[i]~visible = (i == index)
    if i == index then buttons[i]~color("#ffffff", "#1976d2")
    else buttons[i]~color("#263238", "#cfd8dc")
  end
  return self
::method pressed unguarded
  expose buttons handler
  use arg button
  do i = 1 to buttons~items
    if buttons[i] == button then do
      self~select(i)
      if handler \== .nil then handler[1]~sendWith(handler[2], .array~of(self, i))
      leave
    end
  end
::method on
  expose handler
  use strict arg name, target, message
  if name~lower == "select" then handler = .array~of(target, message)
  return self
::method panel
  expose panels
  use strict arg index
  return panels[index]
::method items
  expose panels
  return panels~items
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-31"

/* A tree, on a list view: ~add(text, parent) gives a node; a node with
   children opens and closes when it is chosen; ~on("select", target, message)
   tells of the node chosen (the tree and the node are the arguments).
   ~view is the list, to place it. */
::class AndroidTree public
::attribute view get
::attribute selected get
::method init
  expose view roots shown handler selected
  use strict arg parent = .nil
  view = .Android~view("list", parent)
  view~on("select", self, "chosen")
  roots = .array~new
  shown = .array~new
  handler = .nil
  selected = .nil
::method place
  expose view
  use strict arg left, top, wide, high
  view~place(left, top, wide, high)
  return self
::method add
  expose roots
  use strict arg text, parent = .nil
  node = .AndroidTreeNode~new(text, parent)
  if parent == .nil then roots~append(node)
  else parent~children~append(node)
  self~show
  return node
/* the rows now shown: the nodes whose ancestors are all open */
::method show
  expose view roots shown selected
  shown = .array~new
  rows = .array~new
  do node over roots
    self~showNode(node, shown, rows)
  end
  view~items = rows
  row = 0
  if selected \== .nil then row = shown~index(selected)
  if row == .nil then row = 0                      -- the chosen node is inside a closed one
  view~selected = row
::method showNode private
  use strict arg node, shown, rows
  mark = "   "
  if node~children~items > 0 then do
    if node~open then mark = "- "
    else mark = "+ "
  end
  shown~append(node)
  rows~append(copies("    ", node~level) || mark || node~text)
  if node~open then do child over node~children
    self~showNode(child, shown, rows)
  end
::method chosen unguarded
  expose shown handler selected
  use arg , index
  node = shown[index]
  if node == .nil then return
  selected = node
  if node~children~items > 0 then do
    node~open = \node~open
    self~show
  end
  if handler \== .nil then handler[1]~sendWith(handler[2], .array~of(self, node))
::method on
  expose handler
  use strict arg name, target, message
  if name~lower == "select" then handler = .array~of(target, message)
  return self
::method rows
  expose shown
  return shown~items
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-31"

::class AndroidTreeNode public
::attribute text
::attribute parent get
::attribute children get
::attribute open
::attribute data
::method init
  expose text parent children open data
  use strict arg text, parent = .nil
  children = .array~new
  open = .false
  data = .nil
::method level
  expose parent
  if parent == .nil then return 0
  return parent~level + 1
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-31"

::class AndroidEvent public
::attribute view get
::attribute name get
::attribute extra get
::method init
  expose view name extra
  use strict arg view, name, extra
::method dispatch
  expose view name extra
  if view == .nil then handler = .Android~rootHandler(name)      -- the Native tab's own event
  else handler = view~handlerFor(name)
  if handler == .nil then return .false
  handler[1]~sendWith(handler[2], .array~of(view, extra))
  return .true
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-31"

::routine AndroidBatch public external "LIBRARY orxhost AndroidBatch"
::routine AndroidEvent public external "LIBRARY orxhost AndroidEvent"
