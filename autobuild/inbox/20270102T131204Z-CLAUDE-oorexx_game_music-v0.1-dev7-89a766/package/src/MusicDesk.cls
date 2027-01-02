/* MusicDesk.cls -- the mixing desk: what a record has and a row of notes has not.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     desk = .MusicDesk~new(44100, "STUDIO")                -- PLAIN CONCERT STUDIO TAPE CHIP ARENA
     desk~strip("BASS", left, right)                       -- one instrument: filter, equaliser, compressor, warmth, width
     desk~space(left, right, sendLeft, sendRight, rings)   -- the walls nearest, then the room
     desk~master(left, right)                              -- all of them: glue, warmth, air, a limiter that sees ahead
   The compressors set themselves by the first thing they hear and then stay so: music in parts of two bars must
   not change its level from part to part.  One desk for one piece, or for one layer of it.
   All loops are the kernel's (MusicKernel.cls).                                                              */
::class MusicDesk public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::constant PI 3.14159265
::attribute manner get
::attribute report get                   -- lines: what each strip did
::method names class
  return "PLAIN CONCERT STUDIO TAPE CHIP ARENA"
::method forStyle class
  use strict arg style
  return "STUDIO CONCERT CONCERT TAPE STUDIO CHIP"~word(wordPos(style~upper, "GAME CLASSICAL BAROQUE LOUNGE FOLK CHIP"))
