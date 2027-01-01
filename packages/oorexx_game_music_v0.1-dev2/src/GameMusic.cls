/* GameMusic.cls -- music that follows a game.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

   In a game of the gaming API (oorexx_game_mobile 0.1-dev7 or later), in its setup, and no more than this:
     self~musicTo(.GameMusic~new("music"))                 -- a pack made by tools/makepack.rex
   The game's musicState and what it announces are heard.

   Elsewhere:
     music = .GameMusic~new("music", sound)                -- a GameSound, or what has its ADD PLAY STOP
     music~start                                           -- on a thread of its own
     music~state = .directory~of(("DANGER", 0.7), ("HEALTH", 0.4), ("ENEMIES", 2), ("SPEED", 0.8))
     music~event("PICKUP")                                 -- WIN LOSE PICKUP HIT LEVEL BOSS, or a word of the game's
     music~stop

   MusicMood.cls says what the entries are and how they become a mood.  The music changes
     in its layers      at the next two bars: drums and bass come up with the energy
     in its mood        at the next two bars, in the same key
     at once            when danger jumps and stays: an alarm, and the new music two beats on
   It asks the game for nothing but MOOD, which the game keeps ready: two threads that wait for each other
   stop both.  Nothing here can stop a game: what goes wrong is said, kept in TROUBLE, and the music ends. */

::class GameMusic public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute state unguarded
::attribute volume get unguarded
::attribute engine unguarded             -- a MusicMoodEngine; a game may put its own
::attribute cell get unguarded           -- the mood that is playing, by name; "" before the start
::attribute log get unguarded            -- what was done, newest last: "seconds what"
::attribute trouble get unguarded
::attribute playing get unguarded
::attribute words unguarded              -- a game's words for what a pack has: a directory
::constant AHEAD 0.02                    -- seconds: asked for a little early, for the way to the loudspeaker
::constant CALMDOWN 12                   -- seconds from one alarm to the next: a game full of near misses is no siren

::method init
  expose sound pack engine state volume cell segment round nextAt lastStep events loaded waiting log trouble playing source sounding duck since began words turn worry lastAlarm old
  use strict arg pack, sound = .nil
  if \pack~isA(.MusicPack) then pack = .MusicPack~new(pack)
  engine = .MusicMoodEngine~new
  state = .directory~new; volume = 0.35; cell = ""; segment = 0; round = 1
  nextAt = 0; lastStep = -1; playing = .false; source = .nil; trouble = ""
  events = .queue~new; loaded = .set~new; log = .queue~new; sounding = .queue~new; old = .queue~new
  waiting = pack~first                   -- files to be given to the sound when there is time: stings, each mood's first bars
  duck = 1; since = 0; began = 0; turn = 0; worry = -1; lastAlarm = -1000
  words = .directory~of(("CATCH", "PICKUP"), ("RING", "PICKUP"), ("COIN", "PICKUP"), ("CRASH", "HIT"), ("WON", "WIN"), ("OVER", "LOSE"))
::attribute volume set unguarded         -- 0 to 1, heard from the next two bars on.  0.35 leaves room for a game's effects
  expose volume
  use strict arg value
  if \value~datatype("N") then raise syntax 93.900 array("The volume is 0 to 1, not" value)
  volume = max(0, min(1, value))
::method event unguarded                 -- quick: it is done on the game's thread.  A word that means nothing here is let go
  expose events pack words
  use strict arg name, value = ""
  name = name~upper
  if words~hasIndex(name) then name = words[name]
  if pack~hasSting(name) then events~queue(name)

/*----------------------------------------------------------------------------*/
/* The thread. */
::method start unguarded                 -- GAME: has SOUND and MOOD
  expose sound source playing trouble lastStep nextAt turn cell segment
  use strict arg game = .nil
  if playing then return
  if game \== .nil then do
    source = game
    if sound == .nil then sound = game~sound
  end
  if sound == .nil then raise syntax 93.900 array("There is no sound to play the music with")
  playing = .true; trouble = ""
  turn = turn + 1
  mine = turn
  base = microseconds()
  offset = max(0, lastStep)              -- started again after a stop: its time runs on, its piece begins anew
  nextAt = offset; cell = ""; segment = 0
  reply
  signal on any name failed
  do forever
    wait = self~myStep(mine, offset + secondsSince(base))
    if wait < 0 then leave
    call SysSleep wait
  end
  return
failed:
  trouble = condition("C") condition("D")
  if condition("O")~hasIndex("MESSAGE") then if condition("O")~message \== .nil then trouble = trouble condition("O")~message
  say "GameMusic: the music has ended, rc" rc "line" sigl "condition" trouble
  playing = .false
