/* amps.rex OUT.wav [RATE] -- one performance, two rhythm guitars and a lead, through each amplifier of the desk in turn.
   The notes, the players and their hands are the same each time: only the amplifier is another.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                          */
parse arg out rate
if out == "" then do
  say "usage: rexx amps.rex OUT.wav [RATE 44100]"
  exit 2
end
if rate == "" then rate = 44100
kernel = .MusicKernel~current
s = .MusicScore~new("amplifiers", "Claude (Opus 5.6)", 84, 16, 0.2, 0)
at = 0
do line over .array~of("E2 B2 E3:1.5", "E2 B2 E3:.5", "G2 D3 G3:2", "A2 E3 A3:1.5", "A2 E3 A3:.5", "C3 G3 C4:2", "E2 B2 E3:1.5", "D3 A3 D4:.5", "C3 G3 C4:2", "B2 F#3 B3:2", "E2 B2 E3:3")
  parse var line names ":" long
  do name over names~subWords
    s~add(at, "POWERLEFT", midiOf(name), long * 0.96, 0.7); s~add(at, "POWERRIGHT", midiOf(name), long * 0.96, 0.7)
  end
  at = at + long
end
s~line(0, "LEADGUITAR", 0.6, "R:8 B4:.5 D5:.5 E5:1.5 D5:.5 B4:1 A4:.5 B4:.5 E5:3", 1)
beat = 60 / s~tempo; long = s~ends * beat; gap = 0.4
names = .MusicDesk~ampNames~subWords
each = ((long + 1 + gap) * rate) % 1
left = kernel~tape(each * names~items); right = kernel~tape(each * names~items)
renderer = .MusicRenderer~new(rate, 2)
do i = 1 to names~items
  mark = kernel~mark
  desk = .MusicDesk~new(rate, "ARENA")
  do guitar over .array~of("POWERLEFT", "POWERRIGHT", "LEADGUITAR")
    desk~plug(guitar, names[i])
  end
  sides = renderer~render(s~notes, beat, long, 0.14, 1.6, 0.005, desk, 1)
  desk~master(sides[1], sides[2])
  kernel~mix(left, sides[1], (i - 1) * each, 0, sides[1]~items, 1); kernel~mix(right, sides[2], (i - 1) * each, 0, sides[2]~items, 1)
  kernel~sweep(mark)
  say ((i - 1) * each / rate)~format(, 0) "s:" names[i]
end
.MusicWave~save(out, rate, left, right)
say "written:" out
::requires "MusicRenderer.cls"
::requires "MusicClassics.cls"
