/* Real Designer and Game Core packages, no graphical host. */
parse arg plugins
if plugins=='' then plugins='plugins'
checks=0
host=.OodPluginHost~new(plugins)
p=host~enable('worldscope')
call check p~provides=='component'
call check p~resources~isA(.StringTable)
call check p~nls('title')=='Game World Scope'
call check p~language('de')=='en'
shelf=.OodComponentShelf~new(plugins)
d=.OodDesign~new('ScopeDemo')
name=shelf~place(d,'worldscope',0,0)
call check name=='worldscope1'
call check d~eventNames(name)~wordpos('ACTIVATED')>0
old=d~getProp(name,'settings')
call check shelf~configure(d,name,'activate'||'09'x||'999')\==''
call check d~getProp(name,'settings')==old
call check shelf~configure(d,name,'x'||'09'x||'100')==''
call check oodSettings(d~getProp(name,'settings'))['X']==100
d~setEventCode(name,'ACTIVATED','use strict arg event')
src=d~generate
call check src~pos('OodWorldScopeComponent~new')>0
call check src~pos('::method on_worldscope1_activated')>0
call check .OodDesign~fromSource(src)~getProp(name,'settings')==d~getProp(name,'settings')
dlg=.DialogStub~new
c=.OodWorldScopeComponent~new(dlg,name,d~getProp(name,'settings'),'')
observer=.WorldPoint~new(100,0,0)
planner=.ScopePlanner~new(observer)
sc=c~attach(planner,.Provider~new,'elder')
planner~tick(1)
call check sc~state=='ACTIVE' & dlg~seen==1
call check planner~lookup('elder')~ticks==1
observer~x=500
planner~tick(1)
call check sc~state=='DORMANT'
call check dlg~left==1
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
::class DialogStub
::attribute seen get
::attribute left get
::method init
  expose seen left
  seen=0; left=0
::method on_worldscope1_activated
  expose seen
  use strict arg event
  seen+=1
::method on_worldscope1_deactivated
  expose left
  use strict arg event
  left+=1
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
::requires 'OodPlugins.cls'
::requires 'OodComponents.cls'
::requires 'OodDesigner.cls'
::requires 'OodWorldScopeComponent.cls'
::requires 'WorldScope.cls'
