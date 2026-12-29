/* As400Display3270.cls - a 3270 at a machine that speaks 5250: what IBM's controllers and its Telnet server did between the two.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * No program and no display file knows of it.  The 5250 data stream is read cell by cell and said again in 3270 orders; an attribute takes one
 * position on both.  From IBM i 7.2 "DDS for Display files", page 245: which attributes a 3270 has, CS becomes UL, BL is a colour on a 3279,
 * messages in row 24, in row 43 of a 3278 Model 4, Enter is Reset while a message stands there.  The keys are the default table of IBM's
 * "3270 keyboard mapping for Telnet servers". */
::requires "As400Core.cls"
::requires "DataStream3270.cls"

::class As400Display3270 public inherit As400Module
::attribute model get                      /* 2 to 5 */
::attribute coloured get                   /* a 3279 */
::attribute extended get                   /* -E: it knows extended attributes */
::attribute map                            /* PF1 to PF24 -> function */
::attribute wrong get                      /* a message stands there and waits for Reset */
::constant KEYMAP "HELP HLP3270 CLEAR PRINT DSPATR TEST PAGEUP PAGEDOWN NONE RESET SYSREQ BCKSPC F13 F14 F15 F16 F17 F18 F19 F20 F21 F22 F23 F24"
::method knows class                       /* is it one? */
  use strict arg type
  return type == "IBM-DYNAMIC" | type~left(7) == "IBM-327" & "789"~pos(type~substr(8, 1)~left(1)) > 0
::method init
  expose model coloured extended map prefix wrong fields rows last
  use strict arg type
  parse var type "IBM-" kind "-" model "-" e; if \model~datatype("W") then model = 2; if model < 2 | model > 5 then model = 2
  coloured = kind == "3279" | kind == "DYNAMIC"; extended = e~left(1) == "E" | kind == "DYNAMIC"; map = self~KEYMAP~makeArray(" "); prefix = 0; wrong = .false; fields = .directory~new; rows = 24; last = ""
/* the row where a message goes */
::method messageRow
  expose model
  if model = 4 then return 43; return 24
::method command private                   /* a Model 4 shows its 43 rows, the others 24 */
  expose model
  if model = 4 then return .Command3270~ERASE_WRITE_ALTERNATE; return .Command3270~ERASE_WRITE
/* ---- out: a whole screen ---- */
::method screen                            /* the 5250 data stream -> the 3270 one */
  expose fields wrong prefix last
  use strict arg stream
  self~read(stream); wrong = .false; prefix = 0; fields~empty; last = stream
  return self~command || "C3"x || self~cells(1, 1920) || self~insertCursor
::method insertCursor private
  expose cursor
  if cursor = 0 then return ""; return .Order3270~SBA || .Address3270~encode(cursor - 1) || .Order3270~IC
/* Only what our own workstation sends: CLEAR UNIT, WRITE TO DISPLAY, SBA, SF, IC, attributes and text.  Anything else is no screen of this platform */
::method read private
  expose text marks input cursor
  use strict arg s
  text = copies("40"x, 1920); marks = .array~new(1920); input = .directory~new; at = 1; cursor = 0; i = 1
  do while i <= s~length
    c = s~substr(i, 1)
    select
      when c == "04"x then do
        d = s~substr(i + 1, 1)
        if d == "40"x then do; text = copies("40"x, 1920); marks = .array~new(1920); input~empty; at = 1; cursor = 0; i += 2; end
        else if d == "11"x then i += 4
        else raise syntax 93.900 array("A 3270 has nothing for the 5250 command" d~c2x".")
      end
      when c == "11"x then do; at = (s~substr(i + 1, 1)~c2d - 1) * 80 + s~substr(i + 2, 1)~c2d; i += 3; end      /* column 0 of a line is the last place of the line before */
      when c == "13"x then do; cursor = (s~substr(i + 1, 1)~c2d - 1) * 80 + s~substr(i + 2, 1)~c2d; i += 3; end
      when c == "1D"x then do                                                   /* a field: format word, attribute, length */
        w = s~substr(i + 1, 2); a = s~substr(i + 3, 1); n = s~substr(i + 4, 2)~c2d; at = self~mark(at, a, w); input[at] = .array~of(n, w)
        ending = at + n; if ending <= 1920 then if marks[ending] == .nil then marks[ending] = .array~of("20"x, "")
        i += 6
      end
      when c >>= "20"x & c << "40"x then do; at = self~mark(at, c, ""); i += 1; end
      otherwise do
        e = s~verify(xrange("40"x, "FF"x), "N", i); if e = 0 then e = s~length + 1; t = s~substr(i, e - i); if t == "" then raise syntax 93.900 array("A 3270 has nothing for the 5250 order" c~c2x".")
        do k = 0 to t~length - 1; p = at + k; if p >= 1 & p <= 1920 then do; text = text~overlay(t~substr(k + 1, 1), p); if marks[p] \== .nil then marks~remove(p); end; end; at += t~length; i = e
      end
    end
  end
