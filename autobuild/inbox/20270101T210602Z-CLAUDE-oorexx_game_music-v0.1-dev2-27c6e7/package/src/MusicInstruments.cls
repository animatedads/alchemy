/* MusicInstruments.cls -- the instruments, each a model of how the thing makes its sound.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     band = .MusicInstruments~new(44100)
     samples = band~note("CELLO", 48, 1.5, 0.7)      -- name, MIDI note, seconds held, strength 0 to 1
     samples = band~note("KICK", 0, 0, 0.9)          -- a drum has no note and no length

   The families, and what each one is:
     MusicPlucked  a string as a loop of delay: two planes of movement, a pluck of a given width at a
                   given place, losses set from ring times at two pitches, a body that resonates
     MusicStruck   stiff strings under a hammer: partials that are sharp, a harder blow is brighter,
                   a fast decay and a slow one in each
     MusicBar      bars, bells: the partials of a free bar, tuned or not, under a mallet
     MusicBowed    a string that a bow drags and lets slip once in each turn (Helmholtz's motion): what
                   it does to the bridge, the width of the slip, the ripple of the bow's place, then the body
     MusicBrass    the wave in the tube grows steep as it is played louder (Fubini's solution)
     MusicReed     a reed that closes as the pressure on it grows, on a tube closed at one end
     MusicFlute    a jet that swings over an edge that is not in its middle; the breath is heard through
                   the tube
     MusicVoice    pulses of the throat through the five resonances of a vowel; several singers
     MusicDrum     skins that drop in pitch, wires, plates
   A loop with a reed in it does not sound where the sum says: it is played for a moment, measured,
   and put right (tune).
   Tried first and put away: the bow and the jet as loops with friction and a cubic.  Measured, the
   violin jumped to its octave from D5 up and the flute had odd partials only, as a clarinet has.    */

::requires "rxmath" LIBRARY

/*----------------------------------------------------------------------------*/
::class MusicInstruments public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute rate get
::method init
  expose rate all
  use strict arg rate = 44100
  if \rate~datatype("W") then raise syntax 93.900 array("The rate is a whole number, not" rate)
  if rate < 11025 | rate > 48000 then raise syntax 93.900 array("The rate is 11025 to 48000, not" rate)
  all = .directory~new
  /* plucked: softness of the pluck in ms, place on the string, ring in s at 110 Hz and at 3 kHz, side plane, body, loudness */
  all["GUITAR"] = .MusicPlucked~new(rate, 0.5, 0.19, 4.5, 0.55, 0.5, "102 30 0.5 204 25 0.5 390 18 0.3 820 9 0.2", 1)
  all["STEELGUITAR"] = .MusicPlucked~new(rate, 0.2, 0.13, 7, 1.3, 0.6, "98 28 0.4 196 24 0.4 430 15 0.25 2400 4 0.25", 1)
  all["HARP"] = .MusicPlucked~new(rate, 0.5, 0.4, 6, 0.8, 0.4, "160 10 0.3 310 9 0.25", 1)
  all["BASS"] = .MusicPlucked~new(rate, 1.1, 0.22, 3.2, 0.3, 0.6, "62 12 0.5 105 12 0.5 220 9 0.2", 1)
  all["PIZZICATO"] = .MusicPlucked~new(rate, 0.7, 0.27, 0.9, 0.16, 0.3, "280 14 0.5 460 12 0.5 1100 6 0.3", 1)
  all["HARPSICHORD"] = .MusicPlucked~new(rate, 0.12, 0.11, 4, 1.1, 0.5, "210 14 0.3 470 10 0.3 1300 6 0.25 3100 4 0.25", 0.8, 0.6)
  all["PIANO"] = .MusicStruck~new(rate)
  /* bars: partials as ratio, strength, ring; ring of the lowest at 440 Hz; mallet; shake */
  all["MARIMBA"] = .MusicBar~new(rate, "1 1 1 3.98 0.55 0.3 10.1 0.25 0.14 17.5 0.04 0.06", 0.9, 1500, 0)
  all["VIBRAPHONE"] = .MusicBar~new(rate, "1 1 1 4 0.22 0.5 10 0.07 0.25", 4.5, 1900, 5.2)
  all["GLOCKENSPIEL"] = .MusicBar~new(rate, "1 1 1 2.756 0.45 0.6 5.404 0.25 0.35 8.933 0.12 0.2", 4, 7000, 0)
  all["CELESTA"] = .MusicBar~new(rate, "1 1 1 4 0.16 0.5 6.7 0.06 0.3", 2.4, 3500, 0)
  all["BELL"] = .MusicBar~new(rate, "0.5 0.5 1.6 1 0.7 1 1.183 0.55 0.8 1.506 0.3 0.6 2 1 0.55 2.514 0.3 0.4 2.662 0.25 0.35 3.011 0.5 0.4 4.166 0.5 0.3 5.433 0.35 0.22", 7, 3800, 0)
  /* bowed: bow's place, body, players, shake in cents, seconds to full */
  all["VIOLIN"] = .MusicBowed~new(rate, 0.11, "275 12 0.5 460 10 0.7 700 6 0.4 1100 5 0.4 2500 2.5 0.9 4200 3 0.35", 1, 15, 0.07)
  all["CELLO"] = .MusicBowed~new(rate, 0.12, "98 12 0.5 180 10 0.7 290 8 0.5 600 5 0.5 1400 3 0.6 2300 3 0.35", 1, 12, 0.09)
  all["STRINGS"] = .MusicBowed~new(rate, 0.14, "180 6 0.5 330 6 0.6 560 5 0.5 1200 3 0.5 2600 2 0.6", 4, 11, 0.16)
  all["SPICCATO"] = .MusicBowed~new(rate, 0.1, "180 6 0.5 330 6 0.6 560 5 0.5 1200 3 0.6 2600 2 0.7", 3, 0, 0.014)
  /* brass: steepness when soft and when loud, bell's corner in Hz, seconds to full, players */
  all["HORN"] = .MusicBrass~new(rate, 0.3, 0.85, 170, 0.055, 2)
  all["TRUMPET"] = .MusicBrass~new(rate, 0.5, 0.97, 900, 0.03, 1)
  all["TROMBONES"] = .MusicBrass~new(rate, 0.35, 0.96, 420, 0.045, 3)
  all["CLARINET"] = .MusicReed~new(rate)
  all["FLUTE"] = .MusicFlute~new(rate)
  /* reeds on a cone: how much of the turn the reed is open, resonances, air, seconds to full, scoop in cents */
  all["OBOE"] = .MusicCone~new(rate, 0.16, "1050 5 1 2950 7 0.7 4500 5 0.25", 0.02, 0.035, 8, 0.25)
  all["SAX"] = .MusicCone~new(rate, 0.3, "620 3 0.9 1150 4 0.7 1900 4 0.4 3100 4 0.25", 0.09, 0.055, 55, 0.5)
  /* wheels and pipes: strength of partials 1, 2, 3 ...; shake in cents */
  all["ORGAN"] = .MusicPipes~new(rate, "1 0.55 0.18 0.3 0.05 0.1 0 0.1", 0, 0.05)
  all["EPIANO"] = .MusicTine~new(rate)
  all["PULSE"] = .MusicPulse~new(rate, 0.5); all["THINPULSE"] = .MusicPulse~new(rate, 0.25); all["CHIPBASS"] = .MusicPulse~new(rate, 0)
  /* voices: vowel, singers */
  all["CHOIR"] = .MusicVoice~new(rate, "AH", 6)
  all["CHOIROO"] = .MusicVoice~new(rate, "OO", 6)
  do name over .MusicDrum~names
    all[name] = .MusicDrum~new(rate, name)
  end
