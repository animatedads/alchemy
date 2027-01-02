/* MusicSinger.cls -- words to a tune, and somebody who sings them.  An option: nothing else in the library needs it.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     words  = .MusicWords~new("lexicon/ballad.tsv")                  -- how words are said
     lyric  = .MusicLyric~new("This:G4/.5 love:G4/.5 is:A4/.5 loud,er:E5/1.5,D5/.5 -/1 oh:C5/1+D5/2", words)
     singer = .MusicSinger~open("/voices/Chiaki", "/lib/libonnxruntime.so")   -- a DiffSinger voice in its folder
     if singer == .nil then say .MusicSinger~whyNot                  -- then lyric~tune gives the notes to an instrument
     sung   = singer~sing(lyric, 72, .MusicManner~new)               -- a tape; sung~lead seconds before the first beat

   WORD:NOTE/BEATS.  A comma goes on to the next syllable, a plus holds the syllable over to another note, -/BEATS
   is a rest (and, if there is time, a breath).  love[L AH V]:... says how, where the lexicon is wrong.

   The voice is a set of trained models, not of recorded sounds: how long each sound lasts, how the pitch moves, how
   tense and how breathy the throat is, the spectrum, and the sound itself.  A vowel falls on the beat; the
   consonants before it take their time from the note before.  The voice is never part of this package: see README. */
::requires "MusicKernel.cls"
::requires "MusicClassics.cls"           -- midiOf, MusicNote
::requires "rxmath" LIBRARY

/*----------------------------------------------------------------------------*/
/* How words are said: a file of WORD<tab>PHONES, more than one way apart by |; what is not in it is asked of Phonom
   SLAM (PhonomPredictor.cls), if that is to be had.                                                        */
::class MusicWords public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::constant VOWELS "AA AE AH AO AW AX AY EH ER EY IH IY OW OY UH UW"
::constant SOUNDS "B CH D DH DX F G HH JH K L M N NG P R S SH T TH V W Y Z ZH"
::method init
  expose known model predictor
  use strict arg file = "", model = ""
  known = .directory~new; predictor = .nil
  if file == "" then return
  in = .Stream~new(file)
  if in~open("read") \== "READY:" then raise syntax 98.900 array("The lexicon" file "cannot be read")
  do line over in~arrayIn
    if line~strip == "" | line~left(1) == "#" then iterate
    parse var line word "09"x phones
    known[word~lower] = phones
  end
  in~close
::method ways                            -- an array of strings of phones
  expose known model predictor
  use strict arg word
  word = word~lower
  if \known~hasIndex(word) then do
    if model == "" then raise syntax 93.900 array("The lexicon does not have the word" word)
    if predictor == .nil then predictor = .context~package~loadPackage("PhonomPredictor.cls")~findClass("PhonomPredictor")~new(model)
    ways = predictor~wordToPhonemes(word)
    if ways~items == 0 then raise syntax 93.900 array("Nobody knows how to say" word)
    known[word] = ways~makeString("L", "|")
  end
  return known[word]~makeArray("|")
::method save                            -- what it knows, for the next time
  expose known
  use strict arg file
  out = .Stream~new(file)
  if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The lexicon" file "cannot be written")
  do word over known~allIndexes~sort
    out~lineOut(word || "09"x || known[word])
  end
  out~close
::method isVowel class
  use strict arg phone
  return wordPos(phone, self~VOWELS) > 0
/* English as it is sung: a weak AH is not the AH of LOVE; T R and D R are one sound */
::method sungAs class
  use strict arg word, phones
  out = ""; vowels = 0; all = 0
  do p over phones~subWords
    if self~isVowel(p) then all = all + 1
  end
  do i = 1 to phones~words
    p = phones~word(i); next = phones~word(i + 1)
    if self~isVowel(p) then vowels = vowels + 1
    if p == "AH" then if wordPos(word~lower, "the a an of") > 0 | all > 1 then p = "AX"
    if (p == "T" | p == "D") & next == "R" then do
      p = p"R"; i = i + 1
    end
    out = out p
  end
  return out~strip

