/* MusicSketch.cls -- a tune that a person hummed, and what he tapped: read from a text file, given chords and a band.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.  The format: Claude, with Muse's additions.

     sketch = .MusicSketch~load("hum.txt")
     sketch~questions                                    -- lines: the notes that whoever listened was not sure of
     score  = sketch~arranged("LOUNGE")                  -- a MusicScore: PIANO BALLAD LOUNGE FOLK CHIP

   The file, a word and what it is, line by line; # begins a remark:
     tempo 92                 beats a minute
     key G                    or Em, or UNKNOWN: then it is found here
     beats 4                  in a bar; 4 if it is not said
     downbeat 1               beats before the first bar; 0 if it is not said
     tune E4:.48 ~G4:.52 R:.4 A4?:1.1
                              NOTE:BEATS from beat 0; R a rest; ~ slid to, with no new start; ? not sure
     KICK 0:.8 1.52?:.7       BEAT:STRENGTH; also SNARE HAT TOM FLOORTOM RIM
     drift 35                 cents by which he went up or down; kept, and not put back into the notes
     reference ...            what it was laid beside; kept
   His timing is his: nothing is moved unless ~tight is set.                                                     */
::requires "MusicSong.cls"
::requires "MusicTheory.cls"

::class MusicSketch public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-02"
::constant DRUMS "KICK SNARE HAT TOM FLOORTOM RIM"
::attribute title unguarded
::attribute tempo get
::attribute beats get
::attribute downbeat get
::attribute drift get
::attribute reference get
::attribute notes get                    -- arrays of: beat, MIDI, beats long, sure, MIDI it slid from or 0
::attribute taps get                     -- arrays of: beat, drum, strength, sure
::attribute tight unguarded              -- 0 as he played it, 1 on the nearest half of a half beat
::method manners class
  return "PIANO BALLAD LOUNGE FOLK CHIP"
::method load class
  use strict arg file
  in = .Stream~new(file)
  if in~open("read") \== "READY:" then raise syntax 98.900 array("The sketch" file "cannot be read")
  lines = in~arrayIn
  in~close
  return self~new(lines)
::method init
  expose title tempo beats downbeat drift reference notes taps tight home minor told
  use strict arg lines
  title = "a hummed tune"; tempo = ""; beats = 4; downbeat = 0; drift = ""; reference = ""; tight = 0; told = ""
  notes = .array~new; taps = .array~new; at = 0; last = 0; n = 0
  do line over lines
    n = n + 1
    parse var line line "#" remark            -- (a sharp has its letter before it, a remark has not)
    do while remark \== "" & line \== "" & line~right(1) \== " "
      parse var remark more "#" rest
      line = line"#"more
      if remark~pos("#") == 0 then rest = ""
      remark = rest
    end
    parse value line~translate(" ", "09 0D"x) with word rest
    if word == "" then iterate
    word = word~upper~strip("T", ":"); rest = rest~strip
    select
      when word == "TITLE" then title = rest
      when word == "TEMPO" then tempo = self~number(rest, 30, 300, "tempo", n)
      when word == "BEATS" then beats = self~number(rest, 2, 12, "beats in a bar", n)
      when word == "DOWNBEAT" then downbeat = self~number(rest, 0, 12, "beats before the first bar", n)
      when word == "KEY" then told = rest
      when word == "DRIFT" then drift = rest
      when word == "REFERENCE" then reference = rest
      when word == "TUNE" then do token over rest~subWords
        parse var token name ":" long
        sure = name~pos("?") + long~pos("?") == 0
        name = name~changeStr("?", ""); long = self~number(long~changeStr("?", ""), 0.01, 64, "length of" token, n)
        from = 0
        if name~left(1) == "~" then do
          name = name~substr(2); from = last
        end
        if name~upper \== "R" then do
          signal on syntax name noNote
          last = midiOf(name~left(1)~upper || name~substr(2))
          signal off syntax
          if last < 24 | last > 96 then raise syntax 93.900 array("Line" n || ": nobody hums" name)
          notes~append(.array~of(at, last, long, sure, from * (from \= last)))
        end
        at = at + long
      end
      when wordPos(word, self~DRUMS) > 0 then do token over rest~subWords
        parse var token beat ":" strength
        sure = token~pos("?") == 0
        beat = self~number(beat~changeStr("?", ""), 0, 9999, "beat of" token, n)
        taps~append(.array~of(beat, word, self~number(strength~changeStr("?", ""), 0, 1, "strength of" token, n), sure))
      end
      otherwise raise syntax 93.900 array("Line" n || ": there is no" word "in a sketch")
    end
  end
  if tempo == "" then raise syntax 93.900 array("The sketch does not say its tempo")
  if notes~items + taps~items == 0 then raise syntax 93.900 array("There is nothing in the sketch")
  self~findKey(told)
  return
