/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'GameCore.cls'

::class WorldPoint public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute x
::attribute y
::attribute z
::method init
  expose x y z
  use strict arg x=0,y=0,z=0
::method distanceSquared
  expose x y z
  use strict arg other
  return (x-other~x)**2+(y-other~y)**2+(z-other~z)**2

::class ScopeRange public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute activate get
::attribute deactivate get
::attribute prepare get
::attribute unload get
::method init
  expose activate deactivate prepare unload
  use strict arg activate,deactivate,prepare,unload
  if activate<0 | activate>=deactivate | deactivate>prepare | prepare>=unload then raise syntax 93.900 array('Invalid scope thresholds')
::method inside
  use strict arg distanceSquared,radius
  return distanceSquared<=radius**2

::class ScopeEvent public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute id get
::attribute phase get
::attribute instance get
::method init
  expose id phase instance
  use strict arg id,phase,instance=.nil

/* Provider contract: begin(id) -> job; job~step -> PENDING/READY/FAILED;
   job~instance only after READY; job~close releases owned resources.
   One step is cooperative, not a promise of bounded wall time. */
::class WorldScope public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute id get
::attribute anchor get
::attribute ranges get
::attribute state get
::attribute changed get
::method init
  expose id anchor ranges provider state changed job instance
  use strict arg id,anchor,ranges,provider
  state='DORMANT'; job=.nil; instance=.nil
  changed=.GameSignal~new
::method announce private
  expose id changed instance
  use strict arg phase
  changed~emit(.ScopeEvent~new(id,phase,instance))
::method when
  expose changed
  use strict arg phase,target,message
  binding=.ScopeBinding~new(phase,target,message)
  changed~subscribe(binding,'DISPATCH')
  return binding
::method beginPreparation
  expose id provider state job
  if state\=='DORMANT' then return
  job=provider~begin(id)
  state='PREPARING'
  self~announce('PREPARING')
::method prepareStep
  expose state job instance
  if state\=='PREPARING' then return
  status=job~step
  select
    when status=='READY' then do
      instance=job~instance
      if instance==.nil then raise syntax 93.900 array('READY job without instance')
      if \instance~hasMethod('TICK') then raise syntax 93.900 array('READY instance has no TICK')
      state='READY'; self~announce('PREPARED')
    end
    when status=='PENDING' then nop
    when status=='FAILED' then do
      state='FAILED'; self~announce('FAILED')
    end
    otherwise raise syntax 93.900 array('Invalid preparation result')
  end
::method activate
  expose state
  if state\=='READY' then return
  state='ACTIVE'; self~announce('ACTIVATED')
::method deactivate
  expose state
  if state\=='ACTIVE' then return
  state='READY'; self~announce('DEACTIVATED')
::method unload
  expose state job instance
  if state=='ACTIVE' then self~deactivate
  if state=='DORMANT' then return
  job~close
  job=.nil; instance=.nil; state='DORMANT'
  self~announce('UNLOADED')
::method tick
  expose state instance
  use strict arg dt
  if state=='ACTIVE' then instance~tick(dt)
::method activeInstance
  expose state instance
  if state=='ACTIVE' then return instance
  return .nil

::class ScopePlanner public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::method init
  expose scopes observer budget forecast
  use strict arg observer,budget=1,forecast=.nil
  if \budget~datatype('W') | budget<0 then raise syntax 93.900 array('Invalid preparation budget')
  scopes=.directory~new
::method add
  expose scopes
  use strict arg scope
  if scopes~hasIndex(scope~id) then raise syntax 93.900 array('Duplicate scope ID')
  scopes[scope~id]=scope
::method lookup
  expose scopes
  use strict arg id
  scope=scopes[id]
  if scope==.nil then return .nil
  return scope~activeInstance
::method activeSnapshot
  expose scopes
  resultList=.array~new
  do id over scopes~allIndexes~sort
    active=scopes[id]~activeInstance
    if active\==.nil then resultList~append(active)
  end
  return resultList
