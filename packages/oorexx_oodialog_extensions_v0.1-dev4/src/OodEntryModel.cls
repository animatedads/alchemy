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
/* OodEntryModel.cls -- how a number box and a date field read and write their text.  No dialog is needed.

   read(text)           the value, or .nil when the text is empty or not good
   problem(text, name)  "" or what is wrong, in words for the person
   show(value)          the text for a value
   settle(value)        a program's value, checked; an error when it is none
   turn(value, n)       the value n steps on, kept inside the limits

   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027.                                         */

::options digits 20

::class OodNumber public
::attribute places                        -- decimal places kept, 0 a whole number
::attribute min
::attribute max
::attribute step
::attribute decimal                       -- the decimal mark, "." or ","
::attribute group                         -- the mark between thousands, "" for none; always read, written when it is not ""
::attribute unit                          -- written after the number; may be typed or left out
::method init unguarded
  self~places = 0; self~min = .nil; self~max = .nil; self~step = 1
  self~decimal = "."; self~group = ""; self~unit = ""
::method parse private unguarded          -- .array(number or .nil, what is wrong without the name)
  use strict arg text
  t = text~strip
  if self~unit \== "" then if t~length > self~unit~length then
    if t~right(self~unit~length)~caselessEquals(self~unit) then t = t~left(t~length - self~unit~length)~strip
  sign = ""
  if t~left(1) == "-" | t~left(1) == "+" then do; sign = t~left(1); t = t~substr(2)~strip; end
  mark = self~decimal
  if mark == "." then other = ","; else other = "."
  if self~group \== "" & self~group \== mark then other = self~group
  parse var t whole (mark) part
  point = t~pos(mark) > 0
  if t == "" | (whole == "" & part == "") then return .array~of(.nil, "is not a number.")
  if part \== "" & \part~datatype("W") | part~verify("0123456789") > 0 then return .array~of(.nil, "is not a number.")
  if whole~pos(other) > 0 | whole~pos(" ") > 0 then do       -- marks between thousands: each group of three, or it is not read
    if whole~pos(other) > 0 & whole~pos(" ") > 0 then return .array~of(.nil, "is not a number.")
    if whole~pos(other) = 0 then other = " "
    bits = whole~makeArray(other)
    good = bits[1]~length >= 1 & bits[1]~length <= 3
    do i = 2 to bits~items; if bits[i]~length \= 3 then good = .false; end
    if \good then do
      if other \== " " & \point & bits~items = 2 then
        return .array~of(.nil, "cannot be read for certain: write" bits[1] || mark || bits[2] "if that is meant.")
      return .array~of(.nil, "is not a number.")
    end
    whole = whole~changeStr(other, "")
  end
  if whole~verify("0123456789") > 0 then return .array~of(.nil, "is not a number.")
  if whole~length + part~length > 18 then return .array~of(.nil, "is too long a number.")
  if part~strip("T", "0")~length > self~places then do
    if self~places = 0 then return .array~of(.nil, "has to be a whole number.")
    if self~places = 1 then return .array~of(.nil, "can have one decimal place.")
    return .array~of(.nil, "can have" self~places "decimal places.")
  end
  if whole == "" then whole = 0
  n = whole
  if part \== "" then n = n"."part
  n = self~plain(sign || n)
  if self~min \== .nil then if n < self~min then return .array~of(.nil, "has to be" self~show(self~min) "or more.")
  if self~max \== .nil then if n > self~max then return .array~of(.nil, "has to be" self~show(self~max) "or less.")
  return .array~of(n, "")
::method plain private unguarded          -- one way to write each number: 1234.50 and 1234.5 are the same value
  use strict arg n
  n = n + 0
  if n~pos(".") > 0 & n~pos("E") = 0 then n = n~strip("T", "0")~strip("T", ".")
  return n
::method read unguarded
  use strict arg text
  if text~strip == "" then return .nil
  return self~parse(text)[1]
::method problem unguarded
  use strict arg text, name = "This"
  if text~strip == "" then return ""
  why = self~parse(text)[2]
  if why == "" then return ""
  return name why
::method show unguarded
  use strict arg n
  t = (n + 0)~format( , self~places, 0)~strip
  sign = ""
  if t~left(1) == "-" then do; sign = "-"; t = t~substr(2); end
  parse var t whole "." part
  if self~group \== "" then do
    out = ""
    do while whole~length > 3
      out = self~group || whole~right(3) || out
      whole = whole~left(whole~length - 3)
    end
    whole = whole || out
  end
  t = sign || whole
  if part \== "" then t = t || self~decimal || part
  if self~unit \== "" then t = t self~unit
  return t
::method settle unguarded
  use strict arg n
  if \n~datatype("N") then raise syntax 93.904 array (1, n)
  return self~plain(n)
::method turn unguarded
  use strict arg n, steps
  if n == .nil then do
    n = 0
    if self~min \== .nil then if n < self~min then return self~min
    if self~max \== .nil then if n > self~max then return self~max
    return n
  end
  n += steps * self~step
  if self~min \== .nil then n = max(n, self~min)
  if self~max \== .nil then n = min(n, self~max)
  return self~plain(n)

