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
/* OodSections.cls -- a long form in sections that fold, in plain ooDialog: a click on a heading hides what is under it, and
   everything below moves up.  The headings are drawn on push buttons (OodSurface of the ooDialog Designer, unchanged).

     ::class MyDialog subclass UserDialog inherit OodSurfaceHost
     defineDialog:  the form as it is when all of it is open, each heading with
                    self~defineSurface(200, 4, 4, 240, 13, "address heading", 201)     -- 201: an edit it makes for its keys
     initDialog:    parts = .OodSections~new(self)
                    parts~add("address", "Address", 200, 201, .array~of(self~newEdit(101), self~newEdit(102)))
                    parts~add("notes", "Notes", 210, 211, .array~of(self~newEdit(110)))
                    parts~below = .array~of(self~newPushButton(1), self~newPushButton(2))
                    parts~folded = "notes"

   add(key, title, id, keysId, controls)   from the top down, while everything stands in its place; key is one word.
                       Name every control of the section, its labels too.  Answers the section: name (its key), title, note (a few words
                       at the right of the heading, such as "2 of 5 filled in"), isFolded
   below               the controls under the last section: they move with it
   fold(key)  unfold(key)  toggle(key)
   folded              the keys that are folded, one line of text to keep; folded = line puts it back
   single = .true      opening one folds the others
   shrink = .true      the window gets lower and higher with its content
   listener~sectionFolded(sections, section)     after each change, if it has the method

   The mouse: a click on the heading.  The keys, after that: Space or Enter folds and unfolds, Left folds, Right unfolds.
   The places are taken once, in add and in below=.  A program that moves these controls itself afterwards, or makes the
   dialog larger and places them anew, calls measure when all is open.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 January 2027.                                       */

::requires "OodSurface.cls"

::class OodSections public
::attribute listener
::attribute single
::attribute shrink
::attribute below get
::method init unguarded
  expose dialog all lost below places
  use strict arg dialog
  all = .array~new; lost = 0; below = .array~new; places = .array~new
  self~listener = .nil; self~single = .false; self~shrink = .false
::method add unguarded
  expose dialog all
  use strict arg key, title, id, keysId, controls
  if key~string~words \= 1 | key~string~strip \== key~string then raise syntax 93.900 array ("The key of a section is one word, not" "'"key"'")
  if self~section(key) \== .nil then raise syntax 93.900 array ("There is a section" key "already")
  if keysId \== 0 then catcher = dialog~newEdit(keysId); else catcher = .nil      -- the edit that takes the heading's keys
  s = .OodSection~new(self, key, title, controls, catcher)
  dialog~attachSurface(id, s, keysId)
  all~append(s)
  s~measure(dialog)
  return s
::method "below=" unguarded
  expose dialog below places
  use strict arg below
  places = .array~new
  do c over below; places~append(.OodSection~placeOf(dialog, c)); end
::method measure unguarded                -- everything stands where it belongs when all is open
  expose dialog all lost below
  lost = 0
  do s over all; s~measure(dialog); end
  self~below = below
::method sections unguarded
  expose all
  return all~copy
::method section unguarded
  expose all
  use strict arg key
  do s over all; if s~name == key then return s; end
  return .nil
::method folded unguarded
  expose all
  line = ""
  do s over all; if s~isFolded then line = line s~name; end
  return line~strip
::method "folded=" unguarded              -- keys of sections that are gone do nothing
  expose all
  use strict arg line
  do s over all; s~isFolded = line~wordPos(s~name) > 0; end
  self~layout
::method fold unguarded;   use strict arg key; return self~set(key, .true)
::method unfold unguarded; use strict arg key; return self~set(key, .false)
::method toggle unguarded
  use strict arg key
  s = self~section(key)
  if s == .nil then return .false
  return self~set(key, \s~isFolded)
::method set private unguarded
  expose all
  use strict arg key, fold
  s = self~section(key)
  if s == .nil then return .false
  if s~isFolded == fold then return .false
  s~isFolded = fold
  changed = .array~of(s)
  if \fold & self~single then do other over all
    if other \== s & \other~isFolded then do; other~isFolded = .true; changed~append(other); end
  end
  self~layout
  who = self~listener
  if who \== .nil then if who~hasMethod("sectionFolded") then do c over changed; who~sectionFolded(self, c); end
  return .true
