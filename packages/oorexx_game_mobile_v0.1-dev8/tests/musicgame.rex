/* musicgame.rex PACK SECONDS LOG [QUIET] -- Starfall with lane game-music's GameMusic, in a window, played by a simple hand.  For tests/hearpack.sh.
   QUIET: no effects, and no stings for a star or a hit, so that the music can be measured.
   Architecture: Tom Dyer.  The hand: lane game-music's StarfallMusic.rex.  Coding: Claude (Opus 5.6).  CPL 1.0. */
parse arg pack seconds log quiet
g = .Played~new(pack, quiet == "QUIET")
w = .GameWindow~new(g, "Starfall")
.Closer~new~after(seconds, w)
w~play
music = g~player
out = .Stream~new(log)
out~open("write replace")
do line over music~log
  out~lineout(line)
end
out~close
say "provider:" g~heard "ticks" g~ticks "longest between two" (g~longest * 1000)~format(, 0) "ms, over 100 ms:" g~late "stars" g~most "games" g~games "trouble:" music~trouble
exit 0
::requires "GameDialog.cls"
::requires "Starfall.cls"
::requires "GameMusic.cls"
::class Played subclass Starfall
::attribute player get
::attribute heard
::attribute ticks
::attribute longest
::attribute late
::attribute games
::attribute most
::method init
  expose player quiet
  use strict arg pack, quiet
  self~init:super
  player = .GameMusic~new(pack)
  self~heard = "none"; self~ticks = 0; self~longest = 0; self~late = 0; self~games = 1; self~most = 0
::method setup
  expose player quiet
  self~setup:super
  if quiet then do
    do name over .array~of("CATCH", "CRASH", "OVER")
      self~sound~add(name, .GameTone~sweep(440, 440, 20, 0))
    end
    player~words["PICKUP"] = "NOTHING"; player~words["HIT"] = "NOTHING"
  end
  self~musicTo(player)
::method tick
  expose last ended
  use strict arg seconds
  now = time("F") / 1000000
  if var("LAST") then do
    gap = now - last
    if self~ticks > 30 then self~longest = max(self~longest, gap)
    if gap > 0.1 then self~late = self~late + 1
  end
  last = now
  self~ticks = self~ticks + 1
  self~heard = self~sound~provider~name
  self~most = max(self~most, self~points)
  ship = self~ship; best = .nil
  do thing over self~falling
    if thing~tag[1] == "STAR" then if thing~y < 540 then if best == .nil then best = thing
    else if thing~y > best~y then best = thing
  end
  if best \== .nil then self~steer(max(-9, min(9, best~centreX - ship~centreX)))
  if self~lives <= 0 then do             -- six seconds for the end's music, then another game
    if \var("ENDED") then ended = now
    if now - ended > 6 then do
      drop ended
      self~games = self~games + 1
      self~begin
    end
  end
  self~tick:super(seconds)
::class Closer
::method after
  use strict arg seconds, window
  reply
  call SysSleep seconds
  window~cancel
::options digits 20
