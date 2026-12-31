/* DeskPage.cls -- Cornerman desktop: a page of blocks on one drawing surface: words wrapped to the width, code in its
 * own box, steps, cards with buttons, scrolling. The conversation, the lessons and the tools are all pages.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskTheme.cls"
::class DeskBlock public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::attribute kind          -- H1 H2 PARA SOFT POINT CODE YOU STEP CARD GAP LINKS HERO DIFF
::attribute text
::attribute tone          -- "" steel green amber plum red
::attribute actions       -- an array of .array(label, id, main?)
::attribute title
::attribute entry                         -- the conversation entry it shows, or 0
::attribute rows                          -- DIFF: .array(sign, text) as drawn
::attribute words                         -- DIFF: what is said under it
::attribute state                         -- DIFF, WAY, CARD: what became of it, at the right of its head
::attribute stateTone                     -- CARD: the colour of that word
::attribute depth                         -- WAY: how deep it stands in its tree
::attribute lead                          -- WAY: what stands before its text (a step), or ""
::attribute lines         -- laid out: an array of lines, each an array of .array(x, text, font)
::attribute height
::attribute laidFor       -- the width it was laid out for
::method init
  expose kind text tone actions title lines height laidFor
  use strict arg kind, text = "", tone = "", actions = (.array~new), title = ""
  laidFor = -1; height = 0; lines = .array~new
  self~entry = 0; self~rows = .array~new; self~words = ""; self~state = ""; self~stateTone = ""; self~depth = 1; self~lead = ""

/* one painter at a time: a run's thread and the window's thread both draw */
::class DeskPaintLock public
::method run guarded
  use strict arg control, g, w, h
  control~draw(g, w, h)

::class DeskView public subclass OodSurfaceControl
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::attribute app
::attribute hits                          -- .array(x, y, w, h, action) of the last paint
::attribute hot                           -- the action under the pointer
::method init
  expose hits hot
  self~init:super
  hits = .array~new; hot = ""
::method showsFocus unguarded
  return .false
::method attach unguarded
  use strict arg link
  self~attach:super(link)
  .DeskTheme~fonts(link~cache)
::method paint unguarded
  use strict arg g, w, h
  signal on syntax name broken
  self~app~lock~run(self, g, w, h)
  return
broken:                                   -- the surface would swallow it: the page would only stand still
  .DeskFault~announce("DeskPage~paint", rc, sigl, condition("O"), condition("D"))
  self~app~wentWrong(condition("O"), .false)
::method hit unguarded
  expose hits
  use strict arg x, y, w, h, action
  hits~append(.array~of(x, y, w, h, action))
::method at unguarded
  expose hits
  use strict arg x, y
  do i = hits~items to 1 by -1
    t = hits[i]
    if x >= t[1] & x < t[1] + t[3] & y >= t[2] & y < t[2] + t[4] then return t[5]
  end
  return ""
::method mouseMove unguarded
  expose hot
  use strict arg x, y, keys, down
  now = self~at(x, y)
  cursor = "ARROW"; if now \== "" then cursor = "HAND"
  self~link~setCursor(cursor)
  if now \== hot then do; hot = now; self~redraw; end
::method mouseUp unguarded
  use strict arg x, y, keys
  a = self~at(x, y)
  if a \== "" then self~app~act(a)
/* a button; answers its width */
::method button unguarded
  expose hot
  use strict arg g, x, y, label, action, main = .false, h = 30
  T = .DeskTheme
  z = g~textSize(label, "STRONG")
  w = z[1] + 28
  if main then do
    fill = T~c("steel"); ink = T~c("onsteel"); edge = .nil
    if hot == action then fill = T~c("ink")
  end
  else do
    fill = T~c("paper"); ink = T~c("ink"); edge = T~c("line")
    if hot == action then fill = T~c("steelpale")
  end
  T~box(g, x, y, w, h, 7, fill, edge)
  g~text(x + 14, y + (h - z[2]) / 2, label, ink, "STRONG")
  self~hit(x, y, w, h, action)
  return w