/*----------------------------------------------------------------------------*/
::class MusicLyric public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute syllables get                -- of MusicSyllable, rests too
::attribute beats get
::attribute text get                     -- the words, to read
::attribute source get
::method init
  expose syllables beats text source
  use strict arg source, words
  syllables = .array~new; beats = 0; text = ""
  do token over source~subWords
    if token~left(2) == "-/" then do
      long = self~number(token~substr(3), token)
      syllables~append(.MusicSyllable~new("", "", .array~of(.array~of(0, long)), beats, ""))
      beats = beats + long
      iterate
    end
    parse var token word ":" tune
    given = ""
    if word~pos("[") > 0 then parse var word word "[" given "]"
    given = given~translate(" ", "_")
    plain = word~changeStr(",", "")
    notes = .array~new
    do part over tune~makeArray(",")
      held = .array~new
      do one over part~makeArray("+")
        parse var one name "/" long
        held~append(.array~of(midiOf(name), self~number(long, token)))
      end
      notes~append(held)
    end
    if tune == "" then raise syntax 93.900 array("No note for the word" token)
    said = self~fitting(plain, given, words, notes~items)
    /* each syllable: the consonants before its vowel, the vowel, and what follows up to the next vowel (sing joins them) */
    text = text plain
    before = ""; n = 0
    do p over said~subWords
      if .MusicWords~isVowel(p) then do
        n = n + 1
        show = ""
        if n == 1 then show = plain
        syllables~append(.MusicSyllable~new(before, p, notes[n], beats, show))
        do one over notes[n]
          beats = beats + one[2]
        end
        before = ""
      end
      else if n == notes~items then syllables~lastItem~after = (syllables~lastItem~after p)~strip
      else before = (before p)~strip
    end
  end
  text = text~strip
::method number private
  use strict arg value, token
  if \value~datatype("N") then raise syntax 93.900 array("Not a length in beats:" token)
  if value <= 0 then raise syntax 93.900 array("Not a length in beats:" token)
  return value + 0
::method fitting private                 -- the way of saying it that has as many syllables as there are notes
  use strict arg word, given, words, wanted
  ways = .array~of(given)
  if given == "" then ways = words~ways(word)
  do way over ways
    n = 0
    do p over way~subWords
      if .MusicWords~isVowel(p) then n = n + 1
      else if wordPos(p, .MusicWords~SOUNDS) == 0 then raise syntax 93.900 array("There is no sound" p "in" word)
    end
    if n == wanted then return .MusicWords~sungAs(word, way)
  end
  raise syntax 93.900 array("The word" word "is" ways~makeString("L", ", or ") || "; the tune has" wanted "syllable(s) for it")
::method notes                           -- an array of (at, midi, beats): each sung note
  use strict arg
  out = .array~new
  do s over self~syllables
    at = s~at
    do one over s~notes
      if s~vowel \== "" then out~append(.array~of(at, one[1], one[2]))
      at = at + one[2]
    end
  end
  return out
::method tune                            -- for an instrument: MusicNotes, in beats from AT
  use strict arg at, instrument, strength
  out = .array~new
  do n over self~notes
    out~append(.MusicNote~new(at + n[1], instrument, n[2], n[3] * 0.95, strength))
  end
  return out
/* the same words to other notes: PART is asked for each note with its beat and answers with another */
::method voiced
  use strict arg part
  out = self~copy
  out~remake(part)
  return out
::method remake
  expose syllables source
  use strict arg part
  mine = .array~new; source = source "/"
  do s over syllables
    s = s~copy; at = s~at; notes = .array~new
    do one over s~notes
      midi = one[1]
      if s~vowel \== "" then midi = part~note(at, midi)
      source = source midi
      notes~append(.array~of(midi, one[2]))
      at = at + one[2]
    end
    s~notes = notes
    mine~append(s)
  end
  syllables = mine

::class MusicSyllable public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute before unguarded
::attribute vowel unguarded                -- "" for a rest
::attribute after unguarded
::attribute notes unguarded                -- arrays of MIDI note and beats
::attribute at unguarded
::attribute word unguarded
::method init
  expose before vowel after notes at word
  use strict arg before, vowel, notes, at, word
  after = ""

