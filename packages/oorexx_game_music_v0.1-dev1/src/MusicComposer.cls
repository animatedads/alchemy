/* MusicComposer.cls -- writes the music: one theme for a whole game, told anew in each mood.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     composer = .MusicComposer~new("D", 7)                 -- the key's note, and a seed: another seed, another game
     piece = composer~piece("BATTLE")                      -- a mood's name, or a MusicMood
     do note over piece~layer("TUNE", 1, 2)                -- the second time's ... see PIECE
   Eight bars in four segments of two.  Four layers: DRUMS BASS CHORDS TUNE.  The tune has two variants. */

::class MusicNote public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::attribute at get                       -- beats from the segment's start
::attribute instrument get
::attribute midi get
::attribute long get                     -- beats
::attribute strength get
::method init
  expose at instrument midi long strength
  use strict arg at, instrument, midi, long, strength
  strength = max(0.1, min(1, strength))
::method text
  expose at instrument midi long strength
  return at~format(, 2) instrument midi long~format(, 2) strength~format(, 2)

::class MusicPiece public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::constant SEGMENTS 4
::constant BARS 2
::attribute name get
::attribute mood get
::attribute tempo get
::attribute beats get
::attribute progression unguarded
::attribute scale unguarded
::method init
  expose name mood tempo beats layers
  use strict arg name, mood
  tempo = mood~tempo; beats = mood~beats
  layers = .directory~new
::method seconds                         -- of a segment
  expose tempo beats
  return 2 * beats * 60 / tempo
::method add                             -- BEAT counts from the piece's start
  expose layers beats
  use strict arg layer, variant, beat, instrument, midi, long, strength
  size = 2 * beats
  segment = floorOf((beat + 0.001) / size) + 1
  if segment < 1 | segment > self~SEGMENTS then return      -- (it would fall outside the eight bars)
  slot = layer variant segment
  if \layers~hasIndex(slot) then layers[slot] = .array~new
  layers[slot]~append(.MusicNote~new(beat - (segment - 1) * size, instrument, midi, long, strength))
::method layer                           -- an array of MusicNote, empty when it is silent
  expose layers
  use strict arg layer, variant, segment
  if layers~hasIndex(layer variant segment) then return layers[layer variant segment]
  return .array~new

/*----------------------------------------------------------------------------*/
::class MusicComposer public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::attribute key get
::attribute tonic get                    -- MIDI, in the octave of middle C
::attribute seed get
::attribute theme get
::method init
  expose key tonic seed range theme
  use strict arg key = "D", seed = 1
  tonic = wordPos(key, "C C# D D# E F F# G G# A A# B") + 59
  if tonic == 59 then tonic = wordPos(key, "- Db - Eb - - Gb - Ab - Bb -") + 59
  if tonic == 59 | key == "-" then raise syntax 93.900 array("Not a key:" key)
  if \seed~datatype("W") then raise syntax 93.900 array("The seed is a whole number, not" seed)
  range = .MusicRange~new
  theme = self~makeTheme(.MusicDice~new(seed))

/* The theme: two bars of movement over the scale, with a leap to be known by.  Steps and lengths
   only: each mood gives it its scale, chords, speed and instrument.                               */
::method makeTheme private
  use strict arg dice
  t = .directory~new
  t~four = .array~of(dice~word("1.5,.5,1,1 1,1,2 1,.5,.5,2 2,1,1 .5,.5,1,2 1.5,.5,2"), dice~word("1,1,2 2,2 1.5,.5,2 .5,.5,1,2 3,1"))
  t~three = .array~of(dice~word("1.5,.5,1 2,1 1,1,1 1,.5,.5,1"), dice~word("3 2,1 1.5,1.5"))
  moves = .array~new
  leap = dice~upTo(3)
  way = 1
  if dice~yes(0.3) then way = -1
  do i = 1 to 12
    if i == leap then do
      moves~append(way * dice~word("3 4 4 2"))
      way = -way                         -- after a leap a tune turns back
    end
    else do
      if dice~yes(0.25) then way = -way
      moves~append(way * dice~word("1 1 1 1 2 0"))
    end
  end
  t~moves = moves
  t~opens = dice~word("0 4 2 4")
  t~sequence = dice~word("1 -1 1 2")
  return t

