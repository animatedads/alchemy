/* Native core integration, no Designer required. */
checks=0
s=.directory~new
s['X']=100; s['Y']=20; s['Z']=5
s['ACTIVATE']=10; s['DEACTIVATE']=15; s['PREPARE']=40; s['UNLOAD']=50
cfg=.GameScopeSettings~new(s)
call check cfg~anchor~x=100 & cfg~anchor~y=20 & cfg~anchor~z=5
call check cfg~ranges~activate=10 & cfg~ranges~unload=50
scope=cfg~makeScope('elder',.Provider~new)
call check scope~id=='elder' & scope~state=='DORMANT'
player=.WorldPoint~new(70,20,5)
planner=.ScopePlanner~new(player)
planner~add(scope)
planner~tick(1)
call check scope~state=='READY' & planner~lookup('elder')==.nil
player~x=90
planner~tick(1)
call check scope~state=='ACTIVE' & planner~lookup('elder')~ticks=1
player~x=70
planner~tick(1)
call check scope~state=='READY' & planner~lookup('elder')==.nil
player~x=0
planner~tick(1)
call check scope~state=='DORMANT'
s['ACTIVATE']=60
call check invalid(s)
s['ACTIVATE']='oops'
call check invalid(s)
s~remove('X')
call check invalid(s)
say checks 'PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do
    say 'FAIL check' checks+1
    exit 1
  end
  checks+=1
  return
invalid: procedure
  use strict arg s
  signal on syntax name refused
  c=.GameScopeSettings~new(s)
  return .false
refused:
  return .true
::class Provider
::method begin
  use strict arg id
  return .Job~new
::class Job
::attribute instance get
::method init
  expose instance
  instance=.Actor~new
::method step
  return 'READY'
::method close
  expose instance
  instance=.nil
::class Actor
::attribute ticks get
::method init
  expose ticks
  ticks=0
::method tick
  expose ticks
  use strict arg dt
  ticks+=1
::requires 'GameScopeSettings.cls'
