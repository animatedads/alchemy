/* musictest.rex -- the class that follows a game, on a pack of short empty sounds and a clock of our own;
   then on its own thread; then the renderer and the recorder on real notes.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                     */
check = .Check~new("music that follows")
folder = .File~temporaryPath~absolutePath"/musictest"SysQueryProcess("PID")
call SysMkDir folder
rate = 11025
call makeTestPack folder, rate

/* 1. which mood, and when */
recorder = .MusicRecorder~new
music = .GameMusic~new(folder, recorder)
now = 0
now = play(music, recorder, now, 10, "SPEED=0.15")
check~is(music~cell, "CALM", "a quiet walk is calm")
now = play(music, recorder, now, 14, "SPEED=0.7 PROGRESS=0.5")
check~is(music~cell, "JOURNEY", "going on fast is a journey")
before = now; n = recorder~takes~items
now = play(music, recorder, now, 1, "SPEED=0.8 DANGER=0.9 ENEMIES=3")
check~is(music~cell, "BATTLE", "danger is heard within the second")
hit = .false; cut = 0
do i = n + 1 to recorder~takes~items
  if recorder~takes[i][2]~pos("STING_HIT") > 0 then hit = .true
end
do take over recorder~takes
  if take[5] >= before & take[5] < before + 1 then cut = cut + 1
end
check~that(hit, "the alarm was played")
check~that(cut > 0, "what sounded before was cut")
now = play(music, recorder, now, 14, "SPEED=0.8 DANGER=0.9 ENEMIES=3")
check~is(music~cell, "BATTLE", "and it stays while the fight does")
music~event("WIN")
now = play(music, recorder, now, 7, "SPEED=0.6 PROGRESS=0.9")
check~is(music~cell, "TRIUMPH", "a win is a triumph")
now = play(music, recorder, now, 60, "SPEED=0.05 HEALTH=0.1 PROGRESS=0.2")
check~is(music~cell, "SORROW", "hurt and alone is sorrow")

/* 2. on the beat: in one mood each part begins when the one before has ended */
recorder = .MusicRecorder~new
music = .GameMusic~new(folder, recorder)
now = play(music, recorder, 0, 60, "MOOD=CALM")
seconds = .MusicPack~new(folder)~seconds("CALM")
worst = 0; last = -1; parts = 0
do take over recorder~takes
  if take[2]~pos("_BASS_") == 0 then iterate
  parts = parts + 1
  if last >= 0 then worst = max(worst, abs(take[1] - last - seconds))
  last = take[1]
end
check~that(parts >= 9, "a part every two bars:" parts)
check~that(worst < 0.03, "none early or late by more than" worst~format(, 3) "s")
tunes = .set~new
do take over recorder~takes
  if take[2]~pos("_TUNE_") > 0 then tunes~put(take[2])
end
check~is(tunes~items, 8, "both tunes were sung, all their parts")

