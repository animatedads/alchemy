/* makepack.rex FOLDER KEY SEED [RATE] [CHANNELS] [JOBS] [STYLE] -- a game's music, made once.
   With the native kernel (MusicKernel.cls) it is the work of a minute and one job is enough.  Without it JOBS processes
   share the moods, and the finished notes stay in FOLDER/../notebank: delete it when done.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                */
parse arg folder key seed rate channels jobs style part
if seed == "" then do
  say "usage: rexx makepack.rex FOLDER KEY SEED [RATE 44100] [CHANNELS 2] [JOBS 1] [STYLE GAME]"
  exit 2
end
if rate == "" then rate = 44100
if channels == "" then channels = 2
if jobs == "" then jobs = 1
if style == "" then style = "GAME"
renderer = .MusicRenderer~new(rate, channels, .File~new(folder)~absoluteFile~parent"/notebank")
composer = .MusicComposer~new(key, seed, style)
work = .MusicMood~names "STINGS"
if part \== "" then do                   -- one of several: every JOBS-th piece of the work
  do i = part to work~words by jobs
    if work~word(i) == "STINGS" then renderer~makePack(folder, composer, "", .true)
    else renderer~makePack(folder, composer, work~word(i), .false)
  end
  exit 0
end
call time "R"
if jobs == 1 then renderer~makePack(folder, composer)
else do
  parse source . . me
  runs = .array~new
  do i = 1 to jobs
    runs~append(.MakePackJob~new~~work("rexx" me folder key seed rate channels jobs style i))
  end
  do run over runs
    if run~answer \= 0 then do
      say "A part of the work failed."
      exit 1
    end
  end
  renderer~index(folder, composer)
end
say "The pack" folder "is ready after" time("E")~format(, 0) "s."
::class MakePackJob
::method work unguarded
  expose rc2 done
  use strict arg command
  done = .false
  reply
  address system command
  rc2 = rc
  done = .true
::method answer
  expose rc2 done
  guard off
  do until done
    call SysSleep 0.5
  end
  return rc2
::requires "MusicRenderer.cls"
