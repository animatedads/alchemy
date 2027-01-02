/* MusicSong.cls -- a song: a band, singers, and how loud each part of it may be; and the studio that makes the record.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     song   = .MusicSongs~louder(words)                              -- a power ballad; WORDS a MusicWords
     studio = .MusicStudio~new(44100, "ARENA")
     sides  = studio~record(song, singer)                            -- two tapes; singer .nil: an oboe has the tune

   A song goes by the clock: one tempo, so that what is sung and what is played stay together.                 */
::requires "MusicSinger.cls"
::requires "MusicRenderer.cls"
::requires "MusicClassics.cls"
::requires "rxmath" LIBRARY

::class MusicSong public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute title get
::attribute by get
::attribute tempo get
::attribute score get                    -- a MusicScore: the band
::attribute sung get                     -- arrays of: beat, MusicLyric, MusicManner, level 0 to 1, who (LEAD or a place -1 to 1)
::attribute parts get                    -- arrays of: name, first beat, dB
::attribute amps get                     -- a directory: instrument to amplifier (MusicDesk~ampNames)
::method init
  expose title by tempo score sung parts amps
  use strict arg title, by, tempo, wet = 0.2
  score = .MusicScore~new(title, by, tempo, 16, wet, 0)
  sung = .array~new; parts = .array~new; amps = .directory~new
::method part                            -- from this beat on the song is this loud
  expose parts
  use strict arg name, beat, dB
  parts~append(.array~of(name, beat, dB))
::method sing
  expose sung
  use strict arg beat, lyric, manner, level = 1, who = "LEAD"
  sung~append(.array~of(beat, lyric, manner, level, who))
::method move                            -- the whole song so many semitones higher, for another singer
  expose score sung
  use strict arg steps
  range = .MusicRange~new; notes = score~notes~copy; score~notes~empty
  do n over notes
    midi = n~midi
    if midi > 0 then midi = range~fold(n~instrument, midi + steps)      -- a drum has no note
    from = n~from
    if from > 0 then from = from + midi - n~midi
    score~add(n~at, n~instrument, midi, n~long, n~strength, from)
  end
  part = .MusicPartHigher~new(steps)
  do one over sung
    one[2] = one[2]~voiced(part)
  end
::method compass                         -- the lowest and the highest note of the one in front
  expose sung
  low = 128; high = 0
  do one over sung
    if one[5] == "LEAD" then do n over one[2]~notes
      low = min(low, n[2]); high = max(high, n[2])
    end
  end
  return low high
::method words                           -- the words of the one in front, line by line
  expose sung
  out = .array~new
  do one over sung
    if one[5] == "LEAD" then out~append(one[2]~text)
  end
  return out

/* Chords by the beat; asked for a voice under a tune, it answers with a note of the chord. */
::class MusicChords public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::method init
  expose list
  list = .array~new
::method add                             -- NAME: C Am F#m D7 Gsus4 G/B; from BEAT on, HIGHER semitones
  expose list
  use strict arg beat, name, higher = 0
  parse var name root "/" bass
  first = root~left(1)
  if "#b"~pos(root~substr(2, 1)) > 0 then first = root~left(2)
  kind = root~substr(first~length + 1)
  steps = .directory~of(("x", "0 4 7"), ("xm", "0 3 7"), ("x7", "0 4 7 10"), ("xsus4", "0 5 7"))["x"kind]
  if steps == .nil then raise syntax 93.900 array("There is no chord" name)
  base = (midiOf(first"4") + higher) // 12
  if bass == "" then low = base
  else low = (midiOf(bass"4") + higher) // 12
  list~append(.array~of(beat, base, steps, low))
::method at
  expose list
  use strict arg beat
  found = list[1]
  do one over list
    if one[1] <= beat + 0.01 then found = one
    else leave
  end
  return found