::method names
  expose all
  return all~allIndexes~sort
::method has
  expose all
  use strict arg name
  return all~hasIndex(name~upper)
::method isDrum
  use strict arg name
  return self~instrument(name)~isA(.MusicDrum)
::method instrument
  expose all
  use strict arg name
  if \all~hasIndex(name~upper) then raise syntax 93.900 array("There is no instrument" name)
  return all[name~upper]
::method note                            -- an array of samples; loudness is level across the instruments
  use strict arg name, midi, seconds, strength, take = 0
  if seconds < 0 | seconds > 20 then raise syntax 93.900 array("A note is held up to 20 seconds, not" seconds)
  if strength <= 0 | strength > 1 then raise syntax 93.900 array("Strength is over 0 and up to 1, not" strength)
  instrument = self~instrument(name)
  if \instrument~isA(.MusicDrum) then if midi < 21 | midi > 108 then raise syntax 93.900 array("A note is MIDI 21 to 108, not" midi)
  instrument~take = take                  -- another stroke of the same note: another number here
  return instrument~note(midi, seconds, strength)

/*----------------------------------------------------------------------------*/
/* What all of them use. */
::class MusicInstrument public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant PI 3.14159265
::attribute rate get
::attribute take unguarded
::method init
  expose rate one two take
  use strict arg rate
  one = 1234; two = 20011; take = 0
::method seed                            -- the same note and the same take are the same sound each time
  expose one two take
  use strict arg n
  n = n + take * 1009
  one = (n * 7919 + 17) // 30269
  two = (n * 104 + 4211) // 30307
  if one == 0 then one = 1
  if two == 0 then two = 1
::method chance                          -- -1 to 1
  expose one two
  one = one * 171 // 30269
  two = two * 172 // 30307
  return (one / 30269 + two / 30307) // 1 * 2 - 1
::method noiseArray                      -- N of them, quicker than one by one
  expose one two
  use strict arg n
  out = .array~new(n)
  a = one; b = two
  do i = 1 to n
    a = a * 171 // 30269
    b = b * 172 // 30307
    out[i] = (a / 30269 + b / 30307) // 1 * 2 - 1
  end
  one = a; two = b
  return out
::method hertz class
  use strict arg midi
  return 440 * rxCalcPower(2, (midi - 69) / 12, 9)
::method zeros class
  use strict arg n
  out = .array~new(n)
  do i = 1 to n
    out[i] = 0
  end
  return out
::method ring                            -- adds one partial that dies away: strength, 60 dB in RINGS seconds
  expose rate
  use strict arg out, hertz, strength, rings, from = 1, phase = 0
  if hertz > rate * 0.45 then return
  turn = 2 * self~PI * hertz / rate
  keep = rxCalcExp(-6.9078 / (rings * rate), 9)
  c1 = 2 * keep * rxCalcCos(turn, 9, "R")
  c2 = keep * keep
  y1 = strength * rxCalcSin(phase, 9, "R")
  y2 = strength * rxCalcSin(phase - turn, 9, "R") / keep
  last = min(out~items, from + (rings * rate * 1.35) % 1)     -- 81 dB down
  do i = from to last
    out[i] = out[i] + y1
    y = c1 * y1 - c2 * y2
    y2 = y1; y1 = y
  end
::method body                            -- resonances beside the string's own sound: Hz, sharpness, strength, ...
  expose rate
  use strict arg in, modes, straight
  n = in~items
  out = .array~new(n)
  do i = 1 to n
    out[i] = in[i] * straight
  end
  do m = 1 to modes~words by 3
    f = modes~word(m); q = modes~word(m + 1); g = modes~word(m + 2)
    if f > rate * 0.45 then iterate
    w = 2 * self~PI * f / rate
    alpha = rxCalcSin(w, 9, "R") / (2 * q)
    a0 = 1 + alpha
    b = alpha / a0 * g * rxCalcSqrt(q, 9)
    a1 = 2 * rxCalcCos(w, 9, "R") / a0
    a2 = (1 - alpha) / a0
    x1 = 0; x2 = 0; y1 = 0; y2 = 0
    do i = 1 to n
      x = in[i]
      y = b * (x - x2) + a1 * y1 - a2 * y2
      x2 = x1; x1 = x; y2 = y1; y1 = y
      out[i] = out[i] + y
    end
  end
  return out
::method highPass                        -- in place; one pole
  expose rate
  use strict arg a, hertz
  keep = rxCalcExp(-2 * self~PI * hertz / rate, 9)
  x1 = 0; y = 0
  do i = 1 to a~items
    x = a[i]
    y = keep * (y + x - x1)
    x1 = x
    a[i] = y
  end
  return a
::method lowPass
  expose rate
  use strict arg a, hertz
  keep = rxCalcExp(-2 * self~PI * hertz / rate, 9)
  give = 1 - keep
  y = 0
  do i = 1 to a~items
    y = give * a[i] + keep * y
    a[i] = y
  end
  return a
::method letGo                           -- the end of a held note: falls to nothing in RELEASE seconds
  expose rate
  use strict arg a, held, release
  n = a~items
  from = (held * rate) % 1 + 1
  if from >= n then from = max(1, n - 200)
  keep = rxCalcExp(-6.9078 / (release * rate), 9)
  g = 1
  do i = from to n
    a[i] = a[i] * g
    g = g * keep
  end
  do i = max(1, n - 200) to n
    a[i] = a[i] * (n - i) / 200
  end
  return a
