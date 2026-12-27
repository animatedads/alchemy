/* Graphics5292.cls -- the pictures of the IBM 5292 Model 2: 480 by 288 pels in
   eight colours under the 24 by 80 characters.

   Pen5292     writes graphic orders, in blocks of 11 to 256 bytes
   Display5292 reads them and has the picture
   Station5292 gives each write to the picture or to the text machine

   From IBM's 5250 Functions Reference, SA21-9247-6, pages 1-33 to 1-36 and 2-73
   to 2-108.  A graphic block stands where the characters of a WRITE TO DISPLAY
   stand; it is no structured field.  Data bytes are 01xxxxxx, six bits each.
   What that text leaves open is marked DECISION.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), screen-designer dev6.
   Terminal Machine adaptation: ChatGPT, transactional detached copy,
   strict terminator/pad checks and nearest RGB conversion. */

::class Pen5292 public
::constant WIDTH 480
::constant HEIGHT 288
::method init
  expose units
  units = .array~new                       -- .Array(order byte, .Array of pieces that stay together, variable?)
::method put private
  expose units
  use strict arg order, pieces, variable = .false
  units~append(.array~of(order, pieces, variable))
  return self
::method data private                      -- numbers 0 to 63 as data bytes
  out = ""
  do i = 1 to arg()
    n = arg(i)
    if \n~datatype("W") then raise syntax 93.900 array("A graphic data byte holds 0 to 63, not" n".")
    if n < 0 | n > 63 then raise syntax 93.900 array("A graphic data byte holds 0 to 63, not" n".")
    out = out || d2c(64 + n)
  end
  return out
::method range private
  use strict arg what, n, low, high
  ok = n~datatype("W"); if ok then ok = (n >= low & n <= high)
  if \ok then raise syntax 93.900 array(what "is" low "to" high", not" n".")
  return n + 0
