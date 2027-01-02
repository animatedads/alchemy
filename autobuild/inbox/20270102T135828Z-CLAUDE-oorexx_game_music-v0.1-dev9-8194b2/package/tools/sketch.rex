/* sketch.rex FILE OUT.wav [MANNER] [TIGHT] [SETTLE] -- a hummed tune (the format: src/MusicSketch.cls) with chords and a band.
   MANNER: PIANO BALLAD LOUNGE FOLK CHIP.  TIGHT: 0 as it was hummed, to 1 on the clock.
   SETTLE: the word itself: slides, strays and drums are put as a musician would hear them (MusicSketch~settled).
   MUSIC_BANK: a folder for finished notes.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                          */
parse arg file out manner tight settle
if out == "" then do
  say "usage: rexx sketch.rex FILE OUT.wav [PIANO|BALLAD|LOUNGE|FOLK|CHIP] [TIGHT 0 to 1] [SETTLE]"
  exit 2
end
if manner == "" then manner = "PIANO"
sketch = .MusicSketch~load(file)
if tight \== "" then sketch~tight = tight
if settle~upper == "SETTLE" then do
  sketch = sketch~settled
  do line over sketch~changes
    say "  " line
  end
end
say sketch~title || ":" sketch~notes~items "notes," sketch~taps~items "taps, key" sketch~key", tempo" sketch~tempo
if sketch~reference \== "" then say "laid beside:" sketch~reference
if sketch~drift \== "" then say "drift:" sketch~drift
say "chords:" sketch~harmony~makeString("L", " | ")
do line over sketch~questions
  say "not sure of" line
end
score = sketch~arranged(manner)
song = .MusicSong~new(score~title, score~by, score~tempo, score~wet)
do n over score~notes
  song~score~add(n~at, n~instrument, n~midi, n~long, n~strength, n~from)
end
song~part("ALL", 0, 0)
studio = .MusicStudio~new(44100, sketch~desk(manner), value("MUSIC_BANK", , "ENVIRONMENT"))
sides = studio~record(song)
.MusicWave~save(out, 44100, sides[1], sides[2])
say "written:" out
::requires "MusicSketch.cls"
