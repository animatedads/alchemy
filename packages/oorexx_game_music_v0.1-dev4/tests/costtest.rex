/* costtest.rex PACK -- what the music costs a game while it is played: the time of its steps.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                            */
parse arg pack
music = .GameMusic~new(pack, .MusicRecorder~new)
music~state = .directory~of(("SPEED", 0.5), ("DANGER", 0.2))
now = 0; steps = 0; worst = 0; all = 0
do while now < 120
  call time "R"
  wait = music~step(now)
  t = time("E")
  steps = steps + 1; all = all + t; worst = max(worst, t)
  now = now + wait
end
say steps "steps for 120 s of music:" (all * 1000)~format(, 1) "ms in all," (all / 1.2)~format(, 3) "% of the time; the longest" (worst * 1000)~format(, 2) "ms"
::requires "GameMusic.cls"
::requires "MusicRecorder.cls"
