checks=0
p=.GamePosition~new(0,0)
v=.GameVelocity~new(10,4)
a=.GameActor~new('player',p)
a~add(.GameMotion~new(p,v))
s=.GameScene~new
s~add(a)
c=.GameClock~new(0.25)
c~advance(s,4)
call check p~x=10 & p~y=4,'fixed step motion'
call check c~ticks=4,'clock count'
call check a~position==p,'live object identity'
v~x=-2
c~advance(s,2)
call check p~x=9 & p~y=6,'live velocity editing'
b=.GameBounds~new(p,3,3)
q=.GamePosition~new(11,7)
d=.GameBounds~new(q,2,2)
call check b~overlaps(d) & d~overlaps(b),'symmetric collision'
q~x=12
call check \b~overlaps(d),'edge touch not overlap'
q~x=11
q~y=20
call check \b~overlaps(d),'vertical separation'
a~add(.Counter~new)
counter=a~components~at(2)
c~advance(s,3)
call check counter~count=3,'third-party component dispatch'
call check a~hasMethod('POSITION') & counter~hasMethod('TICK'),'runtime introspection'
copy=s~snapshot
copy~empty
call check s~snapshot~items=1,'scene collection isolation'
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
::requires 'GameCore.cls'
::class Counter
::attribute count get
::method init
  expose count
  count=0
::method tick
  expose count
  use strict arg dt
  count=count+1