noNote:
  raise syntax 93.900 array("Line" n || ": not a note:" token)
::method number private
  use strict arg value, low, high, what, line
  if \value~datatype("N") then raise syntax 93.900 array("Line" line || ": the" what "is a number, not" value)
  if value < low | value > high then raise syntax 93.900 array("Line" line || ": the" what "is" low "to" high", not" value)
  return value + 0
::method key                             -- as G or Em
  expose home minor
  return "C C# D Eb E F F# G Ab A Bb B"~word(home + 1) || "m"~copies(minor)
::method ends                            -- beats
  expose notes taps
  out = 0
  do n over notes
    out = max(out, n[1] + n[3])
  end
  do t over taps
    out = max(out, t[1] + 0.5)
  end
  return out
::method questions
  expose notes taps tempo
  out = .array~new
  do n over notes
    if \n[4] then out~append("the note" nameOf(n[2]) "at" (n[1] * 60 / tempo)~format(, 1) "s")
  end
  do t over taps
    if \t[4] then out~append("the" t[2]~lower "at" (t[1] * 60 / tempo)~format(, 1) "s")
  end
  return out

/* The key: how long each of the twelve is heard, laid on what people hear as belonging to a major and a minor key (Krumhansl and
   Kessler's measurements of listeners, 1982).  A note that is not sure counts a third.                              */
