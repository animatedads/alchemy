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
 *   button = .Android~view("button")         check, panel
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
  expose pending views nextId deviceInfo stopped
  pending = .array~new
  views = .directory~new
  nextId = 0
  deviceInfo = .nil
  stopped = .false

::method module_version class
  return "0.1-dev10"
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

/* ---- views --------------------------------------------------------------- */

/* a new view: label, button, edit, check or panel; in a panel, or on the Native tab */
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

/* every view goes */
::method clear class
  expose views
  views~empty
  self~post("root.clear")~flush

::method forget class
  expose views
  use strict arg id
  views~remove(id)

/* Wait up to SECONDS for an event of a view; .nil, or the event.  What waits
   crosses first, so the screen is as the program left it while it waits. */
::method nextEvent class unguarded
  expose views
  use arg seconds = 0
  self~flush
  record = AndroidEvent(trunc(seconds * 1000))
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
  return "0.1-dev10"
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

/* an event of this view (click; change for an edit or a check) becomes MESSAGE
   to TARGET, with this view and the event's extra as arguments */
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
  if view == .nil then return .false
  handler = view~handlerFor(name)
  if handler == .nil then return .false
  handler[1]~sendWith(handler[2], .array~of(view, extra))
  return .true
::method module_version
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::routine AndroidBatch public external "LIBRARY orxhost AndroidBatch"
::routine AndroidEvent public external "LIBRARY orxhost AndroidEvent"
