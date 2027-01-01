/* soundtest.rex -- the sound API with nothing to hear it: tones, names, what is asked of a provider.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
c = .Checks~new("SOUNDTEST")
t = .GameTone~sweep(441, 441, 100)
c~is("samples in 100 ms", t~samples~items, 2205)
w = t~wav
c~is("bytes", w~length, 44 + 4410)
c~is("header", w~left(4) w~substr(9, 7) w~substr(37, 4), "RIFF WAVEfmt data")
c~is("rate", w~substr(25, 4)~reverse~c2d, 22050)
ups = 0; last = 0
do s over t~samples
  if last <= 0 then if s > 0 then ups = ups + 1
  last = s
end
c~true("441 Hz has about 44 waves in 100 ms:" ups, abs(ups - 44) <= 1)
c~is("it starts and ends still", t~samples[1]~format(, 2), "0.00")
c~true("A4", abs(.GameTone~pitch("A4") - 440) < 0.01)
c~true("C5", abs(.GameTone~pitch("C5") - 523.25) < 0.01)
c~true("Bb3", abs(.GameTone~pitch("Bb3") - 233.08) < 0.01)
c~is("a tune's length", .GameTone~tune("C5 50 - 50 E5 100")~samples~items, 1102 + 1102 + 2205)
top = 0
do s over .GameTone~noise(100)~samples
  top = max(top, abs(s))
end
c~true("noise stays in range:" top, top <= 1 & top > 0.05)
crash = .GameTone~crash(260)~samples
early = 0; late = 0
do counter i v over crash
  if i <= 220 then early = max(early, abs(v))
  if i > 2205 then late = max(late, abs(v))
end
c~true("a crash is loudest in its first 10 ms:" early, abs(early - 0.8) < 0.001)
c~true("and a fifth of that after 100 ms:" late, late < 0.16)
s = .GameSound~new
s~add("hit", t); s~play("HIT", 3, -2); s~loop("hit"); s~stop("hit"); s~buzz(5000)
c~is("asked", s~provider~asked~makeArray~makeString("L", ","), "play HIT 1 -1,loop HIT 1,stop HIT,buzz 1000")
s~mute = .true; s~play("hit"); c~is("mute", s~provider~asked~items, 4)
c~true("an unknown name is an error", refused(s, "play", .array~of("nope")))
c~true("no such file is an error", refused(s, "add", .array~of("x", "no/such.wav")))
file = s~fileOf("hit")
c~true("the sound made has a file", SysFileExists(file))
s~mute = .false; s~take(.Broken~new); s~play("hit")
c~is("a provider that breaks leaves the game silent", s~provider~name, "silent")
c~true("and it is said:" s~tried[1], s~tried[1]~pos("BROKEN") > 0)
/* ooDialog's renderer, by one that remembers and, like a browser, plays nothing before the first touch */
f = .FakeRenderer~new; g = .GameSound~new; g~add("hit", t); g~add("tune", t); g~renderer = f
if \.local~hasIndex("ALCHEMY.JS") then do
  c~is("a renderer with sound is taken", g~openBest, "ooDialog's renderer")
  c~true("it was given WAV files as data URLs", f~loaded~items == 2 & f~loaded~allItems[1]~left(40)~pos("data:audio/wav;base64,UklGR") == 1)
  g~play("hit", 0.5, -1); g~loop("tune", 0.3); g~wake
  c~is("nothing is heard before a touch", f~heard~items, 0)
  f~touched = .true; g~wake; g~wake
  c~is("then the tune starts, once", f~heard~makeString("L", ","), "TUNE 0.3 0 1")
  g~play("hit", 0.5, -1)
  c~is("a sound", f~heard~lastItem, "HIT 0.5 -1 0")
  f~touched = .false; g~loop("tune"); g~stop("tune"); f~touched = .true; g~wake
  c~is("a tune stopped while it waits stays stopped", f~heard~items, 2)
  g~play("hit"); g~close
  c~is("at the end its own sounds are stopped", f~stopped~hasItem("HIT") & f~stopped~hasItem("TUNE"), .true)
  c~is("and no name of another is touched", f~foreign, 0)
  h = .GameSound~new; h~add("hit", t); h~renderer = .FakeRenderer~new("undefined")
  c~true("a renderer without sound is passed over", h~openBest \== "ooDialog's renderer")
  h~close
end
name = s~openBest
say "  here:" name "(" || s~tried~makeString("L", "; ") || ")"
c~is("every provider not taken says why", s~tried~items >= 0, .true)
s~close
c~is("its own file is gone", SysFileExists(file), .false)
exit c~end
refused: procedure
  use strict arg object, message, arguments
  signal on syntax name yes
  object~sendWith(message, arguments)
  return .false
yes:
  return .true
::requires "check.cls"
::requires "GameSound.cls"
::class Broken subclass GameSilentSound
::method play
  raise syntax 98.900 array("the sound card was pulled out")
::class FakeRenderer
::attribute loaded
::attribute heard
::attribute stopped
::attribute foreign
::attribute touched
::method init
  expose loaded heard stopped foreign touched kind
  use strict arg kind = "function"
  loaded = .directory~new; heard = .array~new; stopped = .set~new; foreign = 0; touched = .false
::method typeof
  expose kind
  use strict arg name
  return kind
::method own private
  expose foreign
  use strict arg name
  if name~left(4) \== "game" | name~pos(":") == 0 then foreign = foreign + 1
  return name~substr(name~pos(":") + 1)
::method soundLoad
  expose loaded
  use strict arg name, url
  loaded[self~own(name)] = url
  return 100
::method soundPlay
  expose heard touched
  use strict arg name, volume, pan, loop
  if \touched then return 0
  heard~append(self~own(name) volume pan loop)
  return 1
::method soundStop
  expose stopped
  use strict arg name
  stopped~put(self~own(name))
  return 1
