/* gamestest.rex -- the four examples played by the test, without a screen.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
c = .Checks~new("GAMESTEST")
/* Starfall */
g = .Starfall~new; g~setup
g~touch~~post("DOWN", 0, 100, 500)~~post("MOVE", 0, 130, 500); g~step(1 / 30)
c~is("the ship goes as far as the finger", g~ship~x, 185)
g~touch~post("MOVE", 0, 900, 500); g~step(1 / 30); c~is("and no further than the edge", g~ship~x, 310)
g~begin
star = g~drop(.false, 320); star~moveTo(320, 530); g~step(1 / 30)
c~is("a star caught", g~points g~lives, "1 3")
do 3
  rock = g~drop(.true, 320); rock~moveTo(320, 530); g~step(1 / 30)
end
c~is("three rocks", g~lives g~over, "0 1")
heard = g~sound~provider~asked~makeArray~makeString("L", ",")
c~true("heard:" heard, heard~countStr("play CRASH") == 3 & heard~pos("play CATCH") > 0 & heard~pos("play OVER") > 0 & heard~pos("buzz 60") > 0)
g~touch~~post("UP", 0, 1, 1)~~post("DOWN", 0, 1, 1); g~step(1 / 30)
c~is("a tap starts again", g~points g~lives g~over, "0 3 0")
do 1500
  g~step(1 / 30)
end
c~true("50 seconds untouched: no sprite is left behind (" || g~stage~items || ")", g~stage~items < 50)
/* Doubles: the rule that goes wrong most: a tile joins once a push */
b = .DoublesBoard~new
call row b, "2 2 2 2"; b~push("LEFT"); c~is("2 2 2 2 left", line(b), "4 4 0 0"); c~is("points", b~points, 8)
call row b, "4 2 2 0"; b~push("LEFT"); c~is("4 2 2 left", line(b), "4 4 0 0")
call row b, "2 2 4 0"; b~push("RIGHT"); c~is("2 2 4 right", line(b), "0 0 4 4")
call row b, "2 0 0 2"; b~push("LEFT"); c~is("across a gap", line(b), "4 0 0 0")
call row b, "0 0 0 2"; c~is("nothing to push", b~push("RIGHT")~items, 0)
call row b, "2 4 2 0"; b~push("RIGHT"); c~is("none alike", line(b), "0 2 4 2")
b = .DoublesBoard~new; b~put(1, 2); b~put(13, 2); b~push("DOWN"); c~is("down the column", b~at(13) b~at(1), "4 0")
g = .Doubles~new; g~setup
bad = 0
do i = 1 to 400
  if g~over then leave
  g~touch~key(word("LEFT DOWN RIGHT UP", random(1, 4)))
  do 5
    g~step(1 / 30)
  end
  tiles = 16 - g~board~empties~items
  if g~stage~items \== 19 + tiles * 2 then bad = bad + 1
end
c~is("what is shown is what the board holds, over" i "pushes", bad, 0)
/* Hopper: run and jump with one thumb, from the start to the flag */
g = .Hopper~new; g~setup
do 30
  g~step(1 / 30)
end
c~true("he stands on the ground", g~hero~y = 232)
g~touch~~post("DOWN", 0, 100, 200)~~post("MOVE", 0, 136, 200)
up = .false; lastX = -1; top = 999
do i = 1 to 1800 until g~won
  x = g~hero~x
  near = (x > 385 & x < 420) | (x > 845 & x < 880) | x = lastX
  if near then do
    if \up then g~touch~post("MOVE", 0, 136, 160)
    up = .true
  end
  else if up then do
    g~touch~post("MOVE", 0, 136, 200)
    up = .false
  end
  lastX = x
  g~step(1 / 30)
  top = min(top, g~hero~y)
end
c~true("the flag is reached (" || i || " steps, falls " || g~falls || ")", g~won)
c~true("he jumped", top < 190)
c~is("the camera is with him", g~stage~cameraX, 1140)
g = .Hopper~new; g~setup; g~hero~x = 252; g~hero~y = 232
do 10
  g~step(1 / 30)
end
g~touch~key("UP")
do 30
  g~step(1 / 30)
end
c~is("a gold block hit from below", g~coins, 1)
/* Marble */
m = .MarbleRules~new
do 2000 while \m~done
  m~step(0, -1, 1 / 30)
  if m~z < -9.4 then leave
end
c~true("rings on the way taken (" || m~taken || ")", m~taken >= 1)
m = .MarbleRules~new; out = 0
do i = 1 to 6000
  m~step(random(-1, 1), random(-1, 1), 1 / 30)
  if abs(m~x) > 9.5 | abs(m~z) > 9.5 then out = out + 1
  do post over m~posts
    if (m~x - post[1]) ** 2 + (m~z - post[2]) ** 2 < 0.98 then out = out + 1
  end
end
c~is("never through a wall or a post", out, 0)
g = .Marble~new; g~setup
g~touch~~post("DOWN", 0, 200, 300)~~post("MOVE", 0, 200, 240)
do 30
  g~step(1 / 30)
end
c~true("the stick rolls it away", g~rules~z < 7)
c~true("the line:" g~status, g~status~startsWith("Rings"))
exit c~end

row: procedure
  use strict arg b, text
  do counter n w over text~makeArray(" ")
    b~put(n, w)
  end
  return
line: procedure
  use strict arg b
  return b~at(1) b~at(2) b~at(3) b~at(4)
::requires "check.cls"
::requires "Starfall.cls"
::requires "Doubles.cls"
::requires "Hopper.cls"
::requires "Marble.cls"