::class DeskPage public subclass DeskView
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::attribute blocks get
::attribute scroll
::attribute follow                        -- keep the end in view as it grows
::attribute total get
::attribute goTo                          -- a block to bring to the top at the next drawing, once; .nil: none
::attribute tall                          -- the height being drawn
::attribute boardAt                       -- where the board begins, and its scale
::attribute dragName                      -- the thing of a board that is being dragged, or ""
::attribute dragX
::attribute dragY
::attribute dragFromAt                    -- .array(pointer x, y, thing x, y), or .nil
::method init
  expose blocks scroll follow total high drag
  self~init:super
  self~goTo = .nil; self~dragName = ""; self~dragFromAt = .nil; self~boardAt = .array~of(0, 0, 1)
  blocks = .array~new; scroll = 0; follow = .false; total = 0; high = 0; drag = .false
::method "blocks=" unguarded
  expose blocks
  use strict arg b
  blocks = b; self~hot = ""
::method columnWidth unguarded
  use strict arg w
  return min(740, w - 72)
::method draw unguarded
  expose blocks scroll follow total high hits
  use strict arg g, w, h
  T = .DeskTheme
  hits = .array~new; self~hits = hits
  high = h; self~tall = h
  cw = self~columnWidth(w)
  left = max(36, (w - cw) % 2)
  now = blocks                             -- (a run may put a new array in its place meanwhile)
  sum = 24
  do b over now
    if self~goTo \== .nil then if self~goTo == b then do; scroll = sum - 12; follow = .false; end
    if b~laidFor \= cw then self~layOut(g, b, cw)
    sum = sum + b~height
  end
  total = sum + 24
  self~goTo = .nil
  if follow then scroll = max(0, total - h)
  scroll = min(max(0, scroll), max(0, total - h))
  g~fill(0, 0, w, h, T~c("ground"))
  y = 24 - scroll
  do b over now
    if y + b~height > 0 & y < h then self~drawBlock(g, b, left, y, cw)
    y = y + b~height
  end
  if total > h then do
    bar = max(36, h * h / total)
    at = (h - bar - 8) * scroll / max(1, total - h) + 4
    T~box(g, w - 11, at, 6, bar, 3, T~c("line"))
  end
::method wheel unguarded
  expose scroll follow total high
  use strict arg delta, keys
  scroll = min(max(0, scroll - delta * 0.6), max(0, total - high))
  follow = follow & scroll >= total - high - 4
  self~redraw
::method page unguarded                    -- for the keyboard: a screenful, or an end
  expose scroll total high follow
  use strict arg way
  select case way
    when "UP" then scroll = scroll - high * 0.85
    when "DOWN" then scroll = scroll + high * 0.85
    when "TOP" then scroll = 0
    otherwise scroll = total
  end
  scroll = min(max(0, scroll), max(0, total - high)); follow = .false
  self~redraw
::method mouseDown unguarded
  expose drag dragFrom scroll high total
  use strict arg x, y, keys
  w = self~link~size[1]
  drag = x >= w - 16 & total > high
  if drag then do; dragFrom = y; self~link~capture; return; end
  a = self~at(x, y); self~dragFromAt = .nil
  if a~startsWith("c pick ") then do                                   -- a machine on a board: held, and moved when the pointer moves
    t = self~app~cages~thing(a~subWord(3)); if t == .nil then return
    if \self~app~cages~mayMove | \datatype(t["x"], "N") | \datatype(t["y"], "N") then return
    self~dragFromAt = .array~of(x, y, t["x"], t["y"], a~subWord(3)); self~link~capture
  end
::method mouseMove unguarded
  expose drag dragFrom scroll high total follow
  use strict arg x, y, keys, down
  if drag & down then do
    scroll = min(max(0, scroll + (y - dragFrom) * total / max(1, high)), max(0, total - high))
    dragFrom = y; follow = .false
    self~redraw
    return
  end
  d = self~dragFromAt
  if d \== .nil & down then do
    if self~dragName \== "" | abs(x - d[1]) + abs(y - d[2]) > 5 then do
      k = self~boardAt[3]; self~dragX = min(3900, max(0, trunc(d[3] + (x - d[1]) / k))); self~dragY = min(3900, max(0, trunc(d[4] + (y - d[2]) / k)))
      self~dragName = d[5]; self~redraw
    end
    return
  end
  forward class (super)
::method mouseUp unguarded
  expose drag
  if drag then do; drag = .false; return; end
  moved = self~dragName; self~dragName = ""; self~dragFromAt = .nil
  if moved \== "" then do; self~app~act("c moved" moved self~dragX self~dragY); return; end
  forward class (super)