::method tones                           -- the notes of the chord from LOW up, HOW many
  use strict arg beat, low, many
  parse value self~at(beat)~makeString("L", "|") with . "|" base "|" steps "|" .
  out = .array~new
  do midi = low while out~items < many
    if wordPos((midi - base + 120) // 12, steps) > 0 then out~append(midi)
  end
  return out
::method bass                            -- the lowest note, from LOW up
  use strict arg beat, low
  tone = self~at(beat)[4]
  return low + (tone - low // 12 + 12) // 12
::method under                           -- a note of the chord at least LEAST below
  use strict arg beat, midi, least
  parse value self~at(beat)~makeString("L", "|") with . "|" base "|" steps "|" .
  n = midi - least
  do while wordPos((n - base + 120) // 12, steps) == 0
    n = n - 1
  end
  return n

::class MusicPartUnder public             -- for MusicLyric~voiced
::method init
  expose chords from least octave
  use strict arg chords, from, least, octave = 0
::method note
  expose chords from least octave
  use strict arg at, midi
  return chords~under(from + at, midi, least) + octave
::class MusicPartHigher public
::method init
  expose steps
  use strict arg steps
::method note
  expose steps
  use strict arg at, midi
  return midi + steps

/*----------------------------------------------------------------------------*/
::class MusicStudio public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute report get
::attribute stems unguarded              -- a folder: band, voice and voices are written there too, before the master
::method init
  expose rate manner report stems bank
  use strict arg rate = 44100, manner = "ARENA", bank = ""          -- BANK: a folder, see MusicRenderer
  report = .array~new; stems = ""
::method stem private                    -- at a fifth of its strength, so that none is cut off
  expose rate stems
  use strict arg name, left, right
  if stems == "" then return
  kernel = .MusicKernel~current; mark = kernel~mark
  .MusicWave~save(stems"/"name".wav", rate, kernel~copy(left, 0.2), kernel~copy(right, 0.2))
  kernel~sweep(mark)
::method record
  expose rate manner report bank
  use strict arg song, singer = .nil, tell = .false, instead = "OBOE"
  call time "R"
  kernel = .MusicKernel~current
  beat = 60 / song~tempo
  notes = .array~new
  do n over song~score~notes
    notes~append(.MusicNote~new(n~at * beat, n~instrument, n~midi, max(0.05, n~long * beat), n~strength, n~from))
  end
  if singer == .nil then do one over song~sung
    if one[5] == "LEAD" then do n over one[2]~tune(one[1], instead, 0.7 * one[4])
      notes~append(.MusicNote~new(n~at * beat, n~instrument, n~midi, n~long * beat, n~strength))
    end
  end
  long = song~score~ends * beat
  desk = .MusicDesk~new(rate, manner)
  do name over song~amps~allIndexes
    desk~plug(name, song~amps[name])
  end
  sides = .MusicRenderer~new(rate, 2, bank)~render(notes, 1, long, song~score~wet, 2.4, 0.005, desk, 3)
  n = sides[1]~items
  if tell then say "the band:" notes~items "notes," long~format(, 0) "s," time("E")~format(, 0) "s of work"
  self~stem("band", sides[1], sides[2])
  if singer \== .nil then do
    if singer~rate \= rate then raise syntax 93.900 array("The singer sings at" singer~rate", the studio runs at" rate)
    do who over .array~of("VOICE", "VOICES")
      mark = kernel~mark
      left = kernel~tape(n); right = kernel~tape(n); some = .false
      do one over song~sung
        parse value one[5] with place
        if (place == "LEAD") \= (who == "VOICE") then iterate
        if place == "LEAD" then place = 0
        inner = kernel~mark
        sung = singer~sing(one[2], song~tempo, one[3])
        at = ((one[1] * beat - sung~lead) * rate) % 1; from = max(0, -at); at = max(0, at)
        count = min(sung~tape~items - from, n - at)
        kernel~mix(left, sung~tape, at, from, count, one[4] * rxCalcCos((place + 1) * 45, 9, "D") * 1.4142)
        kernel~mix(right, sung~tape, at, from, count, one[4] * rxCalcSin((place + 1) * 45, 9, "D") * 1.4142)
        kernel~sweep(inner)
        some = .true
        if tell then say who one[1]":" one[2]~text "("time("E")~format(, 0) "s)"
      end
      if some then do
        desk~strip(who, left, right)
        self~stem(who~lower, left, right)
        send = desk~sendOf(who)
        if who == "VOICE" then self~compare(song, left, right, sides, beat)
        wetLeft = kernel~copy(left, send); wetRight = kernel~copy(right, send)
        kernel~mix(sides[1], left, 0, 0, n, 1); kernel~mix(sides[2], right, 0, 0, n, 1)
        /* the room adds to what it is given, and that has been added already */
        dryLeft = kernel~copy(wetLeft, -1); dryRight = kernel~copy(wetRight, -1)
        desk~space(sides[1], sides[2], wetLeft, wetRight, song~score~wet, 2.2)
        kernel~mix(sides[1], dryLeft, 0, 0, n, 1); kernel~mix(sides[2], dryRight, 0, 0, n, 1)
      end
      kernel~sweep(mark)
    end
  end
  self~ride(song, sides, beat)
  desk~master(sides[1], sides[2])
  report~appendAll(desk~report)
  return sides
::method compare private                 -- the one in front against the band, in each part: about 0 dB is a record, far below it nobody hears the words
  expose rate report
  use strict arg song, left, right, sides, beat
  kernel = .MusicKernel~current
  do i = 1 to song~parts~items
    from = (song~parts[i][2] * beat * rate) % 1; stop = left~items
    if i < song~parts~items then stop = min(stop, (song~parts[i + 1][2] * beat * rate) % 1)
    n = stop - from
    if n < 1 then iterate
    sums = .array~new; mark = kernel~mark
    do pair over .array~of(.array~of(left, right), sides)
      sum = 0
      do side over pair
        piece = kernel~tape(n); kernel~mix(piece, side, 0, from, n, 1); sum = sum + kernel~power(piece, n)
      end
      sums~append(sum)
    end
    kernel~sweep(mark)
    if sums[1] > 0 & sums[2] > 0 then report~append(song~parts[i][1] || ": voice" (10 * rxCalcLog10(sums[1] / sums[2], 9))~format(, 1) "dB over the band")
  end
::method ride private                    -- the hand on the fader: a second from one part's level to the next
  expose rate
  use strict arg song, sides, beat
  kernel = .MusicKernel~current
  n = sides[1]~items; was = 1; at = 0
  do i = 1 to song~parts~items
    next = rxCalcPower(10, song~parts[i][3] / 20, 9)
    from = min(n, max(at, ((song~parts[i][2] * beat - 0.15) * rate) % 1)); turn = min(n - from, (0.15 * rate) % 1)
    if i == 1 then do
      was = next; from = 0; turn = 0
    end
    do side over sides
      kernel~line(side, at, from - at, was, 0)
      if turn > 0 then kernel~line(side, from, turn, was, (next - was) / turn)
    end
    at = from + turn; was = next
  end
  do side over sides
    kernel~line(side, at, n - at, was, 0)
  end
