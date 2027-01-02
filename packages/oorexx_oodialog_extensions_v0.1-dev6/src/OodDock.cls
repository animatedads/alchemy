/*----------------------------------------------------------------------------*/
/*                                                                            */
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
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
/* OodDock.cls -- panels a user can dock, in plain ooDialog.

   An OodDockSite has a centre and four sides (LEFT, RIGHT, TOP, BOTTOM).  A panel stands at a side; panels at
   one side are stacked, one shown, the others behind tabs.  The user drags a tab to another side, drags the bar
   beside a side to size it, folds a side to a strip, closes a panel; the program opens it again.

     ::class MyDialog subclass UserDialog inherit OodSurfaceHost OodSplitterHost OodDockHost
     defineDialog:  the controls, as always;  self~defineDock(900)          -- 12 ids from 900
     initDialog:    site = .OodDockSite~new
                    site~centre~fill(self~newEdit(100))                      -- an OodSplitPane: fill, or add with anchors
                    p = site~addPanel("views", "Views", "LEFT", 200)         -- name, title, side, the side's size in pixels
                    p~pane~fill(self~newListView(101))
                    self~attachDock(site)

   The program:  dock(name, side)  close(name)  open(name)  activate(name)  fold(side)  unfold(side)
                 layoutText -> one line to keep;  useLayout(line) -> .true, or .false and nothing is changed
   Told after each change a user or the program made:  listener~dockChanged(site)

   While a tab is dragged, each empty side shows a strip to drop on.  Nothing is drawn over other controls, so
   it does not matter how a system stacks them.

   Keys, with the focus on a header: Left and Right turn the tabs, Control and an arrow docks the panel at that
   side, Space folds and unfolds, Delete closes.

   Built on OodSurface.cls, OodSurfaceDlg.cls and OodSplitter.cls of the ooDialog Designer, used unchanged.

   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027.                                         */

::requires "OodSplitter.cls"

/* One panel: a name for the program, a title for people, and its controls. */
::class OodDockPanel public
::attribute name get
::attribute title
::attribute pane get                      -- an OodSplitPane: fill(control, margin), add(control, x, y, w, h, anchors)
::attribute side                          -- where it is, or was before it was closed
::attribute closable
::attribute isOpen
::attribute shown get
::method init unguarded
  expose name pane shown
  use strict arg name, title, side
  self~title = title; self~side = side; self~closable = .true; self~isOpen = .true
  pane = .OodSplitPane~new(name)
  shown = .nil                            -- (not known yet: the first layout shows or hides its controls)
::method show unguarded                   -- its controls seen or not; told to them only when it changes
  expose pane shown
  use strict arg seen
  if shown == seen then return
  shown = seen
  do e over pane~items
    c = e[1]
    if c~hasMethod("LINK") then if c~link \== .nil then c = c~link~surface       -- a self-drawn control: its button
    if seen then do; if c~hasMethod("SHOW") then c~show; end
    else if c~hasMethod("HIDE") then c~hide
  end

/* One side: its panels in tab order, the one shown, its size.  It answers as an OodSplit does to its bar. */
::class OodDockSide public
::attribute name get
::attribute size                          -- the side's depth in pixels, when it is not folded
::attribute active                        -- the name of the panel shown, or ""
::attribute folded
::attribute header                        -- its OodDockHeader, once attached
::attribute bar                           -- its OodSplitBar, once attached
::attribute barId                         -- 0: the dock attaches its own bars, not OodSplitterHost
::attribute barRect
::attribute rect                          -- the whole side
::attribute headRect
::attribute site get
::method init unguarded
  expose name site
  use strict arg name, site
  self~size = 180; self~active = ""; self~folded = .false
  self~header = .nil; self~bar = .nil; self~barId = 0
  self~barRect = .array~of(0, 0, 0, 0); self~rect = .array~of(0, 0, 0, 0); self~headRect = .array~of(0, 0, 0, 0)
::method direction unguarded              -- V: an upright bar (left and right sides), H: a lying one
  expose name
  if name == "LEFT" | name == "RIGHT" then return "V"
  return "H"
::method panels unguarded
  expose name site
  out = .array~new
  do p over site~panels
    if p~isOpen & p~side == name then out~append(p)
  end
  return out