/* ---- laying out ---- */
::method layOut private unguarded
  use strict arg g, b, cw
  b~laidFor = cw
  select case b~kind
    when "H1" then do; b~lines = self~wrap(g, b~text, cw, "H1", .false); b~height = b~lines~items * 34 + 8; end
    when "H2" then do; b~lines = self~wrap(g, b~text, cw, "H2", .false); b~height = b~lines~items * 22 + 16; end
    when "PARA" then do; b~lines = self~wrap(g, b~text, cw, "BODY"); b~height = b~lines~items * 22 + 8; end
    when "SOFT" then do; b~lines = self~wrap(g, b~text, cw, "SMALL"); b~height = b~lines~items * 19 + 8; end
    when "POINT" then do; b~lines = self~wrap(g, b~text, cw - 20, "BODY"); b~height = b~lines~items * 22 + 4; end
    when "STEP" then do; b~lines = self~wrap(g, b~text, cw - 24, "SMALL", .false); b~height = b~lines~items * 19 + 5; end
    when "CODE" then do; b~lines = self~hard(g, b~text, cw - 28); b~height = b~lines~items * 18 + 32; end
    when "YOU" then do; b~lines = self~wrap(g, b~text, cw - 32, "BODY", .false); b~height = b~lines~items * 22 + 24 + 14; end
    when "CARD" then do
      b~lines = .array~new; if b~text \== "" then b~lines = self~wrap(g, b~text, cw - 36, "BODY")
      b~height = b~lines~items * 22 + 28 + 14
      if b~title \== "" then b~height = b~height + 24
      if b~actions~items > 0 then b~height = b~height + 4 + 38 * self~rowsOf(g, b, cw - 36)
      if b~text == "" then b~height = b~height - 6
    end
    when "DIFF" then do                       -- title: the file; text: the difference's rows; tone; actions; lines: words under it
      b~rows = self~diffRows(g, b~text, cw - 28)
      b~lines = .array~new
      if b~words \== "" then b~lines = self~wrap(g, b~words, cw - 32, "SMALL", .false)
      b~height = 42 + b~rows~items * 18 + 14 + 14
      if b~lines~items > 0 then b~height = b~height + b~lines~items * 19 + 8
      if b~actions~items > 0 then b~height = b~height + 42
    end
    when "WAY" then do                        -- rows: the lines of its reason, under it
      w = cw - self~wayX(b) - 96
      b~lines = self~wrap(g, b~text, w, "BODY", .false); b~rows = .array~new
      if b~words \== "" then b~rows = self~wrap(g, b~words, w, "SMALL", .false)
      b~height = b~lines~items * 22 + b~rows~items * 18 + 12
      if b~lead \== "" then b~height = b~height + 17; else b~height = b~height + 3
    end
    when "LINKS" then b~height = 32
    when "SCREEN" then b~height = self~screenRows(b)~items * 17 + 58
    when "BOARD" then do                      -- a drawn network (DeskCages): as high as it is, made smaller when it is wider than the page
      far = 300; low = 120
      do t over b~rows; if datatype(t["x"], "N") & datatype(t["y"], "N") then do; far = max(far, t["x"] + 130); low = max(low, t["y"] + 60); end; end
      b~depth = min(1, (cw - 20) / far); b~height = trunc(low * b~depth) + 34
    end
    when "HERO" then b~height = 74
    otherwise b~height = 14
  end
::method screenRows private unguarded
  use strict arg b
  if b~words["rows"]~isA(.array) then return b~words["rows"]
  return .array~new
