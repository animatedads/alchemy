/* starfalltest.rex -- the gaming API's Starfall with music through the API's own socket, without a screen.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                     */
check = .Check~new("Starfall with music")
folder = .File~temporaryPath~absolutePath"/starfalltest"SysQueryProcess("PID")
call SysMkDir folder
call makeTestPack folder, 11025
game = .StarfallMusic~new(folder)
game~setup
music = game~music
check~that(music~isA(.GameMusic), "the game has its music")
game~tellMusic("start", game)
call SysSleep 0.3
check~that(music~playing, "it was started by the game's word")
do i = 1 to 90                           -- three seconds as they pass
  game~step(1 / 30)
  call SysSleep 1 / 30
end
began = music~cell
check~that(began \== "", "it plays:" began)
do 3                                     -- a rock on the ship's own line, three times
  game~drop(1, game~ship~x + 10)
  do 150 until game~over
    game~step(1 / 30)
  end
end
do 300 until game~over
  game~drop(1, game~ship~x + 10)
  do 30
    game~step(1 / 30)
  end
end
check~that(game~over, "the game came to its end")
call SysSleep 0.6
said = ""
do line over music~log
  said = said line~subWord(2, 2)";"
end
check~that(said~pos("sting LOSE") > 0, "its end was heard")
call SysSleep 4
check~is(music~cell, "SORROW", "and the music is sad after it")
check~is(game~sound~provider~name, "silent", "(no loudspeaker here: the sound was asked and was silent)")
asked = 0
do line over game~sound~provider~asked
  if line~pos("MUSIC:") > 0 then asked = asked + 1
end
check~that(asked > 3, "the sound was asked for music" asked "times")
game~tellMusic("stop")
check~is(music~trouble, "", "nothing went wrong")
check~that(\music~playing, "and it has stopped")
call dropFolder folder
exit check~end
::requires "check.cls"
::requires "testpack.cls"
::requires "StarfallMusic.cls"
