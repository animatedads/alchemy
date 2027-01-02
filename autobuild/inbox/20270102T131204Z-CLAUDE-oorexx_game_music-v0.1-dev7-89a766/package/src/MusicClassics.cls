/* MusicClassics.cls -- old music, long free of rights, as scores for the modelled instruments; and a performer.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.  The music: see each score.

     score = .MusicClassics~score("PRELUDE")               -- a MusicScore: notes, tempo, where its phrases end
     notes = .MusicPerformer~new~play(score)               -- MusicNotes whose AT and LONG are seconds

   A score played as it is written sounds like a machine.  The performer leans on the phrase: it grows to its
   middle and falls away, hurries a little inward and takes time at the close.                            */
::class MusicScore public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::attribute title
::attribute by
::attribute tempo                        -- beats a minute
::attribute phrase                       -- beats in a phrase
::attribute wet                          -- how much room
::attribute freedom                      -- 0 a march, 1 a dreamer
::attribute notes get
::attribute ends get                     -- beats
::method init
  expose title by tempo phrase wet freedom notes ends
  use strict arg title, by, tempo, phrase, wet = 0.25, freedom = 0.5
  notes = .array~new; ends = 0
::method add
  expose notes ends
  use strict arg at, instrument, midi, long, strength, from = 0
  notes~append(.MusicNote~new(at, instrument, midi, long, strength, from))
  ends = max(ends, at + long)
/* A line of music in words: C4:1 is a note and its beats, R:1 a rest, C#4 as it was before, ~D5 slides there from the last note */
::method line
  use strict arg at, instrument, strength, words, legato = 0.95, higher = 0
  long = 1; last = 0
  do word over words~subWords
    parse var word name ":" value
    if value \== "" then long = value
    from = 0
    if name~left(1) == "~" then do
      name = name~substr(2); from = last
    end
    if name \== "R" then do
      last = midiOf(name) + higher
      self~add(at, instrument, last, long * legato, strength, from)
    end
    at = at + long
  end
  return at

