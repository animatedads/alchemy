/*----------------------------------------------------------------------------*/
/*                                                                            */
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* All rights reserved.                                                       */
/*                                                                            */
/* This program and the accompanying materials are made available under       */
/* the terms of the Common Public License v1.0 which accompanies this         */
/* distribution. A copy is also available at the following address:           */
/* https://www.oorexx.org/license.html                                        */
/*                                                                            */
/* Redistribution and use in source and binary forms, with or                 */
/* without modification, are permitted provided that the following            */
/* conditions are met:                                                        */
/*                                                                            */
/* Redistributions of source code must retain the above copyright             */
/* notice, this list of conditions and the following disclaimer.              */
/* Redistributions in binary form must reproduce the above copyright          */
/* notice, this list of conditions and the following disclaimer in            */
/* the documentation and/or other materials provided with the distribution.   */
/*                                                                            */
/* Neither the name of Rexx Language Association nor the names                */
/* of its contributors may be used to endorse or promote products             */
/* derived from this software without specific prior written permission.      */
/*                                                                            */
/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
/*                                                                            */
/*----------------------------------------------------------------------------*/
/* OodTabs.cls -- tabs that close, change their order and say that something is not saved, in plain ooDialog.
   ooDialog's own tab control does none of these.  Drawn on a push button (OodSurface of the ooDialog Designer, unchanged).

     ::class MyDialog subclass UserDialog inherit OodSurfaceHost
     defineDialog:  self~defineSurface(200, 4, 4, 240, 14, "tabs", 201)        -- 201: an edit the strip makes for its keys
     initDialog:    tabs = .OodTabs~new
                    tabs~add("orders", "Orders", .array~of(self~newListView(110)))
                    tabs~add("notes", "Notes", .array~of(self~newEdit(120)))
                    tabs~listener = self
                    self~attachSurface(200, tabs, 201)

   add(key, title, controls)   a tab; key is one word and its own; controls are shown with the tab and hidden with the
                               others.  Answers the tab: title, closable (.true), unsaved (.false: a dot before the title)
   select(key)  selected       the tab in front (.nil when there is none)
   close(key)                  asks the listener first; answers .true if it went
   remove(key)                 takes it away without asking
   move(key, place)            1 is the first
   order                       the keys from left to right, one line of text to keep; order = line puts that order back:
                               keys it does not name stay behind in their order, and names of tabs that are gone do nothing
   tab(key)  tabs              one; all, in order
   newButton = .true           a + at the end

   The listener is told, if it has the method:
     tabSelected(tabs, tab)    tab is .nil when the last one is gone
     tabClosing(tabs, tab)     answer .false to keep it, as after "Save first?"
     tabClosed(tabs, tab)      tabsMoved(tabs)      tabNew(tabs)

   The mouse: a click selects, the cross closes, dragging moves, the arrows at the ends scroll when there is no room.
   The keys, after a click: Left and Right, Home and End; with Control, Left and Right move the tab; Delete closes it.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 January 2027.                                       */

::requires "OodSurface.cls"

::class OodTab public
::attribute key get
::attribute title get
::attribute closable get
::attribute unsaved get
::attribute controls
::attribute natural                       -- its width with the whole title, measured when painted; 0: not yet
::attribute left
::attribute width
::method init unguarded
  expose key title closable unsaved owner
  use strict arg owner, key, title, controls
  self~controls = controls; closable = .true; unsaved = .false
  self~natural = 0; self~left = 0; self~width = 0
::method "title=" unguarded
  expose title owner
  use strict arg title
  self~natural = 0; owner~redraw
::method "closable=" unguarded
  expose closable owner
  use strict arg closable
  self~natural = 0; owner~redraw
::method "unsaved=" unguarded
  expose unsaved owner
  use strict arg new
  if new == unsaved then return
  unsaved = new; self~natural = 0; owner~redraw

