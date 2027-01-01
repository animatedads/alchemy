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
/* OodSign.cls -- a box to sign in, with the mouse, a pen or a finger, in plain ooDialog.

   It is drawn on a push button (OodSurface of the ooDialog Designer, used unchanged).

     ::class MyDialog subclass UserDialog inherit OodSurfaceHost
     defineDialog:  self~defineSurface(200, 8, 40, 200, 60, "signature")
     initDialog:    sign = .OodSignBox~new("Signature of the engineer")
                    self~attachSurface(200, sign, 0)
                    sign~needed = .true

   isEmpty        nothing is drawn
   problem        "" or what is wrong, in words for the person: needed and empty, or no more than a dot
   clear, undo    all of it; the last stroke
   readOnly       .true: shows a signature and takes none
   text           the strokes as one line of plain text, to keep; fromText(line) puts it back: .true, or .false and
                  nothing changed when the line is none of these
   svg            the signature as an SVG picture, without a background, for a page or a report
   listener~signChanged(box)     after each stroke, undo and clear

   What it is NOT: proof of who signed.  It is a picture of what was drawn.  Who was signed in, and when, is for the
   program to keep with it.  Someone who cannot draw needs another way: a program should offer a typed name as well.

   A box that is made larger or smaller later shows the same signature fitted to it, in its own proportions; the
   strokes are kept as they were drawn.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027.                                         */

::requires "OodSurface.cls"

::class OodSignBox public subclass OodSurfaceControl
::constant MOST 20000                     -- points in one signature: a pen that never rests must not fill the memory
::attribute title
::attribute hint                          -- shown while the box is empty
::attribute needed
::attribute readOnly
::attribute listener
::attribute penWidth
::attribute colour
::method init unguarded
  expose strokes stroke w h points
  use strict arg title = "Signature", hint = "Sign here"
  self~init:super
  self~title = title; self~hint = hint; self~needed = .false; self~readOnly = .false; self~listener = .nil
  self~penWidth = 2; self~colour = .OodGfx~rgb(20, 30, 90)
  strokes = .array~new; stroke = .nil; w = 0; h = 0; points = 0
::method isEmpty unguarded
  expose strokes
  return strokes~isEmpty
::method strokeCount unguarded
  expose strokes
  return strokes~items
::method problem unguarded
  expose strokes
  if strokes~isEmpty then do
    if self~needed then return self~title "has to be signed."
    return ""
  end
  e = self~edges                          -- a slip of the finger is no signature
  if max(e[3] - e[1], e[4] - e[2]) < 8 then return self~title "is only a dot. Please sign again."
  return ""
::method clear unguarded
  expose strokes stroke points w h
  if strokes~isEmpty then return
  strokes = .array~new; stroke = .nil; points = 0; w = 0; h = 0
  self~changed
::method undo unguarded
  expose strokes stroke points w h
  if strokes~isEmpty then return
  points = points - strokes~lastItem~items
  strokes~delete(strokes~last); stroke = .nil
  if strokes~isEmpty then do; w = 0; h = 0; end
  self~changed
::method changed private unguarded
  self~redraw
  if self~listener \== .nil then self~listener~signChanged(self)

/* ---- drawing it ---- */
::method mouseDown unguarded
  expose strokes stroke w h points
  use arg x, y, keys
  if self~readOnly | points >= self~MOST then return
  if strokes~isEmpty then do; z = self~link~size; w = z[1]; h = z[2]; end
  self~link~capture
  first = strokes~isEmpty
  stroke = .array~of(self~place(x, y)); strokes~append(stroke); points += 1
  if first then self~link~redrawNow       -- the hint goes at once: the lines that follow are drawn one by one
  self~piece(stroke[1], stroke[1])
::method mouseMove unguarded
  expose stroke points
  use arg x, y, keys, down
  if \down | stroke == .nil | points >= self~MOST then return
  p = self~place(x, y); old = stroke~lastItem
  if p[1] == old[1], p[2] == old[2] then return
  stroke~append(p); points += 1
  self~piece(old, p)                      -- only the new piece, so the line keeps up with the hand
::method mouseUp unguarded
  expose stroke
  use arg x, y, keys
  if stroke == .nil then return
  stroke = .nil
  self~link~release
  self~changed
::method place private unguarded          -- a place in the box as it is now, in the measure of the strokes kept
  use arg x, y
  f = self~fit
  return .array~of(self~cut((x - f[2]) / f[1], f[4]), self~cut((y - f[3]) / f[1], f[5]))
::method cut private
  use arg v, most
  return format(max(0, min(most, v)), , 0)~strip
