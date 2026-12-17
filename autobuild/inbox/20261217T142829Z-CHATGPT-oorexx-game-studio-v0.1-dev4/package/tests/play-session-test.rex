s=.CratePlaySession~new
checks=0
call check s~commands~items=27
x=s~game~paddleX
s~advance(-1)
call check s~game~paddleX=x-5
s~advance(0,.true)
call check s~game~state=='play'
y=s~game~ballY
s~togglePause
s~advance(1)
call check s~game~ballY=y
s~togglePause
s~advance
call check s~game~ballY\=y
s~restart
call check s~game~state=='ready' & s~game~score=0 & s~game~lives=3
say checks 'play session checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then exit 1
  checks+=1
  return
::requires 'CratePlaySession.cls'
