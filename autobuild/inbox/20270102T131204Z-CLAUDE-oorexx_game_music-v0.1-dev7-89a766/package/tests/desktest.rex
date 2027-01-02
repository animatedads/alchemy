/* desktest.rex -- each thing on the mixing desk does what its name says, by measure.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                 */
check = .Check~new("mixing desk")
k = .MusicKernel~current
rate = 22050; n = rate
plain = .MusicDesk~new(rate, "PLAIN"); desk = .MusicDesk~new(rate, "STUDIO")
say "  kernel" k~name
/* equaliser: a tone in, the same tone out, louder or softer by what was asked */
do line over .array~of("PEAK 1000 1 6 1000 6", "PEAK 1000 1 -6 1000 -6", "PEAK 1000 4 6 4000 0.1", "SHELF 4000 0 4 8000 4", "SHELF 4000 0 4 300 0", "CUTBELOW 200 0 0 50 -24", "CUTBELOW 200 0 0 2000 0")
  parse var line what hertz q dB tone want
  a = sine(tone, 0.3)
  select case what
    when "PEAK" then desk~peak(a, .nil, hertz, q, dB)
    when "SHELF" then desk~shelf(a, .nil, hertz, dB)
    otherwise desk~cutBelow(a, .nil, hertz)
  end
  got = 20 * rxCalcLog10(level(a, tone) / 0.3, 9)
  check~that(abs(got - want) < 0.7, what hertz "at" tone "Hz:" got~format(, 2) "dB, wanted" want)
end
/* compressor: a loud half and a soft half come nearer; another part is treated alike */
a = k~tape(n); k~mix(a, sine(300, 0.6), 0, 0, n % 2, 1); k~mix(a, sine(300, 0.1), n % 2, 0, n % 2, 1)
b = k~copy(a, 1)
desk~compress("X", a, .nil, 0.6, 0.1, 0.005, 0.05)
loud = part(a, 2000, 6000); soft = part(a, n % 2 + 6000, 4000)
check~that(loud / soft < 4, "six to one becomes" (loud / soft)~format(, 1) "to one")
check~that(abs(loud - part(b, 2000, 6000)) < 0.06, "and the loud is as loud as it was")
desk~compress("X", b, .nil, 0.6, 0.1, 0.005, 0.05)
check~that(abs(part(b, 2000, 6000) - loud) / loud < 0.03, "the next part is treated as the first:" part(b, 2000, 6000)~format(, 4) loud~format(, 4))
/* warmth: partials that were not there, no standing still */
a = sine(500, 0.5)
before = level(a, 1500)
desk~warm(a, .nil, 2)
check~that(level(a, 1500) > 0.005, "warmth makes a third partial:" level(a, 1500)~format(, 4))
check~that(level(a, 1000) > 0.002, "and a second:" level(a, 1000)~format(, 4))
sum = 0
do i = 2000 to 20000 by 7
  sum = sum + a[i]
end
check~that(abs(sum / 2572) < 0.003, "and does not stand still:" (sum / 2572)~format(, 5))
/* the amplifier: a string that dies away is held up, two notes beat, and over 5 kHz there is a cliff */
a = k~copy(sine(300, 0.3), 1); k~mix(a, sine(450, 0.3), 0, 0, n, 1)
k~line(a, 0, n, 1, -0.9 / n)
was = part(a, 2000, 4000) / part(a, n - 5000, 4000)
amp = .MusicDesk~new(rate, "ARENA")
amp~amp(a, .nil, 30)
now = part(a, 2000, 4000) / part(a, n - 5000, 4000)
check~that(now < 1.5 & was > 3, "the amplifier holds a string up:" was~format(, 1) "to one becomes" now~format(, 1))
check~that(level(a, 150) > 0.02, "a fifth has its root under it:" level(a, 150)~format(, 4))
check~that(level(a, 8250) * 300 < level(a, 1350), "and nothing over the cliff:" level(a, 1350)~format(, 5) level(a, 8250)~format(, 6))
/* other amplifiers: another sound each, the same strength; and the plug */
sounds = .directory~new
do name over .MusicDesk~ampNames~subWords
  a = k~copy(sine(300, 0.3), 1); k~mix(a, sine(450, 0.3), 0, 0, n, 1)
  was = part(a, 2000, 4000)
  amp = .MusicDesk~new(rate, "ARENA"); amp~amp(a, .nil, 30, name)
  check~that(abs(part(a, 2000, 4000) / was - 1) < 0.15, name "is as loud as what went in:" (part(a, 2000, 4000) / was)~format(, 3))
  sounds[name] = level(a, 1350)~format(, 3) level(a, 150)~format(, 3)