::method activePanel unguarded            -- the panel shown; the first when the one it had is gone
  all = self~panels
  do p over all
    if p~name == self~active then return p
  end
  if all~isEmpty then do; self~active = ""; return .nil; end
  self~active = all[1]~name
  return all[1]
::method moveBarTo unguarded              -- (from the bar) its start, as a coordinate of the area
  expose name site
  use strict arg at
  r = self~rect
  select case name
    when "LEFT" then s = at - r[1]
    when "TOP" then s = at - r[2]
    when "RIGHT" then s = r[1] + r[3] - at - site~barSize
    otherwise s = r[2] + r[4] - at - site~barSize
  end
  self~size = max(site~minSize, trunc(s))

::class OodDockSite public
::constant SIDES "LEFT RIGHT TOP BOTTOM"
::attribute panels get                    -- every panel, open or not, in order
::attribute centre get                    -- an OodSplitPane
::attribute margins                       -- "left top right bottom", kept out of the dialog's client area
::attribute placer
::attribute listener
::attribute host
::attribute barSize
::attribute headSize                      -- a header's height, and a folded side's depth
::attribute minSize                       -- the least a side can be
::attribute minCentre                     -- the least the centre keeps
::attribute dragging get                  -- the panel being dragged, or .nil
::attribute target get                    -- the side it would dock at, or ""
::method init unguarded
  expose panels centre sides dragging target area
  panels = .array~new; centre = .OodSplitPane~new("centre")
  sides = .directory~new
  do s over self~sides~makeArray(" "); sides[s] = .OodDockSide~new(s, self); end
  self~margins = "0 0 0 0"; self~placer = .OodSplitPlacer~new
  self~listener = .nil; self~host = .nil
  self~barSize = 6; self~headSize = 22; self~minSize = 60; self~minCentre = 80
  dragging = .nil; target = ""; area = .nil
::method side unguarded
  expose sides
  use strict arg name
  s = sides[name~strip~upper]
  if s == .nil then raise syntax 93.900 array ("OodDockSite: a side is LEFT, RIGHT, TOP or BOTTOM, not" name)
  return s
::method panel unguarded                  -- by name, or .nil
  expose panels
  use strict arg name
  do p over panels
    if p~name~caselessEquals(name) then return p
  end
  return .nil
::method need private unguarded
  use strict arg name
  p = self~panel(name)
  if p == .nil then raise syntax 93.900 array ("OodDockSite: no panel" name)
  return p
::method addPanel unguarded
  expose panels
  use strict arg name, title, side = "LEFT", size = 0
  if name~words \= 1 | name~verify(",;:", "M") > 0 then raise syntax 93.900 array ("OodDockSite: a panel's name is one word without , ; or :, not" name)
  if self~panel(name) \== .nil then raise syntax 93.900 array ("OodDockSite: there is a panel" name "already")
  s = self~side(side)
  if size > 0 then s~size = size
  p = .OodDockPanel~new(name, title, s~name)
  panels~append(p)
  if s~active == "" then s~active = name
  return p

/*-- what the program and the headers ask --*/
::method dock unguarded                   -- the panel to a side, last in its tabs and shown
  expose panels
  use strict arg name, side
  p = self~need(name); s = self~side(side)
  p~side = s~name; p~isOpen = .true
  panels~removeItem(p); panels~append(p)
  s~active = p~name; s~folded = .false
  self~changed
::method close unguarded
  use strict arg name
  p = self~need(name)
  if \p~isOpen then return
  p~isOpen = .false
  self~changed
::method open unguarded                   -- again, where it was
  use strict arg name
  p = self~need(name)
  p~isOpen = .true
  s = self~side(p~side); s~active = p~name; s~folded = .false
  self~changed
::method activate unguarded
  use strict arg name
  p = self~need(name)
  if \p~isOpen then return self~open(name)
  s = self~side(p~side); s~active = p~name; s~folded = .false
  self~changed
::method fold unguarded
  use strict arg side
  self~side(side)~folded = .true
  self~changed
::method unfold unguarded
  use strict arg side
  self~side(side)~folded = .false
  self~changed
::method changed private unguarded
  self~relayout
  self~tellListener
