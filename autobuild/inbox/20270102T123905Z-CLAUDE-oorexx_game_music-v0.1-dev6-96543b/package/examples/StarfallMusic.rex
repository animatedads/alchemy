/* StarfallMusic.rex PACK [OUT.wav] -- Starfall with music: in its window; or, with OUT.wav, played by a
   simple hand for ninety seconds without a screen, and the music written down.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                  */
parse arg pack out
if pack == "" then do
  say "usage: rexx StarfallMusic.rex PACK [OUT.wav]"
  exit 2
end
if out == "" then do
  package = .context~package~loadPackage("GameDialog.cls")
  package~findClass("GameWindow")~new(.StarfallMusic~new(pack), "Starfall, with music")~play
  exit 0
end
call random 1, 2, 13                     -- the same game each time
recorder = .MusicRecorder~new
game = .Starfall~new
game~setup
music = .GameMusic~new(pack, recorder)
music~volume = 0.6
game~audience = .Relay~new(music)
lives = 3; due = 0
do i = 1 to 90 * 30
  recorder~now = i / 30
  ship = game~ship
  best = .nil
  do thing over game~falling             -- it goes for the lowest star, and sees a rock too late
    if thing~tag[1] == "STAR" then if thing~y < 540 then if best == .nil then best = thing
    else if thing~y > best~y then best = thing
  end
  if best \== .nil then game~steer(max(-9, min(9, best~centreX - ship~centreX)))
  game~step(1 / 30)
  music~state = game~musicState
  if i / 30 >= due then due = i / 30 + music~step(i / 30)
  if game~lives \= lives then do
    lives = game~lives
    say (i / 30)~format(, 1) "s: lives" lives "stars" game~points
  end
end
do line over music~log
  if line~word(2) \== "play" then say line
end
say "highest sample" recorder~save(out, 92)~format(, 2)
::class Relay                            -- what the game announces, to music that has no thread here
::method init
  expose music
  use strict arg music
::method announced
  expose music
  use strict arg word, value
  music~event(word, value)
::requires "StarfallMusic.cls"
::requires "MusicRecorder.cls"