::method init
  expose rate manner kernel settings report strips press glue warmth air space aim wide
  use strict arg rate, manner = "STUDIO"
  manner = manner~upper
  if wordPos(manner, self~class~names) == 0 then raise syntax 93.900 array("There is no desk" manner)
  kernel = .MusicKernel~current
  settings = .directory~new; report = .array~new
  /*                PLAIN CONCERT STUDIO TAPE CHIP ARENA */
  i = wordPos(manner, self~class~names)
  press  = "0    0.25    1      1.1  0.5    1"~word(i)    -- how much of each strip's compression
  glue   = "0    0.06    0.38   0.42 0.2    0.2"~word(i)    -- slope of the one on everything: 0.5 is two to one
  warmth = "0    0.35    1      1.9  0    0.5"~word(i)      -- of the strips and of the whole
  air    = "0    3.5     3.5    1.5  0    3.5"~word(i)      -- dB from 9 kHz up
  aim    = "0    0.085   0.125  0.12 0.085    0.13"~word(i)  -- the mean strength of the whole: about -19 LUFS for a concert, -15 for a record
  wide   = "1    0.8     1      1    1    1"~word(i)
  space  = "0    1.25    1      0.9  0.5    1.25"~word(i)
  /* hp: what is under it goes; peaks: Hz, width, dB; slope of the compressor; drive; spread */
  strips = .directory~new
  strips~bass = "hp 32 peak 85 1 2 peak 280 1 -3.5 peak 850 1.2 2.5 squeeze 0.72 drive 1.5"
  strips~chipbass = "hp 32 squeeze 0.3"
  strips~kick = "hp 30 peak 62 1.3 2 peak 340 1 -5 peak 3400 1 4 squeeze 0.5 drive 1.5"
  strips~snare = "hp 90 peak 200 1.2 1.5 peak 650 1.5 -2.5 peak 5200 0.8 3 squeeze 0.55 drive 1.5"
  do name over "TOM FLOORTOM TAIKO BODHRAN"~subWords
    strips[name] = "hp 40 peak 90 1 1.5 peak 380 1 -3.5 peak 3200 1 3 squeeze 0.5 drive 1.5 spread 0.15"
  end
  strips~timpani = "hp 40 peak 320 1 -2 squeeze 0.3 drive 1.1"
  do name over "HAT OPENHAT SHAKER RIDE CRASH SWELL TAMBOURINE TRIANGLE BRUSH"~subWords
    strips[name] = "hp 320 peak 3000 1 -2 shelf 9000 1.5 squeeze 0.25 spread 0.25"
  end
  do name over "GUITAR STEELGUITAR HARP"~subWords
    strips[name] = "hp 85 peak 230 1 -3 peak 2800 0.9 2 shelf 8000 1.5 squeeze 0.5 drive 1.15 spread 0.3"
  end
  strips~piano = "hp 45 peak 260 0.9 -2.5 peak 2600 0.8 2 shelf 8000 2 squeeze 0.4 drive 1.1 spread 0.45"
  strips~epiano = "hp 60 peak 300 1 -2 peak 1800 1 1.5 squeeze 0.5 drive 1.7 chorus 0.35 spread 0.2"
  strips~harpsichord = "hp 90 peak 3500 1 -1.5 squeeze 0.25 spread 0.35"
  strips~organ = "hp 45 peak 350 1 -2 drive 1.2 chorus 0.2 spread 0.2"
  strips~cleanguitar = "hp 100 peak 300 1 -2.5 peak 3000 0.9 2.5 shelf 8000 2 squeeze 0.55 drive 1.2 chorus 0.55 echo 0.14 spread 0.35"
  if manner == "ARENA" then do            -- a big place has a big floor
    strips~bass = "hp 30 peak 65 0.6 10 peak 125 0.9 4 peak 280 1 -3.5 peak 850 1.2 3 squeeze 0.72 drive 1.7"
    strips~kick = "hp 30 peak 60 1 7 peak 340 1 -5 peak 3400 1 4 squeeze 0.5 drive 1.5"
  end
  strips~powerleft = "hp 70 amp MEASURED 40 peak 160 0.8 8 peak 900 0.7 -4 peak 3800 0.8 2.5"
  strips~powerright = "hp 70 amp MEASURED 34 peak 180 0.8 8 peak 800 0.7 -4 peak 3400 0.8 2.5"
  strips~leadguitar = "hp 100 peak 800 1 3 amp MEASURED 26 peak 350 0.8 3 peak 1300 0.7 -2 peak 3400 0.8 2 squeeze 0.3 echo 0.26 spread 0.2"
  strips~voice = "hp 120 peak 280 1 -2 peak 1400 0.8 -4.5 peak 4800 0.8 3 shelf 8000 5 squeeze 0.6 drive 1.25 echo 0.13"
  strips~voices = "hp 170 peak 350 0.9 -3 peak 1400 0.8 -2 shelf 8000 5 squeeze 0.6 drive 1.2 chorus 0.22 spread 0.3"
  do name over "STRINGS SPICCATO CHOIR CHOIROO"~subWords
    strips[name] = "hp 95 peak 420 0.9 -2 peak 2700 1 -1 shelf 7500 2.5 squeeze 0.35 drive 1.1 chorus 0.14 spread 0.2"
  end
  do name over "VIOLIN CELLO"~subWords
    strips[name] = "hp 60 peak 420 1 -1.5 peak 2900 1.2 -1.5 shelf 8000 2 squeeze 0.4 drive 1.1 spread 0.15"
  end
  do name over "HORN TRUMPET TROMBONES"~subWords
    strips[name] = "hp 60 peak 450 1 -1.5 peak 2400 0.9 1 squeeze 0.45 drive 1.3 spread 0.15"
  end
  do name over "SAX CLARINET OBOE FLUTE"~subWords
    strips[name] = "hp 110 peak 500 1 -1 peak 2500 0.9 1.5 squeeze 0.55 drive 1.3 echo 0.16 spread 0.12"
  end
  do name over "VIBRAPHONE MARIMBA CELESTA GLOCKENSPIEL BELL"~subWords
    strips[name] = "hp 90 peak 350 1 -1.5 shelf 8000 1.5 squeeze 0.35 echo 0.12 spread 0.35"
  end