end
different = .set~new
do name over sounds~allIndexes
  different~put(sounds[name])
end
check~is(different~items, .MusicDesk~ampNames~words, "no two amplifiers sound alike")
glass = dirt(sineThrough("GLASS")); tweed = dirt(sineThrough("TWEED")); modern = dirt(sineThrough("MODERN"))
check~that(glass < 0.1 & glass * 2 < tweed & glass * 2 < modern, "GLASS is clean, TWEED and MODERN are not:" glass~format(, 3) tweed~format(, 3) modern~format(, 3))
check~fails(.MusicDesk~new(rate, "ARENA"), "plug", .array~of("POWERLEFT", "TOASTER"), "no such amplifier")
check~fails(.MusicDesk~new(rate, "ARENA"), "plug", .array~of("PIANO", "STACK"), "a piano has none")
/* a tone high up must not come back as a low one: 7 kHz at 22050, its third partial is 21 kHz, which folds to 1050 */
a = sine(7000, 0.5)
desk~warm(a, .nil, 2)
check~that(level(a, 1050) < 0.01, "hardly anything folds back:" level(a, 1050)~format(, 5))
/* limiter */
l = sine(440, 0.3); r = sine(440, 0.3)
do i = 5000 to 5040
  k~poke(l, i, 2)
end
k~limit(l, r, 0.5, 33, 0.999)
check~that(k~top(l) <= 0.5001, "no peak passes the limiter:" k~top(l))
check~that(abs(part(r, 200, 3000) - 0.3 / rxCalcSqrt(2, 9)) < 0.003, "what was under it stays")
/* width and doubling: on one loudspeaker nothing may vanish */
l = sine(700, 0.3); r = sine(700, 0.3)
desk~double(l, r, 0.35, 0.013, 0.002, 0.5)
k~mix(l, r, 0, 0, n, 1)
check~that(part(l, 4000, 15000) > 0.3, "both sides together are still there:" part(l, 4000, 15000)~format(, 3))
/* a whole strip for every instrument, one and two sides, in every manner; PLAIN leaves all alone */
band = .MusicInstruments~new(rate)
wrong = 0; done = 0
names = band~names
if k~name == "REXX" then names = .array~of("BASS", "KICK", "SAX")
do manner over .MusicDesk~names~subWords
  do name over names
    midi = 0
    if \band~isDrum(name) then midi = .MusicRange~new~middle(name)
    l = k~copy(band~note(name, midi, 0.3, 0.8), 1); r = k~copy(l, 0.8); was = k~top(l)
    d = .MusicDesk~new(rate, manner)
    d~strip(name, l, r); d~master(l, r)
    o = k~copy(band~note(name, midi, 0.3, 0.8), 1)
    d~strip(name, o); d~master(o)
    done = done + 1
    top = k~top(l)
    if top < 0.05 | top > 0.9 | k~top(o) > 0.9 then wrong = wrong + 1
    if manner == "PLAIN" then if top \= was then wrong = wrong + 1
  end
end
check~is(wrong, 0, done "strips come out sound and under the ceiling")
check~fails(.MusicDesk, "NEW", .array~of(rate, "BATHROOM"), "a desk that is not there is refused")
exit check~end

::routine dirt                            -- the third partial, as a part of the first
  use strict arg a
  return level(a, 900) / level(a, 300)
::routine sineThrough                    -- 300 Hz through an amplifier
  use strict arg name
  a = .MusicKernel~current~copy(sine(300, 0.3), 1)
  .MusicDesk~new(22050, "ARENA")~amp(a, .nil, 30, name)
  return a
::routine sine
  use strict arg hertz, g, rate = 22050
  k = .MusicKernel~current
  a = k~tape(rate)
  k~pipe(a, 4096 * hertz / rate, 0, g, 0)
  return a
::routine level                          -- at one pitch, in the middle half
  use strict arg a, hertz, rate = 22050
  w = 2 * 3.14159265 * hertz / rate
  c = 0; s = 0; m = rate % 2
  do i = 1 to m
    x = a[i + rate % 4] * (1 - rxCalcCos(360 * i / m, 9, "D"))
    c = c + x * rxCalcCos(w * i, 9, "R"); s = s + x * rxCalcSin(w * i, 9, "R")
  end
  return rxCalcSqrt(c * c + s * s, 9) * 2 / m
::routine part                           -- the mean strength of a stretch
  use strict arg a, from, count
  sum = 0
  do i = from + 1 to from + count
    sum = sum + a[i] ** 2
  end
  return rxCalcSqrt(sum / count, 9)
::requires "check.cls"
::requires "MusicDesk.cls"
::requires "MusicInstruments.cls"
::requires "rxmath" LIBRARY