/* Level: the loudest 50 ms of every note has the same power, times the strength.  Without it a flute
   and a plucked string of the same peak are far apart.  A peak may stand over it by 12 dB, no more.  */
::method level
  expose rate
  use strict arg a, strength, loudness = 1
  size = rate % 20
  best = 0; top = 0; sum = 0; i = 0
  do x over a
    i = i + 1
    sum = sum + x * x
    if abs(x) > top then top = abs(x)
    if i == size then do
      if sum > best then best = sum
      sum = 0; i = 0
    end
  end
  if best == 0 then best = sum
  if top == 0 then return a
  g = 0.16 / rxCalcSqrt(best / size, 9)
  if top * g > 0.65 then g = 0.65 / top
  g = g * loudness * (0.15 + 0.85 * strength * strength)
  out = .array~new(a~items)
  do x over a
    out~append((x * g)~format(, 6, 0))
  end
  return out

/* The pitch of a steady sound near HERTZ, by laying it on itself; 0 when there is none. */
::method measure
  expose rate
  use strict arg a, from, hertz, slack = 0.12
  period = rate / hertz
  low = max(2, (period * (1 - slack)) % 1); high = (period * (1 + slack)) % 1 + 2
  window = min(a~items - from - high - 1, max(900, (period * 5) % 1))
  if window < period * 2 then return 0
  step = max(1, window % 900)
  scores = .array~new
  best = -1E9; at = 0
  do lag = low to high
    sum = 0
    do i = from to from + window by step
      d = a[i] - a[i + lag]
      sum = sum - d * d
    end
    scores[lag] = sum
    if sum > best then do
      best = sum; at = lag
    end
  end
  if at == low | at == high then return 0
  l = scores[at - 1]; c = scores[at]; r = scores[at + 1]
  bend = l - 2 * c + r
  if bend == 0 then return rate / at
  return rate / (at + 0.5 * (l - r) / bend)

/*----------------------------------------------------------------------------*/
::class MusicPlucked public subclass MusicInstrument
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose soft place rings loss side modes loudness quill
  use strict arg rate, soft, place, rings, loss, side, modes, loudness, quill = 0
  self~init:super(rate)
::method note
  expose soft place rings loss side modes loudness quill
  use strict arg midi, seconds, strength
  force = strength
  if quill > 0 then force = quill        -- a quill plucks as hard as it plucks: the hand changes only the level, and that little
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  t60 = rings * rxCalcPower(110 / f, 0.55, 9)
  held = min(seconds, t60 * 1.1)
  n = ((held + 0.18) * rate) % 1
  /* two planes: across the face, which the body drinks fast, and along it, a hair out of tune */
  there = place * (1 + 0.14 * self~chance)                  -- no hand comes back to the very same place
  if quill > 0 then there = place                            -- a jack does
  bent = 1 + 0.0006 * self~chance
  out = self~string(f * bent, t60 * 0.55, n, force, 1, there)
  second = self~string(f * bent * 1.0006, t60, n, force, side * (1 + 0.3 * self~chance), there * 0.96)
  do i = 1 to n
    out[i] = out[i] + second[i]
  end
  out = self~body(out, modes, 0.7)
  if quill > 0 then strength = (strength + quill) / 2
  return self~level(self~letGo(out, held, 0.14), strength, loudness)
::method string private
  expose soft loss
  use strict arg f, t60, n, strength, gain, place
  rate = self~rate
  w = 2 * self~PI * f / rate
  /* a loss of one pole that gives both rings: T60 at the note's own pitch, LOSS seconds at 3 kHz */
  high = max(3000, f * 2.5)
  apart = rxCalcExp(-6.9078 / f * (1 / min(loss * 3000 / high, t60 * 0.8) - 1 / t60), 9) ** 2
  turn = (rxCalcCos(w, 9, "R") - apart * rxCalcCos(2 * self~PI * min(high, rate * 0.4) / rate, 9, "R")) / (1 - apart)
  s = turn - rxCalcSqrt(max(0, turn * turn - 1), 9)
  lag = rxCalcArcTan(s * rxCalcSin(w, 9, "R") / (1 - s * rxCalcCos(w, 9, "R")), 9, "R") / w
  through = (1 - s) / rxCalcSqrt(1 - 2 * s * rxCalcCos(w, 9, "R") + s * s, 9)
  g = min(0.99995, rxCalcExp(-6.9078 / (f * t60), 9) / through)
  b = g * (1 - s)
  whole = (rate / f - lag - 0.5) % 1
  part = rate / f - lag - whole
  a = (1 - part) / (1 + part)
  /* the pluck: a pulse as wide as the finger, and its echo from the near end */
  wide = max(2, (soft * (1.9 - 1.5 * strength) * rate / 1000) % 1)
  wide = min(wide, whole % 2)
  line = self~class~zeros(whole)
  echo = (whole * place) % 1
  do i = 1 to wide
    v = (1 - rxCalcCos(2 * self~PI * i / (wide + 1), 9, "R")) * gain * (1 + 0.12 * self~chance)
    line[i] = line[i] + v
    j = i + echo
    if j > whole then j = j - whole
    line[j] = line[j] - v
  end
  out = .array~new(n)
  y = 0; z = 0; before = 0; p = 1
  do i = 1 to n
    x = line[p]
    y = b * x + s * y
    z = a * (y - z) + before
    before = y
    line[p] = z
    p = p + 1
    if p > whole then p = 1
    out[i] = x
  end
  return out

/*----------------------------------------------------------------------------*/
::class MusicStruck public subclass MusicInstrument
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method note
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  key = midi - 20
  stiff = rxCalcExp(-0.0847 * key - 5.82, 9) + rxCalcExp(0.0926 * key - 13.64, 9)
  long = 11 * rxCalcPower(2, -(midi - 48) / 15, 9)
  held = min(seconds, long)
  n = ((held + 0.25) * rate) % 1
  out = self~class~zeros(n)
  corner = (500 + 2600 * strength * strength) * (1 + 0.08 * self~chance) * rxCalcPower(f / 262, 0.45, 9)     -- a soft felt or a hard one
  there = 1 + 0.03 * self~chance                             -- the felt is soft, and meets the string where it will
  do k = 1 to 26
    hz = k * f * rxCalcSqrt(1 + stiff * k * k, 9)
    if hz > rate * 0.42 | hz > 12000 then leave
    amp = (1 + 0.22 * self~chance) * abs(rxCalcSin(k * self~PI * 0.122 * there, 9, "R")) / rxCalcPower(k, 0.35, 9) / (1 + (hz / corner) ** 2)
    if amp < 0.0008 then iterate
    t = long / (1 + (hz / 1900) ** 1)
    self~ring(out, hz, amp, t * (0.38 + 0.05 * self~chance), 1, k + 0.35 * self~chance)
    if k <= 8 then self~ring(out, hz * (1 + 0.00035), amp * (0.28 + 0.08 * self~chance), t * 1.3, 1, k + 1)
  end
  /* the knock of the key and the board */
  knock = self~noiseArray(min(n, rate % 25))
  knock = self~lowPass(knock, 300 + 900 * strength)
  do i = 1 to knock~items
    out[i] = out[i] + knock[i] * 1.3 * strength * (1 - i / knock~items) ** 3
  end
  self~ring(out, 92, 0.10 * strength, 0.14)
  self~ring(out, 171, 0.06 * strength, 0.10)
  do i = 1 to min(n, rate % 700)         -- the hammer is on the string for a moment
    out[i] = out[i] * i * 700 / rate
  end
  return self~level(self~letGo(out, held, 0.2), strength)