::method mark private                      /* an attribute at a place; -> the place behind it.  Before the first place of the screen stands its last */
  expose marks text
  use strict arg at, a, w
  p = at; if p < 1 then p = 1920; marks[p] = .array~of(a, w); text = text~overlay("40"x, p); return at + 1
/* the places from .. to as orders: each attribute, and what is not blank.  In input fields blanks at the end are nulls, else nobody can insert */
::method cells private
  expose text marks input fields
  use strict arg from, to
  out = ""; open = .false
  if marks[1920] \== .nil & from = 1 then out = .Order3270~SBA || .Address3270~encode(1919) || self~attribute(marks[1920])
  p = from; first = .true
  do while p <= to
    if marks[p] \== .nil & \(p = 1920 & from = 1) then do; out = out || .Order3270~SBA || .Address3270~encode(p - 1) || self~attribute(marks[p]); p += 1; first = .false; iterate; end
    if marks[p] \== .nil then do; p += 1; iterate; end
    e = p; do while e <= to; if marks[e] \== .nil then leave; e += 1; end
    t = text~substr(p, e - p); if input[p] \== .nil then fields[p] = input[p]; k = t~strip("T", "40"x)
    if k \== "" then do; j = k~verify("40"x); if input[p] \== .nil | j = 0 then j = 1; out = out || .Order3270~SBA || .Address3270~encode(p + j - 2) || k~substr(j); end
    p = e
  end
  return out
/* A 5250 attribute, 20 to 3F: 10 column separators, 08 blink, 04 underscore, 02 high intensity, 01 reverse; 07 shows nothing.  On a colour display
 * the same bytes are colours */
::method attribute private
  expose coloured extended
  use strict arg m
  n = m[1]~c2d - 32; w = m[2]; cs = n % 16 // 2; bl = n % 8 // 2; ul = n % 4 // 2; hi = n % 2 // 2; ri = n // 2; hidden = ul & hi & ri
  a = 32; if w \== "" then do; a = 0; f = w~left(1)~c2d; if f % 32 // 2 = 1 then a = 32; if wordPos(f // 8, "3 5 6 7") > 0 then a += 16; end
  if hidden then a += 12; else if hi | bl & \coloured then a += 8
  b = .Address3270~sixBitTable~substr(a + 1, 1); if \extended | hidden then return .Order3270~SF || b
  pairs = .array~of(.array~of(.Attribute3270~BASIC_FIELD, b))
  light = ""; if ri then light = "F2"x; else if ul | cs then light = "F4"x; else if bl & \coloured then light = "F1"x      /* a 3270 field has one of them */
  if light \== "" then pairs~append(.array~of(.Attribute3270~HIGHLIGHT, light))
  if coloured then do                                                           /* green white red - turquoise yellow pink blue */
    c = word("F4 F7 F2 F2 F5 F6 F3 F1", 1 + 4 * cs + 2 * bl + hi)~x2c; pairs~append(.array~of(.Attribute3270~FOREGROUND, c))
  end
  if pairs~items = 1 then return .Order3270~SF || b
  o = .Order3270~SFE || d2c(pairs~items); do x over pairs; o = o || x[1] || x[2]; end; return o
/* ---- a message: only its row is written, what was typed stays where it is ---- */
::method complain
  expose wrong prefix
  use strict arg ebcdic
  wrong = .true; prefix = 0; row = self~messageRow; a = (row - 1) * 80
  return .Command3270~WRITE || "C6"x || .Order3270~SBA || .Address3270~encode(a) || .Order3270~SF || "E8"x || ebcdic~left(78) || .Order3270~SF || "60"x      /* C6: alarm, unlock */
