/* MusicRenderer.cls -- a piece of music to sound, and a whole game's music to a folder (a pack).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     r = .MusicRenderer~new(44100, 2, "bank")             -- rate, channels, a folder for finished notes ("" for none)
     r~makePack("music", .MusicComposer~new("D", 7))      -- every mood, every sting, and the index pack.txt
   This is slow work, done once when a game is made and not while it is played: see README.          */

::class MusicRenderer public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant TAKES 3                     -- strokes of the same note in the bank: they come by turns
::constant TAIL 1.5                      -- seconds that ring on after a segment
::attribute rate get
::attribute channels get
::method init
  expose rate channels folder band notes sides
  use strict arg rate = 44100, channels = 2, folder = ""
  if channels \= 1 & channels \= 2 then raise syntax 93.900 array("One channel or two, not" channels)
  band = .MusicInstruments~new(rate)
  notes = .directory~new
  if folder \== "" then call makeFolder folder
  /* where they sit, left -1 to right 1; the low ones and the drum that leads stay in the middle */
  sides = .directory~new
  places = "VIOLIN -.45 STRINGS -.15 SPICCATO -.3 CELLO .3 PIZZICATO .25 HORN -.3 TRUMPET .25 TROMBONES .35 FLUTE .1 CLARINET .2 HARP -.4 GUITAR -.1" -
           "OBOE .15 SAX -.15 EPIANO .25 BRUSH -.2 HARPSICHORD .2 STEELGUITAR .3 PIANO -.15 CELESTA .3 GLOCKENSPIEL .35 VIBRAPHONE .2 MARIMBA .25 CHOIR 0 CHOIROO 0 HAT .35 OPENHAT .35 RIDE -.4 CRASH -.35" -
           "TOM -.2 FLOORTOM .3 SHAKER -.4 TAMBOURINE .45 WOODBLOCK -.35 TRIANGLE .4 TIMPANI .15 RIM -.15 BELL 0"
  do i = 1 to places~words by 2
    sides[places~word(i)] = places~word(i + 1)
  end
/* One note as bytes, two to a sample, high byte first: made once, kept here and in the folder. */
::method note
  expose rate folder band notes
  use strict arg instrument, midi, seconds, strength, take = 0
  seconds = (seconds * 20)~format(, 0, 0) / 20
  strength = max(0.1, strength~format(, 1, 0))
  if band~isDrum(instrument) then seconds = 0
  name = instrument"_"midi"_"seconds"_"strength"_"rate"_"take
  if notes~hasIndex(name) then return notes[name]
  file = folder"/"name".raw"
  if folder \== "" then if SysFileExists(file) then do
    in = .Stream~new(file)
    if in~open("read") \== "READY:" then raise syntax 98.900 array("The note" file "cannot be read")
    bytes = in~charIn(1, in~chars)
    in~close
    notes[name] = bytes
    return bytes
  end
  bytes = .MusicWave~pack(band~note(instrument, midi, seconds, strength, take))
  if folder \== "" then do               -- (a second process may be making the same: it is moved when whole)
    half = file"."SysQueryProcess("PID")
    out = .Stream~new(half)
    if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The note" half "cannot be written")
    out~charOut(bytes)
    out~close
    call SysFileMove half, file
    if result \= 0 then call SysFileDelete half
  end
  notes[name] = bytes
  return bytes

/* Notes to an array of one or two arrays of samples.  BEAT: seconds.  LONG: seconds of music; the
   tail comes on top.  WET 0 to 1, and how long the room rings.                                      */