::class OodTabs public subclass OodSurfaceControl
::constant ARROW 18                       -- the width of a scroll arrow, and of the + button
::constant LEAST 64                       -- a tab is not made narrower than this; after that the strip scrolls
::constant MOST 200
::attribute listener
::attribute newButton
::method init unguarded
  expose all front first room scrolls hover press drag
  self~init:super
  all = .array~new; front = .nil; first = 0; room = 0; scrolls = .false; hover = ""; press = ""; drag = .nil
  self~listener = .nil; self~newButton = .false
::method tabs unguarded
  expose all
  return all~copy
::method tab unguarded
  expose all
  use strict arg key
  do t over all; if t~key == key then return t; end
  return .nil
::method selected unguarded
  expose front
  return front
::method add unguarded
  expose all
  use strict arg key, title, controls = (.array~new)
  if key~string~words \= 1 | key~string~strip \== key~string then raise syntax 93.900 array ("The key of a tab is one word, not" "'"key"'")
  if self~tab(key) \== .nil then raise syntax 93.900 array ("There is a tab" key "already")
  t = .OodTab~new(self, key, title, controls)
  all~append(t)
  if self~selected == .nil then self~toFront(t, .false)
  else self~shown(t, .false)
  self~redraw
  return t
::method tell private unguarded
  use strict arg message, args
  who = self~listener
  if who == .nil then return .nil
  if \who~hasMethod(message) then return .nil
  who~sendWith(message, args)               -- (a method that answers nothing leaves RESULT without a value)
  if var("RESULT") then return result
  return .nil
::method shown private unguarded
  use strict arg t, on
  do c over t~controls; if on then c~show; else c~hide; end
::method toFront private unguarded
  expose front
  use strict arg t, tell = .true
  old = front
  if old \== .nil then if old \== t then self~shown(old, .false)
  front = t
  if t \== .nil then do; self~shown(t, .true); self~bringIntoView(t); end
  self~redraw
  if tell then self~tell("tabSelected", .array~of(self, t))
::method select unguarded
  expose front
  use strict arg key
  t = self~tab(key)
  if t == .nil then return .false
  if t \== front then self~toFront(t)
  return .true
::method close unguarded
  use strict arg key
  t = self~tab(key)
  if t == .nil then return .false
  if \t~closable then return .false
  if self~tell("tabClosing", .array~of(self, t)) == .false then return .false
  if self~tab(key) \== t then return .false                -- the listener took it away itself
  self~remove(key)
  self~tell("tabClosed", .array~of(self, t))
  return .true
::method remove unguarded
  expose all front
  use strict arg key
  t = self~tab(key)
  if t == .nil then return .false
  at = all~index(t)
  all~delete(at)
  if t == front then do
    self~shown(t, .false); front = .nil
    if all~isEmpty then self~toFront(.nil)
    else self~toFront(all[min(at, all~items)])            -- the one that stands there now, or the last
  end
  self~redraw
  return .true
::method move unguarded
  expose all
  use strict arg key, place
  t = self~tab(key)
  if t == .nil then return .false
  old = all~index(t); place = max(1, min(all~items, place))
  if old == place then return .false
  all~delete(old)
  if place == 1 then all~insert(t, .nil); else all~insert(t, place - 1)
  self~layout; self~bringIntoView(t); self~redraw
  return .true
::method order unguarded
  expose all
  line = ""
  do t over all; line = line t~key; end
  return line~strip
::method "order=" unguarded
  expose all
  use strict arg line
  new = .array~new
  do key over line~space~makeArray(" ")
    t = self~tab(key)
    if t \== .nil then if \new~hasItem(t) then new~append(t)
  end
  do t over all; if \new~hasItem(t) then new~append(t); end
  all = new
  self~redraw

/* ---- where everything is ---- */
::method layout private unguarded         -- the tabs side by side; too many for the room: narrower, and then scrolled
  expose all first room scrolls
  total = 0
  do t over all; t~width = max(40, min(self~MOST, t~natural)); total += t~width; end
  space = room - self~newButton * self~ARROW
  scrolls = .false
  if total > space & \all~isEmpty then do
    do until \cut                         -- the wide ones give way first
      cut = .false; widest = 0; n = 0; next = self~LEAST
      do t over all; widest = max(widest, t~width); end
      if widest <= self~LEAST then leave
      do t over all
        if t~width == widest then n += 1; else next = max(next, t~width)
      end
      if next >= widest then leave
      by = min(widest - next, (total - space + n - 1) % n)
      do t over all
        if t~width == widest then do; t~width = widest - by; total -= by; end
      end
      cut = total > space
    end
    scrolls = total > space
  end
  if scrolls then first = max(0, min(first, total - (space - 2 * self~ARROW))); else first = 0
  x = scrolls * self~ARROW - first
  do t over all; t~left = x; x += t~width; end