/* How it is to be sung.  TENSION: -4 a murmur, 0 as the voice would, 4 a shout.  AIR: dB more breath.  THROAT:
   semitones, below 0 a bigger singer.  MOVING: 1, how much the pitch lives.  TAKE: another number, another go.
   DICTION: 1, or more: the consonants are so much longer, where there is time.                                      */
::class MusicManner public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute tension unguarded
::attribute air unguarded
::attribute throat unguarded
::attribute moving unguarded
::attribute take unguarded
::attribute diction unguarded
::method init
  expose tension air throat moving take diction
  use strict arg tension = 0, air = 0, throat = 0, moving = 1, take = 0, diction = 1
::method makeString
  expose tension air throat moving take diction
  if diction = 1 then return tension air throat moving take
  return tension air throat moving take diction

/*----------------------------------------------------------------------------*/
/* One line, sung. */
::class MusicSung public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::attribute tape get
::attribute lead get                     -- seconds of it before the lyric's beat 0
::attribute report get                   -- lines: PHONE FROM LONG, in seconds from beat 0
::method init
  expose tape lead report
  use strict arg tape, lead, report

/*----------------------------------------------------------------------------*/
::class MusicSinger public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2027-01-02"
::constant LEAD 0.7
::constant REVISION "0.1-dev4"              -- another name here when the same words come out otherwise: what was kept is then sung again
::constant REST 0.6                       -- seconds of nothing after the last note
::attribute whyNot class get
::method init class
  expose whyNot
  whyNot = ""
::method open class
  expose whyNot
  use strict arg folder, runtime, threads = 0, keep = "", who = "", vocoder = ""
  whyNot = ""
  signal on syntax
  return self~new(folder, runtime, threads, keep, who, vocoder)
syntax:
  why = condition("O")
  whyNot = why~errorText
  if why~hasIndex("MESSAGE") then if why~message \== .nil then whyNot = why~message
  return .nil
::attribute name get
::attribute rate get
::method init
  expose foreign lib rate hop hidden models name keep voices tokens language deepest label
  use strict arg folder, runtime, threads = 0, keep = "", who = "", sound = ""
  here = .File~new(.context~package~name)~absoluteFile~parentFile~parentFile~absolutePath
  foreign = .context~package~loadPackage("foreign.cls")~findClass("foreign")
  lib = foreign~load(here"/native/musicvoice.bridge.json")
  if lib~invoke("mv_version") \= 1 then raise syntax 98.900 array("libmusicvoice is of another version")
  text = self~sure("mv_start", runtime)
  settings = self~settings(folder"/dsconfig.yaml")
  rate = settings~sample_rate; hop = settings~hop_size; hidden = .directory~of(("ACOUSTIC", settings~hidden_size))
  deepest = settings~max_depth
  if settings~use_variable_depth \== "true" | settings~use_continuous_acceleration \== "true" then raise syntax 98.900 array("The voice in" folder "is of an older kind than this can run")
  name = folder
  if SysFileExists(folder"/character.yaml") then name = self~settings(folder"/character.yaml")~name
  models = .directory~new; tokens = .directory~new; language = .directory~new
  parts = .directory~of(("DUR", "dsdur"), ("PITCH", "dspitch"), ("VARIANCE", "dsvariance"))
  do part over parts~allIndexes
    mine = self~settings(folder"/"parts[part]"/dsconfig.yaml")
    if mine~hop_size \= hop | mine~sample_rate \= rate then raise syntax 98.900 array("The parts of the voice in" folder "are not of one measure")
    models["SAY" part] = self~model(folder"/"parts[part]"/"mine~linguistic, threads)
    models[part] = self~model(folder"/"parts[part]"/"mine[part], threads)
    hidden[part] = mine~hidden_size
    tokens[part] = self~numbers(folder"/"parts[part]"/"mine~phonemes)
    language[part] = self~tongue(folder"/"parts[part], mine)
  end
  tokens~acoustic = self~numbers(folder"/"settings~phonemes)
  language~acoustic = self~tongue(folder, settings)
  models~acoustic = self~model(folder"/"settings~acoustic, threads)
  /* the spectrum to sound: the voice's own, or another that reads the same spectrum */
  label = (name who sound)~strip
  if sound == "" then sound = folder"/"settings~vocoder
  vocoder = self~settings(sound"/vocoder.yaml")
  do measure over "SAMPLE_RATE HOP_SIZE NUM_MEL_BINS MEL_FMIN MEL_FMAX"~subWords
    if vocoder[measure] \= settings[measure] then raise syntax 98.900 array("The vocoder in" sound "reads another spectrum:" measure "is" vocoder[measure]", the voice has" settings[measure])
  end
  models~vocoder = self~model(sound"/"vocoder~model, threads)
  voices = .directory~new
  files = .directory~of(("DUR", "dsdur/embeds"), ("PITCH", "dspitch/embeds"), ("VARIANCE", "dsvariance/embeds"), ("ACOUSTIC", "embeds"))
  do part over files~allIndexes
    call SysFileTree folder"/"files[part]"/*.emb", "FILE.", "FO"
    if file.0 == 0 then raise syntax 98.900 array("The voice in" folder "does not say who sings")
    found = ""; names = ""
    do i = 1 to file.0                   -- several may live in one voice: WHO is a part of the name
      one = .File~new(file.i)~name; names = names one
      if found == "" then if who == "" | one~upper~pos(who~upper) > 0 then found = file.i
    end
    if found == "" then raise syntax 98.900 array("There is no" who "in the voice; there are:" || names)
    buffer = foreign~buffer(8 * hidden[part])
    if self~sure("mv_reals", found, buffer, hidden[part]) \= hidden[part] then raise syntax 98.900 array("Too short:" found)
    voices[part] = buffer
  end
  if keep \== "" then if \SysFileExists(keep) then call SysMkDir keep
