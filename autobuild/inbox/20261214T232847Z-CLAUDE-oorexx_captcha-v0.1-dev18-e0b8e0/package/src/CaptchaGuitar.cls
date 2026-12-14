/* CaptchaGuitar.cls -- human test 3: the guitar.
 *
 * Architecture: Tom Dyer (14 Dec 2026: "a virtual guitar ... where the user
 * gets to press or hold the string ... it conveniently plays some music ...
 * it strums whilst you finger"). Coding: Claude (Opus 5.5).
 *
 * The page strums on every beat; the player frets the note. A short
 * public-domain tune is dealt, transposed at random, and every note is put
 * at a random one of the positions (string, fret 0-4) that sound its pitch,
 * so a table of known tunes does not give the positions away. The neck is
 * an animated GIF released in chunks on the server's clock (as the road): a
 * ring closes on the next note's position over a second, a filled dot marks
 * the note while it sounds (orange while held over further beats). The page
 * sounds whatever the player holds at each strum, so a right hand plays the
 * tune.
 *
 * Every press, slide and lift is a request stamped by the server on arrival
 * (CaptchaGuitarRun). A strum counts when the target position was held at
 * the strum, within +-60 ms, for a stay of at least minDwellMs: a script
 * cycling through every position in each window does not count. One clock
 * offset within -150..+200 ms for the whole tune (the page's audio starts
 * when the start reply lands). Pass: passShare of the strums.
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaGif.cls"
::requires "CaptchaRoad.cls"

::class CaptchaGuitarGame public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::constant CELLW 40
::constant CELLH 32
::attribute strings get
::attribute frets get
::attribute tickMs get
::attribute beatMs get
::attribute leadInBeats get
::attribute songBeats get
::attribute ticks get
::attribute chunkTicks get
::attribute approachTicks get
::attribute notes get
::attribute tune get
::attribute transpose get
::attribute dwellMs get
::attribute passShare get

/* notes: Array of Directory s (1 = high e, top row), f (0 open .. 4),
 * pitch (MIDI), beat (0-based, in the song), len (beats). */
/* knobs (a Directory, from the site's policy; dev16): beatMs, cueMs,
 * dwellMs, passShare. */
::method init
  expose strings frets tickMs beatMs leadInBeats songBeats ticks chunkTicks approachTicks notes tune transpose dwellMs passShare
  use strict arg entropy, tuneName = "", knobs = (.directory~new)
  strings = 6
  frets = 5
  tickMs = 100
  beatMs = 500
  approachTicks = 10
  dwellMs = 120
  passShare = 0.75
  if knobs~hasIndex("beatMs") then beatMs = knobs["beatMs"]
  if knobs~hasIndex("cueMs") then approachTicks = max(3, knobs["cueMs"] % tickMs)
  if knobs~hasIndex("dwellMs") then dwellMs = knobs["dwellMs"]
  if knobs~hasIndex("passShare") then passShare = knobs["passShare"]
  leadInBeats = 4
  songBeats = 16
  ticks = (leadInBeats + songBeats) * beatMs % tickMs
  chunkTicks = 10
  tunes = self~class~tunes
  if tuneName = "" then pick = tunes[entropy~below(tunes~items)]
  else do
    pick = .nil
    do t over tunes
      if t["name"] = tuneName then pick = t
    end
    if pick == .nil then raise syntax 88.900 array("no tune named" tuneName)
  end
  tune = pick["name"]
  /* a transposition that keeps every note on the neck (MIDI 40..68) */
  lo = 999
  hi = 0
  do item over pick["notes"]~makeArray(" ")
    parse var item p ":" .
    if p = "r" then iterate
    lo = min(lo, p)
    hi = max(hi, p)
  end
  shifts = .array~new
  do t = -12 to 12
    if lo + t >= 40 & hi + t <= 68 then shifts~append(t)
  end
  transpose = shifts[entropy~below(shifts~items)]
  notes = .array~new
  beat = 0
  prev = .nil
  do item over pick["notes"]~makeArray(" ")
    parse var item p ":" len
    if p \= "r" then do
      n = .directory~new
      n["pitch"] = p + transpose
      n["beat"] = beat
      n["len"] = len
      pos = self~place(entropy, n["pitch"], prev)
      n["s"] = pos[1]
      n["f"] = pos[2]
      notes~append(n)
      prev = pos
    end
    beat += len
  end
  if beat \= songBeats then raise syntax 88.900 array("tune" tune "is" beat "beats, not" songBeats)

