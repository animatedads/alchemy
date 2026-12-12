/* Native world-streaming scenario. */
player=.WorldPoint~new(0,0,0)
anchor=.WorldPoint~new(100,0,0)
ranges=.ScopeRange~new(10,15,40,50)
provider=.TestProvider~new
scope=.WorldScope~new('tower',anchor,ranges,provider)
log=.TestLog~new
scope~changed~subscribe(log,'RECORD')
planner=.ScopePlanner~new(player,1)
planner~add(scope)
planner~tick(1)
call check scope~state=='DORMANT','far dormant'
call check provider~begins=0,'no off-range load'
player~x=65
planner~tick(1)
call check scope~state=='PREPARING','prefetch boundary'
call check planner~lookup('tower')==.nil,'preparing hidden'
planner~tick(1)
call check scope~state=='READY','prepared ahead of activation'
call check provider~last~actor~ticks=0,'resident not ticking'
player~x=90
planner~tick(1)
call check scope~state=='ACTIVE','activation boundary'
call check planner~lookup('tower')==provider~last~actor,'active lookup identity'
call check planner~activeSnapshot~items=1,'active registry snapshot'
copy=planner~activeSnapshot; copy~empty
call check planner~activeSnapshot~items=1,'registry snapshot isolated'
call check provider~last~actor~ticks=1,'first active tick'
player~x=88
planner~tick(1)
call check scope~state=='ACTIVE','hysteresis active'
player~x=84
planner~tick(1)
call check scope~state=='READY','deactivation boundary'
call check planner~lookup('tower')==.nil,'inactive hidden'
call check planner~activeSnapshot~items=0,'inactive excluded from rendering snapshot'
call check provider~last~actor~ticks=2,'inactive not ticking'
player~x=90
planner~tick(1)
call check provider~begins=1,'reactivation reuses resident instance'
call check provider~last~actor~ticks=3,'resident resumed'
player~x=0
planner~tick(1)
call check scope~state=='DORMANT','unload outside boundary'
call check provider~last~closed,'resource release'
call check log~phases=='PREPARING PREPARED ACTIVATED DEACTIVATED ACTIVATED DEACTIVATED UNLOADED','ordered lifecycle script events'
player~x=100; player~z=100
planner~tick(1)
call check scope~state=='DORMANT','3d distance not screen or XY'
player~z=0
planner~tick(1)
call check scope~state=='PREPARING','teleport does not activate unready instance'
planner~tick(1)
call check scope~state=='ACTIVE','late preparation activates when ready'
/* separate planner tests */
player=.WorldPoint~new
near=.WorldScope~new('B',.WorldPoint~new(5),ranges,.TestProvider~new)
far=.WorldScope~new('A',.WorldPoint~new(20),ranges,.TestProvider~new)
p=.ScopePlanner~new(player,1); p~add(far); p~add(near); p~tick(1)
call check near~state=='PREPARING' & far~state=='DORMANT','budget nearest first'
p~tick(1)
call check near~state=='ACTIVE' & far~state=='DORMANT','one step per tick'
p~tick(1)
call check far~state=='PREPARING','other scope gets budget'
player~x=1000; p~tick(1)
call check far~state=='DORMANT','cancel in-flight preparation on exit'
/* Explicit phase binding and independent proximity trigger. */
player=.WorldPoint~new(100)
log=.TestLog~new
trigger=.DistanceTrigger~new('alarm',player,.WorldPoint~new,10,15)
trigger~entered~subscribe(log,'RECORD'); trigger~exited~subscribe(log,'RECORD')
trigger~tick(1); player~x=10; trigger~tick(1); trigger~tick(1)
call check log~phases=='ENTER','enter event exactly once'
player~x=12; trigger~tick(1)
call check trigger~inside,'trigger hysteresis'
player~x=16; trigger~tick(1)
call check log~phases=='ENTER EXIT','exit event exactly once'
player~x=0
scope=.WorldScope~new('script',.WorldPoint~new,ranges,.TestProvider~new)
log=.TestLog~new
binding=scope~when('ACTIVATED',log,'RECORD')
p=.ScopePlanner~new(player,1); p~add(scope); p~tick(1); p~tick(1)
call check log~phases=='ACTIVATED','script binding selects phase'
/* Failure is latched until unload, not endlessly retried. */
f=.WorldScope~new('failed',.WorldPoint~new,ranges,.FailProvider~new)
p=.ScopePlanner~new(player,1); p~add(f); p~tick(1)
call check f~state=='FAILED' & p~lookup('failed')==.nil,'failure never activates'
p~tick(1)
call check f~state=='FAILED','failure latched'
player~x=100; p~tick(1)
call check f~state=='DORMANT','failed job unloads'
/* Prepare along the predicted route, even beyond the radial prefetch range. */
player=.WorldPoint~new; velocity=.WorldPoint~new(40)
forecast=.ScopeForecast~new(player,velocity,2)
provider=.TestProvider~new
scope=.WorldScope~new('future',.WorldPoint~new(100),ranges,provider)
p=.ScopePlanner~new(player,1,forecast); p~add(scope)
clock=.GameClock~new(0.05); scene=.GameScene~new; scene~add(p)
clock~advance(scene,1)
call check scope~state=='PREPARING','predicted route prepares off-radius'
clock~advance(scene,1)
call check scope~state=='READY' & provider~begins=1,'forecast does not cause unload and restart'
call check p~lookup('future')==.nil,'prediction never activates'
call check provider~last~actor~ticks=0,'predicted resident never ticks'
player~x=90; clock~advance(scene,1)
call check scope~state=='ACTIVE' & provider~last~actor~ticks=1,'actual boundary activates through existing clock and scene'
player~x=0; velocity~x=-40; clock~advance(scene,1)
call check scope~state=='DORMANT' & provider~last~closed,'changed forecast releases unused object'
call check forecast~distanceSquared(.WorldPoint~new(100))=10000,'forecast clamps away from target'
say 'Scope: 42/42 PASS'  
exit 0
check: procedure
 use strict arg ok,label
 if \ok then do
   say 'FAIL' label; exit 1
 end
 say 'PASS' label
 return
::requires 'WorldScope.cls'
::class TestProvider
::attribute begins get
::attribute last get
::method init
 expose begins last
 begins=0; last=.nil
::method begin
 expose begins last
 use strict arg id
 begins=begins+1; last=.TestJob~new
 return last
::class TestJob
::attribute actor get
::attribute closed get
::method init
 expose actor closed steps
 actor=.TestActor~new; closed=.false; steps=0
::method step
 expose steps
 steps=steps+1
 if steps=2 then return 'READY'
 return 'PENDING'
::method instance
 expose actor
 return actor
::method close
 expose closed
 closed=.true
::class TestActor
::attribute ticks get
::method init
 expose ticks
 ticks=0
::method tick
 expose ticks
 use strict arg dt
 ticks=ticks+1
::class TestLog
::attribute phases get
::method init
 expose phases
 phases=''
::method record
 expose phases
 use strict arg event
 phases=strip(phases event~phase)

::class FailProvider
::method begin
 use strict arg id
 return .FailJob~new
::class FailJob
::method step
 return 'FAILED'
::method close
 nop
