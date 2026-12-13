/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'WorldScope.cls'

::class GameScopeSettings public
::attribute anchor get
::attribute ranges get
::method init
  expose anchor ranges
  use strict arg settings
  do key over .array~of('X','Y','Z','ACTIVATE','DEACTIVATE','PREPARE','UNLOAD')
    if \settings~hasIndex(key) then raise syntax 93.900 array('Missing scope setting:' key)
    if \settings[key]~datatype('N') then raise syntax 93.900 array('Numeric scope setting required:' key)
  end
  anchor=.WorldPoint~new(settings['X']+0,settings['Y']+0,settings['Z']+0)
  ranges=.ScopeRange~new(settings['ACTIVATE']+0,settings['DEACTIVATE']+0,settings['PREPARE']+0,settings['UNLOAD']+0)
::method makeScope
  expose anchor ranges
  use strict arg id,provider
  return .WorldScope~new(id,.WorldPoint~new(anchor~x,anchor~y,anchor~z),ranges,provider)
