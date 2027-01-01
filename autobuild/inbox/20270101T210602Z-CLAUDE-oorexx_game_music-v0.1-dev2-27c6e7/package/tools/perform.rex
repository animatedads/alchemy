/* perform.rex NAME OUT.wav [RATE] [BANK] [JOBS] -- one of the classics, performed: see MusicClassics.cls.
   NAME may be STYLE:MOOD:KEY:SEED, as LOUNGE:CALM:F:23: then the composer writes it.
   Sixteen seconds at a time, by JOBS processes; the parts are then laid over each other.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                      */
parse arg name out rate bank jobs part
if out == "" then do
  say "usage: rexx perform.rex" .MusicClassics~names~translate("|", " ") "OUT.wav [RATE 44100] [BANK notebank] [JOBS 1]"
  exit 2
end
if rate == "" then rate = 44100
if bank == "" then bank = "notebank"
if jobs == "" then jobs = 1
if name~pos(":") == 0 then score = .MusicClassics~score(name)
else do                                  -- STYLE:MOOD:KEY:SEED
  parse var name style ":" mood ":" key ":" seed
  if key == "" then key = "D"
  if seed == "" then seed = 7
  score = .MusicClassics~ofStyle(style~upper, mood~upper, key, seed)
end
notes = .MusicPerformer~new~play(score)
long = 0; groups = .array~new
do note over notes
  i = (note~at / 16) % 1 + 1
  if groups[i] == .nil then groups[i] = .array~new
  groups[i]~append(.MusicNote~new(note~at - (i - 1) * 16, note~instrument, note~midi, note~long, note~strength))
  long = max(long, note~at + note~long)
end
if part \== "" then do
  renderer = .MusicRenderer~new(rate, 2, bank)
  do i = part to groups~size by jobs
    if groups[i] == .nil then iterate
    end = 1
    do note over groups[i]
      end = max(end, note~at + note~long)
    end
    sound = renderer~render(groups[i], 1, end, score~wet, 2, 0.006)
    .MusicWave~save(out"."i, rate, sound[1], sound[2])
    say name "part" i "of" groups~size
  end
  exit 0
end
say score~title"," score~by":" notes~items "notes," long~format(, 0) "s"
parse source . . me
runs = .array~new
do i = 1 to jobs
  runs~append(.Work~new~~go("rexx" me name out rate bank jobs i))
end
do run over runs
  if run~answer \= 0 then exit 1
end
recorder = .MusicRecorder~new
do i = 1 to groups~size
  if groups[i] == .nil then iterate
  recorder~add(i, out"."i)
  recorder~now = (i - 1) * 16
  recorder~play(i, 0.8)
end
say "highest sample" recorder~save(out, long + 1.5)~format(, 2)
do i = 1 to groups~size
  call SysFileDelete out"."i
end
exit 0
::class Work
::method go unguarded
  expose code done
  use strict arg command
  done = .false
  reply
  address system command
  code = rc; done = .true
::method answer unguarded
  expose code done
  do until done
    call SysSleep 0.3
  end
  return code
::requires "MusicClassics.cls"
::requires "MusicRenderer.cls"
::requires "GameMusic.cls"