/* a network as Cornerman gave it. Only the place of a thing that is being dragged is the page's own. */
::method drawBoard private unguarded
  use strict arg g, b, x, y, cw
  T = .DeskTheme; c = b~words; k = b~depth; self~boardAt = .array~of(x + 10, y + 10, k)
  T~box(g, x, y, cw, b~height - 14, 9, T~c("paper"), T~c("line")); at = .stringTable~new
  do s over b~rows
    n = s["name"]~string; sx = s["x"]; sy = s["y"]; if \datatype(sx, "N") | \datatype(sy, "N") then do; sx = 0; sy = 0; end
    if self~dragName == n then do; sx = self~dragX; sy = self~dragY; end
    at[n] = .array~of(trunc(x + 10 + sx * k), trunc(y + 10 + sy * k))
  end
  bw = trunc(118 * max(k, 0.72)); bh = 46
  if c~net["cables"]~isA(.array) then do l over c~net["cables"]
    if \l~isA(.directory) then iterate
    p = at[l["from"]~string]; q = at[l["to"]~string]; if p == .nil | q == .nil then iterate
    name = l["cable"]~string; st = c~cableState(name); ink = T~c("soft"); if c~pick == "cable" name then ink = T~c("steel"); if st \== "" then ink = T~c("red")
    x1 = p[1] + bw % 2; y1 = p[2] + bh % 2; x2 = q[1] + bw % 2; y2 = q[2] + bh % 2; mx = (x1 + x2) % 2; my = (y1 + y2) % 2
    if st == "" then g~line(x1, y1, x2, y2, ink)
    else do; g~line(x1, y1, trunc(x1 + (x2 - x1) * 0.42), trunc(y1 + (y2 - y1) * 0.42), ink); g~line(trunc(x1 + (x2 - x1) * 0.58), trunc(y1 + (y2 - y1) * 0.58), x2, y2, ink); end
    if c~pick == "cable" name then g~line(x1, y1 + 1, x2, y2 + 1, ink)
    fill = T~c("paper"); if self~hot == "c cable" name | c~pick == "cable" name then fill = T~c("steel")
    if st == "" then g~ellipse(mx - 5, my - 5, 10, 10, ink, fill)
    else g~textIn("x", mx - 10, my - 11, 20, 20, ink, "CENTER", "STRONG")
    self~hit(mx - 12, my - 12, 24, 24, "c cable" name)
  end
  do s over b~rows
    n = s["name"]~string; p = at[n]; off = c~isOff(n); act = "c pick" n; edge = T~c("line"); fill = T~c("paper"); ink = T~c("ink")
    if s["kind"]~string == "switch" then do; fill = T~c("rail"); ink = T~c("railink"); end
    if off then do; fill = T~c("sunk"); ink = T~c("soft"); end
    if self~hot == act then edge = T~c("steel")
    if c~pick == "thing" n then T~box(g, p[1] - 3, p[2] - 3, bw + 6, bh + 6, 9, T~c("steel"))
    T~box(g, p[1], p[2], bw, bh, 7, fill, edge)
    g~textIn(g~fitText(n, bw - 14, "SMALLB"), p[1] + 8, p[2] + 4, bw - 14, 20, ink, "LEFT", "SMALLB")
    w = s["address"]~string; if s["address"] == .nil | w == "" then w = s["title"]~string; if off then w = "off"
    soft = T~c("soft"); if s["kind"]~string == "switch" & \off then soft = T~c("railsoft")
    g~textIn(g~fitText(w, bw - 14, "SMALL"), p[1] + 8, p[2] + 22, bw - 14, 20, soft, "LEFT", "SMALL")
    self~hit(p[1], p[2], bw, bh, act)
  end
::method wayX private unguarded            -- where its text begins: a step in for each depth, then its number
  use strict arg b
  return (b~depth - 1) * 24 + 48
::method rowsOf private unguarded          -- how many rows a card's buttons need
  use strict arg g, b, w
  n = 1; x = 0
  do a over b~actions
    z = g~textSize(a[1], "STRONG")[1] + 28
    if x > 0 & x + z > w then do; n = n + 1; x = 0; end
    x = x + z + 10
  end
  return n
/* words into lines of runs: **bold** and `code` are drawn so (marks .false: the text as it is) */
::method wrap unguarded
  use strict arg g, text, w, font, marks = .true
  out = .array~new
  bold = "STRONG"; if font == "SMALL" then bold = "SMALLB"
  do para over text~changeStr("09"x, "    ")~makeArray("0a"x)
    line = .array~new; x = 0; f = font; gap = 0
    do word over para~strip("T")~makeArray(" ")
      if word == "" then do; if line~items = 0 then x = x + 4; iterate; end
      do forever                          -- a word may change its look inside: `code`.
        if marks & word \== "" then parse value self~cut(word) with n mark
        else do; n = word~length; mark = ""; end
        piece = word~left(n)
        if piece \== "" then do
          z = g~textSize(piece, f)[1]
          if x + gap + z > w & line~items > 0 then do; out~append(line); line = .array~new; x = 0; gap = 0; end
          do while z > w                  -- one word wider than the page: broken where it must be
            k = piece~length
            do while k > 1 & g~textSize(piece~left(k), f)[1] > w - x; k = max(1, trunc(k * 0.85)); end
            do while k < piece~length & piece~substr(k + 1, 1) >>= "80"x & piece~substr(k + 1, 1) << "c0"x; k = k + 1; end
            out~append(line~~append(.array~of(x, piece~left(k), f)))
            line = .array~new; x = 0; gap = 0
            piece = piece~substr(k + 1)
            z = g~textSize(piece, f)[1]
          end
          line~append(.array~of(x + gap, piece, f))
          x = x + gap + z; gap = 0
        end
        if mark == "" then leave
        if mark == "`" then do; if f == "MONO" then f = font; else f = "MONO"; end
        else do; if f == bold then f = font; else f = bold; end
        word = word~substr(n + mark~length + 1)
        if word == "" then leave
      end
      gap = 4
      if f == "MONO" | (marks & word == "" & piece \== "" & line~items > 0) then gap = 7
    end
    out~append(self~joined(g, line))
  end
  if out~items = 0 then out~append(.array~new)
  return out
