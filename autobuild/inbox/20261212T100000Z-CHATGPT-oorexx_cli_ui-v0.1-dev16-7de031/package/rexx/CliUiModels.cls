::class CliUiDetailModel public
::method init
  expose title fields sections actions
  use strict arg title=""
  fields=.array~new; sections=.array~new; actions=.array~new
::attribute title get
::method addField; expose fields; use strict arg label,value; fields~append(.array~of(label,value)); return self
::method addSection; expose sections; use strict arg heading,body; sections~append(.array~of(heading,body)); return self
::method addAction; expose actions; use strict arg command,label; actions~append(.array~of(command,label)); return self
::method fields; expose fields; return fields
::method sections; expose sections; return sections
::method actions; expose actions; return actions

::class CliUiPromptModel public
::method init
  expose prompt buffer caret history candidates historyPosition draft draftCaret
  use strict arg prompt="Command: "
  buffer=""; caret=1; history=.array~new; candidates=.array~new
  historyPosition=1; draft=""; draftCaret=1
::attribute prompt get
::attribute buffer get
::attribute caret get
::method insert
  expose buffer caret
  use strict arg text
  buffer=buffer~substr(1,caret-1)||text||buffer~substr(caret)
  caret=caret+text~length
  return self
::method backspace
  expose buffer caret
  if caret>1 then do
    previous=.CliUiTextGeometry~previousByte(buffer,caret)
    buffer=buffer~substr(1,previous-1)||buffer~substr(caret)
    caret=previous
  end
  return self
::method moveCaret
  expose buffer caret
  use strict arg delta
  if \datatype(delta,'W') then raise syntax 93.900 array('Invalid caret movement')
  do while delta<0 & caret>1
    caret=.CliUiTextGeometry~previousByte(buffer,caret)
    delta+=1
  end
  do while delta>0 & caret<=buffer~length
    decoded=.CliUiTextGeometry~decode(buffer,caret)
    caret+=decoded[2]
    delta-=1
  end
  return caret
::method home
  expose caret
  caret=1
  return self
::method end
  expose buffer caret
  caret=buffer~length+1
  return self
::method delete
  expose buffer caret
  if caret<=buffer~length then do
    decoded=.CliUiTextGeometry~decode(buffer,caret)
    buffer=buffer~substr(1,caret-1)||buffer~substr(caret+decoded[2])
  end
  return self
::method historyPrevious
  expose buffer caret history historyPosition draft draftCaret
  if history~items=0 then return buffer
  if historyPosition>history~items then do
    draft=buffer
    draftCaret=caret
  end
  if historyPosition>1 then historyPosition-=1
  buffer=history[historyPosition]
  caret=buffer~length+1
  return buffer
::method historyNext
  expose buffer caret history historyPosition draft draftCaret
  if historyPosition>history~items then return buffer
  historyPosition+=1
  if historyPosition>history~items then do
    buffer=draft
    caret=draftCaret
  end
  else do
    buffer=history[historyPosition]
    caret=buffer~length+1
  end
  return buffer
::method submit
  expose buffer caret history
  submitted=buffer
  if submitted<>"" then history~append(submitted)
  self~cancel
  return submitted
::method cancel
  expose buffer caret history historyPosition draft draftCaret
  buffer=""; caret=1
  historyPosition=history~items+1; draft=""; draftCaret=1
  return self
::method history; expose history; return history
::method candidates; expose candidates; return candidates
::method setCandidates
  expose candidates
  use strict arg value
  candidates=value
  return self

::class CliUiActionMap public
::method init; expose bindings; bindings=.directory~new
::method bind; expose bindings; use strict arg key,command; bindings[key~upper]=command; return self
::method resolve
  expose bindings
  use strict arg key
  normalized=key~upper
  if bindings~hasIndex(normalized) then return bindings[normalized]
  return .nil

::requires 'CliUiTextGeometry.cls'
