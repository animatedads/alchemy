/* GameSound.cls -- a game's sounds, and the phone's buzz.  The game names what it wants heard; a
   provider for the platform makes it heard.
   Architecture: Tom Dyer (a provider for each platform: the Java or Python bridge on a desktop,
   the app's own sound operations on Android).  Coding: Claude (Opus 5.6).  CPL 1.0.

     self~sound~add("CATCH", .GameTone~sweep(600, 1200, 90))      -- made here, no file needed
     self~sound~add("CRASH", "crash.wav")                          -- or a WAV file
     self~sound~play("CATCH")            -- [volume 0 to 1 [, pan -1 left to 1 right]]
     self~sound~add("BAR1", "bar1.wav", "MUSIC")                   -- music has voices of its own: effects never cut it
     self~sound~playTogether(.array~of("BAR1", "BASS1"), .array~of(0.4, 0.3))     -- begun as one; volumes, [sides]
     self~sound~remove("BAR1")                                     -- its memory is given back
     self~sound~loop("TUNE", 0.4);  self~sound~stop("TUNE");  self~sound~buzz(40)

   Nothing here can stop a game: with no provider it is silent, and TRIED says why.
   ooDialog's own routine PLAY is not used: it has one sound at a time, and no volume.          */

::class GameSound public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute provider get unguarded
::attribute tried get unguarded          -- each provider that was asked and why it was not taken
::attribute mute unguarded
::attribute musicMute unguarded          -- the effects without the music
::attribute renderer unguarded           -- ooDialog's, when the game is in a window (GameDialog.cls gives it)

::method init
  expose provider tried samples made mute renderer musicMute music removed
  musicMute = .false; music = .set~new; removed = .set~new
  renderer = .nil
  provider = .GameSilentSound~new
  tried = .array~new; samples = .directory~new; made = .array~new; mute = .false

/* A GameTone, or the name of a WAV file.  A tone is worked out when a provider first needs it, so
   that a game on a phone starts without waiting for its sounds.                                 */
::method add
  expose provider samples music removed
  use strict arg name, what, kind = "EFFECT"
  if \.array~of("EFFECT", "MUSIC")~hasItem(kind~upper) then raise syntax 93.900 array("A sound is EFFECT or MUSIC, not" kind)
  if \what~isA(.GameTone) then do
    what = .File~new(what)~absolutePath
    if \SysFileExists(what) then raise syntax 93.900 array("There is no sound file" what)
  end
  samples[name~upper] = what
  removed~remove(name~upper)
  if kind~upper == "MUSIC" then music~put(name~upper)
  else music~remove(name~upper)
  provider~musical(name~upper, music~hasIndex(name~upper))
  if provider~class \== .GameSilentSound then provider~load(name~upper, self~fileOf(name))

::method remove                          -- forgotten, and stopped; a file made here is deleted
  expose provider samples music made removed
  use strict arg name
  self~known(name)
  name = name~upper
  self~safely("UNLOAD", .array~of(name))
  file = samples~remove(name)
  removed~put(name)
  music~remove(name)
  if made~hasItem(file) then do
    made~removeItem(file)
    call SysFileDelete file
  end
::method fileOf                          -- where a sound's file is; a tone's is made now
  expose samples made
  use strict arg name
  what = samples[name~upper]
  if \what~isA(.GameTone) then return what
  file = gameTempFile()
  what~save(file)
  made~append(file)
  samples[name~upper] = file
  return file
::method play unguarded
  expose provider samples mute musicMute music
  use strict arg name, volume = 1, pan = 0
  self~known(name)
  if mute then return
  if musicMute then if music~hasIndex(name~upper) then return
  self~safely("PLAY", .array~of(name~upper, max(0, min(1, volume)), max(-1, min(1, pan))))
/* Several begun as one, as the layers of a bar of music are.  Java's mixer begins them on the same
   sample; the other providers one straight after the other.                                      */