::method sendOf                          -- how much of an instrument goes to the room
  expose space manner
  use strict arg name
  select
    when manner == "ARENA" & wordPos(name, "SNARE TOM FLOORTOM") > 0 then send = 1.5
    when wordPos(name, "POWERLEFT POWERRIGHT") > 0 then send = 0.4
    when wordPos(name, "LEADGUITAR VOICES") > 0 then send = 1.2
    when name == "VOICE" then send = 0.7
    when wordPos(name, "BASS CHIPBASS KICK") > 0 then send = 0.12
    when wordPos(name, "HAT OPENHAT SHAKER BRUSH") > 0 then send = 0.45
    when wordPos(name, "STRINGS CHOIR CHOIROO HORN BELL CELESTA HARP TIMPANI") > 0 then send = 1.3
    when wordPos(name, "SNARE RIM PIANO EPIANO GUITAR STEELGUITAR") > 0 then send = 0.75
    otherwise send = 1
  end
  return send * space

/*----------------------------------------------------------------------------*/
::method strip
  expose rate kernel strips press warmth manner settings report
  use strict arg name, left, right = .nil
  name = name~upper
  if manner == "PLAIN" then return
  words = "hp 50"
  if strips~hasIndex(name) then words = strips[name]
  echo = 0; chorus = 0; spread = 0; drive = 1; slope = 0
  do while words \== ""
    parse var words what a words
    select case what
      when "hp" then self~cutBelow(left, right, a)
      when "peak" then do
        parse var words q dB words
        self~peak(left, right, a, q, dB)
      end
      when "shelf" then do
        parse var words dB words
        self~shelf(left, right, a, dB)
      end
      when "amp" then do
        parse var words drives words
        self~amp(left, right, drives, a)
      end
      when "squeeze" then slope = a * press
      when "drive" then drive = 1 + (a - 1) * warmth
      when "chorus" then chorus = a
      when "echo" then echo = a
      otherwise spread = a
    end
  end
  slow = 0.16
  quick = 0.012                           -- an attack gets through: that is what makes it an attack
  if slope > 0 then self~compress(name, left, right, min(0.85, slope), 0.3, quick, slow)
  if drive > 1.01 then self~warm(left, right, drive)
  if right \== .nil then do
    if chorus > 0 then self~double(left, right, chorus, 0.013, 0.0022, 0.55)
    if spread > 0 then self~double(left, right, spread * 0.5, 0.019, 0.0007, 0.21)
  end
  if manner \== "CHIP" then if echo > 0 then self~echo(left, right, echo)
::method pairs private                   -- the sides that there are
  use strict arg left, right
  if right == .nil then return .array~of(left)
  return .array~of(left, right)
::method cutBelow                        -- twelve dB an octave
  expose rate kernel
  use strict arg left, right, hertz
  w = 2 * self~PI * hertz / rate
  c = rxCalcCos(w, 9, "R"); alpha = rxCalcSin(w, 9, "R") / 1.41421356; a0 = 1 + alpha
  b = (1 + c) / 2 / a0
  do side over self~pairs(left, right)
    kernel~biquad(side, b, -2 * b, b, -2 * c / a0, (1 - alpha) / a0)
  end
::method cutAbove private
  expose rate kernel
  use strict arg side, hertz, q
  w = 2 * self~PI * min(hertz, rate * 0.42) / rate
  c = rxCalcCos(w, 9, "R"); alpha = rxCalcSin(w, 9, "R") / (2 * q); a0 = 1 + alpha
  b = (1 - c) / 2 / a0
  kernel~biquad(side, b, 2 * b, b, -2 * c / a0, (1 - alpha) / a0)
::method peak
  expose rate kernel
  use strict arg left, right, hertz, q, dB
  if hertz > rate * 0.45 then return
  w = 2 * self~PI * hertz / rate
  g = rxCalcPower(10, dB / 40, 9)
  c = rxCalcCos(w, 9, "R"); alpha = rxCalcSin(w, 9, "R") / (2 * q); a0 = 1 + alpha / g
  do side over self~pairs(left, right)
    kernel~biquad(side, (1 + alpha * g) / a0, -2 * c / a0, (1 - alpha * g) / a0, -2 * c / a0, (1 - alpha / g) / a0)
  end
