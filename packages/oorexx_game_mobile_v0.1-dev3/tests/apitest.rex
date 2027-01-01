/* apitest.rex -- the stage, the fingers, the loop, the 3D world: no dialog, no screen.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
c = .Checks~new("APITEST")
/* stage: only what changed goes out */
s = .GameStage~new(100, 200, "#112233")
b = s~box(1, 2, 10, 20, "#FF0000", 3)
t = s~text(5, 5, "Hi there", 12)
f = s~takeFrame
c~is("first frame", f~items, 5)
c~is("stage line", f[1], "Z 100 200 #112233")
c~true("box line", f~hasItem("S 1 3 R #ff0000"))
c~true("box comes at once", f~hasItem("J 1 1.00 2.00 10 20 0"))
c~true("text line", f~hasItem("S 2 0 T 12 LEFT #ffffff Hi there"))
c~is("nothing new", s~takeFrame~items, 0)
b~moveTo(4, 5); b~moveTo(6, 7)
f = s~takeFrame
c~is("two moves are one line", f~items, 1)
c~is("a move", f[1], "P 1 6.00 7.00 10 20 0")
b~jumpTo(50, 50); c~is("a jump", s~takeFrame[1], "J 1 50.00 50.00 10 20 0")
b~moveTo(50, 50); c~is("no move, no line", s~takeFrame~items, 0)
b~visible = .false; c~is("hidden", s~takeFrame[1], "V 1 0")
b~colour = "#00ff00"; c~is("colour", s~takeFrame[1], "S 1 3 R #00ff00")
t~text = "Hi there"; c~is("same text", s~takeFrame~items, 0)
c~is("order by depth", s~inOrder[1]~id s~inOrder[2]~id, "2 1")
b~z = -1; c~is("order again", s~inOrder[1]~id, 1)
s~takeFrame
s~camera(10, 0); c~is("camera", s~takeFrame[1], "C 10.00 0.00 1")
n = s~oval(0, 0, 5, 5, "#ffffff"); n~remove; c~is("one never seen", s~takeFrame~items, 0)
b~remove; c~is("taken off", s~takeFrame[1], "D 1")
s~forgetSent; c~is("all of it again", s~takeFrame~items, 4)
c~true("bad colour refused", refused(s, "box", .array~of(0, 0, 1, 1, "red")))
c~true("bad colour refused 2", refused(s, "box", .array~of(0, 0, 1, 1, "#12 456")))
p = s~picture("hero", 0, 0, 16, 16, 1, 0, 0, 16, 16)
s~takeFrame; p~frame(16, 0, 16, 16); c~is("next cell", s~takeFrame[1], "S" p~id "1 I hero 16 0 16 16")
s~addPicture("self", "tests/apitest.rex"); c~true("a picture's file", s~pictures["self"]~endsWith("apitest.rex"))
c~true("no such picture", refused(s, "addPicture", .array~of("x", "no/such.png")))
/* rectangles that meet and that only touch */
x = s~box(0, 0, 10, 10, "#ffffff"); y = s~box(10, 0, 10, 10, "#ffffff")
c~is("side by side", x~meets(y), .false)
y~moveTo(9, 9); c~is("one corner", x~meets(y), .true)
/* fit */
fit = .GameFit~new(100, 200, 300, 400)
c~is("fit", fit~scale fit~left fit~top, "2 50 0")
c~is("back to the stage", fit~toStage(150, 100)~makeString("L", " "), "50 50")
/* fingers: two at once, each with its own listener */
touch = .GameTouch~new
stick = touch~listen(.GameStick~new(0, 0, 100, 200, 40))
fire = touch~listen(.GameButton~new(200, 0, 100, 200))
touch~~post("DOWN", 0, 50, 100)~~post("DOWN", 1, 250, 50)~~post("MOVE", 0, 90, 100)~~post("MOVE", 1, 40, 50)
touch~takeAll
c~is("stick full right", stick~x, 1)
c~is("button held though its finger slid away", fire~held, .true)
c~is("one press", fire~takePress fire~takePress, "1 0")
touch~post("MOVE", 0, 290, 100); touch~takeAll
c~is("stick stays full", stick~x, 1)
touch~post("MOVE", 0, 240, 100); touch~takeAll
c~true("turning back is felt at once", stick~x < 0)
touch~post("MOVE", 0, 240, 60); touch~takeAll
c~is("flick", stick~takeFlick stick~takeFlick, "1 0")
touch~~post("UP", 0, 240, 60)~~post("UP", 1, 40, 50); touch~takeAll
c~is("both let go", stick~x stick~held fire~held, "0 0 0")
touch~post("DOWN", 0, 10, 10); touch~takeAll; touch~clear
c~is("the app left: the finger is up", stick~held, .false)
touch~key("left"); c~is("a key", touch~takeAll[1], "LEFT")
w = .GameSwipe~new(0, 0, 300, 300)
touch = .GameTouch~new; touch~listen(w)
do line over .array~of("DOWN 50 50", "MOVE 90 55", "MOVE 140 55", "UP 140 55", "DOWN 50 50", "UP 52 51", "DOWN 50 50", "MOVE 50 10", "UP 50 10", "DOWN 50 50", "CANCEL 0 0")
  parse var line what px py
  touch~post(what, 0, px, py)