::method playTogether unguarded
  expose provider mute musicMute music
  use strict arg names, volumes = .nil, pans = .nil
  list = .array~new
  do counter i name over names
    self~known(name)
    if musicMute then if music~hasIndex(name~upper) then iterate
    volume = 1; pan = 0
    if volumes \== .nil then if volumes~hasIndex(i) then volume = volumes[i]
    if pans \== .nil then if pans~hasIndex(i) then pan = pans[i]
    list~append(.array~of(name~upper, max(0, min(1, volume)), max(-1, min(1, pan))))
  end
  if mute | list~items == 0 then return
  self~safely("TOGETHER", .array~of(list))
::method loop unguarded
  expose provider mute musicMute music
  use strict arg name, volume = 1
  self~known(name)
  if mute then return
  if musicMute then if music~hasIndex(name~upper) then return
  self~safely("LOOP", .array~of(name~upper, max(0, min(1, volume))))
::method stop unguarded                  -- (one that was removed has stopped already: that is no fault)
  expose provider removed
  use strict arg name
  if removed~hasIndex(name~upper) then return
  self~known(name)
  self~safely("STOP", .array~of(name~upper))
/* A provider that fails while the game runs is put away: silence, and TRIED says why. */
::method safely private unguarded
  expose provider tried
  use strict arg message, arguments
  signal on any name failed
  provider~sendWith(message, arguments)
  return
failed:
  say "GameSound:" provider~name "failed, rc" rc "line" sigl "condition" condition("C") condition("D")
  tried~append(provider~class~id "while playing:" condition("C") condition("D"))
  provider = .GameSilentSound~new
::method buzz unguarded                  -- a phone's; nothing elsewhere
  expose provider mute
  use strict arg milliseconds = 30
  if mute then return
  self~safely("BUZZ", .array~of(max(1, min(1000, milliseconds))))
::method wake unguarded                  -- called now and then while the game runs: see GameRendererSound
  self~safely("WAKE", .array~new)
::method known private unguarded
  expose samples
  use strict arg name
  if \samples~hasIndex(name~upper) then raise syntax 93.900 array("The game has added no sound" name)

/* The best provider there is, with every sound added so far.  A Java machine takes a moment to
   start, so a screen calls this on a thread of its own; what is played before is silent.       */
::method openBest unguarded
  expose provider tried samples renderer
  order = .array~of(.GameAndroidSound, .GameRendererSound, .GameJavaSound, .GamePythonSound)
  /* The Java renderer (0.1-dev32) opens a line for each sound: recorded on 1 January 2027, a tone for the
     left came on both sides, one of two was lost and a loop broke off.  The mixer on the same Java did all. */
  if renderer \== .nil then if renderer~hasMethod("BACKEND") then order = .array~of(.GameAndroidSound, .GameJavaSound, .GameRendererSound, .GamePythonSound)
  do class over order
    next = self~try(class)
    if next == .nil then iterate
    self~take(next)
    return next~name
  end
  return provider~name
::method try private unguarded
  expose tried samples renderer music
  use strict arg class
  signal on any name no
  if class == .GameRendererSound then next = class~new(renderer)
  else next = class~new
  do name over samples~allIndexes        -- (a provider that cannot load is no provider)
    next~musical(name, music~hasIndex(name))
    next~load(name, self~fileOf(name))
  end
  return next
no:
  why = condition("D")
  if condition("O")~hasIndex("MESSAGE") then if condition("O")~message \== .nil then why = condition("O")~message
  tried~append(class~id":" why)
  return .nil
::method take                            -- guarded: no sound is added while the provider changes
  expose provider samples
  use strict arg next
  provider~close
  provider = next

::method close unguarded
  expose provider made
  provider~close
  provider = .GameSilentSound~new
  do file over made
    call SysFileDelete file              -- (its own temporary files only)
  end
  made = .array~new

/*----------------------------------------------------------------------------*/
/* A provider: musical load unload play together loop stop buzz wake close.  This one plays nothing and remembers what it was asked. */
::class GameSilentSound public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::attribute asked get unguarded
::method init
  expose asked
  asked = .queue~new
::method note private unguarded
  expose asked
  use strict arg line
  asked~queue(line)
  if asked~items > 200 then asked~pull
::method name unguarded
  return "silent"
::method load unguarded
  use strict arg name, file
