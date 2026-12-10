clock = .TestClock~new
store = .QueueLatestValue~new(clock, 2, 32, 100)
call check store~commission('MI1','boot1'), 'OK'
call check store~commission('MI2','boot2'), 'OK'
call check store~commission('MI3','boot3'), 'CAPACITY'
call check store~observe('MI1','wrong',1,10,'x'), 'FENCE'
call check store~observe('MI1','boot1',1,10,'first'), 'OK'
call check store~observe('MI1','boot1',1,10,'replay'), 'STALE'
call check store~read('MI1'), 'first'
clock~tick = 11
call check store~read('MI1'), .nil
call check store~observe('MI1','boot1',1,10,'replay'), 'STALE'
call check store~replaceIncarnation('MI1','wrong','boot3'), 'FENCE'
call check store~replaceIncarnation('MI1','boot1','boot3'), 'OK'
call check store~observe('MI1','boot1',999,10,'old'), 'FENCE'
call check store~observe('MI1','boot3',0,10,'new'), 'OK'
call check store~observe('MI1','boot3',1,10,copies('x',33)), 'CAPACITY'
do i=1 to 30000
  call check store~observe('MI1','boot3',i,10,'value' i), 'OK'
end
call check store~count, 2
call check store~read('MI1'), 'value 30000'
say 'PASS 30016 assertions'
exit 0
check:
  use strict arg actual, expected
  if actual \== expected then do
    say 'FAIL' actual expected
    exit 1
  end
  return
::requires 'QueueLatestValue.cls'
::class TestClock
::attribute tick
::method init
  self~tick = 0
::method nowTick
  return self~tick
