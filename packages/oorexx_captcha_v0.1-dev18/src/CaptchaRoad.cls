/* CaptchaRoad.cls -- human test: cross the road, then the swamp.
 *
 * Architecture: Tom Dyer (14 Dec 2026: "a game of cross the road. We already
 * know the timing of the vehicles. The buttons for left, right, forward and
 * back must meet the vehicle timings. Humans can do it." Later the same day:
 * "anyone got a swamp full of salt water crocodiles which go up and down and
 * bite?"). Coding: Claude (Opus 5.5).
 *
 * The board, bottom to top: the start kerb (row 0); `lanes` road lanes; then,
 * when swamp > 0, a grass verge (the median) and `swamp` water lanes; and
 * the far bank (the top row). Every band is a ring of `cols` cells that
 * shifts one cell per `period` ticks in its direction.
 *
 *   road   vehicles kill; the walker stands still on the tarmac.
 *   grass  safe (the median).
 *   water  the water kills. A log is safe and carries the walker with it.
 *          A crocodile is safe to stand on while it is surfaced and carries
 *          the walker too, but its head always bites, and it dives: surfaced,
 *          then two ticks of sinking (drawn half under), then submerged,
 *          when standing on it means drowning. Carried off the edge of the
 *          board is death as well.
 *
 * Why a swamp (Muse Spark 1.3, after crossing dev10 twice by reading one
 * frame of live traffic and walking straight up): "To close it you would
 * need traffic that closes every column during the crossing, forcing a
 * mid-road decision." The water cannot be walked straight across from the
 * kerb (see fair): the walker has to stop on the median, re-read logs and
 * crocodiles that have moved on, and time a second crossing on moving
 * footing that changes its column under it.
 *
 * The server knows every band at every tick; the browser gets only pixels
 * (an animated GIF that plays once) and draws the walker itself. Live walks
 * are judged by CaptchaRoadRun as the presses arrive.
 *
 * Road lanes change pace every 0.75-1.75 s. Every board is checked solvable
 * (breadth-first search over ticks, carrying included) with time to spare,
 * and checked hard to read from one frame (fair) before it is issued.
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaGif.cls"

::class CaptchaRoadGame public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute cols get
::attribute lanes get
::attribute swamp get
::attribute bands get
::attribute median get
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
::attribute minSwampRate
::attribute maxStraightRate
::attribute death
::attribute swampFlip

/* lane r (1..bands): Directory kind (road, grass, water), dir (+1 right,
 * -1 left), period (ticks per cell), cells (cols bytes: '00'x empty; road:
 * vehicle colour 4..7; water: '0A'x log, '0C'x crocodile body, '0E'x head),
 * paces ("fromTick:period" items), shift (cells moved by each tick); water
 * lanes with crocodiles also dive ("up,down" ticks) and divePhase. */
::method init
  expose cols lanes swamp bands median rows tickMs ticks startCol laneSpec bestTicks graceMs maxDashRate maxFrameRate minDashRate minSwampRate maxStraightRate
  use strict arg entropy, cols = 10, lanes = 4, tickMs = 250, ticks = 80, maxDashRate = 0.10, maxFrameRate = 0.15, minDashRate = 0.03, swamp = 0
  startCol = cols % 2
  graceMs = 110
  self~swampFlip = .false
  minSwampRate = 0.02
  maxStraightRate = 0.02
  self~shape(lanes, swamp)
  wantLanes = lanes
  wantSwamp = swamp
  /* road first, then the swamp over it: the road's readability does not
   * depend on the water, so each half is redrawn on its own */
  do attempt = 1 to 400
    roads = .array~new
    do r = 1 to wantLanes
      roads~append(self~makeLane(entropy, r))
    end
    self~useLanes(roads)
    if bestTicks = 0 then iterate
    first = self~fair
    if \first["ok"] then iterate
    road = .directory~new
    road["rate"] = first["dashRate"]
    road["frame"] = first["frameRate"]
    road["windows"] = first["windows"]
    if wantSwamp = 0 then do
      /* solvable, not trivial, with at least 6 s to spare */
      if bestTicks >= rows + 1 & bestTicks <= ticks - 24 then return
      iterate
    end
    do wet = 1 to 60
      self~swampFlip = entropy~below(2) = 1
      spec = roads~copy
      spec~append(self~grassLane)
      do w = 1 to wantSwamp
        spec~append(self~makeWater(entropy, w))
      end
      self~useLanes(spec)
      if bestTicks = 0 | bestTicks < rows + 1 | bestTicks > ticks - 24 then iterate
      if self~fair["ok"] then return
    end
  end
  raise syntax 88.900 array("could not generate a fair board in 400 attempts")

