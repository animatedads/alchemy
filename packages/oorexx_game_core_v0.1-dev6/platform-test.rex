checks=0
map=.PlatformMap~new
floor=.PlatformTile~new(.GameBounds~new(.GamePosition~new(0,100),1000,20),'ground')
reward=.RewardTile~new(.GameBounds~new(.GamePosition~new(32,36),16,16))
wall=.PlatformTile~new(.GameBounds~new(.GamePosition~new(100,0),16,100))
map~add(floor); map~add(reward); map~add(wall)
p=.GamePosition~new(32,84)
a=.GameActor~new('player',p)
b=.GameBounds~new(p,16,16)
v=.GameVelocity~new
physics=.PlatformBody~new(a,b,v,map,900)
a~add(physics)
score=.Score~new
reward~rewarded~subscribe(score,'COLLECT')
clock=.GameClock~new(1/60)
clock~advance(a,1)
call check physics~grounded & p~y=84,'standing on floor'
call check physics~jump(350),'grounded jump'
call check \physics~jump(350),'reject double jump'
clock~advance(a,15)
call check score~points=1 & reward~appearance='spent','head impact awards once'
clock~advance(a,60)
call check physics~grounded & p~y=84,'lands on floor'
call check physics~jump(350),'second jump'
clock~advance(a,75)
call check score~points=1,'spent block cannot award twice'
v~x=10000
clock~advance(a,1)
call check p~x=84 & v~x=0,'swept wall prevents tunnelling'
v~x=-10000
clock~advance(a,1)
call check p~x<0,'negative direction movement'
cam=.PlatformCamera~new(128,1000)
p~x=400; cam~follow(p)
call check cam~x=336 & cam~screenX(400)=64,'camera follows player'
p~x=1000; cam~follow(p)
call check cam~x=872,'camera clamps world edge'
p~x=0; cam~follow(p)
call check cam~x=0,'camera clamps origin'
view=.PlatformView~new
cmds=view~commands(map,cam,b)
call check cmds~items=4 & cmds[4][1]='player','renderer-neutral command list'
cam~follow(.GamePosition~new(400,0))
cmds=view~commands(map,cam,b)
call check cmds~items=2,'offscreen tiles culled'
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
::requires 'Platform.cls'
::class Score
::attribute points get
::method init
  expose points
  points=0
::method collect
  expose points
  use strict arg actor
  points=points+1
