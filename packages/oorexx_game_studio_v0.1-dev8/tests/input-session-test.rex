s=.CratePlaySession~new
checks=0
x=s~game~paddleX
call check s~handleKey(37)
call check s~handleKey(65)
call check s~game~paddleX=x-10
call check s~handleKey(80) & s~paused
call check s~handleKey(39) & s~game~paddleX=x-10
call check s~handleKey(32) & s~game~state=='ready'
call check s~handleKey(80) & \s~paused
call check s~handleKey(87) & s~game~state=='play'
call check \s~handleKey(999)
call check s~handleKey(82) & s~game~state=='ready'
call check s~game~paddleX=x
call check s~handleKey(39) & s~game~paddleX=x+5
sel=.CratePickSelection~new
sel~clear
call check sel~text==''
say checks 'input session checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do
    say 'FAIL input check' checks+1
    exit 1
  end
  checks+=1
  return
::requires 'CratePlaySession.cls'
::requires 'CratePickSelection.cls'
