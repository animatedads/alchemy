/* singertest.rex -- words, tunes, chords, songs, and what happens when there is no voice.  A voice itself is no part
   of this package: with MUSIC_VOICE and MUSIC_ONNX set, one line is sung as well and its pitch measured.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                      */
check = .Check~new("words and singers")
parse source . . me
here = .File~new(me)~absoluteFile~parentFile~parentFile~absolutePath
words = .MusicWords~new(here"/lexicon/songs.tsv")
check~is(words~ways("Louder")[1], "L AW D ER", "louder")
check~is(.MusicWords~sungAs("the", "DH AH"), "DH AX", "a weak vowel")
check~is(.MusicWords~sungAs("love", "L AH V"), "L AH V", "a strong one")
check~is(.MusicWords~sungAs("trying", "T R AY IH NG"), "TR AY IH NG", "T R is one sound")
check~fails(words, "ways", .array~of("zyzzyva"), "a word that is not there")

l = .MusicLyric~new("this:G4/.5 louder:E5/1.5,D5/.5 -/1 heart:C5/1+D5/2", words)
check~is(l~text, "this louder heart", "the text")
check~is(l~beats, 6.5, "the beats")
check~is(l~syllables~items, 5, "three words, four syllables, one rest")
check~is(l~syllables[2]~before l~syllables[2]~vowel, "L AW", "a syllable begins with its consonant")
check~is(l~syllables[5]~after, "R T", "and ends with what is left")
check~is(l~notes~items, 5, "five notes")
check~is(l~notes[5][1] l~notes[5][2] l~notes[5][3], "4.5 74 2", "the last of them")
up = l~voiced(.MusicPartHigher~new(2))
check~is(up~notes[1][2] l~notes[1][2], "69 67", "another part leaves the first as it was")
check~that(up~source \== l~source, "and is known from it")
check~fails(.MusicLyric, "new", .array~of("louder:E5/1", words), "one note for two syllables")
check~fails(.MusicLyric, "new", .array~of("heart:E5/0", words), "a note of no length")
check~fails(.MusicLyric, "new", .array~of("heart", words), "a word without a note")
check~fails(.MusicLyric, "new", .array~of("heart[HH_QQ_AA]:E5/1", words), "no such sound")

c = .MusicChords~new
c~add(0, "C"); c~add(4, "G/B"); c~add(8, "Fm"); c~add(12, "Asus4", 2)
check~is(c~tones(0, 60, 4)~makeString("L", " "), "60 64 67 72", "C")
check~is(c~bass(5, 36), 47, "G over B")
check~is(c~under(8, 72, 3), 68, "under C5 in F minor is A flat")
check~is(c~bass(13, 36), 47, "A, a tone higher")
check~fails(c, "add", .array~of(0, "Cmaj13"), "no such chord")

song = .MusicSongs~louder(words)
check~that(song~sung~items > 100, "there is a crowd")
range = .MusicRange~new; wrong = 0; band = .MusicInstruments~new(44100)
do n over song~score~notes
  if \band~has(n~instrument) then wrong = wrong + 1
  else if \band~isDrum(n~instrument) then if n~midi < range~low(n~instrument) | n~midi > range~high(n~instrument) then do
    wrong = wrong + 1
    if wrong < 4 then say n~instrument n~midi "at" n~at
  end
end
check~is(wrong, 0, "every note is one its instrument has")
low = 200; high = 0; lastEnd = 0; over = 0; lines = .array~new
do one over song~sung
  if one[5] == "LEAD" then lines~append(one)
end
do one over lines~sortWith(.ByBeat~new)
  if one[1] < lastEnd - 0.01 then over = over + 1
  lastEnd = max(lastEnd, one[1] + one[2]~beats)
  do n over one[2]~notes
    low = min(low, n[2]); high = max(high, n[2])
  end
end
check~is(over, 0, "the singer never has two lines at once")
check~that(low >= 53 & high <= 81, "the tune lies in one voice:" low high)
check~is(song~score~notes~items \= 0 & \hasOne(song, "MARIMBA"), .true, "no marimba")

song~move(-7)
check~is(song~compass, low - 7 high - 7, "seven semitones lower for a lower singer")
wrong = 0
do n over song~score~notes
  if \band~isDrum(n~instrument) then if n~midi < range~low(n~instrument) | n~midi > range~high(n~instrument) then wrong = wrong + 1
end
check~is(wrong, 0, "and every instrument still has its notes")

s = .MusicSinger~open("/no/such/voice", "/no/such/library.so")
check~is(s, .nil, "no voice: nobody")
check~that(.MusicSinger~whyNot \== "", "and a reason:" .MusicSinger~whyNot)

/* the studio without a singer, on a song of two bars: the tune goes to an instrument */
short = .MusicSong~new("short", "test", 120)
short~score~line(0, "PIANO", 0.5, "C4:1 E4 G4 C5")
short~part("ALL", 0, 0)
short~sing(0, .MusicLyric~new("this:G4/1 louder:E5/1,D5/1 heart:C5/1", words), .MusicManner~new)
studio = .MusicStudio~new(44100, "ARENA")
sides = studio~record(short)
k = .MusicKernel~current
check~that(k~top(sides[1]) > 0.1 & k~top(sides[1]) <= 0.9, "the studio works without one:" k~top(sides[1]))

folder = value("MUSIC_VOICE", , "ENVIRONMENT")
if folder \== "" then do
  s = .MusicSinger~open(folder, value("MUSIC_ONNX", , "ENVIRONMENT"))
  check~that(s \== .nil, "the voice opens" .MusicSinger~whyNot)
  if s \== .nil then do
    x = s~sing(.MusicLyric~new("heart:A4/2 -/1 louder:E5/2,C5/2", words), 72)
    do line over .array~of("0.7 69", "3.2 76", "4.9 72")
      parse var line at midi
      hertz = .MusicInstrument~hertz(midi)
      got = .MusicInstrument~new(44100)~measure(x~tape, ((x~lead + at) * 44100) % 1, hertz)
      cents = 9999
      if got > 0 then cents = 1200 * rxCalcLog(got / hertz, 9) / rxCalcLog(2, 9)
      check~that(abs(cents) < 60, "the note" midi "is sung" cents~format(, 0) "cents out")
    end
    s~close
    s = .MusicSinger~open(folder, value("MUSIC_ONNX", , "ENVIRONMENT"), 0, "", "NOBODYATALL")
    check~is(s, .nil, "a singer who is not there:" .MusicSinger~whyNot)
  end
end
exit check~end
hasOne: procedure
  use strict arg song, name
  do n over song~score~notes
    if n~instrument == name then return .true
  end
  return .false
::class ByBeat
::method compare
  use strict arg a, b
  return (a[1] - b[1])~sign
::requires "MusicSongs.cls"
::requires "check.cls"
::requires "rxmath" LIBRARY
