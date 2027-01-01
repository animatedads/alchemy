/* musictest.rex -- the connection for music that follows a game, with a player that only remembers.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
c = .Checks~new("MUSICTEST")
g = .Starfall~new; g~setup
g~step(1 / 30)
c~is("without a player the state is not asked for", g~mood~items, 0)
m = .Memory~new; g~musicTo(m); g~tellMusic("start", g)
c~is("it is told the start", m~told[1], "start")
g~step(1 / 30)
c~is("the scene", g~mood~scene, "PLAY")
c~is("health at the start", g~mood~health, 1)
c~is("no rock, no danger", g~mood~danger, 0)
rock = g~drop(.true, 166); rock~moveTo(166, 200); rock~tag = .array~of("ROCK", 0.01)
call run g, 8
far = g~mood~danger
rock~moveTo(166, 480); call run g, 8
c~true("a rock that comes near is danger:" far~format(, 2) "then" g~mood~danger~format(, 2), g~mood~danger > far + 0.3)
rock~moveTo(166, 535); call run g, 8
c~is("a hit is told at once", m~told~lastItem, "event HIT 2")
c~true("and the health falls", abs(g~mood~health - 2 / 3) < 0.001)
do i = 1 to 2
  rock = g~drop(.true, 166); rock~moveTo(166, 535); call run g, 8
end
c~is("the end is told", m~told~lastItem~word(2), "OVER")
c~is("and is the scene", g~mood~scene, "OVER")
do game over .array~of(.Doubles~new, .Hopper~new, .Marble~new)
  game~setup; game~musicTo(.Memory~new); call run game, 30
  bad = ""
  do key over game~mood~allIndexes
    if "SCENE PLACE ENEMIES"~wordPos(key) > 0 then iterate
    if \game~mood[key]~datatype("N") then bad = bad key
    else if game~mood[key] < 0 | game~mood[key] > 1 then bad = bad key"="game~mood[key]
  end
  c~is(game~class~id "says" game~mood~allIndexes~sort~makeString("L", " "), bad, "")
end
g~musicTo(.Broken~new); g~tellMusic("event", "HIT", 1)
c~is("music that breaks is put away", g~music, .nil)
call run g, 10
/* the sounds */
s = .GameSound~new; t = .GameTone~sweep(440, 440, 30)
s~add("a", t, "MUSIC"); s~add("b", t, "MUSIC"); s~add("fx", t)
s~playTogether(.array~of("a", "b"), .array~of(0.4, 3), .array~of(-1))
c~is("together", s~provider~asked~makeArray~makeString("L", ","), "play A 0.4 -1,play B 1 0")
s~musicMute = .true; s~playTogether(.array~of("a", "fx")); s~play("b"); s~loop("a")
c~is("the music muted, the effects not", s~provider~asked~items, 3)
file = s~fileOf("a"); s~remove("a")
c~is("removed with its file", SysFileExists(file), .false)
c~true("to stop it again is no fault", \refused(s, "stop", .array~of("a")))
c~true("to stop one that never was is", refused(s, "stop", .array~of("q")))
c~true("and unknown from then on", refused(s, "play", .array~of("a")))
c~true("a kind that is none is refused", refused(s, "add", .array~of("z", t, "NOISE")))
s~close
exit c~end
run: procedure
  use strict arg game, steps
  do steps
    game~step(1 / 30)
  end
  return
refused: procedure
  use strict arg object, message, arguments
  signal on syntax name yes
  object~sendWith(message, arguments)
  return .false
yes:
  return .true
::requires "check.cls"
::requires "Starfall.cls"
::requires "Doubles.cls"
::requires "Hopper.cls"
::requires "Marble.cls"
::class Memory
::attribute told
::method init
  self~told = .array~new
::method start
  use strict arg game
  self~told~append("start")
::method event unguarded
  use strict arg word, value
  self~told~append("event" word value)
::class Broken
::method event unguarded
  raise syntax 98.900 array("a string broke")