/*----------------------------------------------------------------------------*/
::class MusicBar public subclass MusicInstrument
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose partials rings mallet shake
  use strict arg rate, partials, rings, mallet, shake
  self~init:super(rate)
::method note                            -- a bar rings on after the hand has gone: SECONDS is no matter
  expose partials rings mallet shake
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  long = rings * rxCalcPower(440 / f, 0.7, 9)
  n = (min(5, long) * rate) % 1
  out = self~class~zeros(n)
  corner = mallet * (0.45 + 0.9 * strength)
  do m = 1 to partials~words by 3
    hz = f * partials~word(m)
    amp = partials~word(m + 1) / (1 + (hz / corner) ** 2) * (1 + (f / corner) ** 2)
    if m > 1 then amp = amp * (1 + 0.3 * self~chance)           -- the mallet lands a little aside
    self~ring(out, hz, amp, long * partials~word(m + 2) * (1 + 0.06 * self~chance), 1, 0.5 * self~chance)     -- it may still be moving
  end
  knock = self~lowPass(self~noiseArray(rate % 60), mallet)
  do i = 1 to knock~items
    out[i] = out[i] + knock[i] * 0.5 * strength * (1 - i / knock~items) ** 2
  end
  if shake > 0 then do                   -- the fans in the tubes
    sine = .MusicDriven~sine
    phase = 0; turn = 4096 * shake / rate
    do i = 1 to n
      phase = phase + turn
      if phase >= 4096 then phase = phase - 4096
      out[i] = out[i] * (0.8 + 0.2 * sine[phase % 1 + 1])
    end
  end
  return self~level(self~letGo(out, n / rate - 0.3, 0.3), strength)

/*----------------------------------------------------------------------------*/
/* Those that are blown or bowed: loops that start themselves, and have to be tuned by ear. */
::class MusicDriven public subclass MusicInstrument
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose known waves
  use strict arg rate
  self~init:super(rate)
  known = .directory~new
::method tune                            -- how many samples to add to the loop for this note
  expose known
  use strict arg midi, strength
  slot = midi strength~format(, 1)
  if known~hasIndex(slot) then return known[slot]
  f = self~class~hertz(midi)
  rate = self~rate
  n = (max(0.45, 30 / f) * rate) % 1
  add = 0
  do 4
    self~seed(midi)
    test = self~loop(f, n, strength, add, 0)
    heard = self~measure(test, (n * 0.6) % 1, f)
    if heard == 0 then leave
    off = self~span(f) * (rate / f - rate / heard)
    add = add + off
    if abs(off) < 0.02 then leave
  end
  known[slot] = add
  return add
::method span                            -- samples of loop for each sample of the period
  return 1
/* several players of one part: each comes in at his own moment and wanders a little by himself */
::method section
  use strict arg one, players
  if players < 2 then return one
  rate = self~rate
  n = one~items
  out = self~class~zeros(n)
  sine = .MusicDriven~sine
  do p = 1 to players
    late = abs(self~chance) * 0.022 * rate + 2
    deep = (0.0011 + 0.0008 * abs(self~chance)) * rate          -- up to 2 ms to and fro
    turn = 4096 * (0.35 + 0.5 * abs(self~chance)) / rate       -- (the table: so slow a ring loses itself in nine digits)
    phase = abs(self~chance) * 4095
    behind = late + deep
    do i = (behind + deep) % 1 + 2 to n
      phase = phase + turn
      if phase >= 4096 then phase = phase - 4096
      at = i - behind - deep * sine[phase % 1 + 1]
      j = at % 1
      part = at - j
      out[i] = out[i] + one[j] + (one[j + 1] - one[j]) * part
    end
  end
  return out
::method sine class                      -- one turn in 4096 steps
  expose table
  if \var("TABLE") then do
    table = .array~new(4096)
    do i = 0 to 4095
      table[i + 1] = rxCalcSin(i * 360 / 4096, 9, "D")
    end
  end
  return table

/*----------------------------------------------------------------------------*/
::class MusicBowed public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose place modes players shake rise
  use strict arg rate, place, modes, players, shake, rise
  self~init:super(rate)
