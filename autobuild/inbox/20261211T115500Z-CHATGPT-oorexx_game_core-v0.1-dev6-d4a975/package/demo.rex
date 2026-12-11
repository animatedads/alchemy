/* A tiny game scenario, with no graphical renderer. */
playerPosition=.GamePosition~new(0,0)
playerVelocity=.GameVelocity~new(2,0)
player=.GameActor~new('player',playerPosition)
player~add(.GameMotion~new(playerPosition,playerVelocity))
coin=.GameBounds~new(.GamePosition~new(5,0),1,1)
playerBounds=.GameBounds~new(playerPosition,1,1)
score=.Score~new
contact=.GameContactMonitor~new(playerBounds,coin)
contact~entered~subscribe(score,'COLLECT')
contact~exited~subscribe(score,'LEAVE')
player~add(contact)
scene=.GameScene~new
scene~add(player)
clock=.GameClock~new(0.25)
do 16
  clock~advance(scene,1)
  say 'tick='clock~ticks 'x='playerPosition~x 'score='score~points
end
if score~points\=1 | score~leaves\=1 then exit 1
say 'PASS coin collected exactly once and contact exited'
exit 0
::requires 'GameCore.cls'
::class Score
::attribute points get
::attribute leaves get
::method init
  expose points leaves
  points=0
  leaves=0
::method collect
  expose points
  use strict arg event
  points=points+1
::method leave
  expose leaves
  use strict arg event
  leaves=leaves+1