/* 3. on the border of two moods it does not swing */
changes = 0; was = ""
music = .GameMusic~new(folder, .MusicRecorder~new)
now = 0
do i = 1 to 40
  speed = 0.43 + 0.02 * (i // 2)
  now = play(music, .MusicRecorder~new, now, 2, "SPEED="speed "PROGRESS=0.3")
  if was \== "" then if music~cell \== was then changes = changes + 1
  was = music~cell
end
check~that(changes <= 1, "on the border of two moods it changes" changes "times")

/* 4. nonsense is refused or said, and a game goes on */
recorder = .MusicRecorder~new
music = .GameMusic~new(folder, recorder)
music~event("KAZOO", 3)
music~event("CATCH", 1)
now = play(music, recorder, 0, 2, "SCENE=PLAY TENSION=0.9 ENERGY=0.9")
check~is(music~cell, "BATTLE", "tension and energy are danger and speed")
picks = 0
do take over recorder~takes
  if take[2]~pos("PICKUP") > 0 then picks = picks + 1
end
check~is(picks, 1, "a catch is a pickup, and a word that means nothing is let go")
e = .directory~new
e["DANGER"] = .nil; e["PLACE"] = .nil; e["SPEED"] = 0.15
check~is(music~engine~targetOf(e)~nearest, "CALM", "an entry that is .nil is not given")
/* near misses, one a second for a minute: no siren */
recorder = .MusicRecorder~new
music = .GameMusic~new(folder, recorder)
now = 0
do 60
  now = play(music, recorder, now, 0.7, "DANGER=0.1 ENEMIES=3 SPEED=0.5")
  now = play(music, recorder, now, 0.3, "DANGER=1 ENEMIES=3 SPEED=0.5")
end
alarms = 0
do line over music~log
  if line~word(2) == "alarm" then alarms = alarms + 1
end
check~that(alarms <= 5, "near misses raise few alarms:" alarms)
check~fails(.MusicPack, "NEW", .array~of(folder"/nowhere"), "a pack that is not there is refused")
music = .GameMusic~new(folder, .BrokenSound~new)
say "  (the next line says that the music has ended: that is the test)"
music~start
call SysSleep 0.5
check~that(\music~playing, "a sound that fails ends the music and not the game")
check~that(music~trouble \== "", "and the reason is kept:" music~trouble)

/* 5. on its thread, and with a source that is asked */
recorder = .MusicRecorder~new
music = .GameMusic~new(folder, recorder)
music~start(.TestGame~new)
call SysSleep 1.5
check~that(music~playing, "the thread runs")
check~is(music~cell, "BATTLE", "the game was asked for its state")
check~that(recorder~takes~items > 0, "and music was given")
music~stop
call SysSleep 0.5
n = recorder~takes~items
call SysSleep 1
check~is(recorder~takes~items, n, "after stop nothing more is played")

music~resumed; music~paused; music~resumed
call SysSleep 0.5
check~that(recorder~takes~items > n & recorder~takes~items < n + 12, "after a pause it plays again, and once only:" recorder~takes~items - n)
music~stop

/* 6. real notes: in tune through the renderer, level kept, the recorder's mix right */
renderer = .MusicRenderer~new(rate, 2)
notes = .array~of(.MusicNote~new(0, "VIBRAPHONE", 69, 1, 0.7), .MusicNote~new(1, "VIBRAPHONE", 69, 1, 0.7))
sound = renderer~render(notes, 0.5, 1)
heard = .MusicInstrument~new(rate)~measure(sound[1], 3000, 440, 0.07)
check~that(abs(heard - 440) < 4, "A is" heard~format(, 1) "Hz after the room")
check~is(sound[1]~items, (2.5 * rate) % 1, "a second of music and its tail")
loud = .array~of(.MusicKernel~current~tapeOf(.array~of(0, 0.5, 0.9, 3, -5, -0.5)), .nil)
.MusicRenderer~scaled(loud, 1)
check~that(loud[1][2] == 0.5 & loud[1][4] < 1 & loud[1][5] > -1 & loud[1][3] < loud[1][4], "loud parts bend and are not cut")
file = folder"/there.wav"
.MusicWave~save(file, rate, sound[1], sound[2])
back = .MusicWave~load(file)
check~that(back~channels == 2 & back~rate == rate & abs(back~right[5000] - sound[2][5000]) < 0.0001, "a WAV file comes back as it went")
recorder = .MusicRecorder~new
recorder~add("A", file)
recorder~now = 0.5
recorder~play("A", 0.5, 1)
top = recorder~save(folder"/mix.wav", 2)
mix = .MusicWave~load(folder"/mix.wav")
at = (0.5 * rate) % 1 + 5000
check~that(abs(mix~right[at] - back~right[5000] * 0.5) < 0.001, "the recorder plays at its time and level")
check~is(mix~left[at], 0, "and on its side")

call dropFolder folder
exit check~end

::routine play                           -- SECONDS of a game in one state; answers the time it is then
  use strict arg music, recorder, now, seconds, text
  state = .directory~new
  do word over text~subWords
    parse var word name "=" value
    state[name] = value
  end
  music~state = state
  end = now + seconds
  do while now < end
    recorder~now = now
    now = now + music~step(now)
  end
  return now
::class BrokenSound
::method add
  use arg name
::method stop
  use strict arg name
::method play
  raise syntax 98.900 array("the loudspeaker is on fire")
::class TestGame
::method mood unguarded
  return .directory~of(("DANGER", 0.9), ("ENEMIES", 4), ("SPEED", 0.9))
::requires "check.cls"
::requires "testpack.cls"
::requires "GameMusic.cls"
::requires "MusicRenderer.cls"
::requires "MusicRecorder.cls"