::method note
  expose place modes players shake rise
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, rise * 2)
  release = 0.18
  if rise < 0.03 then release = 0.12
  n = ((held + release * 1.3) * rate) % 1
  sine = .MusicDriven~sine
  hiss = self~noiseArray(min(n, rate)); hisses = hiss~items
  out = self~class~zeros(n)
  /* a light bow lets the corner of the string grow round: the slip takes longer */
  slip = max(0.24 - 0.17 * strength, 2.2 * f / rate)
  stick = 1 - slip
  ripple = 4096 / place
  deep = shake * 0.000578
  do who = 1 to players
    ph = abs(self~chance); wob = abs(self~chance) * 4096
    base = f / rate
    if players > 1 then base = base * (1 + 0.0028 * self~chance)
    wobStep = 4096 * (5.5 + 0.6 * self~chance) / rate
    late = 0.28 * rate; h = (abs(self~chance) * (hisses - 2)) % 1 + 1
    up = rise * rate * (1 + 0.35 * self~chance)
    from = 1
    if players > 1 then from = (abs(self~chance) * 0.014 * rate) % 1 + 1
    jitter = 0
    do i = from to n
      age = i - from
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      jitter = jitter * 0.9994 + hiss[h] * 0.00006
      h = h + 1
      if h > hisses then h = 1
      bend = jitter
      if age > late then bend = bend + deep * sine[wob % 1 + 1] * min(1, (age - late) / late)
      ph = ph + base * (1 + bend)
      if ph >= 1 then ph = ph - 1
      if ph < stick then do                -- dragged: the force on the bridge grows, with the bow's own ripple
        u = ph / stick
        y = 2 * u - 1 + 0.09 * sine[(ph * ripple) % 1 // 4096 + 1] * (1 - u)
        y = y + hiss[h] * 0.03
      end
      else do                              -- let slip: it falls back
        u = (ph - stick) / slip
        y = 1 - 2 * u * u * (3 - 2 * u) + hiss[h] * 0.10
      end
      if age < up then do
        u = age / up
        y = y * u + hiss[h] * 0.25 * u * (1 - u)        -- the scrape before it takes hold
      end
      out[i] = out[i] + y
    end
  end
  out = self~body(out, modes, 0.3)
  self~highPass(out, 50)
  self~lowPass(out, 3800 + 5000 * strength)
  return self~level(self~letGo(out, held, release), strength)

/*----------------------------------------------------------------------------*/
/* y = sin(phase + steepness * y): what a wave that is strong in a long tube has become at its end. */
::class MusicBrass public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose mellow loud bell rise players
  use strict arg rate, mellow, loud, bell, rise, players
  self~init:super(rate)
::method note
  expose mellow loud bell rise players
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, rise * 2)
  n = ((held + 0.14) * rate) % 1
  sine = .MusicDriven~sine
  hiss = self~noiseArray(min(n, rate)); hisses = hiss~items
  full = mellow + (loud - mellow) * strength
  out = .array~new(n)
  ph = 0; y = 0; drift = 0; h = 1; wob = 0
  up = rise * rate; settle = 0.09 * rate; end = held * rate
  stepUp = f / rate * 4096
  wobStep = 4096 * (4.9 + 0.4 * self~chance) / rate; wob = abs(self~chance) * 4095
  full = full * (1 + 0.04 * self~chance); up = up * (1 + 0.25 * self~chance)
  do i = 1 to n
    if i < up then press = i / up
    else if i < up + settle then press = 1 - 0.14 * (i - up) / settle           -- it speaks, then settles
    else press = 0.86
    if i > end then press = press * max(0, 1 - (i - end) / (0.12 * rate))
    drift = drift * 0.999 + hiss[h] * 0.00006
    h = h + 1
    if h > hisses then h = 1
    step = stepUp * (1 + drift)
    if i < up then step = step * (1 - 0.018 * (1 - press))                      -- the lip comes up to the note
    if i > rate * 0.4 then do
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      step = step * (1 + 0.0022 * sine[wob % 1 + 1])
    end
    ph = ph + step
    if ph >= 4096 then ph = ph - 4096
    steep = full * press * 651.9          -- radians as steps of the table
    do 3
      at = ph + steep * y
      if at < 0 then at = at + 4096
      if at >= 4096 then at = at - 4096
      y = 0.35 * y + 0.65 * sine[at % 1 + 1]
    end
    out[i] = (y + hiss[h] * 0.012) * press
  end
  straight = .array~new(n)
  do i = 1 to n
    straight[i] = out[i]
  end
  self~highPass(out, bell)
  do i = 1 to n
    out[i] = out[i] + 0.07 * straight[i]
  end
  self~lowPass(out, 9000)
  out = self~section(out, players)
  return self~level(self~letGo(out, held, 0.16), strength)

/*----------------------------------------------------------------------------*/
::class MusicReed public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method note
  use strict arg midi, seconds, strength
  f = self~class~hertz(midi)
  add = self~tune(midi, strength)
  self~seed(midi)
  held = max(seconds, 0.08)
  n = ((held + 0.14) * self~rate) % 1
  out = self~loop(f, n, strength, add, 1)
  do i = 1 to n                          -- the reed does not open as it closes: a little of the even partials
    out[i] = out[i] + 0.16 * out[i] * out[i]
  end
  out = self~body(self~highPass(out, 130), "1500 1.5 0.35 3200 2 0.2", 0.9)
  return self~level(self~letGo(self~lowPass(out, 1500 + 6000 * strength), held, 0.12), strength)
::method span                            -- the tube is closed at one end: half a period long
  return 0.5
::method loop
  use strict arg f, n, strength, add, live
  rate = self~rate
  long = rate / f / 2 - 1.5 + add
  size = long % 1 + 3
  tube = self~class~zeros(size)
  hiss = self~noiseArray(min(n, rate)); hisses = hiss~items
  breath = 0.58 + 0.26 * strength
  up = 1 / (0.035 * rate)
  sine = .MusicDriven~sine
  wob = 0; wobStep = 4096 * 5 / rate
  out = .array~new(n)
  q = 1; before = 0; level = 0; h = 1
  do i = 1 to n
    if level < 1 then level = level + up
    wob = wob + wobStep
    if wob >= 4096 then wob = wob - 4096
    blow = breath * level * (1 + 0.05 * hiss[h] + 0.012 * live * sine[wob % 1 + 1])
    h = h + 1
    if h > hisses then h = 1
    at = q - long
    if at < 1 then at = at + size
    j = at % 1; part = at - j; k = j + 1
    if k > size then k = 1
    x = tube[j] + (tube[k] - tube[j]) * part
    back = -0.475 * (x + before)
    before = x
    over = back - blow
    reed = 0.7 - 0.3 * over
    if reed > 1 then reed = 1
    else if reed < -1 then reed = -1
    v = blow + over * reed
    tube[q] = v
    q = q + 1
    if q > size then q = 1
    out[i] = v
  end
  return out

/*----------------------------------------------------------------------------*/
::class MusicFlute public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method note
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, 0.1)
  n = ((held + 0.16) * rate) % 1
  sine = .MusicDriven~sine
  hiss = self~noiseArray(min(n, rate)); hisses = hiss~items
  out = .array~new(n)
  ph = 0; wob = 0; drift = 0; h = 1
  step = 4096 * f / rate; wobStep = 4096 * 5.1 / rate
  up = 0.055 * rate; late = 0.3 * rate
  swing = (0.55 + 0.75 * strength) * min(1.1, rxCalcPower(660 / f, 0.25, 9))
  /* the breath in the tube: a ring at the note and one at its octave */
  keep = rxCalcExp(-self~PI * (35 + f * 0.05) / rate, 9)
  a1 = 2 * keep * rxCalcCos(2 * self~PI * f / rate, 9, "R"); a2 = keep * keep; gain = (1 - keep) * 1.4
  b1 = 0; y1 = 0; y2 = 0; z1 = 0; z2 = 0
  if f * 2 < rate * 0.45 then b1 = 2 * keep * rxCalcCos(4 * self~PI * f / rate, 9, "R")
  do i = 1 to n
    blow = 1
    if i < up then blow = i / up
    drift = drift * 0.9993 + hiss[h] * 0.00005
    shake = 0
    if i > late then do
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      shake = 0.13 * sine[wob % 1 + 1] * min(1, (i - late) / late)
    end
    ph = ph + step * (1 + drift + shake * 0.012)
    if ph >= 4096 then ph = ph - 4096
    x = 0.3 + swing * blow * (1 + shake) * sine[ph % 1 + 1]                 -- the edge is not in the middle
    if x > 1 then x = 1
    else if x < -1 then x = -1
    x = (1.5 * x - 0.5 * x * x * x) * blow
    air = hiss[h] * blow * (1.3 - 0.5 * x)
    h = h + 1
    if h > hisses then h = 1
    y = gain * air + a1 * y1 - a2 * y2
    y2 = y1; y1 = y
    if b1 \== 0 then do
      z = gain * air * 0.7 + b1 * z1 - a2 * z2
      z2 = z1; z1 = z
      y = y + z
    end
    chiff = 0
    if i < up * 1.6 then chiff = air * 0.11 * (1 - i / (up * 1.6))
    out[i] = x + y * 1.1 + air * 0.012 + chiff
  end
  self~highPass(out, 180)
  self~lowPass(out, 2600 + 4500 * strength)
  return self~level(self~letGo(out, held, 0.13), strength)