/* What an instrument shows: a number, or more or less than it can measure, or a word such as N/A.
   Its value is the number 1.52, or ">200", or "<0.01", or the word as it stands in words. */
::class OodReading public subclass OodNumber
::attribute words                         -- the words allowed, an array; typed in any case, and without its dots, strokes and spaces
::attribute beyond                        -- the marks allowed before a number: "<>", ">", "<" or ""
::method init unguarded
  self~init:super
  self~words = .array~of("N/A"); self~beyond = "<>"
::method bare private unguarded
  use strict arg word
  return word~upper~changeStr("/", "")~changeStr(".", "")~space(0)
::method parse private unguarded
  use strict arg text
  t = text~strip
  do word over self~words
    if self~bare(t) == self~bare(word) then return .array~of(word, "")
  end
  mark = t~left(1)
  if mark \== "<" & mark \== ">" then do
    got = self~parse:super(t)
    if got[2] == "is not a number." & \self~words~isEmpty then got[2] = "is not a reading: a number, or" self~words~makeString("L", ", ") || "."
    return got
  end
  if self~beyond~pos(mark) = 0 then return .array~of(.nil, "has to be a number without" mark "before it.")
  got = self~parse:super(t~substr(2))
  if got[1] == .nil then return got
  return .array~of(mark || got[1], "")
::method mark unguarded                   -- of a value: ">", "<" or ""
  use strict arg v
  if v == .nil then return ""
  if v~left(1) == ">" | v~left(1) == "<" then return v~left(1)
  return ""
::method number unguarded                 -- of a value: the number in it, .nil for a word or nothing
  use strict arg v
  if v == .nil then return .nil
  n = v~strip("L", "<")~strip("L", ">")
  if n~datatype("N") then return n
  return .nil
::method meets unguarded                  -- is it at least low and at most high?  .true, .false, or .nil: the reading does not tell
  use strict arg v, low = .nil, high = .nil
  n = self~number(v); mark = self~mark(v)
  if n == .nil then return .nil
  known = .true
  if low \== .nil then select
    when mark == "" then if n < low then return .false
    when mark == ">" then if n < low then known = .false
    otherwise if n <= low then return .false; else known = .false
  end
  if high \== .nil then select
    when mark == "" then if n > high then return .false
    when mark == "<" then if n > high then known = .false
    otherwise if n >= high then return .false; else known = .false
  end
  if known then return .true
  return .nil
::method show unguarded
  use strict arg v
  n = self~number(v)
  if n == .nil then return v
  if self~mark(v) == "" then return self~show:super(n)
  short = self~copy                       -- >200 stays >200: zeros after it would say that more was measured
  parse var n . "." part
  short~places = part~length
  return self~mark(v) || short~show(n)
::method settle unguarded
  use strict arg v
  if self~words~hasItem(v) then return v
  n = self~number(v)
  if n == .nil then raise syntax 93.900 array (v "is not a reading")
  mark = self~mark(v)
  if v~string~strip~datatype("N") then return self~settle:super(v)
  if mark || v~substr(2) \== v~string | \v~substr(2)~datatype("N") | self~beyond~pos(mark) = 0 then raise syntax 93.900 array (v "is not a reading")
  return mark || self~settle:super(n)
::method turn unguarded                   -- a word, and more or less than, stay as they are
  use strict arg v, steps
  if v \== .nil then if \v~datatype("N") then return v
  return self~turn:super(v, steps)

/* A day: 2027-01-31, and the ways people write one. */
::class OodDay public
::constant MONTHS "JANUARY FEBRUARY MARCH APRIL MAY JUNE JULY AUGUST SEPTEMBER OCTOBER NOVEMBER DECEMBER"
::attribute min                           -- as 2027-01-31, or .nil
::attribute max
::attribute order                         -- DMY or MDY: how 1/2/2027 is read
::attribute style                         -- TEXT (31 Jan 2027, nobody can misread it), ISO, or NUMBERS in the order
::attribute today                         -- (tests) .nil: the clock's
::method init unguarded
  self~min = .nil; self~max = .nil; self~order = "DMY"; self~style = "TEXT"; self~today = .nil
::method now private unguarded            -- today, as a base date
  if self~today \== .nil then return date("B", self~today~changeStr("-", ""), "S")
  return date("B")
::method iso private unguarded
  use strict arg base
  return date("I", base, "B")
::method base private unguarded
  use strict arg iso
  return date("B", iso~changeStr("-", ""), "S")