::method play unguarded
  use strict arg name, volume, pan
  self~note("play" name volume pan)
::method loop unguarded
  use strict arg name, volume
  self~note("loop" name volume)
::method stop unguarded
  use strict arg name
  self~note("stop" name)
::method buzz unguarded
  use strict arg milliseconds
  self~note("buzz" milliseconds)
::method wake unguarded
::method musical unguarded               -- is this name music?  For a provider whose voices are few
  use strict arg name, yes
::method unload unguarded
  use strict arg name
  self~stop(name)
::method together unguarded              -- an array of .array~of(name, volume, pan)
  use strict arg list
  do one over list
    self~play(one[1], one[2], one[3])
  end
::method close unguarded

/*----------------------------------------------------------------------------*/
/* ooDialog's own renderer, where it can play: the browser and Java (layer 0.44.0), Linux (Qt6 renderer
   0.46.0).  One interface on all, found by typeof; made for this lane by lanes oodialog_wasm and
   python-gate-win-resources (REQ-00018591, REQ-00018633):
     soundLoad(name, data URL) -> ms or 0;  soundPlay(name, volume, pan, loop) -> 1 or 0;  soundStop(name)
   A 0 from soundPlay is no fault: a browser plays nothing before the first touch or key, and a sound
   lost then is lost.  A loop is not: it is asked for again (wake) until it plays or is stopped.
   Names have this object's mark, so that neither Play() nor a second game is disturbed.            */
::class GameRendererSound public subclass GameSilentSound
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose page mark names waiting
  use strict arg page
  self~init:super
  if page == .nil then raise syntax 98.900 array("the game is in no ooDialog window of this kind")
  if page~typeof("soundLoad") \== "function" then raise syntax 98.900 array("this renderer has no sound here")
  mark = "game"self~identityHash":"
  names = .set~new; waiting = .directory~new
::method name unguarded
  return "ooDialog's renderer"
::method load unguarded
  expose page mark names
  use strict arg name, file
  in = .Stream~new(file)
  if in~open("read") \== "READY:" then raise syntax 98.900 array("the sound file" file "cannot be read")
  bytes = in~charIn(1, in~chars)
  in~close
  ms = page~soundLoad(mark || name, "data:audio/wav;base64,"bytes~encodeBase64)
  if \ms~datatype("W") then ms = 0
  if ms <= 0 then raise syntax 98.900 array("the renderer cannot play the sound" name)
  names~put(name)
::method unload unguarded                -- these renderers have no call for it: a WAV of one sample takes its place
  expose page mark names
  use strict arg name
  self~stop(name)
  page~soundLoad(mark || name, "data:audio/wav;base64,UklGRiYAAABXQVZFZm10IBAAAAABAAEAIlYAAESsAAACABAAZGF0YQIAAAAAAA==")
  names~remove(name)
::method play unguarded
  expose page mark
  use strict arg name, volume, pan
  page~soundPlay(mark || name, volume, pan, 0)
::method loop unguarded
  expose page mark waiting
  use strict arg name, volume
  page~soundStop(mark || name)
  if page~soundPlay(mark || name, volume, 0, 1) == 1 then waiting~remove(name)
  else waiting[name] = volume
::method stop unguarded
  expose page mark waiting
  use strict arg name
  waiting~remove(name)
  page~soundStop(mark || name)
::method buzz unguarded
  use strict arg milliseconds
::method wake unguarded
  expose waiting
  do name over waiting~allIndexes
    volume = waiting[name]
    if volume \== .nil then self~loop(name, volume)
  end
::method close unguarded
  expose page mark names waiting
  signal on syntax name gone             -- (the renderer may have gone with its window)
  waiting~empty
  do name over names
    page~soundStop(mark || name)
  end
gone:
  return

/*----------------------------------------------------------------------------*/
/* Desktop: Java's own sound through BSF4ooRexx.  java/GameMixer.java (gamemixer.jar, beside this file
   or in java/) adds the sounds up on one open line: see there why not a Clip for each.           */