::method tellListener private unguarded
  if self~listener \== .nil then if self~listener~hasMethod("DOCKCHANGED") then self~listener~dockChanged(self)

/*-- a layout to keep: SIDE:size:folded:active:panel,panel;... and CLOSED:panel@SIDE,... --*/
::method layoutText unguarded
  expose panels
  out = ""
  do n over self~sides~makeArray(" ")
    s = self~side(n); names = ""
    do p over s~panels; names = names","p~name; end
    p = s~activePanel                     -- (the one shown, settled before it is written)
    out = out || n":"s~size":"s~folded":"s~active":"names~substr(2)";"
  end
  gone = ""
  do p over panels
    if \p~isOpen then gone = gone","p~name"@"p~side
  end
  return out"CLOSED:"gone~substr(2)
::method useLayout unguarded
  expose panels
  use strict arg text
  plan = .directory~new; gone = .directory~new; seen = .directory~new; order = .array~new
  do part over text~makeArray(";")
    parse var part n ":" size ":" folded ":" active ":" names
    n = n~strip~upper
    if n == "CLOSED" then do
      do one over size~makeArray(",")
        parse var one name "@" side
        p = self~panel(name)
        if p == .nil then iterate           -- a panel this version of the program no longer has
        if self~sides~wordPos(side) = 0 then return .false
        gone[name~upper] = side; order~append(p); seen[name~upper] = .true
      end
      iterate
    end
    if self~sides~wordPos(n) = 0 | n~words \= 1 then return .false
    if \size~datatype("W") | \folded~datatype("O") then return .false
    if size < 1 | size > 10000 then return .false
    plan[n] = .array~of(size, folded, active, .array~new)
    do name over names~makeArray(",")
      if name == "" then iterate
      p = self~panel(name)
      if p == .nil then iterate
      if seen~hasIndex(name~upper) then return .false
      seen[name~upper] = .true
      plan[n][4]~append(p); order~append(p)
    end
  end
  if plan~items \= 4 then return .false
  do n over self~sides~makeArray(" ")
    s = self~side(n)
    s~size = plan[n][1]; s~folded = plan[n][2]; s~active = plan[n][3]
    do p over plan[n][4]; p~side = n; p~isOpen = .true; end
  end
  do p over order
    if gone~hasIndex(p~name~upper) then do; p~isOpen = .false; p~side = gone[p~name~upper]; end
  end
  do p over panels                        -- a panel newer than the line keeps its place
    if \order~hasItem(p) then order~append(p)
  end
  panels~empty
  do p over order; panels~append(p); end
  self~changed
  return .true

/*-- a tab being dragged --*/
::method dragStart unguarded
  expose dragging target
  use strict arg panel
  dragging = panel; target = ""
  self~relayout                           -- the empty sides show their strips
::method dragTo unguarded                 -- the pointer, in the dialog's client pixels
  expose dragging target
  use strict arg x, y
  if dragging == .nil then return
  was = target
  target = self~sideAt(x, y)
  if target \== was then do n over .array~of(was, target)
    if n \== "" then self~side(n)~header~redraw
  end
::method dragEnd unguarded                -- let go: docked at the side under the pointer, or left where it was
  expose dragging target
  use strict arg drop = .true
  if dragging == .nil then return
  p = dragging; t = target
  dragging = .nil; target = ""
  if drop & t \== "" & t \== p~side then self~dock(p~name, t)
  else self~relayout
::method sideAt unguarded
  use strict arg x, y
  do n over self~sides~makeArray(" ")
    r = self~side(n)~rect
    if x >= r[1] & y >= r[2] & x < r[1] + r[3] & y < r[2] + r[4] then return n
  end
  return ""

/*-- the layout.  The names of OodSplitter, so that OodSplitterHost takes a site as it is --*/
::method splits unguarded
  expose sides
  return .array~of(sides["LEFT"], sides["RIGHT"], sides["TOP"], sides["BOTTOM"])
::method layoutClient unguarded
  use strict arg w, h
  parse value self~margins with ml mt mr mb .
  self~layoutIn(ml, mt, max(0, w - ml - mr), max(0, h - mt - mb))
