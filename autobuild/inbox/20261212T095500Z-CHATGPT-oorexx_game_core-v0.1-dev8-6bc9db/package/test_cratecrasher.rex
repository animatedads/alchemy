/*----------------------------------------------------------------------------*/
/* test_cratecrasher.rex -- a headless test for the Crate Crasher engine.    */
/*                                                                            */
/* Runs the pure-logic engine with no dialog, so it works under the local    */
/* ooRexx interpreter (rexx test_cratecrasher.rex).  Each check is a claim  */
/* about the game that the design depends on: the ball always moves          */
/* diagonally (it can never stall), the paddle bounces it with three zones,  */
/* steel crates take two hits, the bonus widens the paddle, losing the ball  */
/* costs a life, and clearing all 24 crates wins.  Prints PASS or FAIL for  */
/* each check and a final tally, and exits 1 if anything failed.             */
/*                                                                            */
/* The paddle is driven two ways.  Centred tracking keeps the paddle under  */
/* the ball's centre (the ball then stays on the right, where it starts).   */
/* Offset tracking puts the paddle 15 to one side of the ball, so the ball   */
/* lands on a paddle edge zone and flies that way; alternating the offset    */
/* every 400 steps sweeps the ball across the whole field, which is what    */
/* breaks the left-side crates and wins the game.                            */
/*                                                                            */
/* Usage: rexx test_cratecrasher.rex                                         */
/*----------------------------------------------------------------------------*/

signal on syntax name onSyntax

passed = 0
failed = 0

say "Crate Crasher -- headless engine test"
say "===================================="

/* 1. initial state */
g = .CrateCrasher~new
ok = g~state = "ready" & g~lives = 3 & g~cratesLeft = 24 & g~score = 0
call check "engine starts ready, 3 lives, 24 crates, score 0", ok

/* 2. paddle geometry */
ok = g~paddleW = 36 & g~paddleX = 102 & g~paddleY = 112
call check "initial paddle is 36 wide and centred (x=102, y=112)", ok

/* 3. ball starts on paddle */
ok = g~ballX = 118 & g~ballY = 108
call check "ball starts on the paddle (x=118, y=108)", ok

/* 4. paddle clamped left */
g = .CrateCrasher~new
do 30
  g~movePaddle(-1)
end
call check "paddle clamped at the left edge (x=0)", g~paddleX = 0

/* 5. paddle clamped right */
g = .CrateCrasher~new
do 30
  g~movePaddle(1)
end
call check "paddle clamped at the right edge (x=204)", g~paddleX = 204

/* 6. paddle drags ball while ready */
g = .CrateCrasher~new
g~movePaddle(1)
ok = g~ballX = 123 & g~ballY = 108
call check "moving the paddle while ready drags the ball with it", ok

/* 7. launch */
g = .CrateCrasher~new
g~launch
ok = g~state = "play" & g~ballVX = 1 & g~ballVY = -2 & g~speed = 2
call check "launch puts the ball in play, diagonally, at speed 2", ok

/* 8. ball always diagonal (same engine, right after launch) */
ok = g~ballVX \= 0 & g~ballVY \= 0
call check "ball always moves diagonally (vx and vy both non-zero)", ok

/* 9a. right and top walls: centred tracking keeps the ball on the right, */
/* where it reaches x=236 (right edge) and y=0 (top edge).                 */
g = .CrateCrasher~new
g~launch
maxX = -1
minY = 999
do 3000
  if g~state = "won" | g~state = "lost" then leave
  if g~state = "ready" then g~launch
  if g~ballX + 2 < g~paddleX + g~paddleW % 2 then g~movePaddle(-1)
  else if g~ballX + 2 > g~paddleX + g~paddleW % 2 then g~movePaddle(1)
  g~step
  if g~ballX > maxX then maxX = g~ballX
  if g~ballY < minY then minY = g~ballY
end
ok = maxX = 236 & minY = 0
call check "ball reaches the right and top walls (maxX=236, minY=0)", ok

/* 9b. left wall: offset the paddle 15 right of the ball, so the ball lands */
/* on the paddle's left zone and flies left at speed to x=0.               */
g = .CrateCrasher~new
g~launch
minX = 999
do 5000
  if g~state = "won" | g~state = "lost" then leave
  if g~state = "ready" then g~launch
  target = g~ballX + 2 + 15 - (g~paddleW % 2)
  if g~paddleX < target then g~movePaddle(1)
  else if g~paddleX > target then g~movePaddle(-1)
  g~step
  if g~ballX < minX then minX = g~ballX
  if minX = 0 then leave
end
call check "ball reaches the left wall (minX=0)", minX = 0