::method piece
  expose tonic seed range
  use strict arg mood
  name = "CUSTOM"
  if \mood~isA(.MusicMood) then do
    name = mood~upper
    mood = .MusicMood~named(name)
  end
  p = .MusicPiece~new(name, mood)
  dice = .MusicDice~new(seed * 13 + wordPos(name, .MusicMood~names) * 101)
  p~scale = .MusicScale~new(mood~scale)
  p~progression = .MusicProgression~new(p~scale, dice, mood~resolves, mood~colours)
  self~tune(p, dice)
  self~chords(p, dice)
  self~bass(p, dice)
  self~drums(p, dice)
  return p

/*----------------------------------------------------------------------------*/
::method tune private
  expose tonic range theme
  use strict arg p, dice
  first = p~mood~fitting(.array~of("FLUTE .45 .1 .05", "CLARINET .1 .25 .2", "VIOLIN -.65 .2 .25", "HORN -.25 .85 .75", "HORN .65 .55 .15",-
    "TRUMPET .9 .85 .05", "CELLO -.8 .05 .15", "CELESTA .15 .2 .45", "VIBRAPHONE -.25 .35 .6"))
  second = p~mood~fitting(.array~of("GUITAR .4 .12 .05", "FLUTE .6 .5 .15", "CELLO -.7 .1 .2", "STRINGS -.35 .9 .8", "STRINGS .9 .8 .05", "CHOIR .1 .22 .45", "CLARINET -.3 .35 .7"))
  do variant = 1 to 2
    instrument = first
    if variant == 2 then instrument = second
    self~sing(p, dice, variant, instrument)
  end