::method render
  expose rate channels sides
  use strict arg list, beat, long, wet = 0.25, rings = 1.8, loose = 0.004
  n = ((long + self~TAIL) * rate) % 1
  left = .MusicInstrument~zeros(n); right = .nil
  if channels == 2 then right = .MusicInstrument~zeros(n)
  dice = .MusicDice~new(list~items + 3)
  strokes = .directory~new
  do note over list
    key = note~instrument note~midi
    if \strokes~hasIndex(key) then strokes[key] = 0
    take = strokes[key] // self~TAKES
    strokes[key] = strokes[key] + 1
    bytes = self~note(note~instrument, note~midi, note~long * beat, max(0.1, min(1, note~strength + 0.12 * (dice~real - 0.5))), take)      -- no two strokes are one
    at = max(0, note~at * beat + (dice~real - 0.5) * 2 * loose)       -- nobody plays on the very sample
    i = (at * rate) % 1
    count = min(bytes~length % 2, n - i)
    p = 1
    if channels == 2 then do
      side = 0
      if sides~hasIndex(note~instrument) then side = sides[note~instrument]
      gl = rxCalcCos((side + 1) * 45, 9, "D") * 1.35 / 32767; gr = rxCalcSin((side + 1) * 45, 9, "D") * 1.35 / 32767
      do i = i + 1 for count
        x = c2d(substr(bytes, p, 2), 2)
        left[i] = left[i] + x * gl
        right[i] = right[i] + x * gr
        p = p + 2
      end
    end
    else do i = i + 1 for count
      left[i] = left[i] + c2d(substr(bytes, p, 2), 2) / 32767
      p = p + 2
    end
  end
  if wet > 0 then self~room(left, right, wet, rings)
  edge = (rate * 0.25) % 1               -- the tail ends in silence
  do i = 1 to edge
    g = i / edge
    left[n - i + 1] = left[n - i + 1] * g
    if right \== .nil then right[n - i + 1] = right[n - i + 1] * g
  end
  return .array~of(left, right)

/* The room: four delays that feed each other, each losing its treble as it goes round.  What comes
   back from a room has little above 5 kHz, so it is worked at a quarter of 44100.                   */
::method room private
  expose rate
  use strict arg left, right, wet, rings
  k = max(1, rate % 11000)
  r = rate / k
  n = left~items % k
  sizes = .array~of((r * 0.0297) % 1, (r * 0.0371) % 1, (r * 0.0437) % 1, (r * 0.0533) % 1)
  a = .MusicInstrument~zeros(sizes[1]); b = .MusicInstrument~zeros(sizes[2]); c = .MusicInstrument~zeros(sizes[3]); d = .MusicInstrument~zeros(sizes[4])
  g = .array~new
  do s over sizes
    g~append(rxCalcExp(-6.9078 * s / r / rings, 9))
  end
  g1 = g[1]; g2 = g[2]; g3 = g[3]; g4 = g[4]
  na = sizes[1]; nb = sizes[2]; nc = sizes[3]; nd = sizes[4]
  ne = (r * 0.0083) % 1; nf = (r * 0.0127) % 1; nw = (r * 0.017) % 1
  e = .MusicInstrument~zeros(ne); f = .MusicInstrument~zeros(nf); w = .MusicInstrument~zeros(nw)
  ia = 1; ib = 1; ic = 1; id = 1; ie = 1; if = 1; iw = 1
  la = 0; lb = 0; lc = 0; ld = 0; oldL = 0; oldR = 0; rumble = 0
  do j = 0 to n - 1
    base = j * k
    x = 0
    do i = base + 1 to base + k
      x = x + left[i]
    end
    if right \== .nil then do i = base + 1 to base + k
      x = x + right[i]
    end
    x = x / k * 0.5
    rumble = rumble + 0.07 * (x - rumble)          -- no bass in the room, or it booms
    t = w[iw]; w[iw] = x - rumble; iw = iw + 1
    if iw > nw then iw = 1
    u = e[ie]; v = t + 0.6 * u; e[ie] = v; t = u - 0.6 * v; ie = ie + 1
    if ie > ne then ie = 1
    u = f[if]; v = t + 0.6 * u; f[if] = v; t = u - 0.6 * v; if = if + 1
    if if > nf then if = 1
    la = la + 0.62 * (a[ia] - la); lb = lb + 0.62 * (b[ib] - lb); lc = lc + 0.62 * (c[ic] - lc); ld = ld + 0.62 * (d[id] - ld)
    va = la * g1; vb = lb * g2; vc = lc * g3; vd = ld * g4
    half = (va + vb + vc + vd) * 0.5
    a[ia] = t + va - half; b[ib] = vb - half - t; c[ic] = t + vc - half; d[id] = vd - half + t
    ia = ia + 1; ib = ib + 1; ic = ic + 1; id = id + 1
    if ia > na then ia = 1
    if ib > nb then ib = 1
    if ic > nc then ic = 1
    if id > nd then id = 1
    newL = (la + lc) * wet * 1.5; newR = (lb - ld) * wet * 1.5
    if right == .nil then newL = (la + lb + lc - ld) * wet * 1.1
    do i = 1 to k
      part = i / k
      at = base + i
      left[at] = left[at] + oldL + (newL - oldL) * part
      if right \== .nil then right[at] = right[at] + oldR + (newR - oldR) * part
    end
    oldL = newL; oldR = newR
  end