/* Open-string pitches, string 1 (high e) to 6 (low E): standard tuning. */
::method tuning class
  return .array~of(64, 59, 55, 50, 45, 40)

/* Public-domain tunes, 16 beats each, "midi:beats" ("r" a rest). */
::method tunes class
  list = .array~new
  list~append(self~tuneOf("Ode to Joy (Beethoven)", "64:1 64:1 65:1 67:1 67:1 65:1 64:1 62:1 60:1 60:1 62:1 64:1 64:1 62:1 62:2"))
  list~append(self~tuneOf("Twinkle, Twinkle, Little Star (trad.)", "60:1 60:1 67:1 67:1 69:1 69:1 67:2 65:1 65:1 64:1 64:1 62:1 62:1 60:2"))
  list~append(self~tuneOf("Frere Jacques (trad.)", "60:1 62:1 64:1 60:1 60:1 62:1 64:1 60:1 64:1 65:1 67:2 64:1 65:1 67:2"))
  list~append(self~tuneOf("Amazing Grace (New Britain, 1829)", "62:1 67:2 71:1 67:1 71:2 69:1 67:2 64:1 62:3 r:2"))
  list~append(self~tuneOf("When the Saints Go Marching In (trad.)", "60:1 64:1 65:1 67:4 60:1 64:1 65:1 67:4 r:2"))
  list~append(self~tuneOf("Jingle Bells (Pierpont, 1857)", "64:1 64:1 64:2 64:1 64:1 64:2 64:1 67:1 60:1 62:1 64:4"))
  return list

::method tuneOf class
  use strict arg name, notes
  t = .directory~new
  t["name"] = name
  t["notes"] = notes
  return t

/* A position that sounds pitch, near the previous one when possible. */
::method place
  use strict arg entropy, pitch, prev
  tuning = self~class~tuning
  all = .array~new
  near = .array~new
  do s = 1 to 6
    f = pitch - tuning[s]
    if f < 0 | f > 4 then iterate
    pos = .array~of(s, f)
    all~append(pos)
    if prev \== .nil then if abs(prev[1] - s) + abs(prev[2] - f) <= 3 then near~append(pos)
  end
  if near~items > 0 then return near[entropy~below(near~items)]
  return all[entropy~below(all~items)]

/* Every judged strum: Array of Array (ms from start, s, f). */
::method strums
  expose notes leadInBeats beatMs
  out = .array~new
  do n over notes
    do j = 0 to n["len"] - 1
      out~append(.array~of((leadInBeats + n["beat"] + j) * beatMs, n["s"], n["f"]))
    end
  end
  return out

::method playMillis
  expose ticks tickMs
  return ticks * tickMs

/* ---------------------------- rendering ---------------------------- */

::method palette class
  /* 0 headstock, 1 rosewood, 2 fret wire, 3 nut, 4 string, 5 inlay,
   * 6 ring, 7 note, 8 held note, 9 outline, 10-15 unused */
  return "3b2a1e" || "5a3d2b" || "c9ccd1" || "efe6cf" || "d9b56c" || "e8e2d0" || "ffffff" || "ffd84d" ||,
         "f08a3c" || "1d2433" || "3b2a1e"~copies(6)

/* Markers on string s at tick k: Array of "f,kind,radius" (kind ring,
 * note, held). */
::method markers unguarded
  expose notes leadInBeats beatMs tickMs approachTicks
  use strict arg s, k
  out = .array~new
  per = beatMs % tickMs
  do n over notes
    if n["s"] \= s then iterate
    ts = (leadInBeats + n["beat"]) * per
    te = ts + n["len"] * per
    if k >= ts - approachTicks & k < ts then out~append(n["f"] || ",ring," || (6 + ((ts - k) * 10 + approachTicks - 1) % approachTicks))
    else if k >= ts & k < te then do
      if k < ts + per then out~append(n["f"] || ",note,8")
      else out~append(n["f"] || ",held,8")
    end
  end
  return out