::method ends private unguarded           -- .array(left, right) of the place the tabs have
  expose all room scrolls
  right = room - self~newButton * self~ARROW
  if scrolls then return .array~of(self~ARROW, right - self~ARROW)
  return .array~of(0, right)
::method bringIntoView private unguarded
  expose first scrolls
  use strict arg t
  self~layout
  if \scrolls then return
  e = self~ends
  if t~left + t~width > e[2] then first += t~left + t~width - e[2]
  else if t~left < e[1] then first -= e[1] - t~left
  self~layout
::method at private unguarded             -- what is there: "TAB key", "CROSS key", "BACK", "ON", "NEW" or ""
  expose all room scrolls
  use strict arg x, y
  e = self~ends
  if x < 0 | x >= room then return ""
  if x < e[1] then return "BACK"
  if x >= e[2] then do
    if scrolls & x < e[2] + self~ARROW then return "ON"
    last = e[2]; if \scrolls & \all~isEmpty then last = all~lastItem~left + all~lastItem~width
    if self~newButton & (scrolls | x >= last & x < last + self~ARROW) then return "NEW"
    return ""
  end
  do t over all
    if x < t~left | x >= t~left + t~width then iterate
    if t~closable & x >= t~left + t~width - 20 & x < t~left + t~width - 4 then return "CROSS" t~key
    return "TAB" t~key
  end
  if self~newButton & \scrolls then do
    last = 0; if \all~isEmpty then last = all~lastItem~left + all~lastItem~width
    if x < last + self~ARROW then return "NEW"
  end
  return ""
::method scroll private unguarded
  expose first
  use strict arg by
  first += by; self~layout; self~redraw

/* ---- the mouse ---- */
::method mouseDown unguarded
  expose press drag grip
  use strict arg x, y, keys
  press = self~at(x, y); drag = .nil
  parse var press what key
  select
    when what == "TAB" then do
      self~select(key)
      drag = self~tab(key); grip = x
      self~link~capture
    end
    when what == "CROSS" then self~link~capture           -- it closes when let go there, as a button does
    when what == "BACK" then self~scroll(-80)
    when what == "ON" then self~scroll(80)
    when what == "NEW" then self~tell("tabNew", .array~of(self))
    otherwise nop
  end
::method doubleClick unguarded            -- the second of two quick presses is a press: crosses are clicked one after another
  use strict arg x, y, keys
  self~link~focus                          -- (the host does this for a first press only)
  self~mouseDown(x, y, keys)
::method mouseMove unguarded
  expose all hover drag grip moved
  use strict arg x, y, keys, down
  if drag == .nil | \down then do
    was = hover; hover = self~at(x, y)
    if hover~word(1) \== "CROSS" then hover = ""
    if was \== hover then self~redraw
    return
  end
  if \var("MOVED") then moved = .false
  if grip \== "" then do                  -- a hand that trembles moves nothing
    if abs(x - grip) < 6 then return
    grip = ""; moved = .false
  end
  i = all~index(drag)
  if i == .nil then return
  /* past a neighbour when it would still be under the mouse after changing places: so it cannot jump to and fro */
  if i < all~items then if x >= drag~left + all[i + 1]~width then do; moved = self~move(drag~key, i + 1) | moved; return; end
  if i > 1 then if x < drag~left + drag~width - all[i - 1]~width then moved = self~move(drag~key, i - 1) | moved
::method mouseUp unguarded
  expose press drag moved
  use strict arg x, y, keys
  parse var press what key
  was = press; press = ""
  if what == "TAB" | what == "CROSS" then self~link~release
  if drag \== .nil then do
    drag = .nil
    if var("MOVED") then if moved then do; moved = .false; self~tell("tabsMoved", .array~of(self)); end
    return
  end
  if what == "CROSS" then if self~at(x, y) == was then self~close(key)