::method close
  expose lib models
  do part over models~allIndexes
    lib~invoke("mv_close", models[part])
  end
  models~empty
::method tongue private                  -- the number of English, or 0 where the voice has one language
  use strict arg folder, settings
  if settings~use_lang_id \== "true" then return 0
  number = self~numbers(folder"/"settings~languages)["en"]
  if number == .nil then raise syntax 98.900 array("The voice in" folder "has no English")
  return number
::method settings private                -- NAME: VALUE of a yaml's first level; that is all that is needed
  use strict arg file
  in = .Stream~new(file)
  if in~open("read") \== "READY:" then raise syntax 98.900 array("The voice lacks" file)
  out = .directory~new
  do line over in~arrayIn
    line = line~strip("T", "0D"x)
    if line == "" | " -#"~pos(line~left(1)) > 0 then iterate
    parse var line word ":" value
    out[word~upper] = value~strip~strip("B", '"')~strip("B", "'")
  end
  in~close
  return out
::method numbers private                 -- "name": number
  use strict arg file
  in = .Stream~new(file)
  if in~open("read") \== "READY:" then raise syntax 98.900 array("The voice lacks" file)
  all = in~charIn(1, in~chars); in~close
  out = .directory~new
  do while all~pos('"') > 0
    parse var all '"' word '"' ":" number "," all
    out[word] = number~strip("B", " }" || "0D0A09"x)~strip
  end
  return out
::method model private
  use strict arg file, threads
  if \SysFileExists(file) then raise syntax 98.900 array("The voice lacks" file)
  return self~sure("mv_open", file, threads)
/* A call that must come out well.  A string crosses as bytes with a zero at the end. */
::method sure private
  expose foreign lib
  use arg function
  give = .array~of(function); mine = .array~new
  do a over arg(2, "A")
    if a~isA(.String) then if \a~datatype("N") then do
      buffer = foreign~buffer(a~length + 1)
      buffer~putBytes(0, a || "00"x)
      mine~append(buffer); a = buffer
    end
    give~append(a)
  end
  got = lib~sendWith("invoke", give)
  do buffer over mine
    buffer~close
  end
  if got >= 0 then return got
  buffer = foreign~buffer(600)
  n = lib~invoke("mv_why", buffer, 600)
  text = buffer~getBytes(0, n); buffer~close
  raise syntax 98.900 array("The voice:" text)