::method cut private unguarded             -- how far to the next mark, and which
  use strict arg word
  a = word~pos("`"); b = word~pos("**")
  if a = 0 & b = 0 then return word~length ""
  if b = 0 | (a > 0 & a < b) then return (a - 1) "`"
  return (b - 1) "**"
::method joined private unguarded          -- runs of one look drawn as one text, so its spaces are the font's own
  use strict arg g, line
  out = .array~new
  do r over line
    if out~items > 0 then do
      p = out~lastItem
      if p[3] == r[3] & r[1] - p[4] >= 3 & r[1] - p[4] <= 7 then do
        p[2] = p[2] r[2]; p[4] = r[1] + g~textSize(r[2], r[3])[1]
        iterate
      end
    end
    out~append(.array~of(r[1], r[2], r[3], r[1] + g~textSize(r[2], r[3])[1]))
  end
  return out
::method hard private unguarded            -- code: its own lines, cut only where they are too wide
  use strict arg g, text, w
  out = .array~new
  n = max(10, w % max(1, g~textSize("0", "MONO")[1]))
  do l over text~changeStr("09"x, "    ")~makeArray("0a"x)
    do until l == ""
      k = n
      do while k < l~length & l~substr(k + 1, 1) >>= "80"x & l~substr(k + 1, 1) << "c0"x; k = k + 1; end
      out~append(.array~of(.array~of(0, l~left(min(k, l~length)), "MONO")))
      l = l~substr(k + 1)
    end
  end
  return out
::method diffRows private unguarded        -- long lines cut to the width, so a row is one line high
  use strict arg g, rows, w
  n = max(10, (w - 18) % max(1, g~textSize("0", "MONO")[1]))
  out = .array~new
  do r over rows
    t = r[2]~changeStr("09"x, "    ")
    first = .true
    do until t == ""
      k = min(n, t~length)
      do while k < t~length & t~substr(k + 1, 1) >>= "80"x & t~substr(k + 1, 1) << "c0"x; k = k + 1; end
      out~append(.array~of(r[1], t~left(k), first))
      t = t~substr(k + 1); first = .false
    end
  end
  return out
/* ---- drawing ---- */
::method drawLines private unguarded
  use strict arg g, b, x, y, step, colour
  do line over b~lines
    do r over line
      dy = 0; if r[3] == "MONO" then dy = 1
      if r[3] == "MONO" & b~kind \== "CODE" & r[2]~strip \== "" then do
        z = g~textSize(r[2], "MONO")
        .DeskTheme~box(g, x + r[1] - 3, y - 1, z[1] + 6, 19, 4, .DeskTheme~c("sunk"))
      end
      g~text(x + r[1], y + dy, r[2], colour, r[3])
    end
    y = y + step
  end
  return y