::method relayout unguarded
  expose area
  if area == .nil then return
  self~layoutIn(area[1], area[2], area[3], area[4])
::method tell unguarded                   -- (from a bar let go)
  use strict arg split
  self~tellListener
::method depth private unguarded          -- how much of the room a side takes now
  expose dragging
  use strict arg s, room
  if s~panels~isEmpty then do
    if dragging == .nil then return 0
    return self~headSize + 4
  end
  if s~folded then return self~headSize
  return max(min(s~size + self~barSize, room), self~headSize)
::method layoutIn unguarded
  expose area centre panels sides
  use strict arg x, y, w, h
  area = .array~of(x, y, w, h)
  l = self~depth(sides["LEFT"], w - self~minCentre)
  r = self~depth(sides["RIGHT"], w - self~minCentre - l)
  t = self~depth(sides["TOP"], h - self~minCentre)
  b = self~depth(sides["BOTTOM"], h - self~minCentre - t)
  mid = max(0, w - l - r)
  self~laySide(sides["LEFT"], x, y, l, h)
  self~laySide(sides["RIGHT"], x + w - r, y, r, h)
  self~laySide(sides["TOP"], x + l, y, mid, t)
  self~laySide(sides["BOTTOM"], x + l, y + h - b, mid, b)
  centre~layout(x + l, y + t, mid, max(0, h - t - b), self~placer)
  do p over panels
    if \p~isOpen then p~show(.false)
  end
  if self~host \== .nil then self~host~surfacesMoved
::method laySide private unguarded
  use strict arg s, x, y, w, h
  s~rect = .array~of(x, y, w, h)
  off = .array~of(-40, -40, 1, 1)         -- (put away: a surface is never 0 wide)
  up = s~activePanel
  open = up \== .nil & \s~folded & w > 0 & h > 0
  if \open then do
    s~barRect = off
    if w > 0 & h > 0 then s~headRect = s~rect
    else s~headRect = off
  end
  else do
    k = self~barSize
    select case s~name
      when "LEFT" then do; s~barRect = .array~of(x + w - k, y, k, h); w = w - k; end
      when "RIGHT" then do; s~barRect = .array~of(x, y, k, h); x = x + k; w = w - k; end
      when "TOP" then do; s~barRect = .array~of(x, y + h - k, w, k); h = h - k; end
      otherwise s~barRect = .array~of(x, y, w, k); y = y + k; h = h - k
    end
    s~headRect = .array~of(x, y, w, min(h, self~headSize))
    up~pane~layout(x, y + self~headSize, w, max(0, h - self~headSize), self~placer)
  end
  do p over s~panels
    p~show(open & p == up)
  end
  if s~bar \== .nil then self~placer~place(s~bar, s~barRect[1], s~barRect[2], s~barRect[3], s~barRect[4])
  if s~header \== .nil then self~placer~place(s~header, s~headRect[1], s~headRect[2], s~headRect[3], s~headRect[4])

/* A side's bar.  OodSplitBar measures a move from the bar, which has moved on when a host tells of moves late (the page):
   the bar ran ahead of the pointer.  This one measures from where the pointer is on the screen. */
::class OodDockBar public subclass OodSplitBar
::method mouseDown unguarded
  expose from start
  use strict arg x, y, keys = ""
  r = self~link~surface~windowRect          -- (not the pointer: it can be past the press by the time the press is told)
  from = .array~of(r~left + x, r~top + y); start = self~split~barRect
  self~mouseDown:super(x, y, keys)
::method mouseMove unguarded
  expose from start
  use strict arg x, y, keys = "", down = .false
  if \self~dragging then do; self~mouseMove:super(x, y, keys, down); return; end
  now = self~pointer
  if self~split~direction == "V" then self~split~moveBarTo(start[1] + now~x - from[1])
  else self~split~moveBarTo(start[2] + now~y - from[2])
  self~splitter~relayout
::method pointer private unguarded
  return self~link~mouse~getCursorPos