/* An input: LIST an array of numbers.  KIND 0 real, 1 whole, 2 yes or no; WIDE as in musicvoice.c */
::method put private
  use strict arg h, name, list, kind, wide = 0
  tape = .MusicKernel~current~tapeOf(list)
  count = list~items
  if wide > 0 then count = count % wide
  self~sure("mv_put", h, name, tape~buffer, count, wide, kind)
::method give private                    -- only if the model asks for it: voices differ
  expose lib foreign
  use strict arg h, name, list, kind, wide = 0
  if self~asks(h, name) then self~put(h, name, list, kind, wide)
::method asks private
  expose lib foreign
  use strict arg h, name
  buffer = foreign~buffer(name~length + 1); buffer~putBytes(0, name || "00"x)
  yes = lib~invoke("mv_has", h, buffer) = 1
  buffer~close
  return yes
::method one private
  use strict arg h, name, value, kind
  self~put(h, name, .array~of(value), kind, -1)
::method who private
  expose voices hidden
  use strict arg h, part, count
  self~sure("mv_same", h, "spk_embed", voices[part], count, hidden[part])
::method run private                     -- and its first output as an array, if OUT is named
  use strict arg h, out = ""
  self~sure("mv_run", h)
  if out \== "" then return self~got(h, out)~makeArray
::method got private
  use strict arg h, out
  n = self~sure("mv_size", h, out)
  tape = .MusicKernel~current~tape(n)
  self~sure("mv_take", h, out, tape~buffer, n)
  return tape

/* A lyric at a TEMPO (beats a minute).  With KEEP, a folder, what was sung once is not sung again. */
::method sing
  expose rate hop models keep label deepest
  use strict arg lyric, tempo, manner = (.MusicManner~new)
  kernel = .MusicKernel~current
  if kernel~name \== "NATIVE" then raise syntax 98.900 array("The singer needs the native music kernel")
  frame = hop / rate
  plan = self~plan(lyric, 60 / tempo / frame, (self~LEAD / frame) % 1, (self~REST / frame) % 1)
  lead = (self~LEAD / frame) % 1 * frame
  file = ""
  if keep \== "" then do
    file = keep"/"self~mark(label self~REVISION lyric~source tempo manner)
    if SysFileExists(file".wav") then return .MusicSung~new(.MusicWave~load(file".wav")~left, lead, plan~report)
  end
  mark = kernel~mark
  phones = plan~phones; n = phones~items

  /* how long each sound lasts: each group, a vowel and what follows it up to the next, is as long as the notes say */
  h = models["SAY DUR"]
  self~put(h, "tokens", self~tokensOf(phones, "DUR"), 1); self~give(h, "languages", self~languagesOf(phones, "DUR"), 1)
  self~put(h, "word_div", plan~sizes, 1); self~put(h, "word_dur", plan~longs, 1)
  self~run(h)
  self~sure("mv_pass", h, "encoder_out", models~dur, "encoder_out"); self~sure("mv_pass", h, "x_masks", models~dur, "x_masks")
  self~put(models~dur, "ph_midi", plan~midis, 1); self~who(models~dur, "DUR", n)
  longs = self~shared(plan, self~run(models~dur, "ph_dur_pred"), manner~diction)
  frames = 0
  do long over longs
    frames = frames + long
  end

  /* how the pitch moves from note to note */
  h = models["SAY PITCH"]
  self~say(h, "PITCH", phones, longs)
  self~sure("mv_pass", h, "encoder_out", models~pitch, "encoder_out")
  h = models~pitch
  self~put(h, "ph_dur", longs, 1); self~put(h, "note_midi", plan~noteMidis, 0); self~put(h, "note_dur", plan~noteLongs, 1)
  self~put(h, "pitch", self~row(frames, 60), 0); self~give(h, "expr", self~row(frames, manner~moving), 0)
  self~put(h, "retake", self~row(frames, 1), 2); self~who(h, "PITCH", frames); self~one(h, "steps", 12, 1)
  pitch = self~run(h, "pitch_pred")

  /* how tense, how breathy; then as the manner wants it, which comes and goes in a fifth of a second */
  h = models["SAY VARIANCE"]
  self~say(h, "VARIANCE", phones, longs)
  self~sure("mv_pass", h, "encoder_out", models~variance, "encoder_out")
  h = models~variance
  self~put(h, "ph_dur", longs, 1); self~put(h, "pitch", pitch, 0)
  curves = .array~new                    -- in the order in which the models name them
  do curve over "energy breathiness voicing tension"~subWords
    if self~asks(h, curve) then curves~append(curve)
  end
  do curve over curves
    self~put(h, curve, self~row(frames, 0), 0)
  end
  self~put(h, "retake", self~row(frames * curves~items, 1), 2, curves~items); self~who(h, "VARIANCE", frames); self~one(h, "steps", 12, 1)
  self~run(h)
  bends = .directory~of(("energy", 0), ("breathiness", manner~air), ("voicing", 0), ("tension", manner~tension))
  hertz = .array~new(frames); told = .directory~new
  do i = 1 to frames
    hertz[i] = 440 * rxCalcPower(2, (pitch[i] - 69) / 12, 9)
  end
  do curve over curves
    line = self~got(h, curve"_pred")~makeArray; bend = bends[curve]
    low = -96; high = 0
    if curve == "tension" then do
      low = -10; high = 10
    end
    do i = 1 to frames
      line[i] = max(low, min(high, line[i] + bend))
    end
    told[curve] = line
  end

  /* the spectrum, and the sound */
  h = models~acoustic
  self~put(h, "tokens", self~tokensOf(phones, "ACOUSTIC"), 1); self~give(h, "languages", self~languagesOf(phones, "ACOUSTIC"), 1)
  self~put(h, "durations", longs, 1); self~put(h, "f0", hertz, 0)
  do curve over curves
    self~give(h, curve, told[curve], 0)
  end
  self~give(h, "gender", self~row(frames, manner~throat / -12), 0); self~give(h, "velocity", self~row(frames, 1), 0)
  self~who(h, "ACOUSTIC", frames); self~one(h, "depth", deepest, 0); self~one(h, "steps", 16, 1)
  self~run(h)
  self~sure("mv_pass", h, "mel", models~vocoder, "mel"); self~put(models~vocoder, "f0", hertz, 0)
  self~run(models~vocoder)
  tape = self~got(models~vocoder, "waveform")
  if file \== "" then do
    half = file || SysQueryProcess("PID")".part"
    .MusicWave~save(half, rate, tape)
    if SysFileMove(half, file".wav") \= 0 then call SysFileDelete half
  end
  at = -lead
  do i = 1 to n
    plan~report~append(phones[i] at~format(, 3) (longs[i] * frame)~format(, 3))
    at = at + longs[i] * frame
  end
  out = kernel~press(tape); long = tape~items; kernel~sweep(mark)           -- the working tapes go, the song stays
  back = kernel~tape(long); kernel~lay(out, back, 0, long, 1 / 32767); out~close
  return .MusicSung~new(back, lead, plan~report)
