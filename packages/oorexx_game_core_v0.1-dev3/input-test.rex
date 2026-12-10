checks=0
input=.PlatformInput~new
call check input~direction=0,'initial neutral'
input~press('RIGHT')
call check input~direction=1,'right held'
input~press('LEFT')
call check input~direction=0,'opposing directions cancel'
input~release('RIGHT')
call check input~direction=-1,'left remains held'
input~press('JUMP'); input~press('JUMP')
call check input~takeJump,'jump edge available'
call check \input~takeJump,'jump edge consumed'
input~press('JUMP')
call check \input~takeJump,'repeat does not retrigger'
input~release('JUMP'); input~press('JUMP')
call check input~takeJump,'release permits new jump'
input~clear
call check input~direction=0 & \input~takeJump,'focus loss clears input'
map=.PlatformMap~new
map~add(.PlatformTile~new(.GameBounds~new(.GamePosition~new(0,100),1000,20),'ground'))
p=.GamePosition~new(0,84)
a=.GameActor~new('player',p)
b=.GameBounds~new(p,16,16)
v=.GameVelocity~new
body=.PlatformBody~new(a,b,v,map)
a~add(.PlatformController~new(input,v,body))
a~add(body)
scene=.GameScene~new; scene~add(a)
clock=.GameClock~new(1/60)
cam=.PlatformCamera~new(128,1000)
frame=.PlatformFrame~new(clock,scene,map,cam,b,.PlatformView~new)
frame~advance(1)
input~press('RIGHT'); input~press('JUMP')
frame~advance(3)
call check p~x=6 & p~y<84 & clock~ticks=4,'three simulation ticks per frame'
cmds=frame~commands
call check cmds[2][1]='player' & cmds[2][2]=p~x,'render observes live state'
input~clear
frame~advance(60)
call check p~x=6 & body~grounded,'stop and land'
say checks 'PASS'
exit 0
check:
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  checks=checks+1
  say 'PASS' label
  return
::requires 'Input.cls'