/* A side's header: its tabs, a fold button, a close button.  Folded, or empty while a tab is dragged, a strip. */
::class OodDockHeader public subclass OodSurfaceControl
::attribute side get
::attribute spots get                     -- .array of .array(what, x, y, w, h), what: a panel's name, *FOLD or *CLOSE; set by paint
::method init unguarded
  expose side spots pressed startX startY dragging
  use strict arg side
  self~init:super
  spots = .array~new; pressed = ""; dragging = .false; startX = 0; startY = 0
  side~header = self
::method placeAt unguarded
  use strict arg x, y, w, h
  if self~link == .nil then return
  self~link~surface~moveTo(x, y)
  self~link~surface~resizeTo(w, h)
::method paint unguarded
  expose side spots
  use strict arg g, w, h
  spots = .array~new
  site = side~site; all = side~panels
  aimed = site~dragging \== .nil & site~target == side~name
  face = .OodGfx~rgb(225, 228, 234)
  if aimed then face = .OodGfx~rgb(150, 190, 245)
  g~fill(0, 0, w, h, face)
  ink = .OodGfx~rgb(30, 34, 42)
  if all~isEmpty then do                  -- a strip to drop on
    g~frame(0, 0, w, h, .OodGfx~rgb(70, 120, 200))
    return
  end
  if side~folded then do                  -- a strip: a chevron, then a letter for each panel
    k = site~headSize
    self~chevron(g, 0, 0, k, k, side~name, .true)
    spots~append(.array~of("*FOLD", 0, 0, k, k))
    at = k
    do p over all
      if side~direction == "V" then do
        g~textIn(p~title~left(1), 0, at, w, k, ink, "CENTRE", "BOLD")
        spots~append(.array~of(p~name, 0, at, w, k))
        at += k
      end
      else do
        tw = g~textSize(p~title)[1] + 16
        g~textIn(p~title, at + 8, 0, tw - 16, h, ink)
        spots~append(.array~of(p~name, at, 0, tw, h))
        at += tw
      end
    end
    return
  end
  up = side~activePanel
  right = w
  if up~closable then do
    right -= h
    self~cross(g, right, 0, h)
    spots~append(.array~of("*CLOSE", right, 0, h, h))
  end
  right -= h
  self~chevron(g, right, 0, h, h, side~name, .false)
  spots~append(.array~of("*FOLD", right, 0, h, h))
  at = 0
  each = max(1, right % all~items)
  do p over all
    tw = min(g~textSize(p~title)[1] + 20, each)
    if p == up then do
      g~fill(at, 0, tw, h, .OodGfx~rgb(250, 251, 253))
      mark = .OodGfx~rgb(130, 140, 155)
      if self~focused then mark = .OodGfx~rgb(40, 110, 220)
      g~fill(at, 0, tw, 2, mark)
    end
    g~textIn(p~title, at + 10, 0, tw - 14, h, ink)
    spots~append(.array~of(p~name, at, 0, tw, h))
    at += tw
  end
::method cross private unguarded
  use strict arg g, x, y, k
  c = .OodGfx~rgb(70, 76, 88); m = k % 3
  g~line(x + m, y + m, x + k - m, y + k - m, c)
  g~line(x + k - m - 1, y + m, x + m - 1, y + k - m, c)
::method chevron private unguarded        -- where the side goes: away to its edge, or (folded) back
  use strict arg g, x, y, w, h, side, back
  c = .OodGfx~rgb(70, 76, 88); cx = x + w % 2; cy = y + h % 2
  if back then side = "RIGHT LEFT BOTTOM TOP"~word("LEFT RIGHT TOP BOTTOM"~wordPos(side))
  select case side
    when "LEFT" then do; g~line(cx + 2, cy - 4, cx - 2, cy, c); g~line(cx - 2, cy, cx + 3, cy + 5, c); end
    when "RIGHT" then do; g~line(cx - 2, cy - 4, cx + 2, cy, c); g~line(cx + 2, cy, cx - 3, cy + 5, c); end
    when "TOP" then do; g~line(cx - 4, cy + 2, cx, cy - 2, c); g~line(cx, cy - 2, cx + 5, cy + 3, c); end
    otherwise g~line(cx - 4, cy - 2, cx, cy + 2, c); g~line(cx, cy + 2, cx + 5, cy - 3, c)
  end
::method spotAt unguarded
  expose spots
  use strict arg x, y
  do s over spots
    if x >= s[2] & y >= s[3] & x < s[2] + s[4] & y < s[3] + s[5] then return s[1]
  end
  return ""