::class GameJavaSound public subclass GameSilentSound
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose mixer
  self~init:super
  bsf = .context~package~loadPackage("BSF.CLS")~findClass("BSF")
  here = .File~new(.context~package~name)~parentFile
  jar = .nil
  do place over .array~of("gamemixer.jar", "java/gamemixer.jar", "../java/gamemixer.jar")
    file = .File~new(place, here)
    if file~exists then do
      jar = file
      leave
    end
  end
  if jar == .nil then raise syntax 98.900 array("gamemixer.jar is not beside GameSound.cls")
  url = bsf~new("java.io.File", jar~absolutePath)~toURI~toURL
  loader = bsf~new("java.net.URLClassLoader", bsf~bsf.createJavaArrayOf("java.net.URL", url))
  mixer = loader~loadClass("GameMixer")~newInstance
::method name unguarded
  return "Java sound (BSF4ooRexx)"
::method load unguarded
  expose mixer
  use strict arg name, file
  mixer~bsf.invoke("load", name, file)
::method musical unguarded
  expose mixer
  use strict arg name, yes
  mixer~bsf.invoke("music", name, yes)
::method unload unguarded
  expose mixer
  use strict arg name
  mixer~bsf.invoke("unload", name)
::method together unguarded
  expose mixer
  use strict arg list
  text = ""
  do one over list
    text = text || one[1]~c2x one[2] one[3]";"
  end
  mixer~bsf.invoke("together", text)
::method play unguarded
  expose mixer
  use strict arg name, volume, pan
  mixer~bsf.invoke("sound", name, volume, pan, 0)
::method loop unguarded
  expose mixer
  use strict arg name, volume
  mixer~bsf.invoke("silence", name)
  mixer~bsf.invoke("sound", name, volume, 0, 1)
::method stop unguarded
  expose mixer
  use strict arg name
  mixer~bsf.invoke("silence", name)
::method buzz unguarded
  use strict arg milliseconds
::method close unguarded
  expose mixer
  mixer~bsf.invoke("end")

/*----------------------------------------------------------------------------*/
/* Desktop: pygame's mixer (SDL) through the ooRexx/Python bridge.  The code is ooRexx; Python is
   the way to the library.                                                                       */
::class GamePythonSound public subclass GameSilentSound
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose mixer sounds music next
  self~init:super
  sounds = .directory~new; music = .set~new; next = 0
  package = .context~package~loadPackage("python.cls")
  python = package~findClass("PY")
  os = python~import("os")
  os~environ~setdefault("PYGAME_HIDE_SUPPORT_PROMPT", python~str(1))     -- (a Rexx "1" goes over as a number)
  pygame = python~import("pygame")
  mixer = pygame~mixer
  mixer~invoke("init", 44100, -16, 2, 512)     -- (by invoke: INIT is a method of every ooRexx object)
                                                -- 512 frames: about 12 ms
  mixer~set_num_channels(32)             -- 0 to 15 are for music, which takes them itself; the rest for effects
  mixer~set_reserved(16)
::method name unguarded
  return "pygame (ooRexx/Python)"
::method load unguarded
  expose mixer sounds
  use strict arg name, file
  sounds[name] = mixer~Sound(file)
::method musical unguarded
  expose music
  use strict arg name, yes
  if yes then music~put(name)
  else music~remove(name)
::method unload unguarded
  expose sounds
  use strict arg name
  if \sounds~hasIndex(name) then return
  sounds[name]~stop
  sounds~remove(name)
::method play unguarded
  expose sounds music mixer next
  use strict arg name, volume, pan
  if music~hasIndex(name) then do
    channel = mixer~Channel(next)        -- (the one begun longest ago)
    next = (next + 1) // 16
    channel~invoke("play", sounds[name])
  end
  else channel = sounds[name]~play
  if channel == .nil then return         -- (sixteen at once: one more is not heard)
  channel~set_volume(volume * min(1, 1 - pan), volume * min(1, 1 + pan))
::method loop unguarded
  expose sounds
  use strict arg name, volume
  channel = sounds[name]~play(-1)
  if channel \== .nil then channel~set_volume(volume)
::method stop unguarded
  expose sounds
  use strict arg name
  sounds[name]~stop
::method buzz unguarded
  use strict arg milliseconds
