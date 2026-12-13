/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'OodComponent.cls'
::requires 'GameScopeSettings.cls'
::class OodWorldScopeComponent public subclass OodComponent
::attribute scope get
::method init
  expose config scope
  use strict arg dialog,name,settingsText,membersText,residency='ANY'
  self~init:super(dialog,name,settingsText,membersText,residency)
  config=.GameScopeSettings~new(self~settings)
  scope=.nil
::method attach
  expose config scope
  use strict arg planner,provider,id=""
  if id=="" then id=self~name
  if scope\==.nil then raise syntax 93.900 array('Scope component already attached')
  candidate=config~makeScope(id,provider)
  candidate~changed~subscribe(self,'DISPATCH')
  planner~add(candidate)
  scope=candidate
  return scope
::method dispatch
  use strict arg event
  self~fire(event~phase,event)
  return