/*----------------------------------------------------------------------------*/
/* A reed on a cone: it lets a puff through in each turn and shuts; the horn's resonances colour it. */
::class MusicCone public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose open modes air rise scoop straight
  use strict arg rate, open, modes, air, rise, scoop, straight
  self~init:super(rate)
::method note
  expose open modes air rise scoop straight
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, 0.09)
  n = ((held + 0.16) * rate) % 1
  sine = .MusicDriven~sine
  hiss = self~noiseArray(min(n, rate)); hisses = hiss~items
  out = .array~new(n)
  ph = 0; wob = 0; drift = 0; h = 1; last = 0
  base = f / rate; wobStep = 4096 * 5.2 / rate
  up = rise * rate; late = 0.32 * rate
  wide = open * (1.25 - 0.5 * strength)              -- blown hard it shuts sooner
  do i = 1 to n
    blow = 1; bend = drift
    if i < up then do
      blow = i / up
      bend = bend - scoop * 0.000578 * (1 - blow)
    end
    drift = drift * 0.9993 + hiss[h] * 0.00006
    if i > late then do
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      bend = bend + 0.0055 * sine[wob % 1 + 1] * min(1, (i - late) / late)
    end
    ph = ph + base * (1 + bend)
    if ph >= 1 then ph = ph - 1
    if ph < wide then do
      u = ph / wide
      flow = u * u * (1 - u) * 6.75
    end
    else flow = 0
    flow = flow * blow
    out[i] = flow - 0.97 * last + air * hiss[h] * blow * (0.3 + flow)
    last = flow
    h = h + 1
    if h > hisses then h = 1
  end
  out = self~body(out, modes, straight)
  self~highPass(out, 120)
  self~lowPass(out, 2500 + 5000 * strength)
  return self~level(self~letGo(out, held, 0.14), strength)

/* Pipes: each partial is a rank of its own. */
::class MusicPipes public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose ranks shake rise
  use strict arg rate, ranks, shake, rise
  self~init:super(rate)