::method parse private unguarded          -- .array(the day or .nil, what is wrong)
  use strict arg text
  odd = .array~of(.nil, "is not a date I can read. Write it as" self~show("2027-01-31") || ".")
  t = text~strip~upper
  day = .nil
  select
    when t == "TODAY" then day = self~iso(self~now)
    when t == "TOMORROW" then day = self~iso(self~now + 1)
    when t == "YESTERDAY" then day = self~iso(self~now - 1)
    when (t~left(1) == "+" | t~left(1) == "-") & t~substr(2)~strip~datatype("W") then do
      n = t~substr(2)~strip
      if n~verify("0123456789") > 0 | n~length > 5 then return odd
      day = self~iso(self~now + (t~left(1) || n))
    end
    otherwise nop
  end
  if day == .nil then do
    w = t~translate("   ", "/.,")~changeStr("-", " ")~space
    words = w~makeArray(" ")
    if words~items < 2 | words~items > 3 then return odd
    m = 0; at = 0
    do i = 1 to words~items                -- a month by its name
      if words[i]~datatype("M") then do
        if at > 0 then return odd
        at = i; m = self~month(words[i])
        if m = 0 then return odd
      end
      else do
        b = words[i]
        if b~length > 2 then if "ST ND RD TH"~wordPos(b~right(2)) > 0 then b = b~left(b~length - 2)     -- 31st
        if b == "" | b~verify("0123456789") > 0 | b~length > 4 then return odd
        words[i] = b
      end
    end
    y = ""
    select
      when at > 0 then do
        words~delete(at)
        if words[1]~length = 4 & words~items = 2 then do; y = words[1]; d = words[2]; end
        else do; d = words[1]; if words~items = 2 then y = words[2]; end
      end
      when words[1]~length = 4 then do
        if words~items < 3 then return odd
        y = words[1]; m = words[2]; d = words[3]
      end
      when self~order == "MDY" then do; m = words[1]; d = words[2]; if words~items = 3 then y = words[3]; end
      otherwise d = words[1]; m = words[2]; if words~items = 3 then y = words[3]
    end
    if d~length > 2 | m~length > 2 then return odd
    if y == "" then y = self~iso(self~now)~left(4)
    else if y~length = 2 then do           -- two digits: within 50 years of today
      this = self~iso(self~now)~left(4)
      y = this~left(2) || y
      if y > this + 50 then y -= 100
      else if y < this - 49 then y += 100
    end
    else if y~length \= 4 then return odd
    if y < 1000 then return odd
    if m < 1 | m > 12 then return .array~of(.nil, "has no month" m + 0 || ".")
    last = self~lastOf(y, m)
    if d < 1 | d > last then return .array~of(.nil, "is no day:" self~name(m) y "has" last "days.")
    day = y"-"m~right(2, 0)"-"d~right(2, 0)
  end
  if self~min \== .nil then if day << self~min then return .array~of(.nil, "has to be" self~show(self~min) "or later.")
  if self~max \== .nil then if day >> self~max then return .array~of(.nil, "has to be" self~show(self~max) "or earlier.")
  return .array~of(day, "")
::method month private unguarded          -- 1 to 12, or 0; three letters or more of its name
  use strict arg word
  if word~length < 3 then return 0
  if word == "SEPT" then return 9
  do i = 1 to 12
    if self~months~word(i)~abbrev(word, 3) then return i
  end
  return 0
::method name private unguarded
  use strict arg m
  w = self~months~word(m)
  return w~left(1) || w~substr(2)~lower
::method lastOf unguarded                 -- the days of a month
  use strict arg y, m
  if m = 2 then return 28 + (y // 4 = 0 & (y // 100 \= 0 | y // 400 = 0))
  return 31 - (m = 4 | m = 6 | m = 9 | m = 11)
::method read unguarded
  use strict arg text
  if text~strip == "" then return .nil
  return self~parse(text)[1]
::method problem unguarded
  use strict arg text, name = "This"
  if text~strip == "" then return ""
  why = self~parse(text)[2]
  if why == "" then return ""
  return name why
::method show unguarded
  use strict arg day
  parse var day y "-" m "-" d
  select case self~style
    when "ISO" then return day
    when "NUMBERS" then do
      if self~order == "MDY" then return m"/"d"/"y
      return d"/"m"/"y
    end
    otherwise return d + 0 self~name(m + 0)~left(3) y
  end
::method settle unguarded
  use strict arg day
  parse var day y "-" m "-" d
  good = day~length = 10 & y~datatype("W") & m~datatype("W") & d~datatype("W") & day~verify("0123456789-") = 0
  if good then good = y >= 1000 & m >= 1 & m <= 12
  if good then good = d >= 1 & d <= self~lastOf(y, m)
  if \good then raise syntax 93.900 array ("OodDay: a day is written 2027-01-31, not" day)
  return day
::method turn unguarded                   -- 1 and -1 a day, 10 and -10 a month
  use strict arg day, steps
  if day == .nil then day = self~iso(self~now)
  else if abs(steps) < 10 then day = self~iso(self~base(day) + steps)
  else do
    parse var day y "-" m "-" d
    n = y * 12 + m - 1 + steps % 10
    y = n % 12; m = n // 12 + 1
    day = y"-"m~right(2, 0)"-"min(d, self~lastOf(y, m))~right(2, 0)
  end
  if self~min \== .nil then if day << self~min then day = self~min
  if self~max \== .nil then if day >> self~max then day = self~max
  return day
