/* kerneltest.rex -- the native kernel and ooRexx's own are one sound; and how much quicker the one is.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                  */
parse arg need
check = .Check~new("kernels")
signal on syntax name none
native = .MusicKernel~use("NATIVE")
signal off syntax
rate = 11025
fast = .MusicInstruments~new(rate)
pure = .MusicKernel~use("REXX")
slow = .MusicInstruments~new(rate)
k = native~tape(1000)
check~is(native~top(k), 0, "a new tape is silent")
fastTime = 0; slowTime = 0; worst = 1
do name over slow~names
  midi = 0
  if \slow~isDrum(name) then midi = .MusicRange~new~middle(name)
  call time "R"; a = fast~note(name, midi, 0.5, 0.7, 1); fastTime = fastTime + time("E")
  call time "R"; b = slow~note(name, midi, 0.5, 0.7, 1); slowTime = slowTime + time("E")
  check~is(a~items, b~items, name "is as long")
  like = likeness(a~makeArray, b)
  worst = min(worst, like)
  check~that(like > 0.999, name "is one sound:" like~format(, 6))
end
say "   the least alike:" worst~format(, 6)"; native" fastTime~format(, 2)"s, ooRexx" slowTime~format(, 2)"s:" (slowTime / fastTime)~format(, 0) "times"

/* the renderer and the desk, piece by piece, on the same sounds */
b = slow~note("GUITAR", 52, 0.6, 0.9); c = slow~note("SNARE", 0, 0, 0.9)
do while c~items < b~items
  c~append(0)
end
do what over .array~of("press", "room", "mono room", "bend", "wav", "halve", "biquad", "squeeze", "warm", "chorus", "width", "limit", "mix", "line", "laycut", "slide")
  out = .array~new
  do kernel over .array~of(native, pure)
    l = kernel~tapeOf(b); r = kernel~tapeOf(c)
    select case what
      when "press" then do
        o = kernel~tape(b~items)
        kernel~lay(kernel~press(l), o, 3, 5000, 1 / 32767)
        l = o
      end
      when "room" then kernel~room(l, r, 1, "327 409 481 587 91 140 187", "0.8 0.78 0.75 0.7", 0.4)
      when "mono room" then kernel~room(l, .nil, 2, "163 204 240 293 45 70 93", "0.8 0.78 0.75 0.7", 0.4)
      when "bend" then kernel~bend(l, 3)
      when "wav" then l = kernel~fromWav(kernel~toWav(l, r), 2, 0)
      when "halve" then l = kernel~halve(l)
      when "biquad" then kernel~biquad(l, 1.1, -1.6, 0.7, -1.6, 0.8)
      when "squeeze" then pull.kernel = kernel~squeeze(l, r, 0.01, 0.7, 0.99, 0.9995, 1.5, kernel~envelope(l, r, 0.99, 0.9995))
      when "warm" then kernel~warm(l, 4, 0.1)
      when "chorus" then kernel~chorus(r, l, 90, 30, 0.3, 100, 0.5)
      when "width" then kernel~width(l, r, 1.4)
      when "limit" then pull.kernel = kernel~limit(l, r, 0.2, 30, 0.999)
      when "laycut" then do
        o = kernel~tape(b~items)
        kernel~layCut(kernel~press(l), o, 3, 5000, 1 / 32767, 2000, 0.999)
        l = o
      end
      when "slide" then l = kernel~slide(l, 1.06, 0.998, 200)
      when "mix" then kernel~mix(l, r, 100, 50, 900, 0.7)
      when "line" then kernel~line(l, 20, 900, 1, -0.001)
    end
    a = l
    if \a~isA(.Array) then a = a~makeArray
    out~append(a)
  end
  like = likeness(out[1], out[2])
  check~that(like > 0.99999, what "does the same:" like~format(, 7))
end
check~that(abs(pull.native - pull.pure) < 0.001, "and says the same of it")
exit check~end
none:
  say "kernels: the native one cannot be had here (" || .MusicKernel~whyNot || ")"
  exit need == "NEED"
::routine likeness                       -- 1: the same, and as loud
  use strict arg a, b
  ab = 0; aa = 0; bb = 0
  do i = 1 to a~items
    ab = ab + a[i] * b[i]; aa = aa + a[i] * a[i]; bb = bb + b[i] * b[i]
  end
  return 2 * ab / (aa + bb)
::requires "check.cls"
::requires "MusicInstruments.cls"