::method note
  expose ranks shake rise
  use strict arg midi, seconds, strength
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, 0.1)
  n = ((held + 0.16) * rate) % 1
  sine = .MusicDriven~sine
  out = self~class~zeros(n)
  do k = 1 to ranks~words
    g = ranks~word(k)
    if g == 0 | k * f > rate * 0.42 then iterate
    step = 4096 * k * f / rate * (1 + 0.0004 * (k // 3 - 1)); ph = k * 300
    up = rise * rate / rxCalcSqrt(k, 9)
    do i = 1 to n
      ph = ph + step
      if ph >= 4096 then ph = ph - 4096
      if i < up then out[i] = out[i] + g * sine[ph % 1 + 1] * i / up
      else out[i] = out[i] + g * sine[ph % 1 + 1]
    end
  end
  return self~level(self~letGo(out, held, 0.13), strength)

/* An electric piano: a tine beside a magnet, which hears it unevenly; struck hard it barks. */
::class MusicTine public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method note
  use strict arg midi, seconds, strength
  rate = self~rate
  f = self~class~hertz(midi)
  long = 5 * rxCalcPower(220 / f, 0.5, 9)
  held = min(seconds, long)
  n = ((held + 0.22) * rate) % 1
  sine = .MusicDriven~sine
  out = .array~new(n)
  g = 0.35 + 0.9 * strength; keep = rxCalcExp(-6.9078 / (long * rate), 9)
  bell = 0.25 * strength; bellKeep = rxCalcExp(-6.9078 / (0.5 * rate), 9)
  ph = 0; b = 0; step = 4096 * f / rate; bStep = step * 7.1
  do i = 1 to n
    ph = ph + step
    if ph >= 4096 then ph = ph - 4096
    b = b + bStep
    if b >= 4096 then b = b - 4096
    x = g * sine[ph % 1 + 1] + 0.28
    out[i] = x / (1 + x * x) * 2 + bell * sine[b % 1 + 1]
    g = g * keep; bell = bell * bellKeep
  end
  self~highPass(out, 40)
  do i = 1 to min(n, rate % 500)
    out[i] = out[i] * i * 500 / rate
  end
  return self~level(self~letGo(out, held, 0.18), strength)

/* The sound chip: a pulse that is WIDE of the turn up, or with 0 a triangle in sixteen steps. */
::class MusicPulse public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose wide
  use strict arg rate, wide
  self~init:super(rate)
::method note
  expose wide
  use strict arg midi, seconds, strength
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, 0.05)
  n = ((held + 0.06) * rate) % 1
  step = f / rate
  sine = .MusicDriven~sine
  ph = 0; wob = 0
  out = .array~new(n)
  do i = 1 to n
    wob = (wob + 4096 * 6 / rate) // 4096
    now = step
    if i > rate * 0.25 then now = step * (1 + 0.004 * sine[wob % 1 + 1])
    ph = ph + now
    if ph >= 1 then ph = ph - 1
    if wide == 0 then do
      u = (ph * 32) % 1
      if u > 15 then u = 31 - u
      out[i] = u / 7.5 - 1
    end
    else do                                    -- an edge inside a sample is given in part, or it would fold back as another note
      y = -wide
      if ph < wide then y = 1 - wide
      if ph < now then y = y - (1 - ph / now)
      else if ph >= wide then if ph < wide + now then y = y + (1 - (ph - wide) / now)
      out[i] = y * (1 - 0.35 * min(1, i / (rate * 0.15)))
    end
  end
  return self~level(self~letGo(out, held, 0.03), strength, 0.7)

/*----------------------------------------------------------------------------*/
::class MusicVoice public subclass MusicDriven
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose vowel singers
  use strict arg rate, vowel, singers
  self~init:super(rate)
::method note
  expose vowel singers
  use strict arg midi, seconds, strength
  self~seed(midi)
  rate = self~rate
  f = self~class~hertz(midi)
  held = max(seconds, 0.3)
  n = ((held + 0.35) * rate) % 1
  sine = .MusicDriven~sine
  hiss = self~noiseArray(min(n, rate)); hisses = hiss~items
  out = self~class~zeros(n)
  open = 0.66 - 0.12 * strength
  do who = 1 to min(3, singers)          -- three throats; the rest are theirs again (section)
    ph = abs(self~chance); wob = abs(self~chance) * 4096
    base = f / rate * (1 + 0.004 * self~chance)
    wobStep = 4096 * (5.3 + 0.5 * self~chance) / rate
    jitter = 0; h = (abs(self~chance) * (hisses - 2)) % 1 + 1
    late = 0.35 * rate; last = 0
    do i = 1 to n
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      jitter = jitter * 0.9995 + hiss[h] * 0.00007
      h = h + 1
      if h > hisses then h = 1
      ph = ph + base * (1 + jitter + 0.007 * sine[wob % 1 + 1] * min(1, i / late))
      if ph >= 1 then ph = ph - 1
      /* the folds open slowly and shut fast; what is heard is the change of the flow */
      if ph < open then do
        u = ph / open
        flow = u * u * (3 - 2 * u)
      end
      else if ph < open + 0.16 then do
        u = (ph - open) / 0.16
        flow = 1 - u * u
      end
      else flow = 0
      out[i] = out[i] + flow - last + 0.012 * hiss[h] * flow
      last = flow
    end
  end
  low = midi < 60
  select
    when vowel == "OO" then if low then modes = "300 5 1 870 9 0.25 2240 15 0.05 2700 18 0.04"
                            else modes = "370 5 1 950 9 0.2 2670 15 0.05 3300 18 0.03"
    otherwise if low then modes = "650 7 1 1080 10 0.6 2650 18 0.3 2900 20 0.3 3250 22 0.15"
              else modes = "800 8 1 1150 10 0.6 2900 18 0.3 3900 22 0.2"
  end
  out = self~body(out, modes, 0.12)
  rise = 0.14 * rate
  do i = 1 to min(n, rise % 1)
    u = i / rise
    out[i] = out[i] * u * u * (3 - 2 * u)
  end
  return self~level(self~letGo(self~section(out, singers % 2), held, 0.45), strength)

/*----------------------------------------------------------------------------*/
::class MusicDrum public subclass MusicInstrument
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method names class
  return .array~of("KICK", "SNARE", "RIM", "HAT", "OPENHAT", "RIDE", "CRASH", "SWELL", "TOM", "FLOORTOM", "TAIKO", "TIMPANI", "SHAKER", "WOODBLOCK", "TRIANGLE", "TAMBOURINE", "BRUSH", "BODHRAN")
::method init
  expose which
  use strict arg rate, which
  self~init:super(rate)
::method note
  expose which
  use strict arg midi, seconds, strength
  self~seed(strength * 10 % 1 + which~length * 31)
  select case which
    when "KICK" then out = self~skin(54, 0.4, 2.4, 0.035, "1 1 1 1.59 0.4 0.5 2.14 0.25 0.35", 3600, 1.3, strength)
    when "TOM" then out = self~skin(118, 0.5, 0.45, 0.06, "1 1 1 1.59 0.5 0.6 2.14 0.3 0.45 2.3 0.2 0.4", 2600, 0.8, strength)
    when "FLOORTOM" then out = self~skin(78, 0.65, 0.45, 0.07, "1 1 1 1.59 0.5 0.6 2.14 0.3 0.45 2.3 0.2 0.4", 2200, 0.8, strength)
    when "TAIKO" then out = self~skin(61, 1.1, 0.55, 0.05, "1 1 1 1.59 0.9 0.7 2.14 0.7 0.5 2.65 0.5 0.4 2.92 0.35 0.35 3.6 0.3 0.25", 1900, 1.3, strength)
    when "TIMPANI" then do                 -- the air in the bowl brings the partials to 1, 1.5, 2
      f = 98
      if midi > 0 then f = self~class~hertz(midi)
      out = self~skin(f, 2.2, 0.03, 0.12, "0.85 0.25 0.12 1 1 1 1.504 0.65 0.8 1.983 0.45 0.6 2.44 0.25 0.45 2.89 0.15 0.35", 1300, 0.7, strength)
    end
    when "SNARE" then out = self~snare(strength)
    when "RIM" then out = self~block("415 0.9 0.03 1180 1 0.035 1710 0.9 0.025 3400 0.4 0.015", 0.12, 5000)
    when "WOODBLOCK" then out = self~block("820 1 0.07 1370 0.5 0.05 2460 0.25 0.03", 0.2, 3500)
    when "HAT" then out = self~plate(0.07, 7200, 0.11, strength)
    when "OPENHAT" then out = self~plate(0.55, 6500, 0.7, strength)
    when "RIDE" then out = self~plate(1.5, 4200, 1.7, strength, 1)
    when "CRASH" then out = self~plate(1.9, 2600, 2.4, strength)
    when "SWELL" then out = self~swell
    when "SHAKER" then out = self~grains(0.11, 6200, 0.35)
    when "TAMBOURINE" then out = self~jingles
    when "BRUSH" then out = self~lowPass(self~grains(0.2, 1500, 0.3), 6000)
    when "BODHRAN" then out = self~skin(84, 0.4, 0.3, 0.04, "1 1 1 1.59 0.8 0.5 2.14 0.5 0.4 2.9 0.3 0.25", 1500, 0.9, strength)
    when "TRIANGLE" then out = self~block("1620 0.35 1.6 4040 1 1.7 5230 0.5 1.3 7350 0.6 1.1 9120 0.4 0.8", 1.8, 9000)
  end
  return self~level(self~letGo(out, out~items / self~rate - 0.03, 0.03), strength, self~loudness)
::method loudness
  expose which
  if wordPos(which, "HAT OPENHAT SHAKER RIDE TRIANGLE TAMBOURINE BRUSH") > 0 then return 0.4
  if wordPos(which, "RIM WOODBLOCK CRASH SWELL") > 0 then return 0.6
  if which == "KICK" then return 1.25
  return 1
/* a skin: struck, it is stretched and sharp; it comes down as it calms */
::method skin private
  use strict arg f, rings, drop, dropTime, partials, click, clickLevel, strength
  rate = self~rate
  n = (min(2.6, rings * 1.25) * rate) % 1
  out = self~class~zeros(n)
  sine = .MusicDriven~sine
  do m = 1 to partials~words by 3
    step = f * partials~word(m) / rate * 4096
    g = partials~word(m + 1)
    if m > 1 then g = g * (0.4 + 0.8 * strength) * (1 + 0.35 * self~chance)
    keep = rxCalcExp(-6.9078 / (rings * partials~word(m + 2) * rate), 9)
    bend = drop * (0.5 + 0.6 * strength)
    calm = rxCalcExp(-1 / (dropTime * rate), 9)
    ph = 0
    do i = 1 to n
      ph = ph + step * (1 + bend)
      if ph >= 4096 then ph = ph - 4096
      bend = bend * calm
      out[i] = out[i] + g * sine[ph % 1 + 1]
      g = g * keep
    end
  end
  hit = self~lowPass(self~noiseArray(min(n, rate % 30)), click * (0.5 + strength))
  g = clickLevel * (0.4 + 1.4 * strength); keep = rxCalcExp(-1 / (0.005 * rate), 9)
  do i = 1 to hit~items
    out[i] = out[i] + hit[i] * g * 2.5
    g = g * keep
  end
  return out
::method snare private
  use strict arg strength
  rate = self~rate
  n = (0.32 * rate) % 1
  out = self~skin(186, 0.16, 0.25, 0.02, "1 1 1 1.77 0.8 0.8 2.6 0.3 0.5", 4000, 0.5, strength)
  do while out~items < n
    out~append(0)
  end
  n = out~items
  wires = self~highPass(self~noiseArray(n), 1700)
  wires = self~lowPass(wires, 8500)
  g = 0; keep = rxCalcExp(-6.9078 / ((0.17 + 0.1 * strength) * rate), 9); g2 = 1.1
  do i = 1 to n
    if i < 90 then g = i / 90            -- the wires jump up after the skin has moved
    else g = 1
    out[i] = out[i] * 0.75 + wires[i] * g2 * g
    g2 = g2 * keep
  end
  return out
::method block private
  use strict arg partials, seconds, mallet
  n = (seconds * self~rate) % 1
  out = self~class~zeros(n)
  do m = 1 to partials~words by 3
    self~ring(out, partials~word(m), partials~word(m + 1), partials~word(m + 2), 1, 0.6)
  end
  hit = self~lowPass(self~noiseArray(min(n, self~rate % 200)), mallet)
  do i = 1 to hit~items
    out[i] = out[i] + hit[i] * 0.7 * (1 - i / hit~items)
  end
  return out
/* a plate has so many partials that they run together: a comb of out-of-step rings over hiss,
   and the high ones are gone first                                                               */
::method plate private
  use strict arg rings, from, seconds, strength, ping = 0
  rate = self~rate
  n = (seconds * rate) % 1
  out = self~noiseArray(n)
  self~highPass(out, from)
  self~highPass(out, from * 0.7)
  keep = rxCalcExp(-6.9078 / (rings * 0.55 * rate), 9); slow = rxCalcExp(-6.9078 / (rings * rate), 9)
  g = 0.8; s = 0.35
  do i = 1 to n
    out[i] = out[i] * (g + s)
    g = g * keep; s = s * slow
  end
  many = 14
  if rings < 0.2 then many = 8
  do k = 1 to many
    hz = from * (0.42 + 0.115 * k + 0.05 * self~chance)
    self~ring(out, hz, 0.035 + 0.03 * abs(self~chance), rings * (1.1 - 0.04 * k), 1, k * 1.7)
  end
  if ping then do
    self~ring(out, 3120, 0.35 * strength, 0.25, 1, 0)
    self~ring(out, 4790, 0.25 * strength, 0.2, 1, 0)
  end
  return out
::method swell private                   -- soft sticks on a cymbal, growing for 1.6 s
  rate = self~rate
  out = self~plate(6, 2400, 1.9, 0.5)
  rise = 1.6 * rate
  do i = 1 to out~items
    if i < rise then g = (i / rise) ** 3
    else g = max(0, 1 - (i - rise) / (0.3 * rate))
    out[i] = out[i] * g
  end
  return out
::method grains private                  -- beads that arrive over a moment
  use strict arg seconds, from, sharp
  rate = self~rate
  n = (seconds * rate) % 1
  out = self~highPass(self~noiseArray(n), from)
  top = n * sharp
  do i = 1 to n
    if i < top then g = (i / top) ** 2
    else g = (1 - (i - top) / (n - top)) ** 2
    out[i] = out[i] * g
  end
  return out
::method jingles private
  out = self~grains(0.26, 5000, 0.06)
  do k = 1 to 6
    self~ring(out, 5200 + 830 * k + 200 * self~chance, 0.08, 0.16, 1 + k * 90, 0)
  end
  return out

/*----------------------------------------------------------------------------*/
/* Where each is at home: a composer keeps to it. */
::class MusicRange public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose low high
  low = .directory~new; high = .directory~new
  lines = "OBOE 58 89 SAX 46 77 ORGAN 36 88 EPIANO 36 88 PULSE 48 88 THINPULSE 48 96 CHIPBASS 28 60 HARPSICHORD 36 89 GUITAR 40 76 STEELGUITAR 40 79 HARP 36 91 BASS 28 52 PIZZICATO 36 79 PIANO 28 96 MARIMBA 45 84 VIBRAPHONE 53 84" -
          "GLOCKENSPIEL 79 103 CELESTA 60 96 BELL 48 79 VIOLIN 55 91 CELLO 36 69 STRINGS 40 84 SPICCATO 38 81 HORN 41 72" -
          "TIMPANI 38 57 TRUMPET 55 82 TROMBONES 36 65 CLARINET 50 84 FLUTE 60 93 CHOIR 48 76 CHOIROO 48 76"
  do i = 1 to lines~words by 3
    low[lines~word(i)] = lines~word(i + 1); high[lines~word(i)] = lines~word(i + 2)
  end
::method low
  expose low
  use strict arg name
  return low[name~upper]
::method high
  expose high
  use strict arg name
  return high[name~upper]
::method middle
  use strict arg name
  return (self~low(name) + self~high(name)) % 2
::method fold                            -- the same note, in an octave the instrument has
  use strict arg name, midi
  do while midi < self~low(name)
    midi = midi + 12
  end
  do while midi > self~high(name)
    midi = midi - 12
  end
  return midi