::class MusicPerformer public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::method play
  use strict arg score
  dice = .MusicDice~new(score~notes~items)
  step = 0.25
  clock = .array~of(0)                   -- the second at which each quarter of a beat comes
  n = (score~ends / step) % 1 + 8
  free = score~freedom
  do i = 1 to n
    beat = (i - 1) * step
    u = (beat // score~phrase) / score~phrase
    pace = 1 + free * (0.07 * rxCalcSin(u * 180, 9, "D") - 0.03)
    if u > 0.9 then pace = pace - free * 0.16 * (u - 0.9) / 0.1
    left = score~ends - beat             -- the last bars broaden
    if left < 6 then pace = pace * (0.62 + 0.38 * max(0, left) / 6)
    clock~append(clock[i] + step * 60 / score~tempo / pace)
  end
  out = .array~new
  do note over score~notes
    u = (note~at // score~phrase) / score~phrase
    s = note~strength * (0.82 + 0.3 * rxCalcSin(min(1, u * 1.15) * 180, 9, "D"))
    if note~at // 1 > 0.01 then s = s * 0.94
    s = s + (dice~real - 0.5) * 0.07
    from = self~when(clock, note~at, step)
    out~append(.MusicNote~new(from, note~instrument, note~midi, max(0.05, self~when(clock, note~at + note~long, step) - from), min(1, s)))
  end
  return out
::method when private
  use strict arg clock, beat, step
  i = (beat / step) % 1
  part = beat / step - i
  i = min(i + 1, clock~items - 1)
  return clock[i] + (clock[i + 1] - clock[i]) * part

/*----------------------------------------------------------------------------*/
::class MusicClassics public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::method names class
  return "PRELUDE CANON JOY BROWN"
::method score class
  use strict arg name
  select case name~upper
    when "PRELUDE" then return self~prelude
    when "CANON" then return self~canon
    when "JOY" then return self~joy
    when "BROWN" then return self~brown
    otherwise raise syntax 93.900 array("There is no score" name)
  end
/* Not old at all: a mood of MusicComposer's in one of its styles, as a whole piece: the tune, its answer, the tune
   once more, and a last chord.                                                                            */
::method ofStyle class
  use strict arg style, mood, key = "D", seed = 7
  composer = .MusicComposer~new(key, seed, style)
  piece = composer~piece(mood)
  loose = .directory~of(("GAME", 0.2), ("CLASSICAL", 0.35), ("BAROQUE", 0.2), ("LOUNGE", 0.08), ("FOLK", 0.1), ("CHIP", 0))[composer~style~name]
  wet = 0.26
  if composer~style~name == "CHIP" then wet = 0.04
  s = .MusicScore~new(mood~lower "in the" composer~style~name~lower "style", "MusicComposer, seed" seed, piece~tempo, piece~beats * 4, wet, loose)
  size = piece~beats * 2
  level = .directory~of(("DRUMS", 0.8), ("BASS", 0.85), ("CHORDS", 0.62), ("TUNE", 1))
  do round = 0 to 2
    do segment = 1 to piece~SEGMENTS
      do layer over level~allIndexes~sort
        variant = 1
        if layer == "TUNE" then variant = round // 2 + 1
        do note over piece~layer(layer, variant, segment)
          s~add((round * 4 + segment - 1) * size + note~at, note~instrument, note~midi, note~long, note~strength * level[layer])
        end
      end
    end
  end
  at = 12 * size
  last = s~notes~items
  range = .MusicRange~new; home = composer~tonic
  third = piece~scale~semitone(2)
  do step over .array~of(0, third, 7)
    s~add(at, composer~style~for("CHORDER", piece~mood), range~fold(composer~style~for("CHORDER", piece~mood), home + step), 4, 0.4)
  end
  s~add(at, composer~style~for("BASSER", piece~mood), range~fold(composer~style~for("BASSER", piece~mood), home - 24), 4, 0.5)
  s~add(at, composer~style~for("TUNE", piece~mood), range~fold(composer~style~for("TUNE", piece~mood), home + 12), 3.5, 0.5)
  return s
/* J. S. Bach, Prelude in C, BWV 846 (1722).  Each bar is five notes, broken in one way, twice. */
::method prelude class
  s = .MusicScore~new("Prelude in C, BWV 846", "J. S. Bach, 1722", 66, 16, 0.2, 0.8)
  bars = "C4 E4 G4 C5 E5|C4 D4 A4 D5 F5|B3 D4 G4 D5 F5|C4 E4 G4 C5 E5|C4 E4 A4 E5 A5|C4 D4 F#4 A4 D5|B3 D4 G4 D5 G5|B3 C4 E4 G4 C5|" ||,
    "A3 C4 E4 G4 C5|D3 A3 D4 F#4 C5|G3 B3 D4 G4 B4|G3 Bb3 E4 G4 C#5|F3 A3 D4 A4 D5|F3 Ab3 D4 F4 B4|E3 G3 C4 G4 C5|E3 F3 A3 C4 F4|" ||,
    "D3 F3 A3 C4 F4|G2 D3 G3 B3 F4|C3 E3 G3 C4 E4|C3 G3 Bb3 C4 E4|F2 F3 A3 C4 E4|F#2 C3 A3 C4 Eb4|Ab2 F3 B3 C4 D4|G2 F3 G3 B3 D4|" ||,
    "G2 E3 G3 C4 E4|G2 D3 G3 C4 F4|G2 D3 G3 B3 F4|G2 Eb3 A3 C4 F#4|G2 E3 G3 C4 G4|G2 D3 G3 C4 F4|G2 D3 G3 B3 F4|C2 C3 G3 Bb3 E4"
  at = 0
  do bar over bars~makeArray("|")
    parse var bar a b c d e
    do half = 0 to 1
      t = at + half * 2
      s~add(t, "PIANO", midiOf(a), 1.95, 0.5)
      s~add(t + 0.25, "PIANO", midiOf(b), 1.7, 0.42)
      k = 0
      do name over .array~of(c, d, e, c, d, e)
        s~add(t + 0.5 + k * 0.25, "PIANO", midiOf(name), 0.5, 0.4 + 0.06 * (k == 2))
        k = k + 1
      end
    end
    at = at + 4
  end
  s~add(at, "PIANO", midiOf("C2"), 3.9, 0.45); s~add(at + 0.25, "PIANO", midiOf("C3"), 3.6, 0.4)
  s~line(at + 0.5, "PIANO", 0.4, "F3:.25 A3 C4 F4 C4 A3 C4 A3 F3 A3 F3 D3 F3 D3", 1.6)
  at = at + 4
  s~add(at, "PIANO", midiOf("C2"), 3.9, 0.45); s~add(at + 0.25, "PIANO", midiOf("B2"), 3.6, 0.4)
  s~line(at + 0.5, "PIANO", 0.42, "G3:.25 B3 D4 F4 D4 B3 D4 B3 G3 B3 D3 F3 E3 D3", 1.6)
  at = at + 4
  do name over "C2 C3 E3 G3 C4"~subWords
    s~add(at, "PIANO", midiOf(name), 5, 0.4)
  end
  return s
/* J. Pachelbel, Canon in D (about 1690): eight notes in the bass, over and over; three violins sing one
   tune, each two bars after the last.  The tune's first ten bars, and a close.                            */
::method canon class
  s = .MusicScore~new("Canon in D", "J. Pachelbel, about 1690", 58, 16, 0.32, 0.35)
  tune = "F#5:1 E5 D5 C#5 B4 A4 B4 C#5" "D5:1 C#5 B4 A4 G4 F#4 G4 E4" -
    "D4:.5 F#4 A4 G4 F#4 D4 F#4 E4 D4 B3 D4 A4 G4 B4 A4 G4" "F#4:.5 D4 E4 C#5 D5 F#5 A5 A4 B4 G4 A4 F#4 D4 D5 D5:.75 C#5:.25" -
    "D5:.25 C#5 D5 D4 C#4 A4 E4 F#4 D4 D5 C#5 B4 C#5 F#5 A5 B5 G5 F#5 E5 G5 F#5 E5 D5 C#5 B4 A4 G4 F#4 E4 G4 F#4 E4"
  ground = "D3 A2 B2 F#2 G2 D2 G2 A2"; chords = "D4 F#4 A4|C#4 E4 A4|B3 D4 F#4|A3 C#4 F#4|B3 D4 G4|A3 D4 F#4|B3 D4 G4|C#4 E4 A4"
  rounds = 8
  do r = 0 to rounds - 1
    do i = 1 to 8
      at = r * 8 + i - 1
      s~add(at, "CELLO", midiOf(ground~word(i)) + 12 * (midiOf(ground~word(i)) < 36), 0.95, 0.5)
      k = 0
      do name over chords~makeArray("|")[i]~subWords
        s~add(at + k * 0.03, "HARPSICHORD", midiOf(name), 0.9, 0.3)
        k = k + 1
      end
    end
  end
  do voice = 0 to 2
    at = (voice + 1) * 8
    k = 0
    do word over tune~subWords           -- each goes on till the last round is out
      parse var word name ":" value
      if value \== "" then long = value
      if at + k >= rounds * 8 then leave
      s~add(at + k, "VIOLIN", midiOf(name), long * 0.97, 0.56 - voice * 0.05)
      k = k + long
    end
  end
  at = rounds * 8
  s~add(at, "CELLO", midiOf("D2") + 12, 4, 0.5)
  do line over .array~of("VIOLIN F#5", "VIOLIN D5", "VIOLIN A4", "HARPSICHORD D4", "HARPSICHORD F#4", "HARPSICHORD A4")
    s~add(at, line~word(1), midiOf(line~word(2)), 4, 0.45)
  end
  return s
/* L. van Beethoven, the tune of the Ninth's last movement (1824), set for this band by the coder: cellos alone,
   then violins with a second voice, then all of them.                                                     */
::method joy class
  s = .MusicScore~new("Ode to Joy, from Symphony no. 9", "L. van Beethoven, 1824; this setting: Claude", 112, 16, 0.3, 0.25)
  a = "F#4:1 F#4 G4 A4 A4 G4 F#4 E4 D4 D4 E4 F#4"
  tune = a "F#4:1.5 E4:.5 E4:2" a "E4:1.5 D4:.5 D4:2" -
    "E4:1 E4 F#4 D4 E4 F#4:.5 G4 F#4:1 D4 E4 F#4:.5 G4 F#4:1 E4 D4 E4 A3:1 F#4:2 F#4:1 G4 A4 A4 G4 F#4 E4 D4 D4 E4 F#4 E4:1.5 D4:.5 D4:2"
  chords = "D D D A D D D A D D D A D D A D A D A D A B E A D D D A D D A D"
  under = "D4:1 D4 E4 F#4 F#4 E4 D4 C#4 B3 B3 C#4 D4 D4:1.5 C#4:.5 C#4:2 D4:1 D4 E4 F#4 F#4 E4 D4 C#4 B3 B3 C#4 D4 C#4:1.5 D4:.5 D4:2" -
    "C#4:1 C#4 D4 D4 C#4 D4:.5 E4 D4:1 D4 C#4 D4:.5 E4 D4:1 C#4 B3 B3 A3 D4:2 D4:1 E4 F#4 F#4 E4 D4 C#4 B3 B3 C#4 D4 C#4:1.5 D4:.5 D4:2"
  call deepStrings s, tune                                       -- 1: low strings alone
  s~line(64, "STRINGS", 0.5, tune, 0.95, 12)                  -- 2: violins, a second voice, plucked bass
  s~line(64, "CLARINET", 0.4, under, 0.95)
  call harmony s, 64, chords, "PIZZICATO", 0.5
  s~line(128, "TRUMPET", 0.75, tune, 0.85, 12)                -- 3: everybody
  s~line(128, "STRINGS", 0.7, tune, 0.9, 12)
  s~line(128, "HORN", 0.65, under, 0.9, 0)
  s~line(128, "FLUTE", 0.55, tune, 0.9, 24)
  call harmony s, 128, chords, "TROMBONES", 0.7
  do i = 0 to 31
    root = midiOf(chords~word(i + 1)"2")
    if root > 48 then root = root - 12
    if root < 38 then root = root + 12
    if i // 2 == 0 then s~add(128 + i * 2, "TIMPANI", root, 0, 0.6)
    if i // 8 == 0 then s~add(128 + i * 2, "CRASH", 0, 0, 0.55)
  end
  do name over "D3 A3 D4 F#4 A4 D5"~subWords
    s~add(192, "STRINGS", midiOf(name), 4, 0.75)
    s~add(192, "HORN", min(72, midiOf(name)), 4, 0.6)
  end
  s~add(192, "TIMPANI", 38, 0, 0.9); s~add(192, "CRASH", 0, 0, 0.8); s~add(192, "TROMBONES", 38, 4, 0.8)
  return s

/* John Brown's Body (traditional, about 1860), for trumpet, guitar and drums, in 6/8.  The three parts are DeepSeek's
   outline, which Tom Dyer brought: tune, chords and drum pattern as it gave them, the tune an octave lower for
   the trumpet.  First chorus: to the letter.  Second: bars 1, 5 and 9 as the coder knows the song, and a pick-up.
   A beat here is a dotted crotchet; E is a quaver.                                                            */
::method brown class
  s = .MusicScore~new("John Brown's Body, trumpet, guitar and drums", "traditional; parts outlined by DeepSeek", 104, 8, 0.22, 0.12)
  written = .array~of("D4:3 D4:3", "B3:2 D4:1 G4:2 A4:1", "B4:2 B4:1 B4:2 A4:1", "G4:6", "E4:3 E4:3", "G4:2 F#4:1 G4:2 E4:1", "D4:2 E4:1 D4:2 C4:1", "B3:6",-
    "D4:3 D4:3", "B3:2 D4:1 G4:2 A4:1", "B4:2 B4:1 B4:2 A4:1", "G4:3 G4:2 G4:1", "A4:3 A4:3", "G4:3 F#4:3", "G4:12", "")
  known = written~copy
  known[1] = "D4:2 D4:1 D4:2 C4:1"; known[9] = known[1]; known[5] = "E4:2 E4:1 E4:2 F#4:1"; known[8] = "B3:5 D4:1"
  chords = "G G G G C C G G G G B Em Am D7 G G"
  E = 1 / 3
  do chorus = 0 to 1
    tune = written
    if chorus == 1 then tune = known
    do bar = 1 to 16
      start = (chorus * 16 + bar - 1) * 2
      at = start
      do word over tune[bar]~subWords
        parse var word name ":" value
        s~add(at, "TRUMPET", midiOf(name), value * E * 0.9, 0.62)
        at = at + value * E
      end
      /* guitar: the bass on 1, the hand on 3 and 5 */
      parse value .directory~of(("G", "G2 B3 D4 G4"), ("C", "C3 C4 E4 G4"), ("B", "B2 B3 D#4 F#4"), ("Em", "E2 B3 E4 G4"), ("Am", "A2 A3 C4 E4"), ("D7", "D3 A3 C4 F#4"))[chords~word(bar)] with low hand
      s~add(start, "STEELGUITAR", midiOf(low), 1.6, 0.6)
      do beat over .array~of(2, 4)
        k = 0
        do name over hand~subWords
          s~add(start + beat * E + k * 0.02, "STEELGUITAR", midiOf(name), 0.55, 0.42)
          k = k + 1
        end
      end
      /* drums: the big one on 1 and 4, the snare on 2 3 5 6, the hat on all six; a roll at the end of each eight */
      do i = 0 to 5
        s~add(start + i * E, "HAT", 0, 0, 0.35)
        if i // 3 == 0 then s~add(start + i * E, "KICK", 0, 0, 0.7)
        else if bar // 8 \= 0 | i < 3 then s~add(start + i * E, "SNARE", 0, 0, 0.3 + 0.1 * (i // 3 == 2))
      end
      if bar // 8 == 0 then do i = 0 to 5
        s~add(start + 1 + i * E / 2, "SNARE", 0, 0, 0.3 + i * 0.07)
      end
    end
  end
  s~add(64, "TRUMPET", 67, 2, 0.65); s~add(64, "KICK", 0, 0, 0.8); s~add(64, "CRASH", 0, 0, 0.5)
  do name over "G2 B3 D4 G4"~subWords
    s~add(64, "STEELGUITAR", midiOf(name), 3, 0.5)
  end
  return s

::routine deepStrings
  use strict arg s, tune
  s~line(0, "CELLO", 0.5, tune, 0.97)
  s~line(0, "CELLO", 0.35, tune, 0.97, -12)
::routine harmony
  use strict arg s, at, chords, instrument, strength
  i = 0
  do name over chords~subWords
    root = midiOf(name"2")
    third = root + 4 - (wordPos(name, "E B") > 0)
    if name == "E" then third = root + 4
    s~add(at + i * 2, instrument, root, 0.9, strength)
    s~add(at + i * 2 + 1, instrument, root + 7, 0.8, strength * 0.8)
    do note over .array~of(root + 12, third + 12, root + 19)
      s~add(at + i * 2, "STRINGS", note, 1.9, strength * 0.55)
    end
    i = i + 1
  end
::routine midiOf public                  -- C4 is 60
  use strict arg name
  octave = name~right(1)
  at = wordPos(name~left(name~length - 1), "C C# D D# E F F# G G# A A# B")
  if at == 0 then at = wordPos(name~left(name~length - 1), "- Db - Eb - - Gb - Ab - Bb -")
  if at == 0 | \octave~datatype("W") then raise syntax 93.900 array("Not a note:" name)
  return 11 + at + octave * 12
::requires "MusicComposer.cls"
::requires "rxmath" LIBRARY