::method myStep                          -- guarded, as STOP's second half is: after it nothing more is played
  expose playing turn
  use strict arg mine, now
  if \playing then return -1
  if mine \= turn then return -1
  return self~step(now)
::method stop unguarded
  expose playing
  playing = .false
  self~cut
::method paused unguarded
  self~stop
::method resumed unguarded
  self~start

/* One step at the time NOW (seconds, from any beginning).  Answers how long to wait for the next.
   A test, or a game with a clock of its own, calls this and never START.                          */
::method step
  expose pack engine state cell segment nextAt lastStep events source since began worry lastAlarm
  use strict arg now
  first = lastStep < 0
  if first then do
    lastStep = now; nextAt = now; began = now
  end
  if source \== .nil then do
    said = source~mood
    if said \== .nil then state = said
  end
  engine~step(state, now - lastStep)
  if first then engine~haste             -- a game that begins in a fight begins with its music
  lastStep = now
  do while \events~isEmpty
    self~sting(events~pull, now)
  end
  /* an alarm: danger has jumped, and is still there a third of a second later */
  goal = engine~target~nearest(pack~moods, cell)
  alarming = .false
  if cell \== "" then if goal \== cell then do
    was = pack~mood(cell); wanted = pack~mood(goal)
    if wanted~tension > 0.6 then alarming = wanted~tension - was~tension > 0.2 | wanted~energy - was~energy > 0.35
  end
  if \alarming then worry = -1
  else if worry < 0 then worry = now
  if alarming then if now - worry > 0.35 then if now - since > 1.5 then if now - lastAlarm > self~CALMDOWN then do
    lastAlarm = now; worry = -1
    self~alarm(goal, now)
  end
  if now >= nextAt - self~AHEAD then self~next(now)
  else if nextAt - now > 0.35 then self~housekeeping(now)
  return max(0.005, min(0.25, nextAt - self~AHEAD - now))

/* The next two bars. */
::method next private
  expose pack engine cell segment round nextAt volume sounding duck since old
  use strict arg now
  if cell == "" then engine~haste                  -- after a sting that had the stage: what was before it is over
  want = engine~mood~nearest(pack~moods, cell)
  if nextAt < now - 0.5 then nextAt = now          -- (the machine slept: no catching up)
  if want \== cell then do
    self~note(now, "mood" cell "->" want "("engine~mood~text")")
    if cell \== "" then old~queue(now cell)
    cell = want; segment = 1; round = 1; since = now
  end
  else segment = segment + 1
  if segment > pack~segments(cell) then do
    segment = 1; round = round + 1
  end
  more = engine~mood~energy - pack~mood(cell)~energy
  names = .array~new; loud = .array~new
  do file over self~filesOf(cell, segment, round)
    self~need(file)
    v = 1
    if file~pos("_DRUMS_") > 0 then v = 0.85 + 1.2 * more
    if file~pos("_BASS_") > 0 then v = 0.95 + 0.5 * more
    names~append("MUSIC:"file)
    loud~append(min(1, max(0.15, min(1.3, v)) * volume * duck))
  end
  duck = 1
  self~together(names, loud)
  self~note(now, "play" cell segment "round" round)
  do while sounding~items > 8
    sounding~pull
  end
  do name over names
    sounding~queue(name)
  end
  nextAt = nextAt + pack~seconds(cell)
::method filesOf private                 -- the tune, its answer, and in quiet moods a round without: it has to be missed
  expose pack
  use strict arg mood, segment, round
  rounds = 3
  if pack~mood(mood)~energy > 0.7 then rounds = 2
  tune = (round - 1) // rounds + 1
  out = .array~new
  do layer over .array~of("ALL", "DRUMS", "BASS", "CHORDS", "TUNE")       -- (ALL: a pack that was mixed down)
    variant = 1
    if layer == "TUNE" | layer == "ALL" then variant = tune
    file = pack~file(mood, layer, variant, segment)
    if file \== "" then out~append(file)
  end
  return out
::method together private                -- in one call where the sound has one: they start on the same sample
  expose sound
  use strict arg names, loud
  if names~items == 0 then return
  if sound~hasMethod("PLAYTOGETHER") then sound~playTogether(names, loud)
  else do i = 1 to names~items
    sound~play(names[i], loud[i])
  end

