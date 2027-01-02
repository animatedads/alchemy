/* perform.rex NAME OUT.wav [RATE] [DESK] -- one of the classics, performed: see MusicClassics.cls.
   NAME may be STYLE:MOOD:KEY:SEED, as LOUNGE:CALM:F:23: then the composer writes it.
   DESK: PLAIN CONCERT STUDIO TAPE CHIP; if none is given, the one that suits.  See MusicDesk.cls.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                      */
parse arg name out rate manner
if out == "" then do
  say "usage: rexx perform.rex" .MusicClassics~names~translate("|", " ") "OUT.wav [RATE 44100] [DESK]"
  exit 2
end
if rate == "" then rate = 44100
call time "R"
style = "CLASSICAL"
if name~pos(":") == 0 then score = .MusicClassics~score(name)
else do                                  -- STYLE:MOOD:KEY:SEED
  parse upper var name style ":" mood ":" key ":" seed
  if key == "" then key = "D"
  if seed == "" then seed = 7
  score = .MusicClassics~ofStyle(style, mood, key, seed)
end
if name~upper == "BROWN" then style = "FOLK"
if manner == "" then manner = .MusicDesk~forStyle(style)
notes = .MusicPerformer~new~play(score)
long = 0
do note over notes
  long = max(long, note~at + note~long)
end
say score~title"," score~by":" notes~items "notes," long~format(, 0) "s; desk" manner"; kernel" .MusicKernel~current~name
renderer = .MusicRenderer~new(rate, 2)
desk = .MusicDesk~new(rate, manner)
sound = renderer~render(notes, 1, long, score~wet, 2, 0.006, desk, 2.5)
desk~master(sound[1], sound[2])
if manner~upper == "PLAIN" then .MusicRenderer~scaled(sound, 0.8)
do line over desk~report
  say "  " line
end
.MusicWave~save(out, rate, sound[1], sound[2])
say "written:" out "in" time("E")~format(, 1) "s"
::requires "MusicClassics.cls"
::requires "MusicRenderer.cls"