::method shelf                           -- from HERTZ up
  expose rate kernel
  use strict arg left, right, hertz, dB
  if hertz > rate * 0.42 then return
  w = 2 * self~PI * hertz / rate
  a = rxCalcPower(10, dB / 40, 9); root = 2 * rxCalcSqrt(a, 9) * rxCalcSin(w, 9, "R") * 0.70710678
  c = rxCalcCos(w, 9, "R")
  a0 = (a + 1) - (a - 1) * c + root
  do side over self~pairs(left, right)
    kernel~biquad(side, a * ((a + 1) + (a - 1) * c + root) / a0, -2 * a * ((a - 1) + (a + 1) * c) / a0, a * ((a + 1) + (a - 1) * c - root) / a0, -
      2 * ((a - 1) - (a + 1) * c) / a0, ((a + 1) - (a - 1) * c - root) / a0)
  end
::method strength private                -- the power of the loudest fifth of a second
  expose rate kernel
  use strict arg left, right
  size = rate % 5
  p = kernel~loudest(left, size)
  if right \== .nil then p = max(p, kernel~loudest(right, size))
  return p / size
::method compress                        -- UNDER: the threshold, as a part of the loudest power there is
  expose rate kernel settings report
  use strict arg name, left, right, slope, under, attack, release
  up = rxCalcExp(-1 / (attack * rate), 9); down = rxCalcExp(-1 / (release * rate), 9)
  first = \settings~hasIndex(name)
  if first then do
    p = self~strength(left, right)
    if p = 0 then return
    settings[name] = .array~of(p * under, 1)
  end
  parse value settings[name]~makeString("L", " ") with threshold makeup
  start = kernel~envelope(left, right, up, down)            -- as if the music had been going round already
  pull = kernel~squeeze(left, right, threshold, slope, up, down, makeup, start)
  if first then do                       -- as loud as before: what it gives is the quiet parts coming up
    after = self~strength(left, right)
    if after > 0 then makeup = rxCalcSqrt(p / after, 9)
    settings[name][2] = makeup
    do side over self~pairs(left, right)
      kernel~line(side, 0, side~items, makeup, 0)
    end
    report~append(name "compressed by up to" pull~format(, 1) "dB, made up by" (20 * rxCalcLog10(makeup, 9))~format(, 1) "dB")
  end
::method warm
  expose rate kernel settings
  use strict arg left, right, drive
  slot = "WARM" drive
  if \settings~hasIndex(slot) then do    -- so driven that the loudest part is just bent
    p = self~strength(left, right)
    if p = 0 then return
    settings[slot] = 0.33 * drive / rxCalcSqrt(p, 9)
  end
  do side over self~pairs(left, right)
    kernel~warm(side, settings[slot], 0.12)
    kernel~highPass(side, rxCalcExp(-2 * self~PI * 12 / rate, 9))      -- it leans: what stands still is taken off again
  end
/* A guitar amplifier: two valves one after the other, and a loudspeaker that is bright up to some kHz and then falls off a
   cliff.  It hears the chord as one sound, so the notes of it beat against each other, and a string that dies away is held up.
   AMPS: what is cut below before the first valve, its drive and lean, what is cut below between them, the second's drive
   and lean, the cliff in Hz; then the tone.  MEASURED was fitted to a recording of a real one (evidence/measured.txt); the others are
   kinds of amplifier by the coder's choice, and no maker's: GLASS clean and bright, TWEED small, warm and early to break up, STACK
   loud with its voice in the upper middle, MODERN tight and scooped, with the most of everything.                     */
::method ampNames class
  return "MEASURED GLASS TWEED STACK MODERN"