::method sing private
  expose tonic range theme
  use strict arg p, dice, variant, instrument
  beats = p~beats; energy = p~mood~energy
  rhythm = theme~four
  if beats == 3 then rhythm = theme~three
  /* slow music takes the theme at half speed: its first bar over two */
  if energy < 0.2 then rhythm = .array~of(self~stretch(rhythm[1]))
  else if energy > 0.75 then rhythm = .array~of(self~divide(rhythm[1], dice), rhythm[2])
  loud = 0.5 + 0.35 * energy
  scale = p~scale
  centre = max(64, min(76, range~middle(instrument) + 2))      -- where an ear looks for a tune
  if instrument == "CELLO" then centre = 57
  home = tonic
  do while home + 5 < centre - 6
    home = home + 12
  end
  do while home + 5 > centre + 6
    home = home - 12
  end
  last = .nil
  do unit = 1 to 4
    /* statement, sequence, answer upside down and higher, statement with a close */
    shift = 0; turn = 1
    if unit == 2 then shift = theme~sequence
    if unit == 3 then do
      turn = -1; shift = 3
    end
    if variant == 2 then if unit == 1 then iterate        -- the other voice waits for two bars, then answers
    degree = theme~opens + shift
    beat = (unit - 1) * 2 * beats
    stop = unit * 2 * beats
    k = 0
    do bar over rhythm
      lengths = bar~makeArray(",")
      do long over lengths
        if beat >= stop then leave
        k = k + 1
        if k > 1 then do
          move = turn * theme~moves[(k - 2) // 12 + 1]
          if degree + move > 8 | degree + move < -2 then do
            move = -move; turn = -turn                      -- it turns back at the edge of its compass
          end
          degree = degree + move
        end
        chord = p~progression~chords[floorOf(beat / beats) + 1]
        strong = (beat // beats) // 2 == 0
        final = beat + long >= stop - 0.01
        midi = home + scale~semitone(degree)
        if strong | final | long >= 2 then midi = self~settle(midi, home, chord, last, unit == 4 & final & p~mood~resolves)
        else if \chord~has(midi - home) then if \scale~holds(midi - home) then midi = midi + 1
        /* no leap beyond a sixth but the theme's own */
        if last \== .nil then do
          do while midi - last > 9
            midi = midi - 12
          end
          do while last - midi > 9
            midi = midi + 12
          end
        end
        midi = range~fold(instrument, midi)
        held = long
        if final then held = max(0.5, long - 0.5)           -- a breath between the phrases
        else if energy > 0.6 then held = long * 0.85
        force = loud
        if beat // beats == 0 then force = force + 0.08
        else if \strong then force = force - 0.07
        force = force + 0.05 * (unit == 3)
        if variant == 2 then force = force - 0.06
        p~add("TUNE", variant, beat, instrument, midi, held, force)
        /* the brass and the strings take an octave or a third with them when it is grand */
        if p~mood~valence > 0.8 then if variant == 1 then if long >= 1 then p~add("TUNE", 1, beat, "HORN", range~fold("HORN", self~below(midi, home, scale)), held, force - 0.15)
        last = midi
        beat = beat + long
      end
    end
  end
::method below private                   -- a third under, in the scale
  use strict arg midi, home, scale
  do apart = 3 to 5
    if scale~holds(midi - home - apart) then return midi - apart
  end
  return midi - 12
::method settle private                  -- the nearest note of the chord; at the very end the tonic
  use strict arg midi, home, chord, last, close
  if close then do
    do away = 0 to 6
      if (midi - away - home) // 12 == 0 then return midi - away
      if (midi + away - home) // 12 == 0 then return midi + away
    end
  end
  do away = 0 to 6
    down = chord~has(midi - away - home); up = chord~has(midi + away - home)
    if down & up then if last \== .nil then if last > midi then return midi + away
    if down then return midi - away
    if up then return midi + away
  end
  return midi
::method stretch private
  use strict arg bar
  out = ""
  do long over bar~makeArray(",")
    out = out || "," || long * 2
  end
  return out~substr(2)
::method divide private                  -- the long notes broken up, for a driven tune
  use strict arg bar, dice
  out = ""
  do long over bar~makeArray(",")
    select
      when long >= 2 then out = out || "," || dice~word("1,.5,.5 .5,.5,1 1,1")
      when long == 1 then if dice~yes(0.4) then out = out",.5,.5"
                          else out = out",1"
      otherwise out = out || "," || long
    end
  end
  return out~substr(2)

/*----------------------------------------------------------------------------*/
::method chords private
  expose tonic range
  use strict arg p, dice
  beats = p~beats; mood = p~mood
  way = mood~fitting(.array~of("HARP .45 .1 .05", "GUITAR .6 .5 .15", "DREAM .15 .2 .45", "PIANO -.7 .1 .2", "PLUCK -.3 .35 .7", "DRIVE -.35 .9 .8", "GRAND .9 .8 .05"))
  /* instrument, pad beside it, lowest and highest note */
  parse value .directory~of(("HARP", "HARP STRINGS 50 76"), ("GUITAR", "STEELGUITAR - 50 74"), ("DREAM", "CELESTA CHOIROO 60 84"),-
    ("PIANO", "PIANO STRINGS 48 72"), ("PLUCK", "PIZZICATO CHOIROO 48 70"), ("DRIVE", "SPICCATO TROMBONES 45 69"), ("GRAND", "SPICCATO HORN 52 76"))[way] with instrument pad low high
  voices = .MusicVoices~new(tonic, low, high)
  padVoices = .MusicVoices~new(tonic, 48, 69)
  loud = 0.35 + 0.3 * mood~energy
  do bar = 1 to 8
    chord = p~progression~chords[bar]
    notes = voices~next(chord)
    start = (bar - 1) * beats
    n = notes~items
    select case way
      when "HARP", "PIANO", "DREAM" then do       -- up and back, in quavers
        step = 0.5
        if way == "DREAM" then step = 1
        k = 0
        order = .array~new
        do i = 1 to n
          order~append(notes[i])
        end
        order~append(notes[1] + 12)
        do i = n to 2 by -1
          order~append(notes[i])
        end
        do beat = 0 to beats - step by step
          note = range~fold(instrument, order[k // order~items + 1])
          p~add("CHORDS", 1, start + beat, instrument, note, 1.6, loud + 0.1 * (beat == 0) - 0.05 * dice~real)
          k = k + 1
        end
      end
      when "GUITAR" then do                       -- bass string, then the hand
        pattern = dice~word("x..xx.xx x.xx.xx. x..x.xx.")
        do i = 1 to beats * 2
          if pattern~substr((i - 1) // 8 + 1, 1) \== "x" then iterate
          k = 0
          down = i // 2 == 1
          do j = 1 to n
            note = notes[j]
            if \down then note = notes[n - j + 1]
            p~add("CHORDS", 1, start + (i - 1) / 2 + k * 0.022, instrument, range~fold(instrument, note), 0.9, loud + 0.08 * (i == 1) - 0.1 * (\down))
            k = k + 1
          end
        end
      end
      when "PLUCK" then do                        -- a creeping figure: few notes, and holes
        do beat over "0 1.5 2 3.5"~subWords
          if beat > 0 then if dice~yes(0.25) then iterate
          p~add("CHORDS", 1, start + beat, instrument, range~fold(instrument, notes[dice~upTo(n)]), 0.4, loud + 0.1 * (beat == 0))
        end
      end
      when "DRIVE" then do                        -- semiquavers in groups of three, three and two
        do i = 0 to beats * 4 - 1
          accent = wordPos(i // 8, "0 3 6") > 0
          note = notes[1]
          if accent then note = notes[i // n + 1]
          if \accent then if i // 2 == 1 then if dice~yes(0.3) then iterate
          p~add("CHORDS", 1, start + i / 4, instrument, range~fold(instrument, note), 0.2, loud - 0.08 + 0.25 * accent)
        end
      end
      otherwise do                                -- GRAND: the strings repeat, quavers
        do i = 0 to beats * 2 - 1
          do j = 1 to min(n, 3)
            p~add("CHORDS", 1, start + i / 2, instrument, range~fold(instrument, notes[j]), 0.3, loud - 0.05 + 0.15 * (i // 4 == 0))
          end
        end
      end
    end
    if pad == "-" then iterate
    held = padVoices~next(chord)
    long = beats - 0.1
    force = loud - 0.1
    if way == "DRIVE" then do                     -- the brass: short, and on the chord's entry only
      long = 1.2; force = loud + 0.1
    end
    do note over held
      if way == "DRIVE" then note = note - 12
      p~add("CHORDS", 1, start, pad, range~fold(pad, note), long, force)
    end
  end

/*----------------------------------------------------------------------------*/
::method bass private
  expose tonic range
  use strict arg p, dice
  beats = p~beats; mood = p~mood
  way = mood~fitting(.array~of("LONG .4 .1 .05", "WALK .6 .5 .15", "LONG .15 .2 .45", "LONG -.7 .1 .2", "CREEP -.3 .35 .7", "DRIVE -.35 .9 .8", "MARCH .9 .8 .05"))
  instrument = mood~fitting(.array~of("BASS .45 .1 .05", "BASS .6 .5 .15", "CELLO .15 .2 .45", "CELLO -.7 .1 .2", "PIZZICATO -.3 .35 .7", "TROMBONES -.35 .9 .8", "BASS .9 .8 .05"))
  loud = 0.5 + 0.3 * mood~energy
  low = range~low(instrument)
  do bar = 1 to 8
    chord = p~progression~chords[bar]
    next = p~progression~chords[bar // 8 + 1]
    start = (bar - 1) * beats
    root = self~deep(chord~tones[1], low); fifth = root + chord~tones[3] - chord~tones[1]
    if fifth < root then fifth = fifth + 12
    goal = self~deep(next~tones[1], low)
    select case way
      when "LONG" then p~add("BASS", 1, start, instrument, root, beats - 0.15, loud)
      when "WALK" then do                         -- root, fifth, and a step that leads to the next root
        p~add("BASS", 1, start, instrument, root, 1.4, loud + 0.1)
        p~add("BASS", 1, start + 1.5, instrument, root, 0.45, loud - 0.08)
        p~add("BASS", 1, start + 2, instrument, fifth, 0.95, loud)
        if goal \= root then lead = self~leading(p, goal, root)
        else lead = fifth
        p~add("BASS", 1, start + 3, instrument, lead, 0.9, loud - 0.05)
      end
      when "CREEP" then do
        p~add("BASS", 1, start, instrument, root, 0.5, loud + 0.1)
        p~add("BASS", 1, start + 0.5, instrument, root, 0.4, loud - 0.1)
        if bar // 2 == 0 then p~add("BASS", 1, start + 3, instrument, self~leading(p, goal, root), 0.5, loud - 0.05)
      end
      when "DRIVE" then do
        do i = 0 to beats * 2 - 1
          note = root
          if wordPos(i, "3 6") > 0 then note = root + 12
          if i == beats * 2 - 1 then if goal \= root then note = self~leading(p, goal, root)
          p~add("BASS", 1, start + i / 2, "BASS", range~fold("BASS", note), 0.45, loud - 0.05 + 0.15 * (i // 4 == 0))
        end
        p~add("BASS", 1, start, instrument, range~fold(instrument, root), 1.5, loud - 0.05)
      end
      otherwise do                                -- MARCH
        do beat = 0 to beats - 1
          note = root
          if beat // 2 == 1 then note = fifth
          if note > root + 7 then note = note - 12
          p~add("BASS", 1, start + beat, instrument, range~fold(instrument, note), 0.8, loud + 0.1 * (beat == 0))
        end
        p~add("BASS", 1, start, "TROMBONES", range~fold("TROMBONES", root), beats - 0.3, loud - 0.15)
      end
    end
  end
::method deep private                    -- a semitone over the tonic, low down
  expose tonic
  use strict arg semitone, low
  midi = tonic + semitone - 36
  do while midi < low
    midi = midi + 12
  end
  return midi
::method leading private                 -- a step of the scale beside the goal, on the side we come from
  expose tonic
  use strict arg p, goal, from
  do away = 1 to 2
    note = goal - away
    if from > goal then note = goal + away
    if p~scale~holds(note - tonic) then return note
  end
  return from

/*----------------------------------------------------------------------------*/
/* Patterns in semiquavers: X hard, x middling, o soft. */
::method drums private
  expose tonic range
  use strict arg p, dice
  beats = p~beats; mood = p~mood
  way = mood~fitting(.array~of("CALM .4 .1 .05", "ROAD .6 .5 .15", "AIR .15 .2 .45", "NONE -.7 .1 .2", "PULSE -.3 .35 .7", "WAR -.35 .9 .8", "PARADE .9 .8 .05"))
  select case way
    when "CALM" then lines = .array~of("SHAKER    ....o.......o...")
    when "ROAD" then lines = .array~of("KICK      X.....x.X.......", "RIM       ....x.......x..o", "SHAKER    x.o.x.o.x.o.x.oo", "TAMBOURINE ....o.......o...")
    when "AIR" then lines = .array~of("TRIANGLE  o...........")
    when "PULSE" then lines = .array~of("TAIKO     x.o.............", "HAT       ..o...o...o...oo", "WOODBLOCK ..........o.....")
    when "WAR" then lines = .array~of("TAIKO     X..x..X.x..x.xx.", "FLOORTOM  ..x..x...xo.x..x", "SNARE     ....X..o....X.oo", "HAT       x.x.x.x.x.x.x.x.")
    when "PARADE" then lines = .array~of("SNARE     X.ooX.oox.ooXoxo", "KICK      X.......X.......", "HAT       ..x...x...x...x.")
    otherwise lines = .array~new
  end
  do bar = 1 to 8
    start = (bar - 1) * beats
    fill = bar == 8 & mood~energy > 0.4
    do line over lines
      parse var line instrument pattern .
      do i = 1 to beats * 4
        c = pattern~substr(i, 1, ".")
        if c == "." then iterate
        if fill then if i > beats * 2 then iterate
        if way == "AIR" then if bar // 2 == 0 then iterate
        p~add("DRUMS", 1, start + (i - 1) / 4, instrument, 0, 0, "0.3 0.55 0.85"~word(pos(c, "oxX")) + 0.06 * dice~real - 0.03)
      end
    end
    if fill then do                               -- down the drums to the next round
      kit = "SNARE SNARE TOM TOM TOM FLOORTOM FLOORTOM FLOORTOM"
      do i = 0 to 7
        if i == 1 | i == 4 then if dice~yes(0.5) then iterate
        p~add("DRUMS", 1, start + beats - 2 + i / 4, kit~word(i + 1), 0, 0, 0.45 + 0.05 * i)
      end
    end
    chord = p~progression~chords[bar]
    if way == "PARADE" | way == "WAR" then do
      drum = range~fold("TIMPANI", tonic - 24 + chord~tones[1])
      p~add("DRUMS", 1, start, "TIMPANI", drum, 0, 0.7)
      if bar // 4 == 0 then p~add("DRUMS", 1, start + beats - 1, "TIMPANI", drum, 0, 0.55)
    end
    if way == "NONE" then if bar // 4 == 1 then p~add("DRUMS", 1, start, "TIMPANI", range~fold("TIMPANI", tonic - 24 + chord~tones[1]), 0, 0.35)
    if bar == 1 then if mood~energy > 0.6 then p~add("DRUMS", 1, 0, "CRASH", 0, 0, 0.7)
    if bar == 8 then if way == "CALM" | way == "AIR" then p~add("DRUMS", 1, start + beats - 1.9 * p~tempo / 60, "SWELL", 0, 0, 0.35)
  end

/*----------------------------------------------------------------------------*/
/* Short things for a moment in the game, in the same key: an array of MusicNote whose AT and LONG
   are in beats of TEMPO.                                                                          */
::method stingNames
  return "WIN LOSE PICKUP HIT LEVEL BOSS"
::constant STINGTEMPO 120
::method sting
  expose tonic theme range
  use strict arg name
  out = .array~new
  t = tonic
  select case name~upper
    when "WIN" then do                            -- the theme's leap, as a fanfare, and home
      do line over .array~of("0 7 .5", "0.667 7 .2", "1 7 .3", "1.333 12 .3", "1.667 16 .3", "2 19 2.6")
        parse var line at step long
        out~append(.MusicNote~new(at, "TRUMPET", range~fold("TRUMPET", t + step), long, 0.85))
        if at < 2 then out~append(.MusicNote~new(at, "HORN", range~fold("HORN", t + step - 12), long, 0.7))
      end
      do step over "0 4 7"~subWords
        out~append(.MusicNote~new(2, "HORN", range~fold("HORN", t + step), 2.6, 0.75))
        out~append(.MusicNote~new(2, "STRINGS", range~fold("STRINGS", t + step + 12), 2.6, 0.6))
      end
      out~append(.MusicNote~new(2, "TROMBONES", range~fold("TROMBONES", t - 12), 2.6, 0.8))
      do i = 0 to 7
        out~append(.MusicNote~new(1 + i / 8, "TIMPANI", range~fold("TIMPANI", t - 17), 0, 0.3 + i * 0.05))
      end
      out~append(.MusicNote~new(2, "TIMPANI", range~fold("TIMPANI", t - 24), 0, 0.9))
      out~append(.MusicNote~new(2, "CRASH", 0, 0, 0.85))
    end
    when "LOSE" then do                           -- down the minor, each step heavier
      do line over .array~of("0 7 .9", "1 5 .9", "2 3 .9", "3 2 1.3", "4.3 0 3")
        parse var line at step long
        out~append(.MusicNote~new(at, "CELLO", range~fold("CELLO", t + step - 12), long, 0.65))
        out~append(.MusicNote~new(at, "HORN", range~fold("HORN", t + step - 12), long, 0.4))
      end
      do step over "0 3 7"~subWords
        out~append(.MusicNote~new(4.3, "STRINGS", range~fold("STRINGS", t + step - 12), 3, 0.45))
      end
      out~append(.MusicNote~new(4.3, "TIMPANI", range~fold("TIMPANI", t - 24), 0, 0.6))
    end
    when "PICKUP" then do line over .array~of("0 12", "0.18 19", "0.36 24")
      parse var line at step
      out~append(.MusicNote~new(at, "CELESTA", range~fold("CELESTA", t + step), 0.5, 0.6))
      out~append(.MusicNote~new(at, "GLOCKENSPIEL", range~fold("GLOCKENSPIEL", t + step + 12), 0.5, 0.35))
    end
    when "HIT" then do                            -- danger: the cluster on the flat second
      do step over "0 1 6"~subWords
        out~append(.MusicNote~new(0, "TROMBONES", range~fold("TROMBONES", t + step - 24), 1.6, 0.9))
        out~append(.MusicNote~new(0, "SPICCATO", t + step, 0.4, 0.8))
      end
      out~append(.MusicNote~new(0, "TAIKO", 0, 0, 1))
      out~append(.MusicNote~new(0, "CRASH", 0, 0, 0.7))
    end
    when "LEVEL" then do                          -- the harp runs up the scale to a bell
      scale = .MusicScale~new("LYDIAN")
      do i = 0 to 14
        out~append(.MusicNote~new(i * 0.11, "HARP", t - 12 + scale~semitone(i), 1, 0.4 + i * 0.02))
      end
      do step over "12 16 19"~subWords
        out~append(.MusicNote~new(1.7, "VIBRAPHONE", range~fold("VIBRAPHONE", t + step), 2, 0.55))
      end
      out~append(.MusicNote~new(1.7, "GLOCKENSPIEL", range~fold("GLOCKENSPIEL", t + 24), 1, 0.45))
    end
    when "BOSS" then do                           -- a bell, low voices, drums that come nearer
      out~append(.MusicNote~new(0, "BELL", range~fold("BELL", t - 12), 1, 0.8))
      do step over "0 1 7"~subWords
        out~append(.MusicNote~new(0, "CHOIR", range~fold("CHOIR", t + step - 12), 3.6, 0.65))
      end
      out~append(.MusicNote~new(2, "TROMBONES", range~fold("TROMBONES", t - 24), 1.8, 0.9))
      out~append(.MusicNote~new(2, "TROMBONES", range~fold("TROMBONES", t - 23), 1.8, 0.8))
      do at over "0 1 2 2.5 3 3.25 3.5 3.75"~subWords
        out~append(.MusicNote~new(at, "TAIKO", 0, 0, 0.55 + at * 0.1))
      end
    end
    otherwise raise syntax 93.900 array("There is no sting" name)
  end
  return out

::requires "MusicTheory.cls"
::requires "MusicMood.cls"
::requires "MusicInstruments.cls"
