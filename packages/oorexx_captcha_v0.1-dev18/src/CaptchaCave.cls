/* CaptchaCave.cls -- human test 4: the flooded cave.
 *
 * Architecture: Tom Dyer (14 Dec 2026, taking Gemini's moving-dots idea:
 * "think flooded cave in the dark with a torch"). Coding: Claude (Opus 5.5).
 *
 * A dark cave of W x H pixels. The player sees only what the torch lights:
 * the page reports the torch position about ten times a second and the
 * server answers with the lit patch (a beam of beamR pixels) at that
 * moment, drawn fresh. Inside the beam the water glints: specks that are
 * redrawn at random every tick. A fish swims through it, drawn with specks
 * of the same density and colours, so any one frame is noise; the fish's
 * specks keep their places on its body and move with it, and that is what
 * an eye sees. Find the fish and keep the light on it: the dive passes when
 * the torch has been on the fish for needTicks ticks in all.
 *
 * Nothing about the fish is in the page: not its path, not its shape, not
 * a progress meter (a meter would let a script find the fish blind, by
 * probing). The verdict comes when the dive ends. The torch positions are
 * the server's record of the looks, stamped on arrival; one lag of 0..600
 * ms is allowed for the whole dive (a hand follows what it has seen).
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaGif.cls"
::requires "CaptchaRoad.cls"

::class CaptchaCaveGame public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute width get
::attribute height get
::attribute beamR get
::attribute tickMs get
::attribute ticks get
::attribute needTicks get
::attribute onRadius get
::attribute path get
::attribute facing get
::attribute body get
::attribute torchSpeed get
::attribute dots get

/* knobs (a Directory, from the site's policy; dev16): beam, onRadius,
 * fishSpeed (a scale), torchSpeed (px/s). */
::method init
  expose entropy width height beamR tickMs ticks needTicks onRadius path facing body dots fields fishScale torchSpeed
  use strict arg entropy, width = 160, height = 120, ticks = 150, needTicks = 50, knobs = (.directory~new)
  beamR = 24
  tickMs = 100
  onRadius = 16
  fishScale = 1
  torchSpeed = 240
  if knobs~hasIndex("beam") then beamR = trunc(knobs["beam"])
  if knobs~hasIndex("onRadius") then onRadius = knobs["onRadius"]
  if knobs~hasIndex("fishSpeed") then fishScale = knobs["fishSpeed"]
  if knobs~hasIndex("torchSpeed") then torchSpeed = knobs["torchSpeed"]
  fields = .directory~new
  self~makeFish
  self~swim

/* The fish, facing right: an ellipse of 10 x 4.5 and a fanned tail. body
 * holds every cell "dx dy"; dots the specks "dx dy colour". */
::method makeFish
  expose entropy body dots
  body = .array~new
  dots = .array~new
  do dy = -6 to 6
    do dx = -16 to 10
      inBody = (dx * dx) / 100 + (dy * dy) / 20.25 <= 1
      inTail = dx >= -16 & dx <= -9 & abs(dy) <= (-9 - dx) * 0.8 + 0.6
      if inBody | inTail then body~append(dx dy)
    end
  end
  /* exactly the water's share of the cells, so no frame shows a denser
   * patch: 31 in 256 lit, 15 of them bright */
  cells = entropy~shuffle(body~copy)
  n = (body~items * 31 + 128) % 256
  do i = 1 to n
    if i <= (n * 15 + 15) % 31 then colour = 3
    else colour = 2
    dots~append(cells[i] colour)
  end

/* The swim: 13-21 px/s with darts at nearly twice that, a new heading
 * every 0.6-2 s, turning up to 25 degrees a tick, turned back by the walls
 * (dev15, Claude (Sonnet 5.5): "If it follows a smooth curve, I extrapolate
 * and barely need to look"). path[k + 1] = "x y". */
