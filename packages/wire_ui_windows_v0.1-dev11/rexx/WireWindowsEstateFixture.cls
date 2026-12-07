/* Explicit qualification-only application. Server objects own workspace and
   action authorisation. Never used as a production NotNotes or login service. */
::class WireWindowsEstateFixture public
::attribute app get
::attribute bridge get
::attribute view get
::attribute policy get
::method init
  expose app bridge view policy
  root=.WireUIElementDefinition~new("WINDOWS_ROOT","1","PANEL")
  label=.WireUIElementDefinition~new("WINDOWS_STATUS","1","LABEL")
  button=.WireUIElementDefinition~new("WINDOWS_ACTION","1","BUTTON","WORKSPACE.INSPECT")
  view=.WireUIView~new("WINDOWS.WORKSPACE","workspace")
  s=.table~new; s["text"]="Windows estate qualification"
  call must view~createInstance("workspace",root~definitionKey,s)
  s=.table~new; s["text"]="No command submitted"
  call must view~createInstance("status",label~definitionKey,s,"workspace")
  s=.table~new; s["text"]="Inspect selected rows"; s["action"]="WORKSPACE.INSPECT"; s["workspaceRef"]="POSITIONS"
  call must view~createInstance("inspect",button~definitionKey,s,"workspace")
  app=.WireWindowsQualificationApplication~new("WINDOWS.QUALIFICATION","local-session","windows-qualification",view,.nil)
  policy=.WindowsQualificationGuard~new; app~setSecurityPolicy(policy)
  do def over .array~of(root,label,button); call must app~registerDefinition(def); end
  sub=.WireUISubscription~new("WINDOWS.VIEW","1","local qualification only")
  do def over .array~of(root,label,button); sub~addDefinition(def~definitionKey); end
  obs=.WireUIObservationDefinition~new("WINDOWS_ACTION_ACTIVATED","1","ACTION_ACTIVATION_EVIDENCE",.array~of("elementInstance"),"CLIENT_APPLICATION_ASSERTED")
  call must app~registerObservationDefinition(obs)
  sub~addObservation(obs~exactKey)
  app~addSubscription(sub); call must app~activateSubscription("WINDOWS.VIEW")
  call must app~registerWorkspace("POSITIONS")
  call must app~setWorkspaceSelection("POSITIONS",0,.array~of("INBOX|4242|8738"))
  call must app~publishWorkspaceResult("POSITIONS",1)
  ctx=app~workspaceContext("POSITIONS")
  future=.table~new; future["opaque"]="preserve exact nested evidence"; ctx["futureEvidence"]=future
  call must view~setSlot("inspect","workspaceContext",ctx)
  view~setActionAvailable("inspect","WORKSPACE.INSPECT",.true)
  bridge=.WireWindowsEstateBridge~new("WINDOWS.QUALIFICATION","local-session","windows-qualification","WINDOWS.WORKSPACE")

::method connect
  expose app bridge
  call must app~receive(bridge~hello)
  do m over app~drainOutbound
    if \bridge~accept(m) then return .false
  end
  do m over bridge~drainOutbound
    if m["type"]\=="UI_DEFINITION_REQUIRED" then return .false
    call must app~receive(m)
  end
  do m over app~drainOutbound
    if \bridge~accept(m) then return .false
  end
  return \bridge~blocked

::method perform
  expose bridge app
  use strict arg source,trigger,revision,detailKey,detailValue
  m=bridge~captureAction(source,trigger,revision,detailKey,detailValue)
  if m==.nil then return "WIRE_ACTION_REJECTED"
  /* A factual observation of activation, independent of the server outcome. */
  payload=.table~new; payload["elementInstance"]=source
  obs=bridge~captureObservation("WINDOWS.VIEW","WINDOWS_ACTION_ACTIVATED",revision,payload)
  if obs\==.nil then call must app~receive(obs)
  r=app~receive(m)
  if \r~ok then return "WIRE_ACTION_REJECTED"
  if \bridge~accept(r~value) then return "WIRE_ESTATE"
  return bridge~stateEnvelope

::routine must
  use strict arg r
  if \r~ok then raise syntax 93.900 array(r~code)
  return

::class WindowsQualificationGuard public
::attribute allowed
::method init
  self~allowed=.true
::method allows
  use strict arg app,message
  return self~allowed

::class WireWindowsQualificationApplication subclass WireUIApplication
::method dispatchSemanticAction
  use strict arg action,message
  if action\=="WORKSPACE.INSPECT" then return .WireUIResult~failure("ACTION_UNKNOWN")
  /* This is server-owned, read-only qualification behaviour. */
  next=self~view~revision+1
  return self~view~setSlot("status","text","Server accepted workspace revision "next)

::requires "WireUIAll.cls"
::requires "WireWindowsEstateBridge.cls"
