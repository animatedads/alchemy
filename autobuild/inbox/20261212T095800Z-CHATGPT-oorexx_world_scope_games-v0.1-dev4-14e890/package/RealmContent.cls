/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
   Game content only. WorldScope must own residency, triggering and scheduling. */
::requires 'GameCore.cls'

::class RealmVillager public subclass GameActor
::attribute greeted get
::attribute questDone get
::attribute visits get
::attribute active get
::attribute interacted get
::method init
  expose greeted questDone visits active interacted
  use strict arg id, x, y, saved=.nil
  self~init:super(id, .GamePosition~new(x,y))
  greeted = .false; questDone = .false; visits = 0; active = .false
  interacted = .GameSignal~new
  interacted~subscribe(self,'respond')
  if saved \== .nil then do
    greeted = saved['GREETED']
    questDone = saved['QUESTDONE']
    visits = saved['VISITS']
  end
::method activate
  expose active visits
  use strict arg reason
  if active then return
  active = .true
  visits += 1
::method suspend
  expose active
  use strict arg reason
  active = .false
::method interact
  expose active interacted
  use strict arg action
  if \active then return .false
  if action \= 'GREET' & action \= 'DELIVER' then return .false
  interacted~emit(action)
  return .true
::method respond
  expose greeted questDone
  use strict arg action
  if action = 'GREET' then greeted = .true
  if action = 'DELIVER' & greeted then questDone = .true
::method saveState
  expose greeted questDone visits
  saved = .directory~new
  saved['GREETED'] = greeted; saved['QUESTDONE'] = questDone; saved['VISITS'] = visits
  return saved
::method dialogue
  expose greeted questDone
  if questDone then return 'Thank you for restoring our village supplies.'
  if greeted then return 'Please deliver supplies to the village.'
  return 'Welcome, traveller.'

::class RealmVillageDefinition public
::attribute id get
::attribute x get
::attribute y get
::method init
  expose id x y
  use strict arg id, x, y
::method materialize
  expose id x y
  use strict arg saved=.nil
  return .RealmVillager~new(id, x, y, saved)