::method swim
  expose entropy width height ticks path facing fishScale
  pi = 3.14159265358979
  x = 20 + entropy~below(width - 40)
  y = 14 + entropy~below(height - 28)
  heading = (entropy~below(360) - 1) * pi / 180
  want = heading
  cruise = (12 + entropy~below(9)) / 10 * fishScale    /* px per tick */
  speed = cruise
  dartUntil = -1
  next = 0
  path = .array~new
  facing = .array~new
  do k = 0 to ticks
    if k >= next then do
      want = (entropy~below(360) - 1) * pi / 180
      next = k + 5 + entropy~below(16)
      if entropy~below(3) = 1 then dartUntil = k + 5 + entropy~below(6)
    end
    if k < dartUntil then speed = cruise * 1.8
    else speed = cruise
    turn = want - heading
    do while turn > pi
      turn -= 2 * pi
    end
    do while turn < -pi
      turn += 2 * pi
    end
    step = 25 * pi / 180
    heading += max(-step, min(step, turn))
    nx = x + speed * .CaptchaRoadMath~cos(heading)
    ny = y + speed * .CaptchaRoadMath~sin(heading)
    if nx < 18 | nx > width - 18 then do
      heading = pi - heading
      want = heading
      nx = x
    end
    if ny < 10 | ny > height - 10 then do
      heading = -heading
      want = heading
      ny = y
    end
    x = nx
    y = ny
    path[k + 1] = format(x, , 2) format(y, , 2)
    if .CaptchaRoadMath~cos(heading) >= 0 then facing[k + 1] = 1
    else facing[k + 1] = -1
  end

::method fishAt
  expose path ticks
  use strict arg k
  return path[min(max(k, 0), ticks) + 1]

/* The water's glints at tick k: width*height bytes, 0 dark, 2 dim, 3
 * bright, about one in eight lit. Fresh random every tick; the last few
 * ticks are kept so looks at the same tick agree. */
::method field
  expose entropy width height fields
  use strict arg k
  if fields~hasIndex(k) then return fields[k]
  raw = entropy~bytes(width * height)
  table = "00"x~copies(225) || "02"x~copies(16) || "03"x~copies(15)
  f = raw~translate(table, xrange("00"x, "FF"x))
  fields[k] = f
  do old over fields~allIndexes
    if old < k - 4 then fields~remove(old)
  end
  return f

/* The lit patch for a torch at (x, y) at tick k. Returns a Directory:
 * left, top, size, pixels (size*size bytes: 0 dark, 1 lit water, 2-3
 * specks). */
::method window
  expose width height beamR body dots
  use strict arg x, y, k
  size = 2 * beamR
  x = min(max(trunc(x), 0), width - 1)
  y = min(max(trunc(y), 0), height - 1)
  left = min(max(x - beamR, 0), width - size)
  top = min(max(y - beamR, 0), height - size)
  f = self~field(k)
  rows = .array~new
  do r = 0 to size - 1
    rows[r + 1] = f~substr((top + r) * width + left + 1, size)
  end
  /* the fish: its own specks replace the water's inside its body */
  parse value self~fishAt(k) with fx fy
  fx = trunc(fx)
  fy = trunc(fy)
  dir = self~facing[min(max(k, 0), self~ticks) + 1]
  do cell over body
    parse var cell dx dy
    ax = fx + dir * dx - left
    ay = fy + dy - top
    if ax >= 0 & ax < size & ay >= 0 & ay < size then rows[ay + 1] = rows[ay + 1]~overlay("00"x, ax + 1)
  end
  do d over dots
    parse var d dx dy colour
    ax = fx + dir * dx - left
    ay = fy + dy - top
    if ax >= 0 & ax < size & ay >= 0 & ay < size then rows[ay + 1] = rows[ay + 1]~overlay(d2c(colour), ax + 1)
  end
  /* the beam: lit water inside the circle, dark outside */
  cx = x - left
  cy = y - top
  out = .mutableBuffer~new
  do r = 0 to size - 1
    dy = r - cy
    if abs(dy) > beamR then do
      out~append("00"x~copies(size))
      iterate
    end
    h = trunc(.CaptchaRoadMath~sqrt(beamR * beamR - dy * dy))
    a = max(0, cx - h)
    b = min(size - 1, cx + h)
    line = "00"x~copies(size)
    if b >= a then line = line~overlay(rows[r + 1]~substr(a + 1, b - a + 1)~translate("01"x, "00"x), a + 1)
    out~append(line)
  end
  w = .directory~new
  w["left"] = left
  w["top"] = top
  w["size"] = size
  w["pixels"] = out~string
  return w

::method palette class
  /* 0 dark, 1 lit water, 2 dim speck, 3 bright speck */
  return "000000" || "0c2328" || "3e7f86" || "a8e6ea"

