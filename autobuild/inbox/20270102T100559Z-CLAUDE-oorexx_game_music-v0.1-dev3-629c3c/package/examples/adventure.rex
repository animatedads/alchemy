/* adventure.rex PACK OUT.wav -- a game that is not there: a hundred seconds of state, and the music it gets.
   The same class a game uses, with a recorder where the loudspeaker would be.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                     */
parse arg pack out
if out == "" then do
  say "usage: rexx adventure.rex PACK OUT.wav"
  exit 2
end
story = .array~of( -                     -- from second: state, or an event
  "0 PLACE=FOREST SPEED=0.15 HEALTH=1 PROGRESS=0.3", -
  "12 PLACE=FOREST SPEED=0.65 HEALTH=1 PROGRESS=0.5", -
  "19 !PICKUP", -
  "25 PLACE=CAVE SPEED=0.2 HEALTH=0.9 PROGRESS=0.5", -
  "34 PLACE=CAVE SPEED=0.35 HEALTH=0.9 PROGRESS=0.5 DANGER=0.7", -
  "46.3 PLACE=CAVE SPEED=0.8 HEALTH=0.7 PROGRESS=0.6 DANGER=0.9 ENEMIES=3", -
  "62 !WIN", -
  "62 PLACE=CASTLE SPEED=0.7 HEALTH=0.6 PROGRESS=0.95", -
  "78 !LOSE", -
  "78 PLACE=CASTLE SPEED=0.05 HEALTH=0.1 PROGRESS=0.3")
recorder = .MusicRecorder~new
music = .GameMusic~new(pack, recorder)
music~volume = 0.6                       -- (nothing else is to be heard here)
now = 0; k = 1
do while now < 98
  do while k <= story~items
    parse value story[k] with from what
    if from > now then leave
    if what~left(1) == "!" then music~event(what~substr(2))
    else do
      state = .directory~new
      do word over what~subWords
        parse var word name "=" value
        state[name] = value
      end
      music~state = state
    end
    k = k + 1
  end
  recorder~now = now
  now = now + music~step(now)
end
do line over music~log
  if line~word(2) \== "play" then say line
end
say "highest sample" recorder~save(out, 100, .MusicDesk~new(44100, "STUDIO"))~format(, 2)
::requires "GameMusic.cls"
::requires "MusicRecorder.cls"