/* 10. brick mechanics and speed, read off the score delta of each step.   */
/* A step can break a brick and catch a bonus at once, so a delta of 60 is  */
/* a normal break (10) plus a catch (50), and 75 is a steel break (25)     */
/* plus a catch; 55 is a crack (5) plus a catch.  Alternating offset       */
/* sweeps the ball across the field so it breaks 16+ crates.               */
g = .CrateCrasher~new
g~launch
crackSeen = .false
normalSeen = .false
steelSeen = .false
speed3 = .false
speed4 = .false
offset = 15
do i = 1 to 20000
  if g~state = "won" | g~state = "lost" then leave
  if g~state = "ready" then g~launch
  if i // 400 = 0 then offset = 0 - offset
  target = g~ballX + 2 + offset - (g~paddleW % 2)
  if g~paddleX < target then g~movePaddle(1)
  else if g~paddleX > target then g~movePaddle(-1)
  prevScore = g~score
  prevBroken = g~brokenCount
  g~step
  delta = g~score - prevScore
  if g~brokenCount > prevBroken then do
    if delta = 10 | delta = 60 then normalSeen = .true
    if delta = 25 | delta = 75 then steelSeen = .true
  end
  else if delta = 5 | delta = 55 then crackSeen = .true
  if g~brokenCount >= 8 & g~speed = 3 then speed3 = .true
  if g~brokenCount >= 16 & g~speed = 4 then speed4 = .true
  if crackSeen & normalSeen & steelSeen & speed3 & speed4 then leave
end
call check "steel crate cracks first (+5) before breaking", crackSeen
call check "normal crate breaks in one hit (+10)", normalSeen
call check "steel crate breaks on second hit (+25)", steelSeen
call check "speed rises to 3 after 8 crates", speed3
call check "speed rises to 4 after 16 crates", speed4

/* 11. bonus catch: wait for the first bonus, then steer under it.  The    */
/* steel break alone scores 30 (5 crack + 25 break), the catch adds 50,    */
/* so a caught bonus means score >= 80 and paddle 36 -> 48.                */
g = .CrateCrasher~new
g~launch
do 5000
  if g~state = "won" | g~state = "lost" then leave
  if g~state = "ready" then g~launch
  if g~ballX + 2 < g~paddleX + g~paddleW % 2 then g~movePaddle(-1)
  else if g~ballX + 2 > g~paddleX + g~paddleW % 2 then g~movePaddle(1)
  g~step
  if g~bonusActive then leave
end
do 500
  if \ g~bonusActive then leave
  if g~state = "lost" then leave
  if g~state = "ready" then g~launch
  if g~bonusX + 3 < g~paddleX + g~paddleW % 2 then g~movePaddle(-1)
  else if g~bonusX + 3 > g~paddleX + g~paddleW % 2 then g~movePaddle(1)
  g~step
end
ok = g~paddleW = 48 & g~score >= 80
call check "bonus is caught: paddle widens 36 -> 48 and scores +50", ok

/* 12. lose a ball: park the paddle at the far right and let the ball come  */
/* down anywhere else.                                                       */
g = .CrateCrasher~new
g~launch
do 30
  g~movePaddle(1)
end
do 2000
  if g~state = "ready" | g~state = "lost" then leave
  g~step
end
ok = g~lives = 2 & g~state = "ready"
call check "losing the ball costs a life and resets to ready", ok

/* 13. three lost balls end the game */
g = .CrateCrasher~new
g~launch
do 30
  g~movePaddle(1)
end
do 8000
  if g~state = "lost" | g~state = "won" then leave
  if g~state = "ready" then g~launch
  g~step
end
ok = g~lives = 0 & g~state = "lost"
call check "three lost balls end the game (0 lives, state lost)", ok

/* 14. win the game: alternating offset sweeps the ball across the field   */
/* until all 24 crates are gone.                                            */
g = .CrateCrasher~new
g~launch
offset = 15
do i = 1 to 30000
  if g~state = "won" | g~state = "lost" then leave
  if g~state = "ready" then g~launch
  if i // 400 = 0 then offset = 0 - offset
  target = g~ballX + 2 + offset - (g~paddleW % 2)
  if g~paddleX < target then g~movePaddle(1)
  else if g~paddleX > target then g~movePaddle(-1)
  g~step
end
ok = g~state = "won" & g~cratesLeft = 0
call check "clearing all 24 crates wins the game", ok

/* 15. score label */
g = .CrateCrasher~new
call check "score label reads the live state", g~scoreText = "Score: 0  Lives: 3  Crates left: 24"

say ""
say "===================================="
say "passed:" passed "  failed:" failed
if failed > 0 then do
  say "RESULT: FAIL"
  exit 1
end
say "RESULT: PASS"
exit 0

check: procedure expose passed failed
  use strict arg name, result
  if result then do
    passed = passed + 1
    say "  PASS  " name
  end
  else do
    failed = failed + 1
    say "  FAIL  " name
  end
  return .true

onSyntax:
  say "SYNTAX ERROR at line" sigl":" condition("D")
  exit 2

::requires "CrateCrasher.cls"