::method findKey private
  expose home minor notes
  use strict arg told
  if told \== "" & told~upper \== "UNKNOWN" then do
    parse var told name rest
    minor = name~length > 1 & name~right(1) == "m" | rest~lower~left(3) == "min"
    if name~right(1) == "m" then name = name~left(name~length - 1)
    signal on syntax name noKey
    home = midiOf(name~left(1)~upper || name~substr(2)"4") // 12
    return
  end
  major = "6.35 2.23 3.48 2.33 4.38 4.09 2.52 5.19 2.39 3.66 2.29 2.88"; less = "6.33 2.68 3.52 5.38 2.60 3.53 2.54 4.75 3.98 2.69 3.34 3.17"
  heard = .array~new(12)~~fill(0)
  do n over notes
    weight = 1
    if \n[4] then weight = 1 / 3
    heard[n[2] // 12 + 1] = heard[n[2] // 12 + 1] + n[3] * weight
  end
  best = -2; home = 0; minor = 0
  do kind = 0 to 1
    profile = major
    if kind == 1 then profile = less
    do tonic = 0 to 11
      like = self~likeness(heard, profile, tonic)
      if like > best then do
        best = like; home = tonic; minor = kind
      end
    end
  end
  return
noKey:
  raise syntax 93.900 array("There is no key" told)
::method likeness private
  use strict arg heard, profile, tonic
  sx = 0; sy = 0; sxx = 0; syy = 0; sxy = 0
  do i = 0 to 11
    x = heard[(i + tonic) // 12 + 1]; y = profile~word(i + 1)
    sx = sx + x; sy = sy + y; sxx = sxx + x * x; syy = syy + y * y; sxy = sxy + x * y
  end
  under = (12 * sxx - sx * sx) * (12 * syy - sy * sy)
  if under <= 0 then return 0
  return (12 * sxy - sx * sy) / rxCalcSqrt(under, 9)

/* A chord to each bar: one that holds the notes he leaned on, and a road between them that music takes.  All roads are weighed at
   once, from the end back to the start, so that a bar may take a lesser chord to lead to a better one.                  */
::method harmony                         -- an array of names, a bar each, from the downbeat on
  expose home minor notes beats downbeat
  /* semitone over the tonic, kind, how welcome it is by itself */
  if minor then list = .array~of("0 m 0.35", "3 . 0.1", "5 m 0.15", "7 . 0.1", "8 . 0.2", "10 . 0.1")
  else list = .array~of("0 . 0.35", "2 m 0.05", "4 m -0.1", "5 . 0.2", "7 . 0.2", "9 m 0.15")
  bars = max(1, self~bars); n = list~items
  score = .array~new; cameFrom = .array~new
  do bar = 1 to bars
    score[bar] = .array~new; cameFrom[bar] = .array~new
    do i = 1 to n
      parse value list[i] with step kind welcome
      fit = self~fit(bar, step, kind) + welcome
      if bar == 1 then do
        if i == 1 then fit = fit + 0.6
        score[bar][i] = fit; cameFrom[bar][i] = 0
        iterate
      end
      best = -1E9; from = 1
      do j = 1 to n
        before = list[j]~word(1)
        move = (step - before + 12) // 12
        like = 0
        select
          when move == 0 then like = -0.35                     -- a bar like the last one: now and then
          when move == 5 then like = 0.3                       -- down a fifth, the strongest step there is
          when move == 7 then like = 0.15
          when move == 2 | move == 10 | move == 9 | move == 8 then like = 0.1
          otherwise nop
        end
        if score[bar - 1][j] + like > best then do
          best = score[bar - 1][j] + like; from = j
        end
      end
      if bar == bars then if i == 1 then fit = fit + 1           -- and home at last
      if bar == bars - 1 then if step == 7 then fit = fit + 0.3
      score[bar][i] = best + fit; cameFrom[bar][i] = from
    end
  end
  at = 1
  do i = 2 to n
    if score[bars][i] > score[bars][at] then at = i
  end
  out = .array~new
  do bar = bars to 1 by -1
    parse value list[at] with step kind .
    out[bar] = "C C# D Eb E F F# G Ab A Bb B"~word((home + step) // 12 + 1) || kind~changeStr(".", "")
    at = cameFrom[bar][at]
  end
  return out
::method bars
  expose beats downbeat
  return -(-(self~ends - downbeat - 0.25) % beats) + ((self~ends - downbeat - 0.25) // beats > 0)
::method fit private                     -- how well a chord holds a bar of the tune: -1 to 1
  expose home notes beats downbeat
  use strict arg bar, step, kind
  third = 4 - (kind == "m")
  start = downbeat + (bar - 1) * beats; stop = start + beats; sum = 0; all = 0
  do n over notes
    long = min(stop, n[1] + n[3]) - max(start, n[1])
    if long <= 0.05 then iterate
    if \n[4] then long = long / 3
    if abs(n[1] - start) < 0.3 then long = long * 1.5                 -- what comes on the first beat is leaned on
    tone = (n[2] - home - step + 24) // 12
    select
      when tone == 0 then sum = sum + long
      when tone == third | tone == 7 then sum = sum + 0.9 * long
      when tone == 10 | tone == 2 then sum = sum - 0.3 * long
      otherwise sum = sum - long
    end
    all = all + long
  end
  if all == 0 then return 0
  return 1.5 * sum / all

/*----------------------------------------------------------------------------*/
/* The band.  The tune is his, an octave up or down as a whole if the instrument asks for it; the drums are his taps, if he tapped. */
::method desk                            -- which suits the manner
  use strict arg manner
  return "CONCERT ARENA TAPE STUDIO CHIP"~word(wordPos(manner~upper, self~class~manners))
::method arranged
  expose title tempo notes taps beats downbeat
  use strict arg manner = "PIANO"
  manner = manner~upper
  select case manner
    when "PIANO" then band = "PIANO PIANO - BASS 0.66"
    when "BALLAD" then band = "LEADGUITAR PIANO STRINGS BASS 0.72"
    when "LOUNGE" then band = "SAX EPIANO - BASS 0.66"
    when "FOLK" then band = "FLUTE STEELGUITAR - BASS 0.66"
    when "CHIP" then band = "PULSE THINPULSE - CHIPBASS 0.6"
    otherwise raise syntax 93.900 array("There is no manner" manner)
  end
  parse var band lead chorder pad basser loud
  s = .MusicScore~new(title, "hummed; set by MusicSketch in the" manner~lower "manner", tempo, beats * 4, 0.22, 0)
  s~wet = word("0.2 0.22 0.26 0.22 0.04", wordPos(manner, self~class~manners))
  range = .MusicRange~new; shift = 0
  if notes~items > 0 then do             -- the octave in which most of it lies well
    worst = 1E9
    do try = -24 to 36 by 12
      bad = abs(try) / 100
      do n over notes
        bad = bad + max(0, range~low(lead) + 5 - n[2] - try) + max(0, n[2] + try - range~high(lead) + 3)
      end
      if bad < worst then do
        worst = bad; shift = try
      end
    end
  end
  do n over notes
    at = self~placed(n[1]); from = n[5]
    if from > 0 then from = from + shift
    s~add(at, lead, range~fold(lead, n[2] + shift), max(0.1, self~placed(n[1] + n[3]) - at), loud, from)
  end
  /* chords, bar by bar */
  chords = .MusicChords~new; bar = 0
  do name over self~harmony
    chords~add(downbeat + bar * beats, name)
    bar = bar + 1
  end
  do b = 0 to bar - 1
    start = downbeat + b * beats; last = b == bar - 1
    tones = chords~tones(start, 52, 5); low = chords~bass(start, range~low(basser))
    select case manner
      when "PIANO", "BALLAD" then do
        tones = chords~tones(start, 50, 5)
        do i = 0 to beats * 2 - 1
          if last & i > 0 then leave
          s~add(start + i / 2, chorder, tones[word("1 3 4 5 4 3 2 3", i // 8 + 1)], 1.6, 0.34 + 0.06 * (i == 0))
        end
        s~add(start, "PIANO", chords~bass(start, 36), beats, 0.42)
      end
      when "LOUNGE" then do at over .array~of(0, 1.67, 3)
        if at < beats & (at = 0 | \last) then do tone = 2 to 4
          s~add(start + at, chorder, tones[tone], 0.9 + last * beats, 0.36)
        end
      end
      when "FOLK" then do i = 0 to beats - 1
        if last & i > 0 then leave
        do tone = 1 to 4
          s~add(start + i + tone * 0.02, chorder, tones[tone], 0.9 + last * beats, 0.32 + 0.1 * (i // 2 == 0))
        end
      end
      otherwise do i = 0 to beats * 4 - 1
        if last & i > 3 then leave
        s~add(start + i / 4, chorder, chords~tones(start, 60, 3)[i // 3 + 1], 0.22, 0.3)
      end
    end
    if manner \== "PIANO" then do
      if manner == "LOUNGE" & \last then do i = 0 to beats - 1      -- it walks, and leans on the next bar's note
        step = word("0 4 7 9", i // 4 + 1)
        if step == 4 then step = chords~at(start)[3]~word(2)
        if i == beats - 1 & b < bar - 1 then midi = chords~bass(start + beats, 28) + 1
        else midi = low + step
        s~add(start + i, basser, range~fold(basser, midi), 0.92, 0.55)
      end
      else s~add(start, basser, low, beats * 0.95, 0.6)
    end
    if pad \== "-" then do tone over chords~tones(start, 57, 3)
      s~add(start, pad, tone, beats * 1.02, 0.34)
    end
    if manner == "BALLAD" & b >= bar % 2 then do step over .array~of(0, 7, 12)
      root = chords~at(start)[2] + 36
      if root < 40 then root = root + 12
      s~add(start, "POWERLEFT", root + step, beats * 0.98, 0.5); s~add(start, "POWERRIGHT", root + step, beats * 0.98, 0.5)
    end
  end
  do t over taps
    s~add(self~placed(t[1]), t[2], 0, 0, max(0.1, t[3] * (1 - 0.45 * (manner == "CHIP"))))
  end
  return s
::method placed private                  -- a beat as he played it, or nearer to the clock
  expose tight downbeat
  use strict arg beat
  if tight = 0 then return beat
  near = ((beat - downbeat) * 4 + 40.5) % 1 / 4 - 10 + downbeat
  return max(0, beat + tight * (near - beat))

::routine nameOf public                  -- 60 is C4
  use strict arg midi
  return "C C# D Eb E F F# G Ab A Bb B"~word(midi // 12 + 1) || (midi % 12 - 1)
::requires "rxmath" LIBRARY