::method shape
  expose lanes swamp bands median rows
  use strict arg lanes, swamp
  if swamp > 0 then do
    bands = lanes + 1 + swamp
    median = lanes + 1
  end
  else do
    bands = lanes
    median = 0
  end
  rows = bands + 2

::method makeLane
  expose cols
  use strict arg entropy, r
  lane = .directory~new
  lane["kind"] = "road"
  if entropy~below(2) = 1 then lane["dir"] = 1
  else lane["dir"] = -1
  lane["period"] = 1 + entropy~below(3)            /* below() is 1-based: 2..4 ticks per cell */
  cells = "00"x~copies(cols)
  pos = entropy~below(cols)
  placed = 0
  do while placed < 3
    len = entropy~below(2)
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
  return lane

::method grassLane
  expose cols
  lane = .directory~new
  lane["kind"] = "grass"
  lane["dir"] = 1
  lane["period"] = 2
  lane["cells"] = "00"x~copies(cols)
  return lane

/* Water lane w (1..swamp): logs, crocodiles or one of each, at a steady
 * pace (riding needs a pace that can be read). Crocodiles have the head at
 * the front, in the direction of travel. */
::method makeWater
  expose cols
  use strict arg entropy, w
  lane = .directory~new
  lane["kind"] = "water"
  /* neighbouring water lanes run opposite ways, so footing that lines up in
   * one column comes apart within a step or two */
  if w // 2 = 1 then lane["dir"] = 1
  else lane["dir"] = -1
  if self~swampFlip then lane["dir"] = -lane["dir"]
  lane["period"] = 1 + entropy~below(3)            /* 2..4 ticks per cell */
  select
    when w // 3 = 1 then things = .array~of("log", "log")
    when w // 3 = 2 then things = .array~of("croc", "croc")
    otherwise things = .array~of("log", "croc")
  end
  cells = "00"x~copies(cols)
  pos = entropy~below(cols) - 1
  hasCroc = .false
  do thing over things
    if thing = "log" then do
      len = 1 + entropy~below(2)                   /* 2..3 cells */
      do k = 0 to len - 1
        cells = cells~overlay("0A"x, (pos + k) // cols + 1)
      end
    end
    else do
      len = 3
      hasCroc = .true
      do k = 0 to len - 1
        cells = cells~overlay("0C"x, (pos + k) // cols + 1)
      end
      if lane["dir"] = 1 then front = pos + len - 1
      else front = pos
      cells = cells~overlay("0E"x, front // cols + 1)
    end
    pos = pos + len + 1 + entropy~below(2)         /* water gap 2..3 */
  end
  lane["cells"] = cells
  if hasCroc then do
    lane["dive"] = (5 + entropy~below(5)) || "," || (2 + entropy~below(3))   /* up 6..10, down 3..5 ticks */
    parse value lane["dive"] with up "," down
    lane["divePhase"] = entropy~below(up + down) - 1
  end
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

/* Test and operator use, and the generator: install the bands (Array of
 * Directory; kind defaults to road), chart them, and solve. */
::method useLanes
  expose laneSpec bestTicks lanes swamp coded
  use strict arg spec
  roads = 0
  waters = 0
  do lane over spec
    if \lane~hasIndex("kind") then lane["kind"] = "road"
    if lane["kind"] = "road" then roads += 1
    if lane["kind"] = "water" then waters += 1
    self~schedule(lane)
  end
  laneSpec = spec
  drop coded
  self~shape(roads, waters)
  self~chart
  bestTicks = self~solve
  return bestTicks

/* Precompute, per band and tick, which columns kill (a string of "0"/"1")
 * and how far the band carries a walker as the tick begins. */
::method chart
  expose cols bands ticks laneSpec lethalTab driftTab
  lethalTab = .array~new
  driftTab = .array~new
  do r = 1 to bands
    lane = laneSpec[r]
    rowTab = .array~new
    drifts = .array~new
    do k = 0 to ticks
      flags = .mutableBuffer~new
      do c = 0 to cols - 1
        if self~kills(r, c, k) then flags~append("1")
        else flags~append("0")
      end
      rowTab[k + 1] = flags~string
      if lane["kind"] = "water" & k > 0 then drifts[k + 1] = (lane["shift"][k + 1] - lane["shift"][k]) * lane["dir"]
      else drifts[k + 1] = 0
    end
    lethalTab[r] = rowTab
    driftTab[r] = drifts
  end

/* Band contents (a cells byte) at band r, screen column c, tick k. */
::method at unguarded
  expose cols laneSpec
  use strict arg r, c, k
  lane = laneSpec[r]
  shift = lane["shift"][min(max(k, 0), self~ticks) + 1] * lane["dir"]
  idx = ((c - shift) // cols + cols) // cols
  return lane["cells"]~substr(idx + 1, 1)

/* Crocodiles in band r at tick k: "up", "sinking" (the last two ticks up)
 * or "down". Bands without crocodiles answer "up". */
::method dive unguarded
  expose laneSpec
  use strict arg r, k
  lane = laneSpec[r]
  if \lane~hasIndex("dive") then return "up"
  parse value lane["dive"] with up "," down
  t = (max(k, 0) + lane["divePhase"]) // (up + down)
  if t >= up then return "down"
  if t >= up - 2 then return "sinking"
  return "up"

::method kills unguarded
  use strict arg r, c, k
  lane = self~laneSpec[r]
  v = self~at(r, c, k)
  select
    when lane["kind"] = "grass" then return .false
    when lane["kind"] = "road" then return v \== "00"x
    when v == "0A"x then return .false
    when v == "0C"x then return self~dive(r, k) = "down"
    otherwise return .true                       /* water, or the head */
  end

/* Does standing at (row, c) at tick k kill? Kerbs never do; off the board
 * always does. */
::method occupied unguarded
  expose cols bands ticks lethalTab
  use strict arg row, c, k
  if row < 1 | row > bands then return .false
  if c < 0 | c >= cols then return .true
  return lethalTab[row][min(max(k, 0), ticks) + 1]~substr(c + 1, 1) = "1"

::method drift unguarded
  expose bands ticks driftTab
  use strict arg row, k
  if row < 1 | row > bands | k <= 0 then return 0
  return driftTab[row][min(k, ticks) + 1]

/* What killed a walker at (row, c), tick k. */
::method why unguarded
  expose cols
  use strict arg row, c, k
  at = "at" format(max(k, 0) * self~tickMs / 1000, , 2) "s"
  if c < 0 | c >= cols then return "swept off the edge of the swamp" at
  lane = self~laneSpec[row]
  if lane["kind"] = "road" then return "hit by a vehicle in lane" row at
  v = self~at(row, c, k)
  if v == "0E"x then return "bitten by a crocodile" at
  if v == "0C"x then return "the crocodile dived" at
  return "fell in the swamp" at

/* A stay on `row` from fromMs to uptoMs (walker time) starting in column
 * col, with clock offset o: the band carries the walker at each tick
 * boundary crossed; each tick the stay overlaps (trimmed by jit at each end)
 * must not kill. A stay too short to survive the trim is checked at its
 * middle instant. Returns the column at uptoMs, or .nil (see ~death). */
::method ride unguarded
  expose tickMs cols
  use strict arg row, col, fromMs, uptoMs, o, jit
  if uptoMs < fromMs then uptoMs = fromMs
  a = fromMs + jit
  b = uptoMs - jit
  short = b <= a
  if short then do
    a = (fromMs + uptoMs) % 2
    b = a + 1
    kShort = max(0, a + o) % tickMs
  end
  kFrom = max(0, fromMs + o) % tickMs
  kLast = max(0, uptoMs + o) % tickMs
  do k = kFrom to kLast
    if k > kFrom then do
      col += self~drift(row, k)
      if col < 0 | col >= cols then do
        self~death = self~why(row, col, k)
        return .nil
      end
    end
    if short then check = k = kShort
    else do
      s0 = max(fromMs, k * tickMs - o, a)
      s1 = min(uptoMs, (k + 1) * tickMs - o, b)
      check = s0 < s1
    end
    if check then if self~occupied(row, col, k) then do
      self~death = self~why(row, col, k)
      return .nil
    end
  end
  return col

/* Fewest ticks to reach the far bank from the start, moving at most one
 * cell per tick, carried by the water, safe at every tick; 0 if impossible. */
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
        nc += self~drift(nr, k + 1)
        if nc < 0 | nc > cols - 1 then iterate
        if \self~occupied(nr, nc, k + 1) then next~put(nr || "," || nc)
      end
    end
    if next~items = 0 then return 0
    frontier = next
  end
  return 0

/* How readable the board is (optional argument: the road's survey, already
 * taken, as a Directory rate, frame, windows). Straight dashes (one step up every pace ms,
 * no pause) are tried from every column, starting at every tick, at 200,
 * 300 and 450 ms a step. Returns a Directory:
 *   dashRate, frameRate, windows  the road: kerb to the median (or to the
 *       far bank when there is no swamp). frameRate counts only dashes begun
 *       when the column was clear in every road lane (the one-frame plan).
 *       windows: quarters of the run holding a winning dash.
 *   swampRate, swampFrame, swampWindows  the swamp: median to the bank;
 *       swampFrame counts dashes begun when every water lane had footing in
 *       that column.
 *   straightRate  kerb to bank without stopping on the median.
 *   ok  minDashRate <= dashRate <= maxDashRate, frameRate <= maxFrameRate,
 *       windows >= 3; with a swamp also swampRate >= minSwampRate,
 *       swampFrame <= maxFrameRate, swampWindows >= 3 and
 *       straightRate <= maxStraightRate (the median has to be used). */
::method fair
  expose cols lanes swamp median rows tickMs ticks maxDashRate maxFrameRate minDashRate minSwampRate maxStraightRate
  out = .directory~new
  if median > 0 then top = median
  else top = rows - 1
  if median > 0 & arg(1, "e") then road = arg(1)
  else road = self~survey(0, top, 1, lanes)
  out["dashRate"] = road["rate"]
  out["frameRate"] = road["frame"]
  out["windows"] = road["windows"]
  ok = road["rate"] <= maxDashRate & road["rate"] >= minDashRate & road["frame"] <= maxFrameRate & road["windows"] >= 3
  if median > 0 then do
    wet = self~survey(median, rows - 1, median + 1, rows - 2)
    out["swampRate"] = wet["rate"]
    out["swampFrame"] = wet["frame"]
    out["swampWindows"] = wet["windows"]
    straight = self~survey(0, rows - 1, 0, -1)
    out["straightRate"] = straight["rate"]
    ok = ok & wet["rate"] >= minSwampRate & wet["frame"] <= maxFrameRate & wet["windows"] >= 3 & straight["rate"] <= maxStraightRate
  end
  out["ok"] = ok
  return out

/* Dashes from fromRow to toRow; the one-frame test looks at bands
 * frameLo..frameHi at the starting tick. */
::method survey
  expose cols tickMs ticks
  use strict arg fromRow, toRow, frameLo, frameHi
  tries = 0
  wins = 0
  frameTries = 0
  frameWins = 0
  quarters = .set~new
  do pace over .array~of(200, 300, 450)
    do s = 0 to ticks - 1 by max(1, ticks % 100)       /* every tick up to 25 s; every other one beyond */
      if (s * tickMs + 125) + (toRow - fromRow) * pace > ticks * tickMs then leave
      do c = 0 to cols - 1
        tries += 1
        clear = frameLo <= frameHi
        do r = frameLo to frameHi while clear
          if self~occupied(r, c, s) then clear = .false
        end
        if clear then frameTries += 1
        if \self~dash(s, c, pace, fromRow, toRow) then iterate
        wins += 1
        if clear then frameWins += 1
        quarters~put(s * 4 % ticks)
      end
    end
  end
  out = .directory~new
  out["rate"] = wins / max(1, tries)
  out["frame"] = frameWins / max(1, frameTries)
  out["windows"] = quarters~items
  return out

/* A dash: on fromRow in column c until tick s (+125 ms), then one step up
 * every pace ms until toRow (a safe row). */
::method dash
  expose tickMs
  use strict arg s, c, pace, fromRow = 0, toRow = (self~rows - 1)
  t = s * tickMs + 125
  row = fromRow
  col = c
  do forever
    row += 1
    if row >= toRow then return .true
    col = self~ride(row, col, t, t + pace, 0, 0)
    if col == .nil then return .false
    t += pace
  end

/* moves: "ms:U,ms:L,..." (U forward, D back, L, R), ms since the GIF began:
 * the dev9 path that trusted the page's times (off unless roadClientTimes).
 * Replayed through a CaptchaRoadRun with the page's times. Returns a
 * Directory: ok, detail, finishMs. */
::method judge
  expose tickMs ticks graceMs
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
  run = .CaptchaRoadRun~new(self, graceMs, 0, 0)
  do m over moves
    state = run~move(m[2], m[1])
    if state \= "walking" then leave
  end
  if run~state = "crossed" then do
    out["ok"] = .true
    out["detail"] = run~detail
    out["finishMs"] = run~finishMs
    return out
  end
  if run~state = "hit" then out["detail"] = run~detail
  else out["detail"] = "did not reach the far side"
  if out["detail"]~pos("road has stopped") > 0 then out["detail"] = "reached the far side after the road stopped"
  return out

/* ---------------------------- rendering ---------------------------- */

::constant CELL 16

::method palette class
  /* 0 grass, 1 dark grass, 2 road, 3 lane mark, 4-7 vehicles,
   * 8 water, 9 ripple, 10 log, 11 bark, 12 crocodile, 13 scales,
   * 14 eye, 15 submerged crocodile */
  return "6aa84f" || "4f8a3a" || "4a4e57" || "d8d2c4" || "d9534f" || "e9c46a" || "457b9d" || "f4f1ea" ||,
         "2b6a8a" || "4a89a8" || "8b5a2b" || "5e3b1c" || "4c7a2f" || "2f4f1d" || "f2d544" || "1f4d66"

/* One road strip (CELL rows x cols*CELL) at a horizontal shift. */
::method strip unguarded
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

/* One water strip at a shift, with the crocodiles up, sinking or down. */
::method waterStrip unguarded
  expose cols laneSpec
  use strict arg r, shift, diving
  n = self~CELL
  lane = laneSpec[r]
  rowsOut = .mutableBuffer~new
  do y = 0 to n - 1
    do c = 0 to cols - 1
      idx = ((c - shift) // cols + cols) // cols
      v = lane["cells"]~substr(idx + 1, 1)
      do x = 0 to n - 1
        px = "08"x
        if (x + 2 * y + 3 * c) // 7 = 0 then px = "09"x
        select
          when v == "0A"x then do
            if y > 1 & y < n - 2 then do
              px = "0A"x
              if y = 5 | y = 10 | x = 0 | x = n - 1 then px = "0B"x
            end
          end
          when v == "0C"x | v == "0E"x then do
            if diving = "down" then do
              if y > 4 & y < n - 5 then px = "0F"x
            end
            else if y > 2 & y < n - 3 then do
              px = "0C"x
              if (x + y) // 4 = 0 then px = "0D"x
              if v == "0E"x then do
                if lane["dir"] = 1 then eye = x > 10 & x < 13
                else eye = x > 2 & x < 5
                if eye & y > 3 & y < 6 then px = "0E"x
                if y = n % 2 then px = "0D"x
              end
              if diving = "sinking" then if (x % 2 + y % 2) // 2 = 0 then px = "08"x
            end
          end
          otherwise nop
        end
        rowsOut~append(px)
      end
    end
  end
  return rowsOut~string

::method grassRow unguarded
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

/* Animated GIF, 16 colours, of count ticks from fromTick (default: the
 * whole run): the first frame is the whole scene; each later tick redraws
 * only the band rows. Strips are LZW-coded once per state (cached across
 * chunks) and joined with clear codes. */
::method gif unguarded
  expose cols bands rows tickMs ticks laneSpec coded
  use strict arg fromTick = 0, count = (self~ticks)
  n = self~CELL
  w = cols * n
  h = rows * n
  if var("coded") = 0 then coded = .directory~new
  gif = .mutableBuffer~new
  gif~append("GIF89a" || .CaptchaGif~le16(w) || .CaptchaGif~le16(h) || "f3"x || "00"x || "00"x)
  gif~append(x2c(self~class~palette))
  /* first frame: far bank, bands at fromTick (the top band is the highest row), start kerb */
  parts = .array~new
  parts~append(self~codedPixels(coded, "grass", self~grassRow))
  do r = bands to 1 by -1
    parts~append(self~laneCodes(coded, r, fromTick))
  end
  parts~append(self~codedPixels(coded, "grass", self~grassRow))
  gif~append(self~frame(0, 0, w, h, parts, tickMs))
  do k = fromTick + 1 to min(ticks, fromTick + count) - 1
    parts = .array~new
    do r = bands to 1 by -1
      parts~append(self~laneCodes(coded, r, k))
    end
    gif~append(self~frame(0, n, w, bands * n, parts, tickMs))
  end
  gif~append(";")
  return gif~string

::method laneCodes unguarded
  expose cols laneSpec
  use strict arg coded, r, k
  lane = laneSpec[r]
  if lane["kind"] = "grass" then return self~codedPixels(coded, "grass", self~grassRow)
  shift = ((lane["shift"][min(k, self~ticks) + 1] * lane["dir"]) // cols + cols) // cols
  if lane["kind"] = "water" then do
    diving = self~dive(r, k)
    key = "water" || r || "@" || shift || diving
    if coded~hasIndex(key) then return coded[key]
    return self~codedPixels(coded, key, self~waterStrip(r, shift, diving))
  end
  key = "lane" || r || "@" || shift
  if coded~hasIndex(key) then return coded[key]
  return self~codedPixels(coded, key, self~strip(r, shift))

::method codedPixels unguarded
  use strict arg coded, key, pixels
  if coded~hasIndex(key) then return coded[key]
  coded[key] = .CaptchaLzw~codes(pixels, 4)
  return coded[key]

/* One GIF frame from pre-coded pixel parts (each starts with a clear). */
::method frame unguarded
  use strict arg left, top, w, h, parts, delayMillis
  out = .mutableBuffer~new
  out~append("21f904"x || "04"x || .CaptchaGif~le16(max(2, delayMillis % 10)) || "00"x || "00"x)
  out~append("2c"x || .CaptchaGif~le16(left) || .CaptchaGif~le16(top) || .CaptchaGif~le16(w) || .CaptchaGif~le16(h) || "00"x)
  out~append("04"x)
  data = .CaptchaLzw~pack(parts, 4)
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
 * The run keeps every offset still consistent with the walk so far, each
 * with its own column (the water carries the walker at tick boundaries, and
 * the offset decides which boundaries a stay crossed). When none is left,
 * the walker is dead, and the run ends there.
 *
 * minStepMs: the walker's top speed. A burst of presses (a script firing
 * every move at once, or a human mashing a key) walks one cell per
 * minStepMs, each step checked, instead of teleporting across the bands. */
::class CaptchaRoadRun public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute row get
::attribute col get
::attribute state get
::attribute moves get
::attribute detail
::attribute finishMs get

::method init
  expose game row col state hyps lastMs moves detail finishMs jitterMs pending minStepMs
  use strict arg game, graceMs = 150, jitterMs = 60, minStepMs = 120
  pending = .directory~new
  row = 0
  col = game~startCol
  state = "walking"
  lastMs = 0
  moves = 0
  detail = ""
  finishMs = -1
  hyps = .directory~new
  do o = -graceMs to graceMs by 10
    hyps[o] = col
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
  expose game row col state hyps lastMs moves detail finishMs minStepMs phases
  use strict arg d, atMs
  if state \= "walking" then return state
  if var("phases") = 0 then phases = .array~new
  phases~append(atMs // game~tickMs)
  if atMs < lastMs then atMs = lastMs
  if moves > 0 then atMs = max(atMs, lastMs + minStepMs)
  if atMs > game~ticks * game~tickMs then do
    state = "hit"
    detail = "out of time: the road has stopped"
    return state
  end
  /* the stay that ends now must have been survivable for some offset */
  self~advance(atMs, .true)
  if state \= "walking" then return state
  moves += 1
  lastMs = atMs
  select
    when d = "U" then row = min(game~rows - 1, row + 1)
    when d = "D" then row = max(0, row - 1)
    otherwise do
      if d = "L" then step = -1
      else step = 1
      do o over hyps~allIndexes
        hyps[o] = min(game~cols - 1, max(0, hyps[o] + step))
      end
    end
  end
  self~report
  if row = game~rows - 1 then do
    state = "crossed"
    finishMs = atMs
    detail = "crossed in" format(atMs / 1000, , 2) "s"
  end
  return state

/* Where the walker is now, without a press: carried by the water, or dead
 * where it stood. Polled by the page. */
::method look
  expose game state detail
  use strict arg atMs
  if state \= "walking" then return state
  if atMs > game~ticks * game~tickMs + 2000 then do
    state = "hit"
    detail = "out of time: the road has stopped"
    return state
  end
  self~advance(atMs, .false)
  return state

::method advance
  expose game row col state hyps lastMs detail jitterMs
  use strict arg atMs, commit
  survivors = .directory~new
  note = ""
  do o over hyps~allIndexes
    c = game~ride(row, hyps[o], lastMs, atMs, o, jitterMs)
    if c == .nil then do
      if note = "" | o = 0 then note = game~death
      iterate
    end
    survivors[o] = c
  end
  if survivors~items = 0 then do
    state = "hit"
    detail = note
    return
  end
  if commit then hyps = survivors
  self~report(survivors)

/* The column reported to the page: the surviving offset nearest zero. */
::method report
  expose hyps col
  use strict arg set = (hyps)
  best = ""
  do o over set~allIndexes
    if best = "" then best = o
    else if abs(o) < abs(best) then best = o
  end
  if best \= "" then col = set[best]

/* Where in its tick each press arrived, summarised for the log (Claude
 * (Sonnet 5.5), 14 Dec 2026: a script that keeps to the clock "will show up
 * as a metronome"). A hand spreads its presses across the tick; a script
 * that steps on tick boundaries lands them in a narrow band. Logged, not
 * enforced: "n presses, phase spread S ms" where S is the circular spread
 * (0 for a perfect metronome, about tickMs/3.5 for uniform presses). */
/* The circular spread of the presses within the tick (ms), or -1 for
 * fewer than three presses. */
::method phaseSpread
  expose game phases
  if var("phases") = 0 then return -1
  if phases~items < 3 then return -1
  sx = 0
  sy = 0
  t = game~tickMs
  pi = 3.14159265358979
  do p over phases
    a = 2 * pi * p / t
    sx += .CaptchaRoadMath~cos(a)
    sy += .CaptchaRoadMath~sin(a)
  end
  r = .CaptchaRoadMath~sqrt(sx * sx + sy * sy) / phases~items
  if r >= 1 then return 0
  return .CaptchaRoadMath~sqrt(-2 * .CaptchaRoadMath~ln(max(r, 1e-9))) * t / (2 * pi)

::method phaseNote
  expose game phases
  if var("phases") = 0 then return "no presses"
  if phases~items < 3 then return phases~items "presses"
  return phases~items "presses, phase spread" format(self~phaseSpread, , 0) "ms"

::method place
  expose row hyps
  use strict arg r, c
  row = r
  do o over hyps~allIndexes
    hyps[o] = c
  end
  self~report

/* Small series maths for the phase note (no RxMath dependency). */
::class CaptchaRoadMath public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method sin class
  use strict arg x
  pi = 3.14159265358979
  x = x // (2 * pi)
  if x > pi then x -= 2 * pi
  if x < -pi then x += 2 * pi
  term = x
  sum = x
  do n = 1 to 12
    term = -term * x * x / ((2 * n) * (2 * n + 1))
    sum += term
  end
  return sum

::method cos class
  use strict arg x
  return self~sin(x + 3.14159265358979 / 2)

::method sqrt class
  use strict arg x
  if x <= 0 then return 0
  g = max(x, 1)
  do 40
    g = (g + x / g) / 2
  end
  return g

/* natural log by argument reduction and the atanh series */
::method ln class
  use strict arg x
  if x <= 0 then return -1e9
  k = 0
  do while x > 2
    x = x / 2.718281828459045
    k += 1
  end
  do while x < 0.5
    x = x * 2.718281828459045
    k -= 1
  end
  y = (x - 1) / (x + 1)
  sum = 0
  term = y
  do n = 0 to 30
    sum += term / (2 * n + 1)
    term = term * y * y
  end
  return 2 * sum + k

/* GIF LZW. codes() returns a Directory: codes (Array), widths (Array, each
 * code's bit width when the part is started fresh after its leading clear)
 * and endWidth. pack() joins parts, writing each part's leading clear at the
 * width the decoder is in. minSize is the LZW minimum code size (3 for 8
 * colours, 4 for 16). */
::class CaptchaLzw public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method codes class
  use strict arg pixels, minSize = 3
  clear = 2 ** minSize
  codes = .array~new
  widths = .array~new
  dict = .directory~new
  next = clear + 2
  width = minSize + 1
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
      next = clear + 2
      width = minSize + 1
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
  /* the decoder adds one more entry on reading the last code; if that fills
   * the width, it reads the next part's clear one bit wider (dev13 finding:
   * a guitar chunk whose strip ended exactly there would not decode) */
  if next = 2 ** width then if width < 12 then width += 1
  out = .directory~new
  out["codes"] = codes
  out["widths"] = widths
  out["endWidth"] = width
  return out

::method pack class
  use strict arg parts, minSize = 3
  clear = 2 ** minSize
  bits = .mutableBuffer~new
  width = minSize + 1
  do part over parts
    bits~append(self~bitsOf(clear, width))      /* clear, at the decoder's width */
    bits~append(self~bodyBits(part))
    width = part["endWidth"]
  end
  bits~append(self~bitsOf(clear + 1, width))    /* end of information */
  text = bits~string
  text ||= "0"~copies((8 - text~length // 8) // 8)
  /* the stream is least significant bit first: reversed whole, it reads as
   * one big-endian number whose bytes come out last first (dev17: three
   * built-ins in place of one loop turn per byte) */
  return x2c(b2x(text~reverse))~reverse

/* A part's codes as LSB-first bits, built once and kept with the part. */
::method bodyBits class
  use strict arg part
  if part~hasIndex("bits") then return part["bits"]
  b = .mutableBuffer~new
  codes = part["codes"]
  widths = part["widths"]
  do i = 1 to codes~items
    b~append(self~bitsOf(codes[i], widths[i]))
  end
  part["bits"] = b~string
  return part["bits"]

::method bitsOf class
  use strict arg code, width
  return code~d2x~x2b~right(width, "0")~reverse