::method tick
  expose scopes observer budget forecast
  use strict arg dt
  /* Stable IDs determine equal-distance ordering. Freeze distances for this tick. */
  ids=scopes~allIndexes~sort
  distances=.directory~new
  interests=.directory~new
  do id over ids
    scope=scopes[id]; r=scope~ranges
    d=observer~distanceSquared(scope~anchor); distances[id]=d
    interest=d
    if forecast\==.nil then interest=min(d,forecast~distanceSquared(scope~anchor))
    interests[id]=interest
    if \r~inside(d,r~deactivate) then scope~deactivate
    if \r~inside(d,r~unload) & \r~inside(interest,r~prepare) then scope~unload
  end
  /* Each eligible scope receives at most one cooperative step per tick. */
  selected=.directory~new
  do budget
    best=.nil; nearest=.nil
    do id over ids
      if selected~hasIndex(id) then iterate
      scope=scopes[id]; d=distances[id]; r=scope~ranges
      if scope~state=='DORMANT' & \r~inside(interests[id],r~prepare) then iterate
      if scope~state\=='DORMANT' & scope~state\=='PREPARING' then iterate
      if nearest==.nil then do
        best=id; nearest=d
      end
      else if d<nearest then do
        best=id; nearest=d
      end
    end
    if best==.nil then leave
    selected[best]=.true
    scope=scopes[best]
    scope~beginPreparation
    scope~prepareStep
  end
  do id over ids
    scope=scopes[id]; r=scope~ranges
    if r~inside(distances[id],r~activate) then scope~activate
  end
  /* All admitted objects are active before any simulation tick runs. */
  do id over ids
    scopes[id]~tick(dt)
  end

/* Explicit script binding; phase filters are introspectable objects, not eval. */
::class ScopeBinding public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute phase get
::attribute message get
::method init
  expose phase target message
  use strict arg phase,target,message
  if \target~hasMethod(message) then raise syntax 93.900 array('Unknown script handler')
::method dispatch
  expose phase target message
  use strict arg event
  if event~phase==phase then target~send(message,event)

/* Generic proximity trigger, independent of residency. */
::class DistanceTrigger public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute entered get
::attribute exited get
::attribute inside get
::method init
  expose id observer anchor enterRadius exitRadius inside entered exited
  use strict arg id,observer,anchor,enterRadius,exitRadius
  if enterRadius<0 | exitRadius<=enterRadius then raise syntax 93.900 array('Invalid trigger thresholds')
  inside=.false; entered=.GameSignal~new; exited=.GameSignal~new
::method tick
  expose id observer anchor enterRadius exitRadius inside entered exited
  use strict arg dt
  d=observer~distanceSquared(anchor)
  if \inside & d<=enterRadius**2 then do
    inside=.true
    entered~emit(.ScopeEvent~new(id,'ENTER'))
  end
  else if inside & d>exitRadius**2 then do
    inside=.false
    exited~emit(.ScopeEvent~new(id,'EXIT'))
  end

/* Distance to the anticipated movement segment; prediction is preparation-only. */
::class ScopeForecast public
::constant module_version '0.1-dev6'
::constant module_lastChanged '2026-12-11'
::attribute horizon get
::method init
  expose observer velocity horizon
  use strict arg observer,velocity,horizon
  if horizon<0 then raise syntax 93.900 array('Invalid lookahead horizon')
::method distanceSquared
  expose observer velocity horizon
  use strict arg anchor
  dx=velocity~x*horizon; dy=velocity~y*horizon; dz=velocity~z*horizon
  ax=anchor~x-observer~x; ay=anchor~y-observer~y; az=anchor~z-observer~z
  lengthSquared=dx**2+dy**2+dz**2
  if lengthSquared=0 then return observer~distanceSquared(anchor)
  t=max(0,min(1,(ax*dx+ay*dy+az*dz)/lengthSquared))
  return (ax-t*dx)**2+(ay-t*dy)**2+(az-t*dz)**2