::method wheel unguarded
  expose scrolls
  use strict arg delta, keys
  if scrolls then self~scroll(-delta % 2)

/* ---- the keys ---- */
::method key unguarded
  expose all front
  use strict arg code, shift, control, alt
  if front == .nil | alt | shift then return .false
  i = all~index(front); n = all~items
  select
    when control & (code == 37 | code == 39) then do
      if self~move(front~key, i + (code == 39) - (code == 37)) then self~tell("tabsMoved", .array~of(self))
    end
    when control then return .false
    when code == 37 then self~select(all[max(1, i - 1)]~key)
    when code == 39 then self~select(all[min(n, i + 1)]~key)
    when code == 36 then self~select(all[1]~key)
    when code == 35 then self~select(all[n]~key)
    when code == 46 then self~close(front~key)
    otherwise return .false
  end
  return .true

/* ---- drawing ---- */
::method paint unguarded
  expose all front room scrolls hover
  use strict arg g, w, h
  do t over all
    if t~natural == 0 then t~natural = g~textSize(t~title)[1] + 22 + 18 * t~closable + 10 * t~unsaved
  end
  if room \== w then do; room = w; self~layout; if front \== .nil then self~bringIntoView(front); end
  else self~layout
  strip = .OodGfx~rgb(226, 229, 233); edge = .OodGfx~rgb(178, 184, 192); ink = .OodGfx~rgb(40, 44, 50); quiet = .OodGfx~rgb(96, 102, 110)
  blue = .OodGfx~rgb(0, 95, 184); white = .OodGfx~rgb(255, 255, 255)
  g~fill(0, 0, w, h, strip)
  g~fill(0, h - 1, w, 1, edge)
  e = self~ends
  do t over all
    if t~left + t~width <= e[1] | t~left >= e[2] then iterate
    mine = t == front
    if mine then do
      g~fill(t~left, 0, t~width, h, white)
      g~fill(t~left, 0, t~width, 2, blue)
      if self~focused then g~frame(t~left + 3, 5, t~width - 6, h - 8, .OodGfx~rgb(150, 180, 215))
    end
    g~fill(t~left + t~width - 1, 3, 1, h - 6, edge)
    x = t~left + 10
    if t~unsaved then do; g~ellipse(x - 2, h % 2 - 3, 7, 7, blue, blue); x += 10; end
    if mine then colour = ink; else colour = quiet
    g~textIn(t~title, x, 0, t~left + t~width - x - 6 - 16 * t~closable, h, colour)
    if t~closable then do
      cx = t~left + t~width - 12; cy = h % 2
      if hover == "CROSS" t~key then do; g~fill(cx - 7, cy - 7, 15, 15, .OodGfx~rgb(205, 210, 216)); colour = ink; end
      g~line(cx - 3, cy - 3, cx + 4, cy + 4, colour)
      g~line(cx + 3, cy - 3, cx - 4, cy + 4, colour)
    end
  end
  if scrolls then do                       -- over what sticks out at the ends
    g~fill(0, 0, self~ARROW, h, strip); g~fill(e[2], 0, w - e[2], h, strip); g~fill(0, h - 1, w, 1, edge)
    self~arrowAt(g, 9, h % 2, -1, quiet); self~arrowAt(g, e[2] + 9, h % 2, 1, quiet)
  end
  if self~newButton then do
    x = w - self~ARROW
    if \scrolls then do; x = 0; if \all~isEmpty then x = all~lastItem~left + all~lastItem~width; end
    g~line(x + 5, h % 2, x + 14, h % 2, ink); g~line(x + 9, h % 2 - 4, x + 9, h % 2 + 5, ink)
  end
::method arrowAt private unguarded
  use strict arg g, x, y, way, colour
  g~line(x - 2 * way, y - 4, x + 2 * way, y, colour); g~line(x + 2 * way, y, x - 2 * way - way, y + 5, colour)