::method say private
  use strict arg h, which, phones, longs
  self~put(h, "tokens", self~tokensOf(phones, which), 1); self~give(h, "languages", self~languagesOf(phones, which), 1)
  self~put(h, "ph_dur", longs, 1)
  self~run(h)
::method row private
  use strict arg n, value
  return .array~new(n)~~fill(value)
::method tokensOf private
  expose tokens
  use strict arg phones, which
  out = .array~new
  do p over phones
    key = p
    if p \== "SP" & p \== "AP" then key = "en/"p~lower
    if \tokens[which]~hasIndex(key) then key = p~lower      -- a sound of all languages, as HH
    if \tokens[which]~hasIndex(key) then raise syntax 98.900 array("The voice does not know the sound" p)
    out~append(tokens[which][key])
  end
  return out
::method languagesOf private
  expose language tokens
  use strict arg phones, which
  out = .array~new
  do p over phones
    out~append(language[which] * tokens[which]~hasIndex("en/"p~lower))
  end
  return out
::method mark private                    -- a name for a text
  use strict arg text
  a = 7; b = 11
  do i = 1 to text~length
    c = text~substr(i, 1)~c2d
    a = (a * 263 + c) // 99999989; b = (b * 269 + c) // 99999971
  end
  return "sung_"a~right(8, 0)b~right(8, 0)