::method reset                             /* the row as it was */
  expose wrong prefix marks
  wrong = .false; prefix = 0; row = self~messageRow; a = (row - 1) * 80
  t = .Command3270~WRITE || "C2"x || .Order3270~SBA || .Address3270~encode(a) || .Order3270~RA || .Address3270~encode((a + 80) // (self~messageRow * 80)) || "00"x
  if row = 43 then return t || .Order3270~SBA || .Address3270~encode(a) || .Order3270~SF || "60"x
  return t || self~cells(1841, 1920)
::method unlock                            /* nothing but: go on */
  return .Command3270~WRITE || "C2"x
/* ---- in: what the terminal sends -> .Array(function, 5250 cursor, the changed fields as 11 row column text) ---- */
::method heard
  expose fields prefix map wrong
  use strict arg bytes
  aid = bytes~left(1); rest = bytes~substr(4); name = self~keyName(aid)
  if name == "PA1" | name == "PA2" then do; prefix = name~right(1); return .array~of("PREFIX", "", ""); end
  if name == "CLEAR" then do; prefix = 0; return .array~of("CLEAR", "", ""); end
  if name \== "ENTER" & name~left(2) \== "PF" then do; prefix = 0; return .array~of("NONE", "", ""); end
  what = name
  if name~left(2) == "PF" then do
    n = name~substr(3)
    select case prefix
      when 1 then do; if n > 12 then what = "NONE"; else what = "F"n; end
      when 2 then do; if n < 13 then n += 12; what = "F"n; end
      otherwise what = map[n]
    end
  end
  prefix = 0; t = ""
  do while rest \== ""
    if rest~left(1) \== .Order3270~SBA | rest~length < 3 then raise syntax 93.900 array("Its input has no field where one belongs.")
    a = .Address3270~decode(rest~substr(2, 2)) + 1; e = rest~pos(.Order3270~SBA, 4); if e = 0 then e = rest~length + 1
    v = rest~substr(4, e - 4)~changeStr("00"x, ""); rest = rest~substr(e); f = fields[a]; if f == .nil then raise syntax 93.900 array("Its input is for a field that is not there.")
    if v~length > f[1] then raise syntax 93.900 array("Its input is longer than the field.")
    if wordPos(f[2]~left(1)~c2d // 8, "3 5 6 7") > 0 then v = v~strip("B", "40"x)                      /* a number, wherever it stands: a 3270 has no Field Exit */
    t = t || "11"x || d2c((a - 1) % 80 + 1) || d2c((a - 1) // 80 + 1) || v
  end
  if wrong then do; if what == "ENTER" | what == "RESET" then what = "RESET"; else what = "PREFIX"; end      /* until Reset nothing else counts */
  return .array~of(what, "0101"x, t)
::method keyName private
  use strict arg aid
  i = wordPos(aid~c2x, "7D 6C 6E 6B 6D F1 F2 F3 F4 F5 F6 F7 F8 F9 7A 7B 7C C1 C2 C3 C4 C5 C6 C7 C8 C9 4A 4B 4C"); if i = 0 then return "NONE"
  if i <= 5 then return word("ENTER PA1 PA2 PA3 CLEAR", i); return "PF"i - 5
/* ---- PF2, 3270 Help: the keys as they are now ---- */
::method help                              /* .Array of lines */
  expose map
  out = .array~of("Display Keyboard Map", "", "  5250 function            3270 keys", "")
  names = .directory~new; do p over .array~of("HELP Help", "HLP3270 This display", "CLEAR Clear, the screen again", "PRINT Print the screen", "DSPATR Display attributes: not here", "TEST Test Request: not here", "PAGEUP Roll Down (page up)", "PAGEDOWN Roll Up (page down)", "RESET Error Reset, or Enter", "SYSREQ System Request", "BCKSPC Record Backspace: not here"); parse var p k t; names[k] = t; end
  i = 0; do m over map; i += 1; if m == "NONE" then iterate; if m~left(1) == "F" & m~substr(2) == i & i > 12 then iterate; t = names[m]; if t == .nil then t = m; out~append("  "t~left(34) "PF"i); end
  out~append("  F1 to F12"~left(36) "PA1, then PF1 to PF12"); out~append("  F13 to F24"~left(36) "PF13 to PF24, or PA2, then PF1 to PF12"); out~append("  Field Exit"~left(36) "Erase EOF, then Tab"); out~append(""); out~append("Press Enter to go back."); return out
::method plainScreen                       /* lines -> a screen without fields */
  expose fields
  use strict arg lines
  fields~empty; o = self~command || "C3"x || .Order3270~SBA || .Address3270~encode(0) || .Order3270~SF || "60"x; i = 0
  do l over lines; i += 1; if l \= "" & i <= 24 then o = o || .Order3270~SBA || .Address3270~encode((i - 1) * 80 + 1) || l; end; return o
