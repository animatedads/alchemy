/* banktest.rex -- notes cut from the bank are the notes the models make; what is kept in a folder is found again; slides.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                                  */
check = .Check~new("bank of notes")
rate = 22050
k = .MusicKernel~current
folder = SysTempFileName("bank?????")
r = .MusicRenderer~new(rate, 1, folder); band = .MusicInstruments~new(rate)
do line over .array~of("PIANO 60 0.7", "BASS 33 0.35", "GUITAR 52 1.3", "POWERLEFT 45 1.6", "EPIANO 57 0.9")
  parse var line name midi seconds
  whole = band~note(name, midi, seconds, 0.7, 1)
  hit = r~stroke(name, midi, seconds, 0.7, 1)
  n = min(whole~items, hit[2], k~discItems(hit[1]))
  cut = k~tape(whole~items); k~layCut(hit[1], cut, 0, n, 1 / 32767, hit[3], hit[4])
  like = likeness(whole~makeArray, cut~makeArray)
  check~that(like > 0.999, name "cut from a longer one is the same note:" like~format(, 6))
end
call time "R"
first = r~stroke("PIANO", 60, 0.7, 0.7, 1)[1]
again = .MusicRenderer~new(rate, 1, folder)
second = again~stroke("PIANO", 60, 0.7, 0.7, 1)[1]
check~that(k~discBytes(first) == k~discBytes(second), "another renderer finds it in the folder, to the bit")
call SysFileTree folder"/*", "FILE.", "FOS"
check~is(file.0, 5, "five notes, five files")
/* a slide: begins at the other pitch, comes to its own */
m = band~instrument("LEADGUITAR")
d = r~note("LEADGUITAR", 69, 1, 0.7, 0, 64)
t = k~tape(k~discItems(d)); k~lay(d, t, 0, k~discItems(d), 1 / 32767)
there = .MusicInstrument~hertz(69)
got = m~measure(t, rate % 2, there)
check~that(got > 0, "a slide has a pitch")
if got > 0 then check~that(abs(got / there - 1) < 0.02, "and comes to its own:" got~format(, 1) "Hz for" there~format(, 1))
early = m~measure(t, 60, there * 0.86, 0.14)
check~that(early < there * 0.95, "from below:" early~format(, 1) "Hz at first")
do i = 1 to file.0
  call SysFileDelete file.i
end
exit check~end
likeness: procedure                     -- 1: the same
  use strict arg a, b
  ab = 0; aa = 0; bb = 0
  do i = 1 to min(a~items, b~items)
    ab = ab + a[i] * b[i]; aa = aa + a[i] * a[i]; bb = bb + b[i] * b[i]
  end
  return ab / rxCalcSqrt(aa * bb, 9)
::requires "MusicRenderer.cls"
::requires "check.cls"
::requires "rxmath" LIBRARY