::method stripKey unguarded
  use strict arg s, k
  key = "s" || s
  do m over self~markers(s, k)
    key ||= "|" || m
  end
  return key

/* One string's row of the neck (CELLW*frets x CELLH pixels). */
::method strip unguarded
  expose frets
  use strict arg s, marks
  w = self~CELLW
  h = self~CELLH
  out = .mutableBuffer~new
  do y = 0 to h - 1
    line = self~baseLine(s, y)
    do m over marks
      parse var m f "," kind "," r
      cx = f * w + w % 2
      dy = y - h % 2
      if kind = "ring" then do
        ho = self~half(r + 1, dy)
        if ho >= 0 then do
          under = line
          line = line~overlay("06"x~copies(2 * ho + 1), max(1, cx - ho + 1))
          hi = self~half(r - 1, dy)
          if hi >= 0 then line = line~overlay(under~substr(max(1, cx - hi + 1), 2 * hi + 1), max(1, cx - hi + 1))
        end
      end
      else do
        if kind = "note" then colour = "07"x
        else colour = "08"x
        ho = self~half(r + 1, dy)
        if ho >= 0 then line = line~overlay("09"x~copies(2 * ho + 1), max(1, cx - ho + 1))
        hi = self~half(r, dy)
        if hi >= 0 then line = line~overlay(colour~copies(2 * hi + 1), max(1, cx - hi + 1))
      end
    end
    out~append(line~left(frets * w))
  end
  return out~string

/* Half-width of a disc of radius r at vertical distance dy, or -1. */
::method half unguarded
  expose halves
  use strict arg r, dy
  if var("halves") = 0 then halves = .directory~new
  key = r || "," || dy
  if halves~hasIndex(key) then return halves[key]
  if abs(dy) > r then v = -1
  else v = trunc(.CaptchaRoadMath~sqrt(r * r - dy * dy))
  halves[key] = v
  return v

::method baseLine unguarded
  expose frets baseLines
  use strict arg s, y
  if var("baseLines") = 0 then baseLines = .directory~new
  key = s || "," || y
  if baseLines~hasIndex(key) then return baseLines[key]
  w = self~CELLW
  h = self~CELLH
  line = "00"x~copies(w) || "01"x~copies((frets - 1) * w)
  line = line~overlay("03"x~copies(4), w + 1)                 /* the nut */
  do f = 2 to frets - 1
    line = line~overlay("02"x~copies(2), f * w + 1)           /* fret wires */
  end
  /* inlay at the third fret, between strings 3 and 4 */
  if s = 3 then dy = y - h
  else if s = 4 then dy = y + 1
  else dy = 99
  hw = self~half(4, dy)
  if hw >= 0 then line = line~overlay("05"x~copies(2 * hw + 1), 3 * w + w % 2 - hw + 1)
  /* the string: thicker for the wound strings */
  if y = h % 2 | (s >= 4 & y = h % 2 - 1) then line = "04"x~copies(frets * w)~overlay(line~substr(w + 1, 4), w + 1)
  baseLines[key] = line
  return line

/* Animated GIF of count ticks from fromTick: the first frame is the whole
 * neck; later frames redraw the span of strings that changed. */
::method gif unguarded
  expose strings frets tickMs ticks coded
  use strict arg fromTick = 0, count = (self~ticks)
  if var("coded") = 0 then coded = .directory~new
  w = frets * self~CELLW
  h = strings * self~CELLH
  gif = .mutableBuffer~new
  gif~append("GIF89a" || .CaptchaGif~le16(w) || .CaptchaGif~le16(h) || "f3"x || "00"x || "00"x)
  gif~append(x2c(self~class~palette))
  last = min(ticks, fromTick + count) - 1
  prevKeys = .array~new
  do k = fromTick to last
    keys = .array~new
    do s = 1 to strings
      keys[s] = self~stripKey(s, k)
    end
    if k = fromTick then do
      a = 1
      b = strings
    end
    else do
      a = 0
      b = 0
      do s = 1 to strings
        if keys[s] \== prevKeys[s] then do
          if a = 0 then a = s
          b = s
        end
      end
      if a = 0 then do                                     /* nothing moved: keep time */
        a = 1
        b = 1
      end
    end
    parts = .array~new
    do s = a to b
      parts~append(self~stripCodes(coded, s, k, keys[s]))
    end
    gif~append(self~frame(0, (a - 1) * self~CELLH, w, (b - a + 1) * self~CELLH, parts, tickMs))
    prevKeys = keys
  end
  gif~append(";")
  return gif~string