::method drawBlock private unguarded
  use strict arg g, b, x, y, cw
  T = .DeskTheme
  select case b~kind
    when "H1" then self~drawLines(g, b, x, y, 34, T~c("ink"))
    when "H2" then self~drawLines(g, b, x, y + 8, 22, T~c("ink"))
    when "PARA" then self~drawLines(g, b, x, y, 22, T~c("ink"))
    when "SOFT" then self~drawLines(g, b, x, y, 19, self~ink(b~tone, "soft"))
    when "POINT" then do
      g~ellipse(x + 5, y + 7, 5, 5, T~c("soft"), T~c("soft"))
      self~drawLines(g, b, x + 20, y, 22, T~c("ink"))
    end
    when "STEP" then do
      g~line(x + 7, y, x + 7, y + b~height, T~c("line"))
      g~ellipse(x + 4, y + 6, 6, 6, T~c("soft"), T~c("soft"))
      self~drawLines(g, b, x + 24, y, 19, T~c("soft"))
    end
    when "CODE" then do
      T~box(g, x, y, cw, b~height - 12, 7, T~c("paper"), T~c("line"))
      self~drawLines(g, b, x + 14, y + 10, 18, T~c("ink"))
    end
    when "YOU" then do
      T~box(g, x, y, cw, b~height - 14, 9, T~c("steelpale"))
      self~drawLines(g, b, x + 16, y + 12, 22, T~c("ink"))
    end
    when "CARD" then do
      pale = "paper"; if b~tone \== "" then pale = b~tone || "pale"
      if b~tone == "" | b~tone == "steel" then T~box(g, x, y, cw, b~height - 14, 9, T~c(pale), T~c("line"))
      else T~box(g, x, y, cw, b~height - 14, 9, T~c(pale))
      yy = y + 14
      sw = 0; if b~state \== "" then do; sw = g~textSize(b~state, "SMALLB")[1] + 16; g~textIn(b~state, x + cw - 18 - sw, yy, sw, 20, self~ink(b~stateTone, "soft"), "RIGHT", "SMALLB"); end
      if b~title \== "" then do; t0 = b~title; if sw > 0 then t0 = g~fitText(t0, cw - 36 - sw, "STRONG"); g~text(x + 18, yy, t0, self~ink(b~tone, "ink"), "STRONG"); yy = yy + 24; end
      yy = self~drawLines(g, b, x + 18, yy, 22, T~c("ink"))
      up = 8; if b~text == "" then up = 2
      self~drawActions(g, b, x + 18, yy + up, cw - 36)
    end
    when "DIFF" then do
      T~box(g, x, y, cw, b~height - 14, 9, T~c("paper"), T~c("line"))
      sw = 0
      if b~state \== "" then do
        sw = g~textSize(b~state, "SMALLB")[1] + 16
        g~textIn(b~state, x + cw - 16 - sw, y + 6, sw, 30, self~ink(b~tone, "soft"), "RIGHT", "SMALLB")
      end
      g~textIn(b~title, x + 16, y + 6, cw - 40 - sw, 30, T~c("ink"), "LEFT", "STRONG")
      g~fill(x + 1, y + 37, cw - 2, 1, T~c("line"))
      yy = y + 42
      do r over b~rows
        if yy > -20 & yy < self~tall then do
          ink = T~c("ink")
          select case r[1]
            when "+" then do; g~fill(x + 1, yy, cw - 2, 18, T~c("greenpale")); ink = T~c("green"); end
            when "-" then do; g~fill(x + 1, yy, cw - 2, 18, T~c("redpale")); ink = T~c("red"); end
            when "@" then g~fill(x + 14, yy + 9, cw - 28, 1, T~c("line"))
            otherwise nop
          end
          if r[1] \== " " & r[1] \== "@" & r[3] then g~text(x + 12, yy + 1, r[1], ink, "MONO")
          if r[1] \== "@" & r[2] \== "" then g~text(x + 28, yy + 1, r[2], T~c("ink"), "MONO")
        end
        yy = yy + 18
      end
      yy = yy + 8
      if b~lines~items > 0 then yy = self~drawLines(g, b, x + 16, yy, 19, self~ink(b~tone, "soft")) + 8
      self~drawActions(g, b, x + 14, yy)
    end
    when "SCREEN" then do                     -- a terminal: its rows, its input fields underlined, the cursor
      T~box(g, x, y, cw, b~height - 14, 7, T~c("rail")); g~textIn(b~title, x + 14, y + 4, cw - 28, 22, T~c("railsoft"), "LEFT", "SMALLB")
      cz = g~textSize("0", "MONO")[1]; yy = y + 32; s = b~words
      do r over self~screenRows(b); if r~strip \== "" then g~text(x + 14, yy, r~string~strip("T"), T~c("railink"), "MONO"); yy = yy + 17; end
      if s["fields"]~isA(.array) then do f over s["fields"]
        if \f~isA(.directory) then iterate
        if datatype(f["row"], "W") & datatype(f["col"], "W") & datatype(f["length"], "W") then g~fill(x + 14 + (f["col"] - 1) * cz, y + 32 + f["row"] * 17 - 3, min(f["length"], 81 - f["col"]) * cz, 1, T~c("railink"))
      end
    end
    when "BOARD" then self~drawBoard(g, b, x, y, cw)
    when "WAY" then do                        -- lines down for those it belongs to, its number, its text; its state in a column of its own
      do i = 1 to b~depth - 1; g~line(x + (i - 1) * 24 + 11, y, x + (i - 1) * 24 + 11, y + b~height, T~c("line")); end
      lx = x + (b~depth - 1) * 24; pale = "sunk"; if b~tone \== "" then pale = b~tone || "pale"
      T~box(g, lx, y + 3, 38, 20, 5, T~c(pale)); g~textIn(b~title, lx, y + 3, 38, 20, self~ink(b~tone, "soft"), "CENTER", "SMALLB")
      yy = y + 1; if b~lead == "" then yy = y + 4
      if b~lead \== "" then do; g~text(x + self~wayX(b), yy, g~fitText(b~lead, cw - self~wayX(b) - 96, "SMALLB"), T~c("soft"), "SMALLB"); yy = yy + 17; end
      ink = "ink"; if b~tone == "" then ink = "soft"
      yy = self~drawLines(g, b, x + self~wayX(b), yy, 22, T~c(ink))
      do l over b~rows; do r over l; g~text(x + self~wayX(b) + r[1], yy, r[2], T~c("soft"), r[3]); end; yy = yy + 18; end
      g~textIn(b~state, x + cw - 92, y + 2, 92, 22, self~ink(b~tone, "soft"), "RIGHT", "SMALLB")
    end
    when "LINKS" then self~drawActions(g, b, x, y)
    when "HERO" then T~mark(g, x, y + 8, 48, T~c("steel"), T~c("railsteel"))
    otherwise nop
  end
