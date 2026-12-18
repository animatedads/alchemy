/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'OodComponents.cls'
::requires 'GameScopeSettings.cls'
::class OodWorldScopeSettings public
::method apply class
  use strict arg design,name,values
  text=design~getProp(name,'settings')
  settings=oodSettings(text)
  do key over .array~of('X','Y','Z','ACTIVATE','DEACTIVATE','PREPARE','UNLOAD')
    if values~hasIndex(key) then settings[key]=values[key]
  end
  signal on syntax name refused
  cfg=.GameScopeSettings~new(settings)
  do key over .array~of('X','Y','Z','ACTIVATE','DEACTIVATE','PREPARE','UNLOAD')
    text=oodSettingsAdd(text,key~lower,settings[key])
  end
  design~setProp(name,'settings',text)
  return ''
refused:
  return condition('O')~message