::method close unguarded
  expose mixer
  mixer~quit

/*----------------------------------------------------------------------------*/
/* Android: the app's own operations (contract: README; proposed to lane oorexx-android). */
::class GameAndroidSound public subclass GameSilentSound
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::method init
  expose android
  self~init:super
  if \.local~hasIndex("ALCHEMY.JS") then raise syntax 98.900 array("this is not ooRexx on Android")
  android = .context~package~loadPackage("android.cls")~findClass("ANDROID")
  android~ask("sound.start")             -- (an app without it answers: unknown operation)
::method name unguarded
  return "Android"
::method load unguarded
  expose android
  use strict arg name, file
  android~ask("sound.load", name, file)
::method unload unguarded
  expose android
  use strict arg name
  self~stop(name)
  signal on syntax name older            -- (an app up to 0.1-dev63 has no sound.unload: the memory goes at the end)
  android~ask("sound.unload", name)
older:
  return
::method play unguarded
  expose android
  use strict arg name, volume, pan
  android~post("sound.play", name, volume, pan)
  android~flush
::method loop unguarded
  expose android
  use strict arg name, volume
  android~post("sound.loop", name, volume)
  android~flush
::method stop unguarded
  expose android
  use strict arg name
  android~post("sound.stop", name)
  android~flush
::method buzz unguarded
  expose android
  use strict arg milliseconds
  android~post("device.vibrate", milliseconds)
  android~flush
::method close unguarded
  expose android
  android~post("sound.end")
  android~flush

/*----------------------------------------------------------------------------*/
/* A short sound made in ooRexx: 16-bit mono, 22050 a second.  */
::class GameTone public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2027-01-01"
::constant RATE 22050
::method init
  expose how arguments samples
  use strict arg how, arguments
  samples = .nil
::method samples                         -- an array of -1 to 1, worked out the first time it is asked for
  expose how arguments samples
  if samples == .nil then samples = self~class~sendWith(how, arguments)
  return samples
::method sweep class                     -- from one pitch to another; the same twice is a beep
  use strict arg from, to, milliseconds, loudness = 0.6
  self~count(milliseconds)               -- (a wrong number is said here, not when it is first heard)
  return self~new("MAKESWEEP", .array~of(from, to, milliseconds, loudness))
::method noise class                     -- a knock, a crash: noise that dies away
  use strict arg milliseconds, loudness = 0.6, dullness = 0.7
  self~count(milliseconds)
  return self~new("MAKENOISE", .array~of(milliseconds, loudness, dullness))
/* Something hit: loudest at once, then dying away by halves, bright at the blow and dull after it, over the
   ring of the body that was struck.  Shaped by a 1 kg block on Rexx-tronics' oscilloscope
   (tests/crashscope.rex); a larger thing rings lower and longer: PITCH, and MILLISECONDS to silence.          */
::method crash class
  use strict arg milliseconds = 260, loudness = 0.8, pitch = 160
  self~count(milliseconds)
  if pitch < 20 | pitch > 4000 then raise syntax 93.900 array("A crash rings at 20 to 4000 Hz, not" pitch)
  return self~new("MAKECRASH", .array~of(milliseconds, loudness, pitch))
::method tune class                      -- "C5 200 E5 200 - 100 G5 400": notes (- a rest) and milliseconds
  use strict arg notes, loudness = 0.4
  do i = 1 to notes~words by 2
    if notes~word(i) \== "-" then self~pitch(notes~word(i))
    self~count(notes~word(i + 1))
  end
  return self~new("MAKETUNE", .array~of(notes, loudness))
::method makeSweep class
  use strict arg from, to, milliseconds, loudness
  n = self~count(milliseconds)
  out = .array~new(n)
  phase = 0
  do i = 0 to n - 1
    phase = phase + (from + (to - from) * i / n) / self~RATE
    phase = phase - phase % 1
    out~append(rxCalcSin(phase * 360, 9, "D") * loudness * self~fade(i, n))
  end
  return out