::method ink private unguarded
  use strict arg tone, other
  if wordPos(tone, "amber plum red green steel") > 0 then return .DeskTheme~c(tone)
  return .DeskTheme~c(other)
::method drawActions private unguarded
  use strict arg g, b, x, y, w = 99999
  left = x
  do a over b~actions
    if b~kind == "LINKS" then do            -- a quiet link
      z = g~textSize(a[1], "SMALLB")
      if a[2] == "" then do                 -- the page that is open, among its neighbours
        g~text(x, y, a[1], .DeskTheme~c("ink"), "SMALLB"); g~fill(x, y + z[2] + 3, z[1], 2, .DeskTheme~c("ink")); x = x + z[1] + 18; iterate
      end
      g~text(x, y, a[1], .DeskTheme~c("steel"), "SMALLB")
      if self~hot == a[2] then g~fill(x, y + z[2] + 1, z[1], 1, .DeskTheme~c("steel"))
      self~hit(x - 4, y - 4, z[1] + 8, z[2] + 8, a[2])
      x = x + z[1] + 18
    end
    else do
      z = g~textSize(a[1], "STRONG")[1] + 28
      if x > left & x + z > left + w then do; x = left; y = y + 38; end
      x = x + self~button(g, x, y, a[1], a[2], a[3]) + 10
    end
  end

/* an answer's own marks as blocks: # headings, - or * points, 1. points, ``` code */
::routine blocksOf public
  use strict arg text
  out = .array~new; para = ""; code = .nil
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    s = l~strip
    if s~left(3) == "```" then do
      if code == .nil then do; call flush; code = .array~new; end
      else do; out~append(.DeskBlock~new("CODE", code~makeString("L", "0a"x))); code = .nil; end
      iterate
    end
    if code \== .nil then do; code~append(l); iterate; end
    if s == "" then do; call flush; iterate; end
    if s~left(1) == "#" then do; call flush; out~append(.DeskBlock~new("H2", s~strip("L", "#")~strip~changeStr("**", ""))); iterate; end
    if s~left(2) == "- " | s~left(2) == "* " then do; call flush; out~append(.DeskBlock~new("POINT", s~substr(3)~strip)); iterate; end
    n = s~pos(". ")
    if n > 1 & n < 4 then if datatype(s~left(n - 1), "W") then do; call flush; out~append(.DeskBlock~new("PARA", s)); iterate; end
    if para == "" then para = s; else para = para s
  end
  call flush
  if code \== .nil then out~append(.DeskBlock~new("CODE", code~makeString("L", "0a"x)))
  return out
flush:
  if para \== "" then out~append(.DeskBlock~new("PARA", para))
  para = ""
  return
