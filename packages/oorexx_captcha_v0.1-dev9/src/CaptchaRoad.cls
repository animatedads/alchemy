/* CaptchaRoad.cls -- human test: cross the road.
 *
 * Architecture: Tom Dyer (14 Dec 2026: "a game of cross the road. We already
 * know the timing of the vehicles. The buttons for left, right, forward and
 * back must meet the vehicle timings. Humans can do it."). Coding: Claude
 * (Opus 5.5).
 *
 * A grid: row 0 is the kerb (start), rows 1..lanes are road, the top row is
 * the far kerb (goal). Each lane is a ring of cells holding vehicles that
 * shift one cell every `period` ticks in the lane's direction. The server
 * knows every vehicle position at every tick; the browser only gets pixels
 * (an animated GIF that plays once) and draws the walker itself. The
 * player's timed moves are replayed here against the vehicle timings.
 *
 * Judging: every cell the walker stands in is checked against every tick it
 * overlaps -- no slipping between samples. The browser's clock and the GIF's
 * start can differ by tens of milliseconds, so the run passes if it is clear
 * for any single clock offset within +-graceMs (one offset for the whole
 * run, not one per step). Vehicles move one cell per 2-4 ticks (0.5-1 s)
 * with gaps of at least 2 cells, so a gap stays at a column for about a
 * second or more: humans can do it. Every game is checked solvable
 * (breadth-first search over ticks) with time to spare before it is issued.
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaGif.cls"

::class CaptchaRoadGame public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-14"
::attribute cols get
::attribute lanes get
::attribute rows get
::attribute tickMs get
::attribute ticks get
::attribute startCol get
::attribute laneSpec get
::attribute bestTicks get
::attribute graceMs

/* lane r: Directory dir (+1 right, -1 left), period (ticks per cell),
 * cells (string of cols bytes: '00'x empty, else vehicle colour 4..7) */
::method init
  expose cols lanes rows tickMs ticks startCol laneSpec bestTicks graceMs
  use strict arg entropy, cols = 10, lanes = 4, tickMs = 250, ticks = 80
  rows = lanes + 2
  startCol = cols % 2
  graceMs = 110
  do attempt = 1 to 200
    laneSpec = .array~new
    do r = 1 to lanes
      laneSpec~append(self~makeLane(entropy, r))
    end
    bestTicks = self~solve
    /* solvable, not trivial, with at least 6 s to spare */
    if bestTicks > 0 then if bestTicks >= lanes + 3 then if bestTicks <= ticks - 24 then return
  end
  raise syntax 88.900 array("could not generate a fair road in 200 attempts")