::method ampOf private
  use strict arg name
  select case name
    when "MEASURED" then return "20 1 0.18 90 1.4 -0.1 4900"
    when "GLASS" then return "60 0.03 0.1 40 0.03 0 6200 peak 110 0.9 3 peak 500 0.7 -5 peak 3300 0.8 4"
    when "TWEED" then return "40 0.12 0.35 70 0.16 -0.2 4200 peak 130 0.9 3 peak 750 0.8 3"
    when "STACK" then return "100 0.9 0.2 120 1.5 -0.15 5200 peak 120 1.1 6 peak 400 1 -3 peak 1700 0.9 3 peak 3600 1 2"
    when "MODERN" then return "150 2 0.1 160 2.2 -0.05 5600 peak 105 1.2 9 peak 700 0.7 -7 peak 3900 0.9 4"
    otherwise raise syntax 93.900 array("There is no amplifier" name || "; there are" self~class~ampNames)
  end
::method plug                            -- an instrument into another amplifier; what the strip does after it stays
  expose strips
  use strict arg instrument, name
  instrument = instrument~upper; name = name~upper
  self~ampOf(name)                       -- there is one, or an error
  if \strips~hasIndex(instrument) then raise syntax 93.900 array("There is no amplifier on" instrument)
  parse value strips[instrument] with "amp " . drive rest
  if drive == "" then raise syntax 93.900 array("There is no amplifier on" instrument)
  after = ""
  do i = 1 to rest~words
    if wordPos(rest~word(i), "squeeze echo spread chorus") > 0 then after = after rest~word(i) rest~word(i + 1)
  end
  strips[instrument] = "hp 60 amp" name drive after
::method amp
  expose rate kernel settings
  use strict arg left, right, drive, name = "MEASURED"
  parse value self~ampOf(name) with tight one leanOne between two leanTwo cliff tone
  slot = "AMP" name drive
  if \settings~hasIndex(slot) then do
    p = self~strength(left, right)
    if p = 0 then return
    settings[slot] = .array~of(0.33 * drive / rxCalcSqrt(p, 9), 0)
  end
  dull = rxCalcExp(-2 * self~PI * 6500 / rate, 9)
  do side over self~pairs(left, right)
    if tight > 20 then kernel~highPass(side, rxCalcExp(-2 * self~PI * tight / rate, 9))
    kernel~lowPass(side, dull)
    kernel~warm(side, settings[slot][1] * one, leanOne)
    kernel~highPass(side, rxCalcExp(-2 * self~PI * between / rate, 9))
    kernel~warm(side, settings[slot][1] * two, leanTwo)
    do q over .array~of(0.518, 0.707, 1.932)               -- thirty-six dB an octave
      self~cutAbove(side, cliff, q)
    end
    kernel~highPass(side, rxCalcExp(-2 * self~PI * 60 / rate, 9))
  end
  do while tone \== ""
    parse var tone . hertz q dB tone
    self~peak(left, right, hertz, q, dB)
  end
  if settings[slot][2] = 0 then settings[slot][2] = rxCalcSqrt(p / max(1E-12, self~strength(left, right)), 9)
  do side over self~pairs(left, right)
    kernel~line(side, 0, side~items, settings[slot][2], 0)
  end
::method double                          -- each side hears the other a little late and a little astray
  expose rate kernel
  use strict arg left, right, g, late, deep, speed
  wasLeft = kernel~copy(left, 1); wasRight = kernel~copy(right, 1)
  turn = 4096 * speed / rate
  kernel~chorus(wasRight, left, late * rate, deep * rate, turn, 0, g)
  kernel~chorus(wasLeft, right, late * 1.13 * rate, deep * rate, turn * 1.07, 1400, g)