/* Danger jumps: what sounds is cut, the alarm covers the cut, and the new mood starts two beats on. */
::method alarm private
  expose pack engine cell segment round nextAt since volume sound old
  use strict arg goal, now
  self~note(now, "alarm" cell "->" goal)
  self~cut
  if pack~hasSting("HIT") then do
    self~need(pack~stingFile("HIT"))
    sound~play("MUSIC:"pack~stingFile("HIT"), volume)
  end
  old~queue(now cell)
  cell = goal; segment = 0; round = 1; since = now
  engine~haste                                     -- the mood is there, or the next step would leave it again
  nextAt = now + 120 / pack~tempo(goal)
::method sting private
  expose sound pack engine volume nextAt cell segment old
  use strict arg name, now
  file = pack~stingFile(name)
  self~need(file)
  self~note(now, "sting" name)
  select case name                                 -- what it does to the mood: valence energy tension, half gone in
    when "WIN" then engine~push(1.4, 0.45, -0.8, 7)
    when "LOSE" then engine~push(-1.4, -0.5, -0.5, 9)
    when "BOSS" then engine~push(-0.5, 0.4, 0.5, 8)
    when "LEVEL" then engine~push(0.5, 0.2, -0.2, 5)
    when "PICKUP" then engine~push(0.12, 0.05, 0, 3)
    otherwise nop
  end
  if name == "WIN" | name == "LOSE" | name == "BOSS" then do       -- these have the stage to themselves
    self~cut
    nextAt = now + pack~stingSeconds(name)
    if cell \== "" then old~queue(now cell)
    segment = 0
    cell = ""
  end
  sound~play("MUSIC:"file, volume)
::method cut                             -- guarded: it waits for a step to end
  expose sound sounding
  do while \sounding~isEmpty
    sound~stop(sounding~pull)
  end

/* Files to the sound, and away again.  Kept ready: the stings, each mood's first bars, and the next two bars. */
::method need private
  expose sound pack loaded
  use strict arg file
  if loaded~hasIndex(file) then return
  if sound~hasMethod("PLAYTOGETHER") then sound~add("MUSIC:"file, pack~folder"/"file, "MUSIC")
  else sound~add("MUSIC:"file, pack~folder"/"file)
  loaded~put(file)
::method housekeeping private            -- one thing at a time, when there is time
  expose sound waiting cell segment round pack loaded old
  use strict arg now
  if cell \== "" then do
    s = segment + 1; r = round
    if s > pack~segments(cell) then do
      s = 1; r = r + 1
    end
    do file over self~filesOf(cell, s, r)
      if loaded~hasIndex(file) then iterate
      self~need(file)
      return
    end
  end
  if \waiting~isEmpty then do
    self~need(waiting~pull)
    return
  end
  if old~isEmpty then return
  if \sound~hasMethod("REMOVE") then return
  parse value old~peek with left mood
  if now - left < 15 then return
  old~pull
  if mood == cell then return
  do file over loaded~allItems
    if file~pos(mood"_") \= 1 then iterate
    if file~right(6) == "_1.wav" then iterate
    sound~remove("MUSIC:"file)
    loaded~remove(file)
  end
::method note private
  expose log began
  use strict arg now, text
  log~queue((now - began)~format(, 2, 0) text)
  if log~items > 400 then log~pull

/*----------------------------------------------------------------------------*/
/* What makepack.rex made: the index, read. */
::class MusicPack public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute folder get
::attribute moods get                    -- the names that are there, in one string
::method init
  expose folder moods about files stings
  use strict arg folder
  about = .directory~new; files = .directory~new; stings = .directory~new; moods = ""
  in = .Stream~new(folder"/pack.txt")
  if in~open("read") \== "READY:" then raise syntax 98.900 array("There is no music pack in" folder)
  lines = in~arrayIn
  in~close
  if lines~items == 0 then raise syntax 98.900 array("The music pack is empty:" folder)
  if lines[1] \== "musicpack 1" then raise syntax 98.900 array("Not a music pack of this kind:" folder)
  do line over lines
    parse var line kind name rest
    select case kind
      when "mood" then do
        moods = strip(moods name)
        parse var rest v e t tempo beats seconds segments scale
        about[name] = .directory~of(("MOOD", .MusicMood~new(v, e, t)), ("TEMPO", tempo), ("SECONDS", seconds), ("SEGMENTS", segments))
      end
      when "layer" then do
        parse var rest layer variant segment file
        files[name layer variant segment] = file
      end
      when "sting" then stings[name] = rest
      otherwise nop
    end
  end
  if moods == "" then raise syntax 98.900 array("The music pack has no moods:" folder)
::method mood unguarded
  expose about
  use strict arg name
  return about[name]["MOOD"]