::method stripCodes unguarded
  use strict arg coded, s, k, key
  if coded~hasIndex(key) then return coded[key]
  coded[key] = .CaptchaLzw~codes(self~strip(s, self~markers(s, k)), 4)
  return coded[key]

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
/* A live tune: one request per press, slide and lift, stamped on arrival.
 * The fretting hand holds one position at a time (a press elsewhere is a
 * slide). Judged when the tune is over. */
::class CaptchaGuitarRun public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute state get
::attribute detail
::attribute moves get
::attribute score get
::attribute held get

::method init
  expose game state detail events moves pending score held windowMs minDwellMs passShare earlyMs lateMs
  use strict arg game, earlyMs = 150, lateMs = 200, windowMs = 60, minDwellMs = 120, passShare = 0.75
  state = "playing"
  detail = ""
  events = .array~of(.array~of(0, 0, 0))
  moves = 0
  pending = .directory~new
  score = 0
  held = "none"

/* Event number seq: kind "hold" (s, f) or "lift", arrived at atMs. */
::method arrive
  expose pending moves state
  use strict arg seq, kind, s, f, atMs
  if state \= "playing" then return state
  if seq <= moves then return state
  if pending~items > 50 then do
    state = "failed"
    self~detail = "too many events out of order"
    return state
  end
  pending[seq] = .array~of(kind, s, f, atMs)
  do while pending~hasIndex(moves + 1)
    e = pending[moves + 1]
    pending~remove(moves + 1)
    moves += 1
    self~apply(e[1], e[2], e[3], e[4])
  end
  return state

::method apply
  expose game events held phases
  use strict arg kind, s, f, atMs
  last = events[events~items]
  if atMs < last[1] then atMs = last[1]
  if atMs > game~playMillis + 1000 then return
  if var("phases") = 0 then phases = .array~new
  if kind = "hold" then do
    if \s~datatype("W") | \f~datatype("W") then return
    if s < 1 | s > game~strings | f < 0 | f > game~frets - 1 then return
    events~append(.array~of(atMs, s, f))
    held = s || "," || f
    phases~append(atMs // game~beatMs)
  end
  else do
    events~append(.array~of(atMs, 0, 0))
    held = "none"
  end

/* Judge the tune once it is over (atMs: server ms since start). */
::method finish
  expose game state detail events score earlyMs lateMs passShare
  use strict arg atMs
  if state \= "playing" then return state
  if atMs < game~playMillis then do
    detail = "the tune is still playing"
    return "early"
  end
  strums = game~strums
  best = -1
  do o = -earlyMs to lateMs by 10
    hits = 0
    do st over strums
      if self~sounded(st[1] + o, st[2], st[3], atMs) then hits += 1
    end
    best = max(best, hits)
  end
  score = best
  need = trunc(strums~items * passShare + 0.999)
  if best >= need then do
    state = "passed"
    detail = "played" best "of" strums~items "strums right:" game~tune
  end
  else do
    state = "failed"
    detail = "played" best "of" strums~items "strums right (needed" need || ")"
  end
  return state

/* Was (s, f) held within windowMs of t, for a stay of minDwellMs or more? */
::method sounded
  expose events windowMs minDwellMs
  use strict arg t, s, f, endMs
  do i = 1 to events~items
    e = events[i]
    if e[2] \= s | e[3] \= f then iterate
    from = e[1]
    if i < events~items then upto = events[i + 1][1]
    else upto = endMs
    if upto - from < minDwellMs then iterate
    if from <= t + windowMs & upto > t - windowMs then return .true
  end
  return .false

/* Where the presses fell within the beat, for the log (as the road). */
/* The circular spread of the presses within the beat (ms), or -1 for
 * fewer than three presses. */
::method phaseSpread
  expose game phases
  if var("phases") = 0 then return -1
  if phases~items < 3 then return -1
  sx = 0
  sy = 0
  t = game~beatMs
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
  return phases~items "presses, phase spread" format(self~phaseSpread, , 0) "ms" "of" game~beatMs