::method power class                     -- the mean power of the music itself, without the tail
  use strict arg sound, count
  sum = 0
  do i = 1 to count by 7
    sum = sum + sound[1][i] ** 2
  end
  if sound[2] \== .nil then do i = 1 to count by 7
    sum = sum + sound[2][i] ** 2
  end
  return sum / (count / 7)
::method scaled class                    -- in place: louder by G, and bent over above 0.7 so that nothing is cut off
  use strict arg sound, g
  do side over sound
    if side == .nil then iterate
    do i = 1 to side~items
      x = side[i] * g
      if x > 0.7 then x = 0.7 + 0.28 * (1 - 1 / (1 + (x - 0.7) / 0.28))
      else if x < -0.7 then x = -0.7 - 0.28 * (1 - 1 / (1 + (-x - 0.7) / 0.28))
      side[i] = x
    end
  end
  return sound

/*----------------------------------------------------------------------------*/
/* A pack: NAMES may be some of the moods, so that two processes share the work; INDEX then writes
   pack.txt once all are there.                                                                     */
::method makePack
  use strict arg folder, composer, names = (.MusicMood~names), stings = .true, tell = .true
  call makeFolder folder
  do name over names~subWords
    self~makeMood(folder, composer~piece(name), tell)
  end
  if stings then self~makeStings(folder, composer, tell)
  if names == .MusicMood~names then if stings then self~index(folder, composer)
::method makeMood
  expose rate
  use strict arg folder, piece, tell = .true
  beat = 60 / piece~tempo
  mood = piece~mood
  rings = 1.5
  if piece~beats == 3 | mood~tension > 0.6 then rings = 2.6
  lines = .array~new
  do line over .array~of("DRUMS 1 .085 .16", "BASS 1 .09 .07", "CHORDS 1 .07 .34", "TUNE 1 .10 .30", "TUNE 2 .09 .30")
    parse var line layer variant goal wet
    gain = 0
    do segment = 1 to piece~SEGMENTS
      notes = piece~layer(layer, variant, segment)
      if notes~items == 0 then iterate
      call time "R"
      sound = self~render(notes, beat, piece~seconds, wet, rings)
      if gain == 0 then do               -- one gain for the layer, or it would swell from part to part
        gain = rxCalcSqrt(self~class~power(sound, (piece~seconds * rate) % 1), 9)
        gain = goal * (0.7 + 0.45 * mood~energy) / max(gain, 0.02)
      end
      self~class~scaled(sound, gain)
      file = piece~name"_"layer"_"variant"_"segment".wav"
      .MusicWave~save(folder"/"file, rate, sound[1], sound[2])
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
    sound = self~render(notes, beat, long, 0.28, 2)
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
::requires "MusicInstruments.cls"
::requires "MusicComposer.cls"
::requires "rxmath" LIBRARY
