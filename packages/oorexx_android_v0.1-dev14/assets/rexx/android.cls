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
 *                                            scroll, canvas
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

::method module_version class
  return "0.1-dev14"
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
  use strict arg text, size = 14
  parse value self~ask("text.measure", size, text) with width height
  return .array~of(width, height)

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

/* Android's file picker.  The chosen file is copied into the app's cache and
   the copy's path is the answer; "" if nothing was chosen.  MIME is a type
   such as text/plain or image/png; the default is any file. */
::method pickFile class unguarded
  use strict arg mime = "*/*"
  token = self~newToken
  self~post("device.pick", token, mime)
  return self~waitForRoot("picked", token)~strip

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
  return "0.1-dev14"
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

::method handlerFor
  expose handlers
  use strict arg name
  return handlers[name~lower]

/* as if it were pressed */
::method click
  expose id
  .Android~post("view.click", id)

::method remove
  expose id
  .Android~post("view.remove", id)
  .Android~forget(id)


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
  return "0.1-dev14"
::method module_lastChanged
  return "2026-12-31"

::routine AndroidBatch public external "LIBRARY orxhost AndroidBatch"
::routine AndroidEvent public external "LIBRARY orxhost AndroidEvent"
