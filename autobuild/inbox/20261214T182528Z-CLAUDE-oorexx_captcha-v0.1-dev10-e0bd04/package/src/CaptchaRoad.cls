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
 * second or more: humans can do it. Each lane changes pace every 0.75-1.75 s
 * and a road is only issued if a plan read from one frame mostly fails
 * (see fair). Every game is checked solvable
 * (breadth-first search over ticks) with time to spare before it is issued.
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaGif.cls"

::class CaptchaRoadGame public
::constant module_version "0.1-dev10"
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
::attribute maxDashRate
::attribute maxFrameRate
::attribute minDashRate

/* lane r: Directory dir (+1 right, -1 left), period (ticks per cell),
 * cells (string of cols bytes: '00'x empty, else vehicle colour 4..7) */
::method init
  expose cols lanes rows tickMs ticks startCol laneSpec bestTicks graceMs maxDashRate maxFrameRate minDashRate
  use strict arg entropy, cols = 10, lanes = 4, tickMs = 250, ticks = 80, maxDashRate = 0.10, maxFrameRate = 0.15, minDashRate = 0.03
  rows = lanes + 2
  startCol = cols % 2
  graceMs = 110
  do attempt = 1 to 400
    laneSpec = .array~new
    do r = 1 to lanes
      laneSpec~append(self~makeLane(entropy, r))
    end
    bestTicks = self~solve
    /* solvable, not trivial, with at least 6 s to spare */
    if bestTicks = 0 | bestTicks < lanes + 3 | bestTicks > ticks - 24 then iterate
    /* and not readable from one frame (Muse Spark 1.3 and Claude (Sonnet 5.5),
     * 14 Dec 2026: pick a column clear at "go!", walk straight up) */
    if self~fair["ok"] then return
  end
  raise syntax 88.900 array("could not generate a fair road in 400 attempts")

/* How readable the road is. A straight dash from the kerb is tried from every
 * column, starting at every tick, at three walking paces. Returns a Directory:
 *   dashRate   share of all straight dashes that get across;
 *   frameRate  share of dashes that get across when the column was clear in
 *              every lane at the moment the dash began (the one-frame plan);
 *   windows    how many quarters of the run hold at least one winning dash
 *              (humans need gaps to aim for, spread over the run);
 *   ok         minDashRate <= dashRate <= maxDashRate, frameRate <= maxFrameRate,
 *              windows >= 3. */
::method fair
  expose cols lanes tickMs ticks maxDashRate maxFrameRate minDashRate
  out = .directory~new
  tries = 0
  wins = 0
  frameTries = 0
  frameWins = 0
  quarters = .set~new
  do pace over .array~of(200, 300, 450)
    do s = 0 to ticks - 1
      if (s * tickMs + 125) + (lanes + 1) * pace > ticks * tickMs then leave
      do c = 0 to cols - 1
        tries += 1
        clear = .true
        do r = 1 to lanes while clear
          if self~occupied(r, c, s) then clear = .false
        end
        if clear then frameTries += 1
        if \self~dash(s, c, pace) then iterate
        wins += 1
        if clear then frameWins += 1
        quarters~put(s * 4 % ticks)
      end
    end
  end
  out["dashRate"] = wins / max(1, tries)
  out["frameRate"] = frameWins / max(1, frameTries)
  out["windows"] = quarters~items
  /* the floor keeps the draw from swinging between easy and brutal
   * (Claude (Sonnet 5.5): "the difficulty depends heavily on the layout dealt") */
  out["ok"] = out["dashRate"] <= maxDashRate & out["dashRate"] >= minDashRate & out["frameRate"] <= maxFrameRate & out["windows"] >= 3
  return out

/* A dash: start at tick s on the kerb in column c, one step up every pace ms. */
::method dash
  expose lanes tickMs
  use strict arg s, c, pace
  t0 = s * tickMs + 125
  track = .array~of(.array~of(0, 0, c))
  do j = 1 to lanes + 1
    track~append(.array~of(t0 + (j - 1) * pace, j, c))
  end
  return self~firstHit(track, t0 + lanes * pace, 0) == ""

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
  /* the pace changes every 0.75-1.75 s, always to a different one, so a gap
   * read from one frame does not hold (Muse Spark 1.3's proposal) */
  paces = .array~new
  k = 0
  period = lane["period"]
  do while k <= self~ticks
    len = 2 + entropy~below(5)
    paces~append(k || ":" || period)
    k += len
    next = 1 + entropy~below(3)
    if next = period then next = 2 + (period - 1) // 3
    period = next
  end
  lane["paces"] = paces
  self~schedule(lane)
  return lane

/* lane["shift"][k + 1]: cells moved by tick k, from lane["paces"]
 * ("fromTick:period" items) or, when absent, the constant lane["period"]. */
::method schedule
  expose ticks
  use strict arg lane
  if \lane~hasIndex("paces") then lane["paces"] = .array~of("0:" || lane["period"])
  shift = .array~new
  moved = 0
  phase = 0
  seg = 1
  parse value lane["paces"][1] with . ":" period
  do k = 0 to ticks
    if seg < lane["paces"]~items then do
      parse value lane["paces"][seg + 1] with from ":" p
      if k >= from then do
        seg += 1
        period = p
      end
    end
    if k > 0 then do
      phase += 1
      if phase >= period then do
        moved += 1
        phase = 0
      end
    end
    shift[k + 1] = moved
  end
  lane["shift"] = shift