::method makeLane
  expose cols
  use strict arg entropy, r
  lane = .directory~new
  if entropy~below(2) = 1 then lane["dir"] = 1
  else lane["dir"] = -1
  lane["period"] = 1 + entropy~below(3)            /* below() is 1-based: 2..4 ticks per cell */
  cells = "00"x~copies(cols)
  pos = entropy~below(cols)
  placed = 0
  do while placed < 3
    len = entropy~below(2)
    if len = 2 then len = 2
    colour = (3 + entropy~below(4))~d2c(1)
    do k = 0 to len - 1
      cells = cells~overlay(colour, (pos + k) // cols + 1)
    end
    pos = pos + len + 2 + entropy~below(3)
    placed += 1
    if pos >= cols + cols % 2 then leave
  end
  lane["cells"] = cells
  return lane

/* Vehicle colour (or "00"x) at road lane r (1..lanes), column c (0..cols-1),
 * tick k. */
::method at
  expose cols laneSpec
  use strict arg r, c, k
  lane = laneSpec[r]
  shift = (k % lane["period"]) * lane["dir"]
  idx = ((c - shift) // cols + cols) // cols
  return lane["cells"]~substr(idx + 1, 1)

::method occupied
  use strict arg row, c, k
  if row < 1 | row > self~lanes then return .false
  return self~at(row, c, k) \== "00"x

/* Test and operator use: replace the lanes (Array of Directory dir,
 * period, cells). */
::method useLanes
  expose laneSpec bestTicks
  use strict arg spec
  laneSpec = spec
  bestTicks = self~solve
  return bestTicks

/* Fewest ticks to reach the goal row from the start, moving at most one
 * cell per tick and being safe at every tick midpoint; 0 if impossible. */
::method solve
  expose cols rows ticks startCol
  frontier = .set~of(0 || "," || startCol)
  do k = 0 to ticks - 1
    next = .set~new
    do state over frontier
      parse var state row "," c
      do step over .array~of("0,0", "1,0", "-1,0", "0,1", "0,-1")
        parse var step dr "," dc
        nr = row + dr
        nc = c + dc
        if nr < 0 | nr > rows - 1 | nc < 0 | nc > cols - 1 then iterate
        if nr = rows - 1 then return k + 1
        if \self~occupied(nr, nc, k + 1) then next~put(nr || "," || nc)
      end
    end
    if next~items = 0 then return 0
    frontier = next
  end
  return 0

/* moves: "ms:U,ms:L,..." (U forward, D back, L, R), ms since the GIF began.
 * Returns a Directory: ok, detail, finishMs. */
::method judge
  expose cols rows tickMs ticks startCol graceMs
  use strict arg movesText
  out = .directory~new
  out["ok"] = .false
  moves = .array~new
  last = -1
  do item over movesText~strip~makeArray(",")
    parse var item ms ":" d
    d = d~strip~upper
    if \ms~datatype("N") | "UDLR"~pos(d) = 0 | d~length \= 1 then do
      out["detail"] = "moves are ms:U|D|L|R separated by commas"
      return out
    end
    if ms < last then do
      out["detail"] = "move times must not go backwards"
      return out
    end
    last = ms
    moves~append(.array~of(ms, d))
    if moves~items > 400 then do
      out["detail"] = "too many moves"
      return out
    end
  end
  /* positions over time: list of (fromMs, row, col) */
  track = .array~of(.array~of(0, 0, startCol))
  row = 0
  c = startCol
  finish = -1
  do m over moves
    if finish >= 0 then leave
    select
      when m[2] = "U" then row = min(rows - 1, row + 1)
      when m[2] = "D" then row = max(0, row - 1)
      when m[2] = "L" then c = max(0, c - 1)
      otherwise c = min(cols - 1, c + 1)
    end
    track~append(.array~of(m[1], row, c))
    if row = rows - 1 then finish = m[1]
  end
  if finish < 0 then do
    out["detail"] = "did not reach the far side"
    return out
  end
  if finish > ticks * tickMs then do
    out["detail"] = "reached the far side after the road stopped"
    return out
  end
  /* one clock offset for the whole run, anywhere within +-graceMs */
  firstHit = ""
  do offset = -graceMs to graceMs by 10
    hit = self~firstHit(track, finish, offset)
    if hit = "" then do
      out["ok"] = .true
      out["detail"] = "crossed in" format(finish / 1000, , 2) "s"
      out["finishMs"] = finish
      return out
    end
    if firstHit = "" then firstHit = hit
    if offset = 0 then firstHit = hit
  end
  out["detail"] = firstHit
  return out

/* "" if the walk is clear with the given clock offset, else what hit it.
 * Each held position is checked against every tick it overlaps. */
::method firstHit
  expose tickMs
  use strict arg track, finish, offset
  do i = 1 to track~items
    p = track[i]
    from = p[1] + offset
    if i < track~items then upto = track[i + 1][1] + offset
    else upto = finish + offset
    if p[2] < 1 | p[2] > self~lanes then iterate
    if upto <= from then iterate
    do k = max(0, from % tickMs) to (upto - 1) % tickMs
      if self~occupied(p[2], p[3], k) then return "hit by a vehicle in lane" p[2] "at" format(max(from, k * tickMs) / 1000, , 2) "s"
    end
  end
  return ""

::method where
  use strict arg track, ms
  at = track[1]
  do p over track
    if p[1] <= ms then at = p
    else leave
  end
  return .array~of(at[2], at[3])

/* ---------------------------- rendering ---------------------------- */

::constant CELL 16

::method palette class
  /* 0 grass, 1 dark grass, 2 road, 3 lane mark, 4-7 vehicles */
  return "6aa84f" || "4f8a3a" || "4a4e57" || "d8d2c4" || "d9534f" || "e9c46a" || "457b9d" || "f4f1ea"

/* One lane strip (CELL rows x cols*CELL) at a horizontal shift. */
::method strip
  expose cols laneSpec
  use strict arg r, shift
  n = self~CELL
  lane = laneSpec[r]
  rowsOut = .mutableBuffer~new
  do y = 0 to n - 1
    do c = 0 to cols - 1
      idx = ((c - shift) // cols + cols) // cols
      v = lane["cells"]~substr(idx + 1, 1)
      do x = 0 to n - 1
        if v \== "00"x then do
          /* vehicle body with a darker windscreen band */
          if y < 2 | y > n - 3 then px = "02"x
          else if x > 3 & x < 7 & y > 3 & y < n - 4 then px = "02"x
          else px = v
        end
        else do
          px = "02"x
          if y = 0 then if x // 4 < 2 then px = "03"x
        end
        rowsOut~append(px)
      end
    end
  end
  return rowsOut~string

::method grassRow
  expose cols
  n = self~CELL
  out = .mutableBuffer~new
  do y = 0 to n - 1
    do x = 0 to cols * n - 1
      if (x % n + y % 4) // 2 = 0 then out~append("00"x)
      else out~append("01"x)
    end
  end
  return out~string

/* Animated GIF: frame 0 is the whole scene; each later tick redraws only
 * the road rows. Lane strips are LZW-coded once per shift and joined with
 * clear codes, so a 20 s game costs a fraction of a second to build. */
::method gif
  expose cols lanes rows tickMs ticks laneSpec
  n = self~CELL
  w = cols * n
  h = rows * n
  coded = .directory~new
  gif = .mutableBuffer~new
  gif~append("GIF89a" || .CaptchaGif~le16(w) || .CaptchaGif~le16(h) || "f2"x || "00"x || "00"x)
  gif~append(x2c(self~class~palette))
  /* frame 0: goal grass, lanes at tick 0 (top lane is the highest row), start grass */
  parts = .array~new
  parts~append(self~codedPixels(coded, "grass", self~grassRow))
  do r = lanes to 1 by -1
    parts~append(self~laneCodes(coded, r, 0))
  end
  parts~append(self~codedPixels(coded, "grass", self~grassRow))
  gif~append(self~frame(0, 0, w, h, parts, tickMs))
  do k = 1 to ticks - 1
    parts = .array~new
    do r = lanes to 1 by -1
      parts~append(self~laneCodes(coded, r, k))
    end
    gif~append(self~frame(0, n, w, lanes * n, parts, tickMs))
  end
  gif~append(";")
  return gif~string

::method laneCodes
  expose cols laneSpec
  use strict arg coded, r, k
  lane = laneSpec[r]
  shift = ((k % lane["period"]) * lane["dir"] // cols + cols) // cols
  key = "lane" || r || "@" || shift
  if coded~hasIndex(key) then return coded[key]
  return self~codedPixels(coded, key, self~strip(r, shift))

::method codedPixels
  use strict arg coded, key, pixels
  if coded~hasIndex(key) then return coded[key]
  coded[key] = .CaptchaLzw~codes(pixels)
  return coded[key]

/* One GIF frame from pre-coded pixel parts (each starts with a clear). */
::method frame
  use strict arg left, top, w, h, parts, delayMillis
  out = .mutableBuffer~new
  out~append("21f904"x || "04"x || .CaptchaGif~le16(max(2, delayMillis % 10)) || "00"x || "00"x)
  out~append("2c"x || .CaptchaGif~le16(left) || .CaptchaGif~le16(top) || .CaptchaGif~le16(w) || .CaptchaGif~le16(h) || "00"x)
  out~append("03"x)
  data = .CaptchaLzw~pack(parts)
  pos = 1
  do while pos <= data~length
    chunk = data~substr(pos, 255)
    out~append(chunk~length~d2c(1) || chunk)
    pos += 255
  end
  out~append("00"x)
  return out~string


/* GIF LZW, minimum code size 3 (8 colours). codes() returns a Directory:
 * codes (Array), widths (Array, each code's bit width when the part is
 * started fresh after its leading clear) and endWidth. pack() joins parts,
 * writing each part's leading clear at the width the decoder is in. */
::class CaptchaLzw public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-14"

::method codes class
  use strict arg pixels
  clear = 8
  codes = .array~new
  widths = .array~new
  dict = .directory~new
  next = 10
  width = 4
  prefix = pixels~substr(1, 1)~c2d
  do i = 2 to pixels~length
    k = pixels~substr(i, 1)~c2d
    key = prefix || "," || k
    if dict~hasIndex(key) then do
      prefix = dict[key]
      iterate
    end
    codes~append(prefix)
    widths~append(width)
    if next = 4096 then do
      codes~append(clear)
      widths~append(width)
      dict = .directory~new
      next = 10
      width = 4
    end
    else do
      dict[key] = next
      if next = 2 ** width then if width < 12 then width += 1
      next += 1
    end
    prefix = k
  end
  codes~append(prefix)
  widths~append(width)
  out = .directory~new
  out["codes"] = codes
  out["widths"] = widths
  out["endWidth"] = width
  return out

::method pack class
  use strict arg parts
  bits = .mutableBuffer~new
  width = 4
  do part over parts
    bits~append(self~bitsOf(8, width))          /* clear, at the decoder's width */
    codes = part["codes"]
    widths = part["widths"]
    do i = 1 to codes~items
      bits~append(self~bitsOf(codes[i], widths[i]))
    end
    width = part["endWidth"]
  end
  bits~append(self~bitsOf(9, width))            /* end of information */
  text = bits~string
  text ||= "0"~copies((8 - text~length // 8) // 8)
  out = .mutableBuffer~new
  do p = 1 to text~length by 8
    out~append(text~substr(p, 8)~reverse~b2x~x2c)
  end
  return out~string

::method bitsOf class
  use strict arg code, width
  return code~d2x~x2b~right(width, "0")~reverse
