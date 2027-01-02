/* tour.rex OUT.wav [RATE] [BANK] -- every instrument in turn, the same five notes, then the drums one by one.
   Says at what second each comes.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                      */
parse arg out rate bank
if out == "" then do
  say "usage: rexx tour.rex OUT.wav [RATE 44100] [BANK]"
  exit 2
end
if rate == "" then rate = 44100
band = .MusicInstruments~new(rate); range = .MusicRange~new
renderer = .MusicRenderer~new(rate, 2, bank)
order = "GUITAR STEELGUITAR HARP PIZZICATO BASS PIANO MARIMBA VIBRAPHONE CELESTA GLOCKENSPIEL BELL VIOLIN CELLO STRINGS SPICCATO HORN TRUMPET TROMBONES CLARINET FLUTE CHOIR CHOIROO"
notes = .array~new
at = 0.2
do name over order~subWords
  say at~format(3, 1) "s " name
  low = range~fold(name, range~middle(name) - (range~middle(name) - 62) // 12 - 2)
  k = 0
  do line over .array~of("0 0 .4", ".45 2 .2", ".7 4 .4", "1.15 7 .4", "1.6 4 .9")
    parse var line when step long
    notes~append(.MusicNote~new(at + when, name, range~fold(name, low + "0 2 3 5 7 8 10 12"~word(step + 1)), long, 0.45 + 0.1 * k))
    k = k + 1
  end
  at = at + 3
end
do name over .MusicDrum~names
  say at~format(3, 1) "s " name
  notes~append(.MusicNote~new(at, name, 0, 0, 0.5))
  notes~append(.MusicNote~new(at + 0.45, name, 0, 0, 0.9))
  at = at + 1.3
end
sound = renderer~render(notes, 1, at, 0.18, 1.6, 0)
.MusicRenderer~scaled(sound, 1.6)
.MusicWave~save(out, rate, sound[1], sound[2])
say "written:" out at~format(, 1) "s"
::requires "MusicRenderer.cls"