/* The lyric as the models want it: groups that begin with a vowel (or a silence) and hold every consonant up to
   the next.  Lengths in frames, cut from the running sum, so that a song does not drift.                      */
::method plan private
  use strict arg lyric, perBeat, lead, rest
  plan = .directory~new
  phones = .array~new; sizes = .array~new; longs = .array~new; midis = .array~new
  noteMidis = .array~new; noteLongs = .array~new
  list = .array~new
  do s over lyric~syllables              -- rests that follow one another are one
    if s~vowel == "" then if list~items > 0 then if list~lastItem[1]~vowel == "" then do
      list~lastItem[2] = list~lastItem[2] + s~notes[1][2]
      iterate
    end
    list~append(.array~of(s, s~notes[1][2] * (s~vowel == "")))
  end
  if list~items == 0 then raise syntax 93.900 array("There is nothing to sing")
  quiet = .nil
  if list[1][1]~vowel \== "" then do     -- a silence to draw breath in
    quiet = .array~of("SP", "AP"); first = list[1][1]
    size = 2
    phones~appendAll(quiet); midis~append(first~notes[1][1]); midis~append(first~notes[1][1])
    do p over first~before~subWords
      phones~append(p); midis~append(first~notes[1][1]); size = size + 1
    end
    sizes~append(size); longs~append(lead); noteMidis~append(first~notes[1][1]); noteLongs~append(lead)
  end
  at = 0; before = lead * (quiet == .nil); last = 60
  do i = 1 to list~items
    s = list[i][1]; size = 0; from = at
    near = last
    if i < list~items then if list[i + 1][1]~vowel \== "" then near = list[i + 1][1]~notes[1][1]
    if s~vowel == "" then do
      at = at + list[i][2]
      long = whole(at * perBeat) - whole(from * perBeat) + before
      phones~append("SP"); midis~append(near); size = 1
      if long > 38 then if i < list~items then do
        phones~append("AP"); midis~append(near); size = 2
      end
      noteMidis~append(near); noteLongs~append(long)
    end
    else do
      mine = s~notes[1][1]
      phones~append(s~vowel); midis~append(mine); size = 1
      do p over s~after~subWords
        phones~append(p); midis~append(mine); size = size + 1
      end
      long = 0
      do one over s~notes
        was = at; at = at + one[2]
        part = whole(at * perBeat) - whole(was * perBeat)
        long = long + part
        noteMidis~append(one[1]); noteLongs~append(part); last = one[1]
      end
      long = long + before
    end
    before = 0
    if i < list~items then do p over list[i + 1][1]~before~subWords
      phones~append(p); midis~append(near); size = size + 1
    end
    sizes~append(size); longs~append(long)
  end
  phones~append("SP"); midis~append(last); sizes~append(1); longs~append(rest); noteMidis~append(last); noteLongs~append(rest)
  plan~phones = phones; plan~sizes = sizes; plan~longs = longs; plan~midis = midis
  plan~noteMidis = noteMidis; plan~noteLongs = noteLongs; plan~report = .array~new
  return plan
/* What the model guessed, made to fit: consonants keep their length, the vowel or the silence has what is left;
   where that would starve it, the consonants give way.                                                       */
::method shared private
  use strict arg plan, guess, diction
  out = .array~new; i = 0
  do g = 1 to plan~sizes~items
    size = plan~sizes[g]; long = plan~longs[g]
    others = 0
    do k = 2 to size
      most = 40                            -- a breath
      if plan~phones[i + k] \== "AP" then do
        most = 16; guess[i + k] = guess[i + k] * diction
      end
      guess[i + k] = max(2, min(most, guess[i + k]))
      others = others + guess[i + k]
    end
    squeeze = 1
    if others > long * 0.55 then squeeze = long * 0.55 / others
    left = long; rest = .array~new
    do k = 2 to size
      one = max(1, whole(guess[i + k] * squeeze))
      rest~append(one); left = left - one
    end
    if left < 1 then raise syntax 93.900 array("No time for the sounds" plan~phones~section(i + 1, size)~makeString("L", " "))
    out~append(left); out~appendAll(rest)
    i = i + size
  end
  return out
::routine whole
  use strict arg x
  return (x + 0.5) % 1
::requires "MusicWave.cls"