::method tempo unguarded
  expose about
  use strict arg name
  return about[name]["TEMPO"]
::method seconds unguarded
  expose about
  use strict arg name
  return about[name]["SECONDS"]
::method segments unguarded
  expose about
  use strict arg name
  return about[name]["SEGMENTS"]
::method file unguarded                            -- "" where that layer is silent
  expose files
  use strict arg mood, layer, variant, segment
  if files~hasIndex(mood layer variant segment) then return files[mood layer variant segment]
  return ""
::method hasSting unguarded
  expose stings
  use strict arg name
  return stings~hasIndex(name~upper)
::method stingFile unguarded
  expose stings
  use strict arg name
  return stings[name~upper]~word(1)
::method stingSeconds unguarded
  expose stings
  use strict arg name
  return stings[name~upper]~word(2)
::method first                           -- a queue of files: the stings, and the first bars of each mood's first round
  expose files stings
  out = .queue~new
  do name over stings~allIndexes~sort
    out~queue(stings[name]~word(1))
  end
  do slot over files~allIndexes~sort
    if slot~word(3) == 1 & slot~word(4) == 1 then out~queue(files[slot])
  end
  return out

/*----------------------------------------------------------------------------*/
/* Stands where a GameSound stands and writes down what a player would hear: for tests, for a composer
   who wants to listen to a game that is not there.  NOW is set by whoever calls.                     */
::class MusicRecorder public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute now unguarded
::attribute takes get                    -- "at name volume pan until"
::method init
  expose now takes files
  now = 0; takes = .array~new; files = .directory~new
::method add
  expose files
  use strict arg name, file, kind = "EFFECT"
  if \SysFileExists(file) then raise syntax 93.900 array("There is no sound file" file)
  files[name~upper] = file
::method play
  expose now takes files
  use strict arg name, volume = 1, pan = 0
  if \files~hasIndex(name~upper) then raise syntax 93.900 array("The game has added no sound" name)
  takes~append(.array~of(now, name~upper, volume, pan, 1E9))
::method stop
  expose now takes
  use strict arg name
  do take over takes
    if take[2] == name~upper then if take[5] > now then take[5] = now
  end
::method save                            -- mixed ten seconds at a time; answers the highest sample there was
  expose takes files
  use strict arg file, seconds
  rate = .MusicWave~load(files[takes[1][2]])~rate
  out = .Stream~new(file)
  if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The sound file" file "cannot be written")
  total = (seconds * rate) % 1
  out~charOut(.MusicWave~head(rate, 2, total))
  kept = .directory~new
  top = 0
  do from = 0 to total - 1 by rate * 10
    count = min(rate * 10, total - from)
    left = .MusicInstrument~zeros(count); right = .MusicInstrument~zeros(count)
    wanted = .set~new
    do take over takes
      begin = (take[1] * rate) % 1
      if begin >= from + count then iterate
      if begin + rate * 12 < from then iterate           -- (no file of a pack is longer)
      wanted~put(take[2])
      if \kept~hasIndex(take[2]) then kept[take[2]] = .MusicWave~load(files[take[2]])
      w = kept[take[2]]
      a = w~left; b = w~right
      if b == .nil then b = a
      end = begin + a~items
      fade = (rate * 0.03) % 1
      if take[5] < 1E9 then end = min(end, (take[5] * rate) % 1 + fade)
      gl = take[3] * min(1, 1 - take[4]); gr = take[3] * min(1, 1 + take[4])
      cut = 1E12
      if take[5] < 1E9 then cut = end - fade
      do i = max(from, begin) to min(from + count, end) - 1
        g = 1
        if i > cut then g = (end - i) / fade
        j = i - begin + 1; k = i - from + 1
        left[k] = left[k] + a[j] * gl * g
        right[k] = right[k] + b[j] * gr * g
      end
    end
    do name over kept~allIndexes
      if \wanted~hasIndex(name) then kept~remove(name)
    end
    do i = 1 to count
      if abs(left[i]) > top then top = abs(left[i])
      if abs(right[i]) > top then top = abs(right[i])
    end
    out~charOut(.MusicWave~bytes(left, right))
  end
  out~close
  return top

::routine microseconds
  numeric digits 20
  return .DateTime~new~fullDate
::routine secondsSince                   -- (the whole number has eighteen digits: only the difference goes out)
  use strict arg base
  numeric digits 20
  gone = (microseconds() - base) / 1000000
  return gone~format(, 5, 0)

::requires "MusicMood.cls"
::requires "MusicWave.cls"
::requires "MusicInstruments.cls"
