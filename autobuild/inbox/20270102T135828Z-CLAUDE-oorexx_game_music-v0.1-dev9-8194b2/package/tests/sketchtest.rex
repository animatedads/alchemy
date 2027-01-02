/* sketchtest.rex -- a hummed tune read, its key found, chords that fit it, a band that leaves it alone.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                      */
check = .Check~new("hummed tunes")
parse source . . me
here = .File~new(me)~absoluteFile~parentFile~parentFile~absolutePath
s = .MusicSketch~load(here"/examples/hum.txt")
check~is(s~tempo, 88, "tempo")
check~is(s~key, "G", "the key is found, where the file says UNKNOWN")
check~is(s~notes~items, 26, "notes, two lines of tune joined")
check~is(s~taps~items, 29, "taps")
check~is(s~questions~items, 2, "what it was not sure of is asked about")
check~is(s~notes[5][5], 71, "a slide knows where it came from")
check~is(s~notes[2][1], 0.96, "his timing is kept")
h = s~harmony
check~is(h~items, 8, "a chord to each bar")
check~is(h[1] h[8], "G G", "from home, and home again")
check~is(h[7]~left(1), "D", "by way of the fifth")
range = .MusicRange~new; band = .MusicInstruments~new(44100)
do manner over .MusicSketch~manners~subWords
  score = s~arranged(manner)
  wrong = 0; lead = word("PIANO LEADGUITAR SAX FLUTE PULSE", wordPos(manner, .MusicSketch~manners)); tune = .array~new
  do n over score~notes
    if \band~isDrum(n~instrument) then if n~midi < range~low(n~instrument) | n~midi > range~high(n~instrument) then wrong = wrong + 1
  end
  check~is(wrong, 0, manner || ": every note is one its instrument has")
  /* the first 26 notes are his: the same steps, the same moments */
  same = .true; apart = score~notes[1]~midi - s~notes[1][2]
  do i = 1 to 26
    n = score~notes[i]; his = s~notes[i]
    if n~instrument \== lead | n~midi - his[2] \= apart | n~at \= his[1] then same = .false
  end
  check~that(same & apart // 12 = 0, manner || ": the tune is his, whole octaves from where he hummed it")
end
s~tight = 1
check~that(s~arranged("PIANO")~notes[2]~at = 1, "tight: on the clock")
/* a minor tune, a named key, another order of words */
m = .MusicSketch~new(.array~of("TEMPO: 70", "tune A3:1 C4:1 E4:2 D4:1 C4:1 B3:2 A3:1 G#3:1 A3:2", "# a remark", "reference none"))
check~is(m~key, "Am", "a minor key is found")
check~is(.MusicSketch~new(.array~of("tempo 70", "key F#m", "tune F#3:1 # he coughs here"))~key, "F#m", "a key that is said, a sharp and a remark")
check~is(.MusicSketch~new(.array~of("tempo 70", "KICK 0:1 1:1"))~arranged("PIANO")~notes~items > 1, .true, "taps alone will do")
/* what a musician hears past */
h = .MusicSketch~new(.array~of("tempo 120", "key C", "tune C4:1 C#4?:.2 D4:.8 E4:1 F#4?:1 G4:1 F#4:1 G4:1 A4?:.2 B4:.8 C5:1 R:1 Eb4?:.2 R:1", -
  "KICK 0:.9 1:.5 1.5:.3 2:.9 2.5:.8 3:.5 3.25:.3 4:.9 5:.5"))
was = h~notes~items
k = h~settled
check~is(h~notes~items, was, "the sketch itself is left as it was")
check~is(k~notes[2][2] k~notes[2][1] k~notes[2][5], "62 1 60", "a short unsure C sharp is the slide from C to D, and D begins there")
check~is(k~notes[4][2] = 65 | k~notes[4][2] = 67, .true, "a long unsure F sharp goes into the key")
check~is(k~notes[6][2], 66, "an F sharp that was sure stays")
check~is(k~notes[7][5], 0, "nothing else is made a slide")
check~is(k~notes~lastItem[2], 72, "a noise by itself is left out")
check~is(k~taps[1][2] k~taps[2][2] k~taps[4][2] k~taps[7][2], "KICK SNARE KICK HAT", "one sound of a hand, drums by the place in the bar")
same = .true
do i = 1 to h~taps~items
  if h~taps[i][1] \= k~taps[i][1] then same = .false
end
check~that(same, "and no tap is moved")
quick = .array~of("tempo 138", "key C"); line = "KICK"
do i = 0 to 60
  line = line (i * 138 / 136)~format(, 3)":.8"
end
quick~append(line)
check~that(.MusicSketch~new(quick)~settled~changes~makeString("L", "|")~pos("crowds better at 136.0") > 0, "a wrong tempo is noticed: 136 that was written down as 138")
do line over .array~of("tempo fast|tune C4:1", "tune C4:1", "tempo 90", "tempo 90|tune H4:1", "tempo 90|tune C4:-1", "tempo 90|tune C4", "tempo 90|COWBELL 0:1", "tempo 90|KICK 0:3", "tempo 90|key Z|tune C4:1")
  check~fails(.MusicSketch, "new", .array~of(line~makeArray("|")), "refused:" line)
end
check~fails(s, "arranged", .array~of("POLKA"), "no such manner")
exit check~end
::requires "MusicSketch.cls"
::requires "MusicRenderer.cls"
::requires "check.cls"