::method echo                            -- twice, from side to side, each duller than the last
  expose rate kernel
  use strict arg left, right, g
  a = kernel~copy(left, 1)
  other = left
  if right \== .nil then do
    kernel~mix(a, right, 0, 0, left~items, 1)
    other = right
  end
  kernel~highPass(a, rxCalcExp(-2 * self~PI * 300 / rate, 9))
  kernel~lowPass(a, rxCalcExp(-2 * self~PI * 2600 / rate, 9))
  at = (0.27 * rate) % 1
  n = left~items
  if n > at then kernel~mix(other, a, at, 0, n - at, g)
  if n > 2 * at then kernel~mix(left, a, 2 * at, 0, n - 2 * at, g * 0.4)

/*----------------------------------------------------------------------------*/
/* SEND is what goes to the room.  Nearest walls first: six of them, by turns left and right; then the tail. */
::method space
  expose rate kernel
  use strict arg left, right, sendLeft, sendRight, wet, rings
  n = left~items
  k = kernel~copy(sendLeft, 0.5)
  if sendRight \== .nil then kernel~mix(k, sendRight, 0, 0, n, 0.5)
  kernel~lowPass(k, rxCalcExp(-2 * self~PI * 5200 / rate, 9))
  kernel~highPass(k, rxCalcExp(-2 * self~PI * 160 / rate, 9))
  i = 0
  do line over .array~of("11.3 .8", "15.9 .74", "21.7 .6", "27.1 .55", "35.9 .42", "43.3 .36")
    parse var line ms g
    at = (ms * rate / 1000) % 1
    i = i + 1
    side = left
    if right \== .nil then if i // 2 == 0 then side = right
    if n > at then kernel~mix(side, k, at, 0, n - at, g * wet * 0.55)
  end
  self~tail(sendLeft, sendRight, wet, rings)
  kernel~mix(left, sendLeft, 0, 0, n, 1)
  if right \== .nil then kernel~mix(right, sendRight, 0, 0, n, 1)
/* Four delays that feed each other, each losing its treble as it goes round.  What comes back from a room has
   little above 5 kHz, so it is worked at a quarter of 44100.                                                */
::method tail private
  expose rate kernel
  use strict arg left, right, wet, rings
  k = max(1, rate % 11000)
  r = rate / k
  sizes = (r * 0.0297) % 1 (r * 0.0371) % 1 (r * 0.0437) % 1 (r * 0.0533) % 1
  g = ""
  do s over sizes~subWords
    g = g rxCalcExp(-6.9078 * s / r / rings, 9)
  end
  kernel~room(left, right, k, sizes (r * 0.0083) % 1 (r * 0.0127) % 1 (r * 0.017) % 1, g, wet)

/*----------------------------------------------------------------------------*/
::method master                          -- LOUD: how high the peaks may stand.  LEVEL: 1, or less for a quiet piece
  expose rate kernel glue warmth air manner report settings aim wide
  use strict arg left, right = .nil, loud = 0.89, level = 1
  if manner == "PLAIN" then return
  self~cutBelow(left, right, 28)
  if glue > 0 then self~compress("MASTER", left, right, glue, 0.4, 0.03, 0.25)
  if air \= 0 then self~shelf(left, right, 9000, air)
  if warmth > 0 then self~warm(left, right, 1 + 0.25 * warmth)
  if right \== .nil then if wide \= 1 then kernel~width(left, right, wide)
  if \settings~hasIndex("LOUD") then do
    p = kernel~power(left, left~items) * 7 / left~items
    if right \== .nil then p = (p + kernel~power(right, right~items) * 7 / right~items) / 2
    if p = 0 then return
    settings~loud = aim * level / rxCalcSqrt(p, 9)
    report~append("level:" (20 * rxCalcLog10(settings~loud, 9))~format(, 1) "dB")
  end
  do side over self~pairs(left, right)
    kernel~line(side, 0, side~items, settings~loud, 0)
  end
  least = kernel~limit(left, right, loud, (rate * 0.0015) % 1, rxCalcExp(-1 / (0.08 * rate), 9))
  report~append("limiter:" (20 * rxCalcLog10(least, 9))~format(, 1) "dB at most")

::requires "MusicKernel.cls"
::requires "rxmath" LIBRARY