::method layout private unguarded         -- first away with what goes, then everything to its place, then what comes
  expose dialog all lost below places
  do s over all; if s~isFolded then s~shown(.false); end
  up = 0
  do s over all
    s~placeAt(up)
    if s~isFolded then up += s~bodyHeight
  end
  do i = 1 to below~items; below[i]~moveTo(places[i][1], places[i][2] - up); end
  do s over all; if \s~isFolded then s~shown(.true); end
  if self~shrink & up \== lost then do
    r = dialog~windowRect
    dialog~resizeTo(r~right - r~left, r~bottom - r~top + lost - up)
  end
  lost = up

::class OodSection public subclass OodSurfaceControl
::attribute name get
::attribute title get
::attribute note get
::attribute controls get
::attribute isFolded
::attribute bodyHeight get
::method placeOf class unguarded          -- .array(x, y, height) in the dialog's own measure
  use strict arg dialog, c
  r = c~windowRect
  parse value dialog~screenToClient(r~left, r~top) with x y
  return .array~of(x, y, r~bottom - r~top)
::method init unguarded
  expose owner name title controls note here places bodyHeight up catcher caught
  use strict arg owner, name, title, controls, catcher
  self~init:super
  note = ""; self~isFolded = .false; bodyHeight = 0; here = .array~of(0, 0, 0); places = .array~new; up = 0; caught = .nil
::method "title=" unguarded
  expose title
  use strict arg title
  self~redraw
::method "note=" unguarded
  expose note
  use strict arg note
  self~redraw
::method measure unguarded
  expose controls here places bodyHeight up catcher caught
  use strict arg dialog
  here = self~class~placeOf(dialog, self~link~surface); places = .array~new; up = 0
  if catcher \== .nil then caught = self~class~placeOf(dialog, catcher)
  end = here[2] + here[3]; bodyHeight = 0
  do c over controls
    p = self~class~placeOf(dialog, c); places~append(p)
    bodyHeight = max(bodyHeight, p[2] + p[3] - end)
  end
::method shown unguarded
  expose controls
  use strict arg on
  do c over controls; if on then c~show; else c~hide; end
::method placeAt unguarded                -- so many pixels higher than when all is open
  expose controls here places up catcher caught
  use strict arg new
  if new \== up then do
    self~link~surface~moveTo(here[1], here[2] - new)
    if catcher \== .nil then catcher~moveTo(caught[1], caught[2] - new)
    do i = 1 to controls~items; controls[i]~moveTo(places[i][1], places[i][2] - new); end
    up = new
  end
  self~redraw                             -- its arrow
::method mouseDown unguarded
  expose owner name
  use strict arg x, y, keys
  owner~toggle(name)
::method doubleClick unguarded            -- two quick clicks fold and unfold
  use strict arg x, y, keys
  self~link~focus
  self~mouseDown(x, y, keys)
::method key unguarded
  expose owner name
  use strict arg code, shift, control, alt
  if shift | control | alt then return .false
  select
    when code == 32 | code == 13 then owner~toggle(name)
    when code == 37 then owner~fold(name)
    when code == 39 then owner~unfold(name)
    otherwise return .false
  end
  return .true
::method paint unguarded
  expose title note
  use strict arg g, w, h
  ink = .OodGfx~rgb(40, 44, 50); quiet = .OodGfx~rgb(96, 102, 110)
  g~fill(0, 0, w, h, .OodGfx~rgb(232, 235, 239))
  g~fill(0, h - 1, w, 1, .OodGfx~rgb(200, 205, 211))
  if self~focused then g~frame(1, 1, w - 2, h - 2, .OodGfx~rgb(0, 95, 184))
  m = h % 2
  if self~isFolded then do; g~line(9, m - 4, 13, m, ink, 2); g~line(13, m, 9, m + 4, ink, 2); end
  else do; g~line(7, m - 2, 11, m + 2, ink, 2); g~line(11, m + 2, 15, m - 2, ink, 2); end
  room = 0
  if note \== "" then do; room = g~textSize(note)[1] + 10; g~textIn(note, w - room, 0, room - 8, h, quiet); end
  g~textIn(title, 22, 0, w - 26 - room, h, ink)