/* Vehicle colour (or "00"x) at road lane r (1..lanes), column c (0..cols-1),
 * tick k. */
::method at
  expose cols laneSpec
  use strict arg r, c, k
  lane = laneSpec[r]
  shift = lane["shift"][min(max(k, 0), self~ticks) + 1] * lane["dir"]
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
  do lane over spec
    if \lane~hasIndex("shift") then self~schedule(lane)
  end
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
    if upto <= from then upto = from + 1          /* zero-length stays are still checked */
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
  shift = ((lane["shift"][min(k, self~ticks) + 1] * lane["dir"]) // cols + cols) // cols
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


/* ------------------------------------------------------------------ */
/* A live walk, judged as it happens (Tom Dyer, 14 Dec 2026: "a small
 * stateful https request for each button press, so they have to match
 * actual button presses rather than read and trust"). Claude (Sonnet 5.5)
 * found that dev9 trusted the page's own move times; now every time is the
 * server's: the start request when the image has loaded, then one request
 * per press, each stamped on arrival.
 *
 * Network delay is the same on every request to the first order, so it
 * cancels between the start and the moves. What is left:
 *   one clock offset for the whole walk within +-graceMs (GIF start lag,
 *   a constant difference between upload and download delay), and
 *   per-request jitter: each held interval is trimmed by jitterMs at each end.
 * The run keeps the set of offsets still consistent with every interval so
 * far; when none is left, the walker has been hit, and the run ends there. */
::class CaptchaRoadRun public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-14"
::attribute row get
::attribute col get
::attribute state get
::attribute moves get
::attribute detail
::attribute finishMs get

/* minStepMs: the walker's top speed. A burst of presses (a script firing
 * every move at once, or a human mashing a key) walks one cell per
 * minStepMs, each step checked, instead of teleporting across the lanes. */
::method init
  expose game row col state offsets lastMs moves detail finishMs jitterMs pending minStepMs
  use strict arg game, graceMs = 150, jitterMs = 60, minStepMs = 120
  pending = .directory~new
  row = 0
  col = game~startCol
  state = "walking"
  lastMs = 0
  moves = 0
  detail = ""
  finishMs = -1
  offsets = .array~new
  do o = -graceMs to graceMs by 10
    offsets~append(o)
  end

/* A press numbered seq (1, 2, ...) arrived at atMs; apply every press that
 * is now in order. */
::method arrive
  expose pending moves state
  use strict arg seq, d, atMs
  if seq <= moves then return state
  if pending~items > 50 then do
    state = "hit"
    self~detail = "too many presses out of order"
    return state
  end
  p = .array~of(d, atMs)
  pending[seq] = p
  do while pending~hasIndex(moves + 1)
    p = pending[moves + 1]
    pending~remove(moves + 1)
    outcome = self~move(p[1], p[2])
    if outcome \= "walking" then leave
  end
  return state

::method pendingCount
  expose pending
  return pending~items

/* d: U D L R; atMs: server milliseconds since the start request. Returns
 * the state: walking, crossed or hit. */
::method move
  expose game row col state offsets lastMs moves detail finishMs jitterMs minStepMs
  use strict arg d, atMs
  if state \= "walking" then return state
  if atMs < lastMs then atMs = lastMs
  if moves > 0 then atMs = max(atMs, lastMs + minStepMs)
  if atMs > game~ticks * game~tickMs then do
    state = "hit"
    detail = "out of time: the road has stopped"
    return state
  end
  /* the cell held until now must have been clear for some surviving offset */
  self~hold(row, col, lastMs, atMs)
  if state \= "walking" then return state
  moves += 1
  select
    when d = "U" then row = min(game~rows - 1, row + 1)
    when d = "D" then row = max(0, row - 1)
    when d = "L" then col = max(0, col - 1)
    otherwise col = min(game~cols - 1, col + 1)
  end
  lastMs = atMs
  if row = game~rows - 1 then do
    state = "crossed"
    finishMs = atMs
    detail = "crossed in" format(atMs / 1000, , 2) "s"
  end
  return state

::method hold
  expose game state offsets detail jitterMs
  use strict arg r, c, fromMs, uptoMs
  if r < 1 | r > game~lanes then return
  a = fromMs + jitterMs
  b = uptoMs - jitterMs
  /* never trim a stay away: a short stay is checked at its middle instant,
   * or a quick enough dash would pass through every lane unchecked */
  if b <= a then do
    a = (fromMs + uptoMs) % 2
    b = a + 1
  end
  survivors = .array~new
  do o over offsets
    clear = .true
    do k = max(0, (a + o) % game~tickMs) to (b + o - 1) % game~tickMs
      if game~occupied(r, c, k) then do
        clear = .false
        leave
      end
    end
    if clear then survivors~append(o)
  end
  if survivors~items = 0 then do
    state = "hit"
    detail = "hit by a vehicle in lane" r "at" format(a / 1000, , 2) "s"
  end
  offsets = survivors
  return

/* GIF LZW, minimum code size 3 (8 colours). codes() returns a Directory:
 * codes (Array), widths (Array, each code's bit width when the part is
 * started fresh after its leading clear) and endWidth. pack() joins parts,
 * writing each part's leading clear at the width the decoder is in. */
::class CaptchaLzw public
::constant module_version "0.1-dev10"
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