::method fit private unguarded            -- .array(factor, left, top, width, height): the strokes' measure in the box as it is now
  expose w h
  z = self~link~size
  if w < 1 | h < 1 then return .array~of(1, 0, 0, z[1], z[2])
  f = min(z[1] / w, z[2] / h)
  return .array~of(f, (z[1] - w * f) / 2, (z[2] - h * f) / 2, w, h)
::method piece private unguarded          -- one piece of a line, drawn now
  use arg a, b
  s = self~link~surface
  dc = s~getDC
  if dc == 0 | dc == .nil then return
  self~draw(.OodGfx~new(s, dc, self~link~cache), a, b, self~fit)
  s~freeDC(dc)
::method draw private unguarded
  use arg g, a, b, f
  x1 = f[2] + a[1] * f[1]; y1 = f[3] + a[2] * f[1]; x2 = f[2] + b[1] * f[1]; y2 = f[3] + b[2] * f[1]
  if a[1] == b[1], a[2] == b[2] then g~fill(x1 - 1, y1 - 1, self~penWidth + 1, self~penWidth + 1, self~colour)     -- a dot, as on an i
  else g~line(x1, y1, x2, y2, self~colour, self~penWidth)
::method paint unguarded
  expose strokes
  use arg g, width, height
  grey = .OodGfx~rgb(150, 150, 150)
  g~box(0, 0, width, height, .OodGfx~rgb(255, 255, 255), .OodGfx~rgb(170, 170, 170))
  base = height - height % 4
  g~line(12, base, width - 12, base, .OodGfx~rgb(205, 205, 205))
  if strokes~isEmpty then do
    if self~hint \== "" then g~textIn(self~hint, 12, 0, width - 24, base, grey, "CENTRE")
    return
  end
  f = self~fit
  do s over strokes
    if s~items == 1 then self~draw(g, s[1], s[1], f)
    do i = 2 to s~items; self~draw(g, s[i - 1], s[i], f); end
  end
::method showsFocus unguarded
  return .false

/* ---- keeping it ---- */
::method edges private unguarded          -- .array(left, top, right, bottom) of what is drawn
  expose strokes
  p = strokes[1][1]
  l = p[1]; t = p[2]; r = l; b = t
  do s over strokes
    do p over s
      l = min(l, p[1]); t = min(t, p[2]); r = max(r, p[1]); b = max(b, p[2])
    end
  end
  return .array~of(l, t, r, b)
::method text unguarded
  expose strokes w h
  if strokes~isEmpty then return ""
  out = .mutableBuffer~new("SIGN1" w h)
  do s over strokes
    out~append(";")
    do i = 1 to s~items
      if i > 1 then out~append(" ")
      out~append(s[i][1]",")~append(s[i][2])
    end
  end
  return out~string
::method fromText unguarded               -- "" is an empty box
  expose strokes stroke w h points
  use strict arg line
  parse value line~string with head ";" rest
  new = .array~new; n = 0; w2 = 0; h2 = 0
  if line~string \== "" then do
    if head~words \= 3 | head~word(1) \== "SIGN1" | rest == "" then return .false
    w2 = head~word(2); h2 = head~word(3)
    if \w2~datatype("W") | \h2~datatype("W") then return .false
    if w2 < 1 | h2 < 1 then return .false
    do part over rest~makeArray(";")
      if part == "" then return .false
      s = .array~new
      do word over part~space~makeArray(" ")
        parse var word px "," py
        if \px~datatype("W") | \py~datatype("W") then return .false
        if px < 0 | px > w2 | py < 0 | py > h2 then return .false
        s~append(.array~of(px + 0, py + 0)); n += 1
        if n > self~MOST then return .false
      end
      new~append(s)
    end
  end
  strokes = new; stroke = .nil; w = w2; h = h2; points = n
  self~redraw
  return .true
::method svg unguarded
  expose strokes w h
  if strokes~isEmpty then return ""
  c = self~colour
  hex = d2x(c // 256, 2)d2x(c % 256 // 256, 2)d2x(c % 65536 // 256, 2)
  out = .mutableBuffer~new('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0' w h'" width="'w'" height="'h'" role="img">')
  out~append('<title>'self~title~changeStr("&", "&amp;")~changeStr("<", "&lt;")'</title>')
  out~append('<path fill="none" stroke="#'hex'" stroke-width="'self~penWidth'" stroke-linecap="round" stroke-linejoin="round" d="')
  do s over strokes
    out~append("M"s[1][1] s[1][2])
    if s~items == 1 then out~append("h0")                          -- with round ends: a dot
    do i = 2 to s~items; out~append("L"s[i][1] s[i][2]); end
  end
  return out~append('"/></svg>')~string
