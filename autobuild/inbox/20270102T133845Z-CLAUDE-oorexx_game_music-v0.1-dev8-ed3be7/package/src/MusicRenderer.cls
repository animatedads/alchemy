/* MusicRenderer.cls -- a piece of music to sound, and a whole game's music to a folder (a pack).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     r = .MusicRenderer~new(44100, 2)                     -- rate, channels; a third: a folder for finished notes, the
                                                             bank: what is in it is not made again
     r~makePack("music", .MusicComposer~new("D", 7))      -- every mood, every sting, and the index pack.txt
   With the native kernel a pack is the work of a minute; without it, of an hour or more: see README.   */

::class MusicRenderer public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-02"
::constant BANKED "b1"                    -- another word here when the models sound otherwise: what was kept is then made again
::constant LENGTHS "0.4 1 2 4 8 16 20"
::constant TAKES 4                     -- strokes of the same note in the bank: they come by turns
::constant TAIL 1.5                      -- seconds that ring on after a segment
::attribute rate get
::attribute channels get
::method init
  expose rate channels folder band notes sides kernel
  use strict arg rate = 44100, channels = 2, folder = ""
  if channels \= 1 & channels \= 2 then raise syntax 93.900 array("One channel or two, not" channels)
  kernel = .MusicKernel~current
  band = .MusicInstruments~new(rate)
  notes = .directory~new
  if folder \== "" then call makeFolder folder
  /* where they sit, left -1 to right 1; the low ones and the drum that leads stay in the middle */
  sides = .directory~new
  places = "VIOLIN -.45 STRINGS -.15 SPICCATO -.3 CELLO .3 PIZZICATO .25 HORN -.3 TRUMPET .25 TROMBONES .35 FLUTE .1 CLARINET .2 HARP -.4 GUITAR -.1" -
           "OBOE .15 SAX -.15 EPIANO .25 BRUSH -.2 HARPSICHORD .2 STEELGUITAR .3 PIANO -.15 CELESTA .3 GLOCKENSPIEL .35 VIBRAPHONE .2 MARIMBA .25 CHOIR 0 CHOIROO 0 HAT .35 OPENHAT .35 RIDE -.4 CRASH -.35" -
           "TOM -.2 FLOORTOM .3 CLEANGUITAR .35 POWERLEFT -.85 POWERRIGHT .85 LEADGUITAR .05 SHAKER -.4 TAMBOURINE .45 WOODBLOCK -.35 TRIANGLE .4 TIMPANI .15 RIM -.15 BELL 0"
  do i = 1 to places~words by 2
    sides[places~word(i)] = places~word(i + 1)
  end
/* One note as a disc: made once, kept here, and in the folder too, if there is one: the next song finds it there.  What is in
   the folder was made by these models and this kernel: another BANKED makes another folder of it.                    */
::method note
  expose rate folder band notes kernel
  use strict arg instrument, midi, seconds, strength, take = 0, from = 0
  seconds = (seconds * 20)~format(, 0, 0) / 20
  strength = max(0.05, (strength * 20)~format(, 0, 0) / 20)
  if band~isDrum(instrument) then seconds = 0
  name = midi"_"seconds"_"strength"_"take
  if from > 0 then name = name"_from_"from
  if notes~hasIndex(instrument name) then return notes[instrument name]
  file = ""
  if folder \== "" then do
    place = folder"/"kernel~name"_"self~BANKED"_"rate
    call makeFolder place; call makeFolder place"/"instrument
    file = place"/"instrument"/"name".raw"
    if SysFileExists(file) then do
      in = .Stream~new(file)
      if in~open("read") \== "READY:" then raise syntax 98.900 array("The note" file "cannot be read")
      disc = kernel~discOf(in~charIn(1, in~chars))
      in~close
      notes[instrument name] = disc
      return disc
    end
  end
  mark = kernel~mark
  sound = band~note(instrument, midi, seconds, strength, take)
  if from > 0 then sound = self~slid(sound, from - midi)
  disc = kernel~press(sound)
  kernel~sweep(mark)
  if file \== "" then do
    half = file"."SysQueryProcess("PID")   -- (a second process may be making the same: it is moved when whole)
    out = .Stream~new(half)
    if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The note" half "cannot be written")
    out~charOut(kernel~discBytes(disc))
    out~close
    if SysFileMove(half, file) \= 0 then call SysFileDelete half
  end
  notes[instrument name] = disc
  return disc
/* The finger goes to the next fret, or the hand along the string, without a new stroke: the note comes from STEPS away, is nearly
   there after a tenth of a second, and has no attack of its own but a soft one.                                        */
::method slid private
  expose rate kernel
  use strict arg sound, steps
  out = kernel~slide(sound, rxCalcPower(2, steps / 12, 9), rxCalcExp(-1 / (0.035 * rate), 9), (0.03 * rate) % 1)
  rise = (0.018 * rate) % 1
  kernel~rise(out, rise, rise)
  return out