/* One still GIF of a window, 4 colours. */
::method gifOf class
  use strict arg w
  size = w["size"]
  gif = .mutableBuffer~new
  gif~append("GIF89a" || .CaptchaGif~le16(size) || .CaptchaGif~le16(size) || "f1"x || "00"x || "00"x)
  gif~append(x2c(self~palette))
  gif~append("2c"x || .CaptchaGif~le16(0) || .CaptchaGif~le16(0) || .CaptchaGif~le16(size) || .CaptchaGif~le16(size) || "00"x)
  gif~append("02"x)
  data = .CaptchaLzw~pack(.array~of(.CaptchaLzw~codes(w["pixels"], 2)), 2)
  pos = 1
  do while pos <= data~length
    chunk = data~substr(pos, 255)
    gif~append(chunk~length~d2c(1) || chunk)
    pos += 255
  end
  gif~append("00"x || ";")
  return gif~string

::method playMillis
  expose ticks tickMs
  return ticks * tickMs


/* ------------------------------------------------------------------ */
/* A live dive: every look is a torch position the server stamps. Judged
 * when the dive is over. */
::class CaptchaCaveRun public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute state get
::attribute detail
::attribute looks get
::attribute score get
::attribute lastLookMs

/* The torch is heavy (dev15, Claude (Sonnet 5.5): "Teleporting lets a bot
 * scan the whole cave"): it glides toward where the page points at no more
 * than maxSpeed px/s, from the middle of the cave at the start. The server
 * draws and judges where the torch is, not where it was asked to be. */
::method track
  expose events
  return events

::method init
  expose game state detail events looks score maxLagMs maxSpeed tx ty tMs
  use strict arg game, maxLagMs = 600, maxSpeed = 240
  tx = game~width / 2
  ty = game~height / 2
  tMs = 0
  self~lastLookMs = -999999
  state = "diving"
  detail = ""
  events = .array~new
  looks = 0
  score = 0

/* A look toward (x, y) arrived at atMs. Returns the torch position after
 * gliding, as an Array (x, y). */
::method look
  expose game events looks state maxSpeed tx ty tMs
  use strict arg x, y, atMs, seq = ""
  if \x~datatype("N") | \y~datatype("N") then return .array~of(tx, ty)
  x = min(max(x, 0), game~width - 1)
  y = min(max(y, 0), game~height - 1)
  if atMs < tMs then atMs = tMs
  reach = maxSpeed * (atMs - tMs) / 1000
  dx = x - tx
  dy = y - ty
  d = .CaptchaRoadMath~sqrt(dx * dx + dy * dy)
  if d > reach & d > 0 then do
    x = tx + dx * reach / d
    y = ty + dy * reach / d
  end
  tx = x
  ty = y
  tMs = atMs
  self~lastLookMs = atMs
  if state \= "diving" then return .array~of(tx, ty)
  events~append(.array~of(atMs, tx, ty))
  looks += 1
  return .array~of(tx, ty)

::method finish
  expose game state detail events score maxLagMs
  use strict arg atMs
  if state \= "diving" then return state
  if atMs < game~playMillis then do
    detail = "the dive is not over"
    return "early"
  end
  best = 0
  r2 = game~onRadius * game~onRadius
  do lag = 0 to maxLagMs by 50
    on = 0
    i = 0
    do k = 0 to game~ticks - 1
      t = k * game~tickMs + game~tickMs % 2 + lag
      do while i < events~items
        if events[i + 1][1] <= t then i += 1
        else leave
      end
      if i = 0 then iterate
      parse value game~fishAt(k) with fx fy
      dx = events[i][2] - fx
      dy = events[i][3] - fy
      if dx * dx + dy * dy <= r2 then on += 1
    end
    best = max(best, on)
  end
  score = best
  secs = format(best * game~tickMs / 1000, , 1)
  if best >= game~needTicks then do
    state = "passed"
    detail = "kept the light on the fish for" secs "s"
  end
  else do
    state = "failed"
    detail = "the light was on the fish for" secs "s (needed" format(game~needTicks * game~tickMs / 1000, , 1) "s)"
  end
  return state

/* How the torch moved, for the log: looks and the spread of its step
 * lengths (a hand varies; a script that steps the same each time does not). */
::method pathNote
  expose events
  if events~items < 3 then return events~items "looks"
  steps = .array~new
  do i = 2 to events~items
    dx = events[i][2] - events[i - 1][2]
    dy = events[i][3] - events[i - 1][3]
    steps~append(.CaptchaRoadMath~sqrt(dx * dx + dy * dy))
  end
  sum = 0
  do s over steps
    sum += s
  end
  mean = sum / steps~items
  var = 0
  do s over steps
    var += (s - mean) * (s - mean)
  end
  sd = .CaptchaRoadMath~sqrt(var / steps~items)
  return events~items "looks, torch step mean" format(mean, , 1) "px sd" format(sd, , 1) "px"
