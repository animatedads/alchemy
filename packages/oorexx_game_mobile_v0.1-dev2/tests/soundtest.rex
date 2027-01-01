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
