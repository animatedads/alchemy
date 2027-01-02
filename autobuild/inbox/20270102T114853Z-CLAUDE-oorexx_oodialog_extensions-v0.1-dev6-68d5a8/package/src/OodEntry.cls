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
/* OodEntry.cls -- number boxes and date fields that can be empty, in plain ooDialog.

   Both stand on an ordinary edit control, so a phone's keyboard, a screen reader, copy and paste work as they did.

     ::class MyDialog subclass UserDialog inherit OodEntryHost
     defineDialog:  self~createEdit(100, ...)                          -- the number
                    self~createStaticText(101, ...)                    -- what is wrong with it, beside or under it
                    self~createEdit(110, ...); self~createPushButton(111, ..., , "...")     -- the date, and its calendar
                    self~createStaticText(112, ...)
     initDialog:    price = self~attachNumber(100, .OodNumberBox~new("Price", 2, 0, 5000), 101)
                    price~unit = "GBP"; price~step = 0.5
                    due = self~attachDate(110, .OodDateField~new("Needed by"), 111, 112)

   value          .nil when the field is empty; else the number, or the day as 2027-01-31
   value = x      .nil empties it
   problem        "" or what is wrong, in words for the person; an empty field is wrong only when it is needed
   needed         .true: it has to be filled in
   listener~entryChanged(field)     after the person changed it to something good, or emptied it, and left it

   NOTHING IS GUESSED.  What cannot be read for certain is left as it was typed, with a message: "1,5" where the
   decimal mark is a point, 31/2/2027, three places where two are kept.  value is then .nil and problem is not "".
   A program that saves asks  self~entriesGood  first: it shows every message, puts the focus on the first wrong
   field and answers .false.

   A READING of an instrument is attached as a number is:  .OodReadingBox~new("Insulation", 2, 0)
   It also takes ">200" and "<0.01" (beyond = "<>") and the words in its words (.array~of("N/A")).  value is then the
   number, or ">200", or "N/A"; number is 200, mark is ">".  meets(low, high) answers .true, .false, or .nil when the
   reading does not tell: ">200" meets "at least 1", and whether it meets "at least 300" nobody knows.

   Keys.  Number: Up and Down a step, Page Up and Page Down ten.  Date: Up and Down a day, Page Up and Page Down a
   month (the 31st goes to the last day of a shorter month).  In an empty date, Up or Down gives today.
   Dates are read as 2027-01-31, 31/1/2027, 31.1.27, 31 Jan 2027, Jan 31 2027, 31/1 (this year), today, tomorrow,
   yesterday, +7 (days from today), -1.  order = "MDY" reads 1/31/2027.

   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027.                                         */

::requires "ooDialog.cls"
::requires "OodEntryModel.cls"

::class OodEntryHost public mixinclass Object
::method oodenTable private unguarded
  expose oodenTable
  if \var("OODENTABLE") then oodenTable = .table~new
  return oodenTable
::method attachNumber unguarded
  use strict arg id, box, noteId = 0
  return self~oodenAttach(id, box, noteId)
::method attachDate unguarded
  use strict arg id, field, buttonId = 0, noteId = 0
  self~oodenAttach(id, field, noteId)
  if buttonId > 0 then do
    self~oodenTable["B"buttonId] = field
    self~connectButtonEvent(buttonId, "CLICKED", "ooden_calendar")
  end
  return field
::method oodenAttach private unguarded
  use strict arg id, field, noteId
  field~dialog = self
  field~edit = self~newEdit(id)
  if noteId > 0 then field~note = self~newStatic(noteId)
  self~oodenTable["E"id] = field
  self~connectEditEvent(id, "LOSTFOCUS", "ooden_left")
  self~connectEditEvent(id, "CHANGE", "ooden_typed")
  field~edit~connectKeyPress("ooden_key", "33, 34, 38, 40")        -- Page Up, Page Down, Up, Down
  return field