/* A stroke: a disc, how many samples of it, where it is let go and how it then dies.  A string that was struck or plucked is the same
   sound however long the key stays down: so the bank holds a few lengths, and the note is cut from the next longer one.  */
::method stroke
  expose rate band
  use strict arg instrument, midi, seconds, strength, take, from = 0
  way = band~instrument(instrument)~LETGO_IN
  if way == "" then return .array~of(self~note(instrument, midi, seconds, strength, take, from), 1E9, 1E9, 1)
  if way == "never" then return .array~of(self~note(instrument, midi, 1, strength, take, from), 1E9, 1E9, 1)
  parse var way release gone
  do long over self~LENGTHS~subWords
    if long >= seconds then leave
  end
  at = (seconds * rate) % 1
  return .array~of(self~note(instrument, midi, long, strength, take, from), at + (gone * rate) % 1, at, rxCalcExp(-6.9078 / (release * rate), 9))

/* Notes to an array of one or two tapes.  BEAT: seconds.  LONG: seconds of music; the tail comes on top.
   WET 0 to 1, and how long the room rings.  Each instrument goes over a strip of the DESK, then to the room. */
::method render
  expose rate channels sides kernel
  use strict arg list, beat, long, wet = 0.25, rings = 1.8, loose = 0.004, desk = (.MusicDesk~new(self~rate, "PLAIN")), tail = (self~TAIL)
  n = ((long + tail) * rate) % 1
  left = kernel~tape(n); right = .nil; wetLeft = kernel~tape(n); wetRight = .nil
  if channels == 2 then do
    right = kernel~tape(n); wetRight = kernel~tape(n)
  end
  dice = .MusicDice~new(list~items + 3)
  strokes = .directory~new
  parts = .directory~new
  do note over list
    if \parts~hasIndex(note~instrument) then parts[note~instrument] = .array~new
    parts[note~instrument]~append(note)
  end
  do name over parts~allIndexes~sort
    side = 0
    if sides~hasIndex(name) then side = sides[name]
    gl = rxCalcCos((side + 1) * 45, 9, "D") * 1.35 / 32767; gr = rxCalcSin((side + 1) * 45, 9, "D") * 1.35 / 32767
    if channels == 1 then gl = 1 / 32767
    hits = .array~new; first = n; last = 0
    do note over parts[name]
      key = name note~midi
      if \strokes~hasIndex(key) then strokes[key] = dice~upTo(self~TAKES)
      take = strokes[key] // self~TAKES
      strokes[key] = strokes[key] + 1
      hit = self~stroke(name, note~midi, note~long * beat, max(0.05, min(1, note~strength + 0.12 * (dice~real - 0.5))), take, note~from)      -- no two strokes are one
      at = max(0, note~at * beat + (dice~real - 0.5) * 2 * loose)       -- nobody plays on the very sample
      i = (at * rate) % 1
      count = min(kernel~discItems(hit[1]), hit[2], n - i)
      if count < 1 then iterate
      hits~append(.array~of(hit[1], i, count, hit[3], hit[4]))
      first = min(first, i); last = max(last, i + count)
    end
    if hits~items == 0 then iterate
    /* in a long piece the desk works only where the instrument plays, and two seconds on for its echo */
    if n < 30 * rate then do
      first = 0; last = n
    end
    else last = min(n, last + 2 * rate)
    size = last - first
    mark = kernel~mark
    l = kernel~tape(size); r = .nil
    if channels == 2 then r = kernel~tape(size)
    do hit over hits
      disc = hit[1]; i = hit[2] - first; count = hit[3]
      if hit[4] >= count then do
        kernel~lay(disc, l, i, count, gl)
        if r \== .nil then kernel~lay(disc, r, i, count, gr)
      end
      else do
        kernel~layCut(disc, l, i, count, gl, hit[4], hit[5])
        if r \== .nil then kernel~layCut(disc, r, i, count, gr, hit[4], hit[5])
      end
    end
    desk~strip(name, l, r)
    send = desk~sendOf(name)
    if desk~manner == "PLAIN" then send = 1
    kernel~mix(left, l, first, 0, size, 1); kernel~mix(wetLeft, l, first, 0, size, send)
    if r \== .nil then do
      kernel~mix(right, r, first, 0, size, 1); kernel~mix(wetRight, r, first, 0, size, send)
    end
    kernel~sweep(mark)
  end
  if wet > 0 then do
    dry = kernel~copy(wetLeft, -1); dryRight = .nil          -- (the room adds to what it is given: that is taken off again)
    if wetRight \== .nil then dryRight = kernel~copy(wetRight, -1)
    desk~space(left, right, wetLeft, wetRight, wet, rings)
    kernel~mix(left, dry, 0, 0, n, 1)
    if right \== .nil then kernel~mix(right, dryRight, 0, 0, n, 1)
  end
  edge = min(n, (rate * 0.25) % 1)       -- the tail ends in silence
  kernel~line(left, n - edge, edge, 1, -1 / edge)
  if right \== .nil then kernel~line(right, n - edge, edge, 1, -1 / edge)
  return .array~of(left, right)

