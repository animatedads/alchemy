/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'RealmContent.cls'
::requires 'WorldScope.cls'

/* Game-owned quest snapshots, deliberately independent of residency. */
::class RealmJournal public
::method init
  expose states
  states=.directory~new
::method load
  expose states
  use strict arg id
  saved=states[id]
  if saved==.nil then return .nil
  return saved~copy
::method save
  expose states
  use strict arg id,snapshot
  states[id]=snapshot~copy

::method replace
  expose states
  use strict arg snapshots
  replacement=.directory~new
  do id over snapshots~allIndexes
    replacement[id]=snapshots[id]~copy
  end
  states=replacement

::class RealmActivity public
::attribute ticks get
::method init
  expose ticks
  ticks=0
::method tick
  expose ticks
  use strict arg dt
  ticks+=1

::class RealmProvider public
::attribute starts get
::method init
  expose definition journal starts current
  use strict arg definition,journal
  starts=0; current=.nil
::method begin
  expose definition journal starts current
  use strict arg id
  if id\==definition~id then raise syntax 93.900 array('Unknown encounter')
  starts+=1
  current=.RealmLoadJob~new(definition,journal)
  return current
::method snapshot
  expose current
  if current==.nil then return .nil
  return current~snapshot

::class RealmLoadJob public
::method init
  expose definition journal phase actor
  use strict arg definition,journal
  phase=0; actor=.nil
::method step
  expose phase actor definition journal
  if phase=0 then do
    phase=1
    return 'PENDING'
  end
  if phase=1 then do
    actor=definition~materialize(journal~load(definition~id))
    actor~add(.RealmActivity~new)
    phase=2
  end
  if phase=2 then return 'READY'
  return 'FAILED'
::method instance
  expose actor phase
  if phase=2 then return actor
  return .nil
::method snapshot
  expose actor phase
  if phase=2 then return actor~saveState
  return .nil
::method close
  expose actor journal definition phase
  if phase=2 then journal~save(definition~id,actor~saveState)
  actor=.nil; phase=3

/* Explicit event-to-message scripts; planner alone admits and ticks actors. */
::class RealmScripts public
::attribute log get
::method init
  expose log
  log=''
::method bind
  use strict arg scope
  scope~when('ACTIVATED',self,'arrive')
  scope~when('DEACTIVATED',self,'depart')
  scope~changed~subscribe(self,'record')
::method arrive
  use strict arg event
  event~instance~activate(event~phase)
::method depart
  use strict arg event
  event~instance~suspend(event~phase)
::method record
  expose log
  use strict arg event
  log=strip(log event~id || ':' || event~phase)

::class RealmSession public
::attribute player get
::attribute planner get
::attribute clock get
::attribute journal get
::attribute scripts get
::method init
  expose player velocity planner clock scene journal scripts scopes providers
  player=.WorldPoint~new(0,60,0); velocity=.WorldPoint~new
  journal=.RealmJournal~new; scripts=.RealmScripts~new
  planner=.ScopePlanner~new(player,1,.ScopeForecast~new(player,velocity,6))
  clock=.GameClock~new(1); scene=.GameScene~new; scene~add(planner)
  scopes=.directory~new; providers=.directory~new
  self~register(.RealmVillageDefinition~new('elder',100,60))
  self~register(.RealmVillageDefinition~new('smith',112,60))
::method register private
  expose planner journal scripts scopes providers
  use strict arg definition
  id=definition~id
  provider=.RealmProvider~new(definition,journal)
  scope=.WorldScope~new(id,.WorldPoint~new(definition~x,definition~y,0),.ScopeRange~new(10,15,40,50),provider)
  scopes[id]=scope; providers[id]=provider
  scripts~bind(scope); planner~add(scope)
::method state
  expose scopes
  use strict arg id
  return scopes[id]~state
::method starts
  expose providers
  use strict arg id
  return providers[id]~starts
::method heading
  expose velocity
  use strict arg dx,dy
  if abs(dx)+abs(dy)>1 then raise syntax 93.900 array('Use cardinal heading')
  velocity~x=dx*10; velocity~y=dy*10
::method tick
  expose player velocity clock scene
  player~x=max(0,min(180,player~x+velocity~x))
  player~y=max(0,min(120,player~y+velocity~y))
  clock~advance(scene,1)
::method interact
  expose planner
  use strict arg id,action
  actor=planner~lookup(id)
  if actor==.nil then return .false
  return actor~interact(action)
/* Game-owned progress only. Read resident content without changing scope state. */
::method progressIds
  expose providers
  return providers~allIndexes~sort
::method definitionPoint
  expose scopes
  use strict arg id
  p=scopes[id]~anchor
  return .array~of(p~x,p~y)
::method progress
  expose providers journal
  snapshots=.directory~new
  do id over self~progressIds
    saved=providers[id]~snapshot
    if saved==.nil then saved=journal~load(id)
    if saved\==.nil then snapshots[id]=saved
  end
  return snapshots
::method restoreProgress
  expose journal clock scopes
  use strict arg snapshots
  if clock~ticks\=0 then raise syntax 93.900 array('Progress requires a new session')
  do scope over scopes~allItems
    if scope~state\=='DORMANT' then raise syntax 93.900 array('Progress requires dormant scopes')
  end
  journal~replace(snapshots)
::method status
  expose player planner clock
  elder=planner~lookup('elder')
  dialogue='Approach the village.'
  if elder\==.nil then dialogue=elder~dialogue
  return 'Tick' clock~ticks 'X' player~x 'Y' player~y 'Elder' self~state('elder') 'Smith' self~state('smith') '-' dialogue

::class RealmPresenter public
::method init
  expose session
  use strict arg session=(.RealmSession~new)
::method key
  expose session
  use strict arg code
  select
    when code=37 then session~heading(-1,0)
    when code=38 then session~heading(0,-1)
    when code=39 then session~heading(1,0)
    when code=40 then session~heading(0,1)
    when code=32 then session~heading(0,0)
    when code=71 then return session~interact('elder','GREET')
    when code=68 then return session~interact('elder','DELIVER')
    otherwise return .false
  end
  return .true
::method tick
  expose session
  session~tick
::method status
  expose session
  return session~status
::method commands
  expose session
  use strict arg w=180,h=120
  if w<=0 | h<=0 then return .array~new
  cmds=.array~of(.array~of('HOUSE',96,49,8,7),.array~of('HOUSE',108,49,8,7))
  do a over session~planner~activeSnapshot
    cmds~append(.array~of('VILLAGER',a~position~x-2,a~position~y-2,4,4))
  end
  cmds~append(.array~of('PLAYER',session~player~x-2,session~player~y-2,4,4))
  output=.array~new
  do c over cmds
    l=max(0,c[2]); t=max(0,c[3]); r=min(180,c[2]+c[4]); b=min(120,c[3]+c[5])
    if r>l & b>t then output~append(.array~of(c[1],l*w/180,t*h/120,(r-l)*w/180,(b-t)*h/120))
  end
  return output