::method makeNoise class
  use strict arg milliseconds, loudness, dullness
  n = self~count(milliseconds)
  out = .array~new(n)
  last = 0
  do i = 0 to n - 1
    last = last * dullness + (random(0, 2000) / 1000 - 1) * (1 - dullness)
    out~append(max(-1, min(1, last * 2 * loudness * (1 - i / n) * self~fade(i, n))))
  end
  return out
::method makeCrash class
  use strict arg milliseconds, loudness, pitch
  n = self~count(milliseconds)
  out = .array~new(n)
  fall = rxCalcExp(-5 / n, 9)            -- e to the -5 at the end: under a hundredth
  ring = 1; grit = 1; last = 0; top = 0.01
  do i = 0 to n - 1
    dull = min(0.93, 0.25 + 3 * i / n)   -- the noise loses its brightness in the first quarter
    last = last * dull + (random(0, 2000) / 1000 - 1) * (1 - dull)
    turn = i * pitch * 360 / self~RATE
    body = rxCalcSin(turn // 360, 9, "D") + 0.6 * rxCalcSin(turn * 1.83 // 360, 9, "D") + 0.4 * rxCalcSin(turn * 3.1 // 360, 9, "D")
    v = (last * 1.6 * grit + body * 0.35 * ring) * min(1, (i + 1) / 8)      -- a third of a millisecond to the top
    out~append(v)
    top = max(top, abs(v))
    ring = ring * fall; grit = grit * fall * fall
  end
  do i = 1 to n
    out[i] = out[i] / top * loudness * min(1, (n - i) / 110)
  end
  return out
::method makeTune class
  use strict arg notes, loudness
  out = .array~new
  do i = 1 to notes~words by 2
    note = notes~word(i); ms = notes~word(i + 1)
    if note == "-" then do
      do self~count(ms)
        out~append(0)
      end
      iterate
    end
    pitch = self~pitch(note)
    out~appendAll(self~makeSweep(pitch, pitch, ms, loudness))
  end
  return out
::method pitch class                     -- A4 is 440; C#5, Bb3
  use strict arg note
  step = pos(note~left(1)~upper, "C D EF G A B") - 1
  octave = note~right(1)
  if step < 0 | \octave~datatype("W") then raise syntax 93.900 array("Not a note:" note)
  middle = note~substr(2, note~length - 2)
  if middle == "#" then step = step + 1
  else if middle == "b" then step = step - 1
  else if middle \== "" then raise syntax 93.900 array("Not a note:" note)
  return 440 * rxCalcPower(2, (step - 9) / 12 + octave - 4, 9)
::method count class private
  use strict arg milliseconds
  if milliseconds <= 0 | milliseconds > 30000 then raise syntax 93.900 array("A tone is up to 30000 ms, not" milliseconds)
  return milliseconds * self~RATE % 1000
::method fade class private              -- 5 ms in and out: without it a tone clicks
  use strict arg i, n
  edge = min(110, n / 2)
  return min(1, i / edge, (n - i) / edge)
::method wav                             -- the file's bytes
  samples = self~samples
  data = .mutableBuffer~new(, samples~items * 2)
  do s over samples
    v = (s * 32767)~format(, 0)
    data~append(v~d2c(2)~reverse)
  end
  bytes = data~string
  return "RIFF" || self~n4(36 + bytes~length) || "WAVEfmt " || self~n4(16) || "0100 0100"x || -
    self~n4(self~RATE) || self~n4(self~RATE * 2) || "0200 1000"x || "data" || self~n4(bytes~length) || bytes
::method n4 private
  use strict arg n
  return n~d2c(4)~reverse
::method save
  use strict arg file
  out = .Stream~new(file)
  if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The sound file" file "cannot be written")
  out~charout(self~wav)
  out~close

/* a place for a sound made here: the system's folder for such files, else the current one */
::routine gameTempFile
  do name over .array~of("TMPDIR", "TEMP", "TMP")
    folder = value(name, , "ENVIRONMENT")
    if folder \== "" then if SysFileExists(folder) then return SysTempFileName(folder || .File~separator || "gs????.wav")
  end
  if SysFileExists("/tmp") then return SysTempFileName("/tmp/gs????.wav")
  return SysTempFileName(directory() || .File~separator || "gs????.wav")

::requires "rxmath" LIBRARY