::method points private                    -- x, y, x, y, ... or one array of them
  use strict arg a
  if a~items = 1 then if a[1]~isA(.array) then a = a[1]
  if a~items = 0 | a~items // 2 = 1 then raise syntax 93.900 array("Points are pairs of x and y.")
  out = .array~new
  do i = 1 to a~items by 2
    x = self~range("x", a[i], 0, self~WIDTH - 1); y = self~range("y", a[i + 1], 0, self~HEIGHT - 1)
    out~append(self~data(x % 64, x // 64, y % 64, y // 64))
  end
  return out
::method on;             return self~put("93"x, .array~new)
::method off;            return self~put("94"x, .array~new)
::method quiet;          return self~put("96"x, .array~new)                 -- no aid key for each block
::method color
  use strict arg n
  return self~put("B0"x, .array~of(self~data(self~range("A colour", n, 0, 7))))
::method style                             -- pels on, off, on, off: 0 to 15 each
  use strict arg a, b, c, d
  do n over .array~of(a, b, c, d); none = self~range("A length of a style", n, 0, 15); end
  return self~put("B1"x, .array~of(self~data(a, b, c, d)))
::method styleOffset                       -- begin with segment 1 to 4, this long
  use strict arg segment, length
  return self~put("B2"x, .array~of(self~data((self~range("A segment", segment, 1, 4) - 1) * 16 + self~range("A length", length, 0, 15))))
::method mix                               -- OR XOR REPLACE
  use strict arg how
  n = wordpos(how~upper, "OR XOR REPLACE")
  if n = 0 then raise syntax 93.900 array("Mix is OR, XOR or REPLACE.")
  return self~put("B3"x, .array~of(self~data(n)))
::method table                             -- colour index 1 to 7, red green blue 0 to 7
  use strict arg n, r, g, b
  n = self~range("A colour that can be changed", n, 1, 7)
  do v over .array~of(r, g, b); none = self~range("A strength", v, 0, 7); end
  return self~put("B4"x, .array~of(self~data(n, r * 8 + g, b * 8)), .true)
::method marker
  use strict arg n
  return self~put("B5"x, .array~of(self~data(self~range("A marker", n, 0, 8))))
::method weight
  use strict arg n
  return self~put("B6"x, .array~of(self~data(self~range("A line weight", n, 1, 2) - 1)))
::method fill                              -- line VERTICAL EDGE RIGHT LEFT; how BOTH BOUNDARY INSIDE STYLED; shift 0 to 63
  use strict arg how, line = "VERTICAL", shift = 0
  a = wordpos(line~upper, "VERTICAL EDGE RIGHT LEFT") - 1
  b = wordpos(how~upper, "BOTH BOUNDARY INSIDE STYLED") - 1
  if a < 0 | b < 0 then raise syntax 93.900 array("Fill is BOTH, BOUNDARY, INSIDE or STYLED, along VERTICAL, EDGE, RIGHT or LEFT.")
  return self~put("B7"x, .array~of(self~data(a * 4 + b, self~range("A shift", shift, 0, 63))))
::method background
  use strict arg n
  return self~put("A3"x, .array~of(self~data(self~range("A colour", n, 0, 7))))
::method lines;          return self~put("A0"x, self~points(arg(1, "A")), .true)
::method marks;          return self~put("A4"x, self~points(arg(1, "A")), .true)
::method polygon;        return self~put("A5"x, self~points(arg(1, "A")), .true)
::method shield;         return self~put("A6"x, self~points(arg(1, "A")), .true)
::method box
  use strict arg x, y, w, h
  return self~polygon(x, y, x + w - 1, y, x + w - 1, y + h - 1, x, y + h - 1)
::method scan                              -- pels of one line, a text of 0 and 1
  use strict arg x, y, bits
  if bits == "" | \bits~datatype("B") then raise syntax 93.900 array("The pels of a line are 0 and 1.")
  p = self~points(.array~of(x, y))
  bits = bits || copies("0", (6 - bits~length // 6) // 6)
  do i = 1 to bits~length by 6; p~append(d2c(64 + x2d(b2x("00" || bits~substr(i, 6))))); end
  return self~put("A1"x, p, .true)

::method blocks                            -- .Array of graphic blocks: FF on the first, 95 at the end
  expose units
  out = .array~new
  now = "FF"x
  do u over units
    n = 0
    do p over u[2]; n += p~length; end
    if \u[3] then do                                                    -- a fixed order is never split
      if now~length + 1 + n > 255 then do; out~append(self~full(now || "90"x)); now = ""; end
      now = now || u[1]
      do p over u[2]; now = now || p; end
      iterate
    end
    if now~length + 1 + u[2][1]~length > 255 then do; out~append(self~full(now || "90"x)); now = ""; end
    now = now || u[1]
    do p over u[2]
      if now~length + p~length > 255 then do; out~append(self~full(now || "91"x)); now = ""; end
      now = now || p
    end
    if now~length > 254 then do; out~append(self~full(now || "91"x)); now = ""; end
    now = now || "92"x
  end
  out~append(self~full(now || "95"x))
  return out
::method full private
  use strict arg b
  if b~length < 11 then b = b || copies("40"x, 11 - b~length)
  return b
::method streams                           -- each block as a WRITE TO DISPLAY, as IBM's example has it
  out = .array~new
  do b over self~blocks; out~append("0411"x || "0008"x || b); end
  return out

/* The terminal.  consume(block) answers a .Directory: OK, CODE ("" or G1 to G5,
   or BLOCK: the block is not one), AID (the key it sends, "" when suppressed). */
::class Display5292 public
::constant WIDTH 480
::constant HEIGHT 288
::constant MARKERS "31x5 7x3 31,17,17,17,31 4,4,31,4,4 17,10,4,10,17 4,14,31,14,4 4,10,17,10,4 21,14,4,14,21 21,14,31,14,21"
::attribute graphics get                   -- in graphics mode?
::attribute shown get                      -- is the picture switched on?
::attribute error get                      -- the last error code
::method init
  expose rows shown quiet
  rows = .array~new
  do y = 0 to self~HEIGHT - 1; rows[y + 1] = copies("00"x, self~WIDTH); end
  shown = .false; quiet = .false
  self~defaults
::method defaults private                  -- DECISION: the first defaults hold until an order changes them, over blocks too
  expose colour on offset mix marker weight fillLine fillHow shift table shields graphics order held error
  colour = 7; on = .array~of(15, 0, 15, 0); offset = .array~of(1, .nil); mix = 3; marker = 0; weight = 0
  fillLine = 0; fillHow = 0; shift = 0
  table = .array~of("700", "070", "007", "707", "770", "077", "777")
  shields = .array~new
  graphics = .false; order = ""; held = ""; error = ""
/* Terminal Machine adaptation: clone mutable state before a transactional block. */
::method detachedCopy
  clone = self~copy
  clone~detachCollections
  return clone
::method detachCollections private
  expose rows on offset table shields
  rows = rows~copy; on = on~copy; offset = offset~copy
  table = table~copy; shields = shields~copy
::method abortBlock
  expose graphics order held error
  use strict arg code
  graphics = .false; order = ""; held = ""; error = code
::method validFill private
  use strict arg block, p
  if p > block~length then return .true
  return block~length = 11 & block~substr(p) == copies("40"x, block~length-p+1)
::method consume
  expose graphics order held error quiet
  use strict arg block
  if block~left(2) == "FFFF"x then do
    if \self~validFill(block, 3) then return self~stop("G1")
    graphics = .false; order = ""; held = ""; quiet = .false
    return self~said("", "6F38"x)
  end
  first = block~left(1) == "FF"x
  if \first & \graphics then return self~said("BLOCK", "")               -- (the real one would show it as characters)
  if block~length < 11 | block~length > 256 then return self~said("BLOCK", "")
  if first then do; graphics = .true; order = ""; held = ""; end
  soft = ""; ended = .false
  p = 1 + first
  do while p <= block~length
    b = block~substr(p, 1); p += 1
    n = c2d(b)
    select
      when n < 64 then return self~stop("G1")
      when n < 128 then do
        if order == "" then return self~stop("G1")
        held = held || b
        want = self~fixed(order)
        if want > 0 & held~length = want then do
          code = self~obey(order, held); order = ""; held = ""
          if code \== "" then return self~stop(code)
        end
      end
      when n >= 192 then return self~stop("G2")                          -- the printer and IEEE orders are not here
      when order \== "" & b \== "92"x & b \== "91"x then return self~stop("G1")
      when b == "92"x then do
        if order == "" | held == "" then return self~stop("G1")
        code = self~obey(order, held); order = ""; held = ""
        if code == "G5" then soft = code
        else if code \== "" then return self~stop(code)
      end
      when b == "91"x then do
        if order == "" | self~fixed(order) > 0 then return self~stop("G1")
        if \self~validFill(block, p) then return self~stop("G1")
        ended = .true; leave
      end
      when b == "90"x then do
        if \self~validFill(block, p) then return self~stop("G1")
        ended = .true; leave
      end
      when b == "93"x then self~switch(.true)
      when b == "94"x then self~switch(.false)
      when b == "95"x then do
        if \self~validFill(block, p) then return self~stop("G1")
        graphics = .false; ended = .true; leave
      end
      when b == "96"x then quiet = .true
      when wordpos(b~c2x, "A0 A1 A3 A4 A5 A6 B0 B1 B2 B3 B4 B5 B6 B7") > 0 then do; order = b; held = ""; end
      otherwise return self~stop("G2")
    end
  end
  if \ended then return self~stop("G1")
  if soft \== "" then return self~said(soft, "6F39"x)
  return self~said("", "6F3C"x)
::method switch private
  expose shown
  use strict arg shown
::method stop private                      -- an error that ends the block and graphics mode
  expose graphics order held
  use strict arg code
  graphics = .false; order = ""; held = ""
  return self~said(code, "6F3A"x)
::method said private
  expose quiet error
  use strict arg code, aid
  error = code
  if quiet & aid \== "6F38"x then aid = ""
  d = .directory~new
  d["OK"] = (code == "" | code == "G5"); d["CODE"] = code; d["AID"] = aid
  return d
::method fixed private                     -- the data bytes of an order that has a fixed number
  use strict arg o
  select case o~c2x
    when "B1" then return 4
    when "B7" then return 2
    when "A3", "B0", "B2", "B3", "B5", "B6" then return 1
    otherwise return 0
  end
::method obey private                      -- "" or the error's code
  expose colour on offset mix marker weight fillLine fillHow shift table shields rows
  use strict arg o, d
  v = .array~new
  do i = 1 to d~length; v~append(c2d(d~substr(i, 1)) - 64); end
  select case o~c2x
    when "B0" then colour = v[1] // 8
    when "B1" then do; on = .array~of(v[1] // 16, v[2] // 16, v[3] // 16, v[4] // 16); offset = .array~of(1, .nil); end
    when "B2" then offset = .array~of(v[1] % 16 + 1, v[1] // 16)
    when "B3" then do; if v[1] // 4 = 0 then return "G3"; mix = v[1] // 4; end
    when "B4" then do
      if v~items // 3 > 0 then return "G3"
      do i = 1 to v~items by 3; if v[i] // 8 = 0 then return "G3"; table[v[i] // 8] = (v[i + 1] % 8) || (v[i + 1] // 8) || (v[i + 2] % 8); end
    end
    when "B5" then do; if v[1] > 8 then return "G3"; marker = v[1]; end
    when "B6" then weight = v[1] // 2
    when "B7" then do; fillLine = v[1] % 4 // 4; fillHow = v[1] // 4; shift = v[2]; end
    when "A3" then do                                                   -- 2-90: with the current style and function
      was = colour; colour = v[1] // 8
      m = self~styleAt(0, self~WIDTH)
      do y = 0 to self~HEIGHT - 1; self~paint(y, m); end
      colour = was
    end
    when "A1" then do
      if v~items < 5 then return "G1"
      bits = ""; do i = 5 to v~items; bits = bits || d2x(v[i], 2)~x2b~right(6); end
      self~paint(v[3] * 64 + v[4], copies("00"x, v[1] * 64 + v[2]) || bits~translate("0001"x, "01"))
    end
    otherwise do
      if v~items // 4 > 0 then return "G1"
      if o == "A0"x & v~items < 8 then return "G1"
      if (o == "A5"x | o == "A6"x) & v~items < 12 then return "G1"
      pts = .array~new
      do i = 1 to v~items by 4; pts~append(.array~of(v[i] * 64 + v[i + 1], v[i + 2] * 64 + v[i + 3])); end
      select case o~c2x
        when "A0" then self~draw(pts, .true, weight)
        when "A4" then return self~marks(pts)
        when "A5" then return self~fillPolygon(pts)
        otherwise do                                                    -- A6
          if self~edges(pts) > 128 then return "G4"
          shields~append(pts)
        end
      end
    end
  end
  return ""
/* pels set in one line, by a mask of 00 and 01 bytes, with colour and mix */
::method paint private
  expose rows colour mix
  use strict arg y, mask
  if y < 0 | y >= self~HEIGHT then return                                -- DECISION: what is outside is cut off
  mask = mask~left(self~WIDTH, "00"x)
  ink = mask~translate(d2c(colour), "01"x)
  select case mix
    when 1 then rows[y + 1] = rows[y + 1]~bitOr(ink)
    when 2 then rows[y + 1] = rows[y + 1]~bitXor(ink)
    otherwise rows[y + 1] = rows[y + 1]~bitAnd(mask~translate("FF00"x, "0001"x))~bitOr(ink)
  end
/* the style as one turn of 01 and 00 bytes, from the offset on */
::method turn private
  expose on offset
  all = ""; do i = 1 to 4; all = all || copies(d2c(i // 2), on[i]); end
  if all == "" then all = "00"x
  if offset[2] == .nil then return all
  head = copies(d2c(offset[1] // 2), offset[2])
  rest = ""; do i = offset[1] + 1 to 4; rest = rest || copies(d2c(i // 2), on[i]); end
  return head || rest || "|" || all              -- (first this, then the turns)
::method styleAt private                   -- a mask from pel n of the style on
  use strict arg n, long
  t = self~turn
  if t~pos("|") = 0 then do; k = n // t~length; if k < 0 then k += t~length; return copies(t, (k + long) % t~length + 1)~substr(k + 1, long); end
  parse var t head "|" all
  if n < 0 then do                                                       -- DECISION: before the start the turns without the offset
    k = (n // all~length + all~length) // all~length
    before = min(-n, long)
    left = copies(all, (k + before) % all~length + 1)~substr(k + 1, before)
    if before = long then return left
    return left || self~styleAt(0, long - before)
  end
  return (head || copies(all, (n + long) % all~length + 1))~substr(n + 1, long)
/* A line of pels.  DECISION: at a tie it steps, as the Terminal Machine does (ChatGPT); the style runs on over the corners, a corner is
   drawn once, and a double line has its second pel above, or to the right of a steep one. */
::method draw private
  use strict arg pts, styled, heavy
  pels = .array~new
  joins = .set~new
  previousAxis = ""; firstAxis = ""
  x = pts[1][1]; y = pts[1][2]
  pels~append(.array~of(x, y, 0))
  do i = 2 to pts~items
    tx = pts[i][1]; ty = pts[i][2]
    dx = abs(tx - x); dy = abs(ty - y); sx = sign(tx - x); sy = sign(ty - y); steep = dy > dx
    if dx = 0 & dy = 0 then iterate
    axis = "D"
    if dx = 0 then axis = "V"
    if dy = 0 then axis = "H"
    if firstAxis = "" then firstAxis = axis
    if previousAxis <> "" & previousAxis <> "D" & axis <> "D" & previousAxis <> axis then joins~put(pels~items)
    previousAxis = axis
    e = dx - dy
    do while x \= tx | y \= ty
      e2 = 2 * e
      if e2 >= -dy then do; e -= dy; x += sx; end
      if e2 <= dx then do; e += dx; y += sy; end
      pels~append(.array~of(x, y, steep))
    end
  end
  if pels~items > 1 then pels[1][3] = pels[2][3]
  if x = pts[1][1] & y = pts[1][2] & firstAxis <> "" & firstAxis <> "D" & previousAxis <> "D" & firstAxis <> previousAxis then do
    joins~put(1); joins~put(pels~items)
  end
  mask = copies("01"x, pels~items)
  if styled then mask = self~styleAt(0, pels~items)
  lines = .directory~new
  do i = 1 to pels~items
    if mask~substr(i, 1) == "00"x then iterate
    p = pels[i]
    self~keep(lines, p[2], p[1])
    if heavy then do
      if p[3] then self~keep(lines, p[2], p[1] + 1)
      else self~keep(lines, p[2] + 1, p[1])
      /* Orthogonal double-width join: union the 2x2 corner once, including XOR. */
      if joins~hasItem(i) then do
        self~keep(lines, p[2], p[1] + 1)
        self~keep(lines, p[2] + 1, p[1])
        self~keep(lines, p[2] + 1, p[1] + 1)
      end
    end
  end
  do y over lines~allIndexes; self~paint(y, lines[y]~string); end
::method keep private
  use strict arg lines, y, x
  if x < 0 | x >= self~WIDTH then return
  if lines[y] == .nil then lines[y] = .mutableBuffer~new(copies("00"x, self~WIDTH))
  lines[y][x + 1] = "01"x
::method marks private                     -- G5: a marker that does not fit; the others are drawn
  expose marker
  use strict arg pts
  code = ""
  shape = self~MARKERS~word(marker + 1)
  if shape~pos("x") > 0 then do; parse var shape v "x" n; shape = copies(v",", n)~strip("T", ","); end
  shape = shape~makeArray(",")
  half = shape~items % 2
  do p over pts
    if p[1] < half | p[2] < half | p[1] + half >= self~WIDTH | p[2] + half >= self~HEIGHT then do; code = "G5"; iterate; end
    do i = 1 to shape~items
      self~paint(p[2] + half + 1 - i, copies("00"x, p[1] - half) || shape[i]~d2x(2)~x2b~right(shape~items)~translate("0001"x, "01"))
    end
  end
  return code
::method edges private                     -- those that are not horizontal, the closing one too
  use strict arg pts
  n = 0
  do i = 1 to pts~items; if pts[i][2] \= pts[i // pts~items + 1][2] then n += 1; end
  return n
::method inside private                    -- the pels of a line that are in the polygon, as a mask
  use strict arg pts, y
  cuts = .array~new
  do i = 1 to pts~items
    a = pts[i]; b = pts[i // pts~items + 1]
    if a[2] = b[2] then iterate
    if a[2] > b[2] then do; t = a; a = b; b = t; end
    if y < a[2] | y >= b[2] then iterate
    cuts~append(a[1] + (y - a[2]) * (b[1] - a[1]) / (b[2] - a[2]))
  end
  cuts = cuts~sortWith(.Number5292~new)
  m = copies("00"x, self~WIDTH)
  do i = 1 to cuts~items - 1 by 2
    from = cuts[i]~ceiling; to = min(cuts[i + 1]~floor, self~WIDTH - 1)
    if to >= from then m = m~overlay(copies("01"x, to - from + 1), from + 1)
  end
  return m
::method fillPolygon private
  expose fillLine fillHow shift shields weight
  use strict arg pts
  n = self~edges(pts); do s over shields; n += self~edges(s); end
  if n > 128 then return "G4"
  if fillHow = 0 | fillHow = 2 then do
    low = pts[1][2]; high = low; do p over pts; low = min(low, p[2]); high = max(high, p[2]); end
    do y = low to min(high, self~HEIGHT - 1)
      m = self~inside(pts, y)
      s = copies("00"x, self~WIDTH); do a over shields; s = s~bitXor(self~inside(a, y)); end      -- a shield in a shield is none
      m = m~bitAnd(s~translate("0100"x, "0001"x))
      if m~pos("01"x) = 0 then iterate
      select case fillLine                                              -- DECISION: the reference line goes through x 0, y 0
        when 0 then k = shift
        when 1 then k = shift - m~pos("01"x) + 1                         -- DECISION: along the left edge
        when 2 then k = shift - y
        otherwise k = shift + y
      end
      self~paint(y, m~bitAnd(self~styleAt(k, self~WIDTH)))
    end
  end
  if fillHow \= 2 then do
    ring = pts~copy; ring~append(pts[1])
    self~draw(ring, fillHow = 3, weight)
  end
  shields~empty
  return ""

/* ---- the picture ---- */
::method pel
  expose rows
  use strict arg x, y
  return c2d(rows[y + 1]~substr(x + 1, 1))
::method row                               -- one line as digits 0 to 7, line 0 at the bottom
  expose rows
  use strict arg y
  return rows[y + 1]~translate("01234567", "0001020304050607"x)
::method rgb                               -- of a colour index, #rrggbb
  expose table
  use strict arg n
  if n = 0 then return "#000000"
  o = "#"; do i = 1 to 3; o = o || d2x((table[n]~substr(i, 1) * 255 + 3) % 7, 2); end
  return o
/* as SVG: runs of pels, and over them the characters (lines of text), 6 by 12 pels each */
::method svg
  expose shown
  use strict arg text = (.array~new), scale = 2, ink = "#33ff66"
  w = self~WIDTH; h = self~HEIGHT
  o = .mutableBuffer~new
  o~append('<svg xmlns="http://www.w3.org/2000/svg" width="' || w * scale || '" height="' || h * scale || '" viewBox="0 0 ' || w h || '" shape-rendering="crispEdges">')
  o~append('<rect width="' || w || '" height="' || h || '" fill="#000000"/>')
  if shown then do
    paths = .array~of("", "", "", "", "", "", "")
    do i = 1 to 7; paths[i] = .mutableBuffer~new; end
    do y = 0 to h - 1
      r = self~row(y); x = 1
      do while x <= w
        c = r~substr(x, 1); e = r~verify(c, "N", x); if e = 0 then e = w + 1
        if c \== "0" then paths[c]~append("M" || (x - 1) || " " || (h - 1 - y) || "h" || (e - x) || "v1h-" || (e - x) || "z")
        x = e
      end
    end
    do i = 1 to 7; if paths[i]~length > 0 then o~append('<path fill="' || self~rgb(i) || '" d="' || paths[i]~string || '"/>'); end
  end
  do i = 1 to text~items
    if text[i]~strip == "" then iterate
    o~append('<text x="0" y="' || (i * 12 - 3) || '" textLength="' || text[i]~length * 6 || '" lengthAdjust="spacingAndGlyphs" xml:space="preserve" font-family="DejaVu Sans Mono,Consolas,monospace" font-size="10" fill="' || ink || '">')
    o~append(text[i]~changeStr("&", "&amp;")~changeStr("<", "&lt;") || "</text>")
  end
  o~append("</svg>")
  return o~string

::class Number5292 private inherit Comparator
::method compare
  use strict arg a, b
  return sign(a - b)

/* One station: characters to the Terminal Machine's reader, graphic blocks to
   the picture.  IBM: a block is one or the other, never both. */
::class Station5292 public
::attribute picture get
::attribute aids get                       -- the keys sent back, in hex
::method init
  expose text picture aids
  use strict arg text                      -- a DataStream5250Machine
  picture = .Display5292~new; aids = .array~new
::method consume
  expose text picture aids
  use strict arg s
  if s~left(2) == "0411"x then if s~substr(5, 1) == "FF"x | picture~graphics then do
    r = picture~consume(s~substr(5))
    if r["AID"] \== "" then aids~append(r["AID"]~c2x)
    return r["CODE"]
  end
  r = text~consume(s)
  if r~ok then return ""
  return r~code