end
touch~takeAll
got = ""
n = w~take
do while n \== .nil
  got = got n[1]
  n = w~take
end
c~is("swipes", got~strip, "RIGHT TAP UP")
/* the loop, on a clock of the test's own: what a slow frame owes is made up, to a limit */
k = .FakeTime~new; g = .Counting~new(k)
l = .GameLoop~new(g, 20, 4, k); g~loop = l
l~start
do 200 while l~running
  call SysSleep 0.01
end
c~is("ticks when one frame took 120 ms and one 900 ms", g~log~strip, "1 1 2 1 4 1")
c~is("steps let go", l~dropped, 14)
c~true("stopped", l~stop)
/* the loop in real time */
r = .Plain~new; l = .GameLoop~new(r, 50); l~start
call SysSleep 1
l~stop
c~true("about 50 ticks in a second:" l~ticks, l~ticks >= 46 & l~ticks <= 54)
/* 3D: only what moved goes to ood3d's scene */
scene = .OodScene3D~new; world = .GameWorld3D~new(scene)
m = world~lit(1, 0, 0)
one = world~add(world~ball(0.5), m, 1, 2, 3); two = world~add(world~ball(0.5), m)
c~is("one mesh for two balls", one~node two~node, "3 4")
world~sync; scene~takeBatch
c~is("still", world~sync scene~takeBatch, "0 ")
one~moveTo(2, 2, 3); one~roll(1, 0, 0.5); world~sync
c~is("moved", scene~takeBatch~makeArray("0a"x)[1], "trs 3 2.000 2.000 3.000 0.0 0.0 -114.6 1 1 1")
c~true("found by its node", world~thingAt(4) == two)
two~remove; c~is("removed", scene~takeBatch, "del node 4")
exit c~end

refused: procedure
  use strict arg object, message, arguments
  signal on syntax name yes
  object~sendWith(message, arguments)
  return .false
yes:
  return .true

::requires "check.cls"
::requires "Game.cls"
::requires "Game3D.cls"
::class FakeTime
::attribute now unguarded
::method init
  expose now
  now = 0
::method sleep unguarded
  expose now
  use strict arg n
  if n > 0 then now = now + n
::class Counting
::attribute log
::attribute loop
::method init
  expose clock log frame count
  use strict arg clock
  log = ""; frame = 0; count = 0
::method tick
  expose count
  use strict arg seconds
  count = count + 1
::method draw
  expose clock log frame count loop
  use strict arg ms
  frame = frame + 1
  log = log count
  count = 0
  if frame == 2 then clock~now = clock~now + 120000
  if frame == 4 then clock~now = clock~now + 900000
  if frame == 6 then loop~quit
::class Plain
::method tick
  use strict arg seconds
::method draw
  use strict arg ms