::method mouseDown unguarded
  expose pressed startX startY dragging
  use strict arg x, y, keys = ""
  pressed = self~spotAt(x, y); startX = x; startY = y; dragging = .false
::method mouseMove unguarded
  expose side pressed startX startY dragging
  use strict arg x, y, keys = "", down = .false
  if pressed == "" | pressed~left(1) == "*" then return      -- (pressed here and not let go: a host may send a move without the button's state)
  site = side~site
  if \dragging then do
    if abs(x - startX) < 6 & abs(y - startY) < 6 then return
    dragging = .true
    if self~link \== .nil then do; self~link~capture; self~link~setCursor("SIZEALL"); end
    cx = side~headRect[1] + x; cy = side~headRect[2] + y
    site~dragStart(site~panel(pressed))
  end
  else do; cx = side~headRect[1] + x; cy = side~headRect[2] + y; end
  site~dragTo(cx, cy)
::method mouseUp unguarded
  expose side pressed dragging
  use strict arg x = 0, y = 0, keys = ""
  what = pressed; pressed = ""; site = side~site
  if dragging then do
    dragging = .false
    site~dragEnd
    return
  end
  if what == "" | what \== self~spotAt(x, y) then return
  select case what
    when "*FOLD" then self~turnFold
    when "*CLOSE" then site~close(side~active)
    otherwise site~activate(what)
  end
::method turnFold private unguarded
  expose side
  if side~folded then side~site~unfold(side~name)
  else side~site~fold(side~name)
::method takeEscape unguarded             -- Escape leaves a dragged panel where it was
  expose side pressed dragging
  if \dragging then return .false
  dragging = .false; pressed = ""
  if self~link \== .nil then self~link~release
  side~site~dragEnd(.false)
  return .true
::method key unguarded
  expose side
  use strict arg code, shift, control, alt
  up = side~activePanel
  if up == .nil then return .false
  site = side~site
  to = ""
  select case code
    when 37 then to = "LEFT"
    when 38 then to = "TOP"
    when 39 then to = "RIGHT"
    when 40 then to = "BOTTOM"
    when 46 then do; if up~closable then site~close(up~name); return .true; end
    when 32 then do; self~turnFold; return .true; end
    otherwise return .false
  end
  if control then do
    site~dock(up~name, to)
    h = site~side(to)~header
    if h~link \== .nil then h~link~focus     -- the keys go along with the panel
    return .true
  end
  if to == "LEFT" | to == "RIGHT" then do
    all = side~panels; at = all~index(up)
    if to == "LEFT" then at -= 1; else at += 1
    if at >= 1 & at <= all~items then site~activate(all[at]~name)
    return .true
  end
  return .false

/* The dialog's side: inherit OodSurfaceHost OodSplitterHost OodDockHost.  Of the 12 ids from baseId, 0 to 3 are
   the headers (left, right, top, bottom), 4 to 7 their bars, 8 to 11 the edits that take the headers' keys. */
::class OodDockHost public mixinclass Object
::method defineDock unguarded
  expose oodkBase
  use strict arg baseId
  oodkBase = baseId
  do i = 1 to 4
    n = .OodDockSite~sides~word(i)~lower
    self~defineSurface(baseId + i - 1, 0, 0, 2, 2, "dock" n, baseId + i + 7)
    self~defineSplitBar(baseId + i + 3, "dock bar" n)
  end
::method attachDock unguarded
  expose oodkBase
  use strict arg site
  if \var("OODKBASE") then raise syntax 93.900 array ("attachDock: defineDock comes first, in defineDialog")
  do s over site~splits
    i = site~sides~wordPos(s~name)
    self~attachSurface(oodkBase + i + 3, .OodDockBar~new(s, site))
    self~attachSurface(oodkBase + i - 1, .OodDockHeader~new(s), oodkBase + i + 7)
  end
  self~attachSplitter(site)
  return site
::method dockSurface unguarded            -- (tests) a header by its side
  expose oodkBase
  use strict arg side
  return self~surfaceControl(oodkBase + .OodDockSite~sides~wordPos(side~upper) - 1)
