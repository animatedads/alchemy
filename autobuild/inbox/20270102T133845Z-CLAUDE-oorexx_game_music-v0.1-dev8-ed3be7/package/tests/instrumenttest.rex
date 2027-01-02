/* instrumenttest.rex -- is each model what it says: in tune, the right partials, brighter when strong.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                  */
check = .Check~new("instruments")
rate = 22050
band = .MusicInstruments~new(rate)
range = .MusicRange~new
names = "CLEANGUITAR POWERLEFT POWERRIGHT LEADGUITAR GUITAR STEELGUITAR HARP BASS PIANO VIBRAPHONE CELESTA VIOLIN CELLO HORN TRUMPET CLARINET FLUTE HARPSICHORD OBOE SAX ORGAN EPIANO PULSE THINPULSE CHIPBASS"
do name over names~subWords
  midi = range~middle(name)
  f = .MusicInstrument~hertz(midi)
  a = band~note(name, midi, 0.6, 0.7)
  heard = band~instrument(name)~measure(a, rate % 4, f, 0.07)
  cents = 9999
  if heard > 0 then cents = 1731.234 * rxCalcLog(heard / f, 9)
  check~that(abs(cents) < 16, name midi "is in tune:" cents~format(, 1) "cents")
  top = 0; end = 0
  do i = 1 to a~items
    if abs(a[i]) > top then top = abs(a[i])
    if i > a~items - 20 then if abs(a[i]) > end then end = abs(a[i])
  end
  check~that(top > 0.05 & top < 0.95, name "has a level:" top)
  check~that(end < 0.01, name "ends in silence")
end
/* a clarinet has hardly an even partial, a flute and a violin have */
f = .MusicInstrument~hertz(60)
c = band~note("CLARINET", 60, 0.6, 0.7); v = band~note("VIOLIN", 60, 0.6, 0.7); l = band~note("FLUTE", 72, 0.6, 0.7)
check~that(power(c, rate, f * 2) * 100 < power(c, rate, f), "clarinet: the second partial 20 dB down or more")
check~that(power(c, rate, f * 3) * 40 > power(c, rate, f), "clarinet: the third is strong")
check~that(power(v, rate, f * 2) * 30 > power(v, rate, f), "violin: the second partial is there")
check~that(power(l, rate, f * 4) * 200 > power(l, rate, f * 2), "flute: the octave is there")
/* a bell's tierce is a minor third, and its hum an octave below */
b = band~note("BELL", 60, 1, 0.7)
check~that(power(b, rate, f * 1.183) > 20 * power(b, rate, f * 1.26), "bell: a minor third, not a major")
check~that(power(b, rate, f * 0.5) > 20 * power(b, rate, f * 0.56), "bell: the hum an octave down")
/* stronger is brighter, not only louder */
do name over "PIANO TRUMPET VIOLIN GUITAR CLARINET"~subWords
  f = .MusicInstrument~hertz(60)
  soft = band~note(name, 60, 0.6, 0.3); strong = band~note(name, 60, 0.6, 1)
  a = power(soft, rate, f * 5) / power(soft, rate, f); z = power(strong, rate, f * 5) / power(strong, rate, f)
  check~that(z > a * 1.3, name "is brighter when it is strong:" (z / a)~format(, 2))
end
do name over .MusicDrum~names
  a = band~note(name, 0, 0, 0.8)
  top = 0
  do x over a
    if abs(x) > top then top = abs(x)
  end
  check~that(top > 0.03 & top < 0.95, name "sounds:" top)
end
/* two strokes of one note are two sounds, of one pitch; the same take is the same to the last sample */
do name over "GUITAR PIANO MARIMBA VIOLIN TRUMPET FLUTE SNARE TAIKO"~subWords
  midi = 0
  if \band~isDrum(name) then midi = 62
  a = band~note(name, midi, 0.4, 0.7, 0); b = band~note(name, midi, 0.4, 0.7, 1); c = band~note(name, midi, 0.4, 0.7, 0)
  ab = 0; aa = 0; bb = 0; same = .true
  do i = 1 to min(a~items, b~items) by 3
    ab = ab + a[i] * b[i]; aa = aa + a[i] * a[i]; bb = bb + b[i] * b[i]
    if a[i] \= c[i] then same = .false
  end
  like = ab / rxCalcSqrt(aa * bb, 9)
  check~that(abs(like) < 0.999, name "two strokes are two sounds:" like~format(, 4))
  check~that(same, name "and one take is one sound")
end
check~fails(band, "NOTE", .array~of("KAZOO", 60, 1, 0.5), "an instrument that is not there is refused")
check~fails(band, "NOTE", .array~of("PIANO", 10, 1, 0.5), "and a note that is not")
exit check~end

::routine power                          -- at one pitch, over the quarter second from the sixth of a second (Goertzel)
  use strict arg a, rate, hertz
  w = 2 * 3.14159265 * hertz / rate
  c = 2 * rxCalcCos(w, 9, "R")
  s1 = 0; s2 = 0
  n = rate % 4
  do i = 1 to n
    s = a[i + rate % 6] * (1 - rxCalcCos(i * 360 / n, 9, "D")) + c * s1 - s2
    s2 = s1; s1 = s
  end
  return s1 * s1 + s2 * s2 - c * s1 * s2 + 1E-12
::requires "check.cls"
::requires "MusicInstruments.cls"
::requires "rxmath" LIBRARY