::method entries unguarded                -- every field attached, by its id
  ids = .array~new
  do i over self~oodenTable~allIndexes
    if i~left(1) == "E" then ids~append(i~substr(2))
  end
  out = .array~new
  do i over ids~sortWith(.NumericComparator~new); out~append(self~oodenTable["E"i]); end
  return out
::method entriesGood unguarded            -- .true when all can be saved; else every message shown, the first wrong field gets the focus
  bad = .nil
  do f over self~entries
    f~showProblem
    if bad == .nil then if f~problem \== "" then bad = f
  end
  if bad == .nil then return .true
  bad~edit~assignFocus
  return .false
::method ooden_left unguarded
  use arg wParam
  f = self~oodenTable["E"wParam // 65536]
  if f \== .nil then f~left
  return 0
::method ooden_typed unguarded
  use arg wParam
  f = self~oodenTable["E"wParam // 65536]
  if f \== .nil then f~typed
  return 0
::method ooden_key unguarded
  use arg code, shift, control, alt, info, ctl
  if ctl == .nil then return 0
  f = self~oodenTable["E"ctl~id]
  if f == .nil then return 0
  select case code
    when 38 then f~turn(1)
    when 40 then f~turn(-1)
    when 33 then f~turn(10)
    when 34 then f~turn(-10)
    otherwise nop
  end
  return 0
::method ooden_calendar unguarded
  use arg wParam
  f = self~oodenTable["B"wParam // 65536]
  if f == .nil then return 0
  if f~edit~isEnabled then do
    ask = .OodDateDialog~new(f, self)
    if ask~execute("SHOWTOP") = 1 then f~take(ask~chosen)
  end
  f~edit~assignFocus
  return 0

/* What a number box and a date field share: the edit, the message, what the person did. */
::class OodEntryField public
::attribute title get
::attribute needed
::attribute listener
::attribute dialog
::attribute edit
::attribute note
::attribute model get                     -- an OodNumber or an OodDay: reads and writes the text
::method init unguarded
  expose title model last quiet
  use strict arg title, model
  self~needed = .false; self~listener = .nil; self~dialog = .nil; self~edit = .nil; self~note = .nil
  last = .nil; quiet = .false
::method text unguarded
  if self~edit == .nil then return ""
  return self~edit~getText~strip
::method value unguarded
  expose model
  return model~read(self~text)
::method "value=" unguarded               -- by the program: no listener is told
  expose model last
  use strict arg v
  if v \== .nil then do
    v = model~settle(v)
    last = v
    self~put(model~show(v))
  end
  else do; last = .nil; self~put(""); end
  self~say("")
::method problem unguarded
  expose title model
  t = self~text
  if t == "" then do
    if self~needed then return title "has to be filled in."
    return ""
  end
  return model~problem(t, title)
::method put private unguarded            -- the text, without hearing of it
  expose quiet
  use strict arg t
  if self~edit == .nil then return
  if self~edit~getText == t then return
  quiet = .true
  self~edit~setText(t)
  quiet = .false
::method say private unguarded
  use strict arg words
  if self~note == .nil then return
  if self~note~getText \== words then self~note~setText(words)
::method showProblem unguarded
  self~say(self~problem)
::method typed unguarded                  -- while it is being typed a message only goes away: half a date is no mistake
  expose quiet
  if quiet then return
  if self~note \== .nil then if self~note~getText \== "" then if self~problem == "" then self~say("")
::method left unguarded                   -- the focus went: what is good is written out properly
  expose model last
  p = self~problem
  t = self~text
  if p \== "" then do
    if t \== "" then self~say(p)           -- (an empty field that is needed: told when the person saves, not for passing by)
    return
  end
  self~say("")
  v = self~value
  if v \== .nil then self~put(model~show(v))
  self~settled(v)
::method settled private unguarded
  expose last
  use strict arg v
  if v == last then return
  last = v
  if self~listener \== .nil then if self~listener~hasMethod("ENTRYCHANGED") then self~listener~entryChanged(self)
::method take unguarded                   -- a value the person chose another way: the calendar, a key
  expose model
  use strict arg v
  if v == .nil then self~put("")
  else self~put(model~show(v))
  self~say(self~problem)
  if self~problem == "" then self~settled(v)
::method turn unguarded
  expose model
  use strict arg n
  if self~edit~isEnabled then do
    if self~text \== "" & self~value == .nil then return      -- (not over something that cannot be read)
    v = model~turn(self~value, n)
    if v \== .nil then do; self~take(v); self~edit~select; end
  end

::class OodNumberBox public subclass OodEntryField
::method init unguarded
  use strict arg title, places = 0, min = .nil, max = .nil
  m = .OodNumber~new
  m~places = places; m~min = min; m~max = max
  self~init:super(title, m)
::method unknown unguarded                -- unit, step, decimal, group, places, min, max: the model's
  use arg name, args
  forward to (self~model) message (name) arguments (args)

::class OodReadingBox public subclass OodEntryField          -- a number, or >200, <0.01, N/A
::method init unguarded
  use strict arg title, places = 0, min = .nil, max = .nil
  m = .OodReading~new
  m~places = places; m~min = min; m~max = max
  self~init:super(title, m)
::method number unguarded; return self~model~number(self~value)
::method mark unguarded;   return self~model~mark(self~value)
::method meets unguarded                  -- at least low, at most high: .true, .false, or .nil when the reading does not tell
  use strict arg low = .nil, high = .nil
  return self~model~meets(self~value, low, high)
::method unknown unguarded                -- words, beyond, unit, step, decimal, group, places, min, max: the model's
  use arg name, args
  forward to (self~model) message (name) arguments (args)

::class OodDateField public subclass OodEntryField
::method init unguarded
  use strict arg title, min = .nil, max = .nil
  m = .OodDay~new
  m~min = min; m~max = max
  self~init:super(title, m)
::method unknown unguarded                -- order, style, min, max: the model's
  use arg name, args
  forward to (self~model) message (name) arguments (args)

/* The calendar of a date field.  OK, Today, No date, Cancel; a double click is OK. */
::class OodDateDialog public subclass UserDialog
::attribute chosen get
::method init unguarded
  expose field chosen
  use strict arg field, owner
  self~init:super
  self~ownerDialog = owner
  self~noAutoDetection
  chosen = field~value
  self~create(30, 30, 160, 132, field~title, "CENTER")
::method defineDialog unguarded
  expose field
  self~createMonthCalendar(100, 6, 6, 148, 100)
  self~createPushButton(1, 6, 112, 34, 14, "DEFAULT", "OK")
  self~createPushButton(101, 44, 112, 34, 14, , "Today", "today")
  self~createPushButton(102, 82, 112, 34, 14, , "No date", "none")
  self~createPushButton(2, 120, 112, 34, 14, , "Cancel")
::method initDialog unguarded
  expose field chosen
  m = self~newMonthCalendar(100)
  if field~model~min \== .nil | field~model~max \== .nil then do
    lo = field~model~min; hi = field~model~max
    if lo == .nil then lo = "1753-01-01"
    if hi == .nil then hi = "9998-12-31"
    m~setRange(.array~of(.DateTime~fromIsoDate(lo"T00:00:00.000000"), .DateTime~fromIsoDate(hi"T00:00:00.000000")))
  end
  if chosen \== .nil then m~date = .DateTime~fromIsoDate(chosen"T00:00:00.000000")
::method ok unguarded
  expose chosen
  chosen = self~newMonthCalendar(100)~date~isoDate~left(10)
  return self~ok:super
::method today unguarded
  expose chosen
  chosen = .DateTime~today~isoDate~left(10)
  return self~ok:super
::method none unguarded
  expose chosen
  chosen = .nil
  return self~ok:super