::method power class                     -- the mean power of the music itself, without the tail
  use strict arg sound, count
  kernel = .MusicKernel~current
  sum = kernel~power(sound[1], count)
  if sound[2] \== .nil then sum = sum + kernel~power(sound[2], count)
  return sum / (count / 7)
::method scaled class                    -- in place: louder by G, and bent over above 0.7 so that nothing is cut off
  use strict arg sound, g
  do side over sound
    if side \== .nil then .MusicKernel~current~bend(side, g)
  end
  return sound

/*----------------------------------------------------------------------------*/
/* A pack: NAMES may be some of the moods, so that two processes share the work; INDEX then writes
   pack.txt once all are there.                                                                     */
::method makePack
  use strict arg folder, composer, names = (.MusicMood~names), stings = .true, tell = .true
  call makeFolder folder
  do name over names~subWords
    self~makeMood(folder, composer~piece(name), tell, .MusicDesk~forStyle(composer~style~name))
  end
  if stings then self~makeStings(folder, composer, tell)
  if names == .MusicMood~names then if stings then self~index(folder, composer)
::method makeMood
  expose rate kernel
  use strict arg folder, piece, tell = .true, manner = "STUDIO"
  beat = 60 / piece~tempo
  mood = piece~mood
  rings = 1.5
  if piece~beats == 3 | mood~tension > 0.6 then rings = 2.6
  lines = .array~new
  do line over .array~of("DRUMS 1 .085 .16", "BASS 1 .09 .07", "CHORDS 1 .07 .34", "TUNE 1 .10 .30", "TUNE 2 .09 .30")
    parse var line layer variant goal wet
    gain = 0
    desk = .MusicDesk~new(rate, manner)
    do segment = 1 to piece~SEGMENTS
      notes = piece~layer(layer, variant, segment)
      if notes~items == 0 then iterate
      call time "R"
      mark = kernel~mark
      sound = self~render(notes, beat, piece~seconds, wet, rings, 0.004, desk)
      if gain == 0 then do               -- one gain for the layer, or it would swell from part to part
        gain = rxCalcSqrt(self~class~power(sound, (piece~seconds * rate) % 1), 9)
        gain = goal * (0.7 + 0.45 * mood~energy) / max(gain, 0.02)
      end
      self~class~scaled(sound, gain)
      file = piece~name"_"layer"_"variant"_"segment".wav"
      .MusicWave~save(folder"/"file, rate, sound[1], sound[2])
      kernel~sweep(mark)
      lines~append("layer" piece~name layer variant segment file)
      if tell then say file notes~items "notes in" time("E")~format(, 1)" s"
    end
  end
  lines~insert("mood" piece~name mood~valence mood~energy mood~tension piece~tempo piece~beats piece~seconds piece~SEGMENTS piece~scale~name, .nil)
  call writeLines folder"/"piece~name".part", lines
::method makeStings
  expose rate
  use strict arg folder, composer, tell = .true
  lines = .array~new
  beat = 60 / composer~STINGTEMPO
  do name over composer~stingNames~subWords
    call time "R"
    notes = composer~sting(name)
    long = 0
    do note over notes
      long = max(long, (note~at + note~long) * beat)
    end
    long = max(long, 0.6)
    desk = .MusicDesk~new(rate, .MusicDesk~forStyle(composer~style~name))
    sound = self~render(notes, beat, long, 0.28, 2, 0.004, desk)
    gain = rxCalcSqrt(self~class~power(sound, (long * rate) % 1), 9)
    goal = 0.15
    if name == "PICKUP" then goal = 0.07
    self~class~scaled(sound, goal / max(gain, 0.01))
    .MusicWave~save(folder"/STING_"name".wav", rate, sound[1], sound[2])
    lines~append("sting" name "STING_"name".wav" long)
    if tell then say "STING_"name".wav" notes~items "notes in" time("E")~format(, 1)" s"
  end
  call writeLines folder"/STINGS.part", lines
::method index
  expose rate channels
  use strict arg folder, composer
  lines = .array~of("musicpack 1", "made key" composer~key "seed" composer~seed "style" composer~style~name "rate" rate "channels" channels)
  call SysFileTree folder"/*.part", "PART.", "FO"
  do i = 1 to part.0
    in = .Stream~new(part.i)
    lines~appendAll(in~arrayIn)
    in~close
    call SysFileDelete part.i
  end
  call writeLines folder"/pack.txt", lines

::routine makeFolder
  use strict arg folder
  if SysFileExists(folder) then return
  call SysMkDir folder
  if result \= 0 then if \SysFileExists(folder) then raise syntax 98.900 array("The folder" folder "cannot be made")
::routine writeLines
  use strict arg file, lines
  out = .Stream~new(file)
  if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The file" file "cannot be written")
  out~arrayOut(lines)
  out~close

::requires "MusicWave.cls"
::requires "MusicKernel.cls"
::requires "MusicDesk.cls"
::requires "MusicInstruments.cls"
::requires "MusicComposer.cls"
::requires "rxmath" LIBRARY
