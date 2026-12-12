/* Explicit qualification-only application. Server objects own workspace and
   action authorisation. Never used as a production NotNotes or login service. */
::class WireWindowsEstateFixture public
::attribute app get
::attribute bridge get
::attribute view get
::attribute policy get
::method init
  expose app bridge view policy
  use strict arg withCollection=.false,authority=.nil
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
  defs=.array~of(root,label,button)
  if withCollection then do
    collection=.WireUIElementDefinition~new("WINDOWS_COLLECTION","1","SEMANTIC_COLLECTION")
    row=.WireUIElementDefinition~new("WINDOWS_ROW","1","PANEL")
    defs~append(collection); defs~append(row)
    s=.table~new; s["actions"]=.array~of("RangeRequested","SelectionChanged")
    call must view~createInstance("messages",collection~definitionKey,s,"workspace")
    window=.WireUICollectionWindow~new("messages",0,40,200000,"date-desc","inbox",1,"")
    call must view~reconcileCollectionWindow("messages",windowsRows(0,40),window)
    view~setActionAvailable("messages","RangeRequested",.true)
    view~setActionAvailable("messages","SelectionChanged",.true)
  end
  app=.WireWindowsQualificationApplication~new("WINDOWS.QUALIFICATION","local-session","windows-qualification",view,.nil)
  policy=.WindowsQualificationGuard~new; app~setSecurityPolicy(policy)
  do def over defs; call must app~registerDefinition(def); end
  sub=.WireUISubscription~new("WINDOWS.VIEW","1","local qualification only")
  do def over defs; sub~addDefinition(def~definitionKey); end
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
  bridge=.WireWindowsEstateBridge~new("WINDOWS.QUALIFICATION","local-session","windows-qualification","WINDOWS.WORKSPACE",authority)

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
  if trigger=="Click" then do
    payload=.table~new; payload["elementInstance"]=source
    obs=bridge~captureObservation("WINDOWS.VIEW","WINDOWS_ACTION_ACTIVATED",revision,payload)
    if obs\==.nil then call must app~receive(obs)
  end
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
  select
    when action=="WORKSPACE.INSPECT" then do
      n=self~view~revision+1
      return self~view~setSlot("status","text","Server accepted workspace revision "n)
    end
    when action=="RangeRequested" then do
      if message["elementInstance"]\=="messages" then return .WireUIResult~failure("COLLECTION_UNKNOWN")
      s=self~view~instance("messages")["slots"]
      detail=message["detail"]; start=detail["start"]; count=detail["count"]
      if \datatype(start,"W") | \datatype(count,"W") then return .WireUIResult~failure("RANGE_INVALID")
      numeric digits 20
      total=s["windowTotalCount"]
      if start<0 | start>=total | count<1 | count>100 then return .WireUIResult~failure("RANGE_INVALID")
      window=.WireUICollectionWindow~new("messages",start,count,total,"date-desc","inbox",s["windowRevision"]+1,"")
      return self~view~reconcileCollectionWindow("messages",windowsRows(start,min(count,total-start)),window)
    end
    when action=="SelectionChanged" then do
      id=message["detail"]["identity"]
      if message["elementInstance"]\=="messages" then return .WireUIResult~failure("COLLECTION_UNKNOWN")
      if \self~view~instance("messages")["children"]~hasItem(id) then return .WireUIResult~failure("ROW_NOT_IN_WINDOW")
      r=self~setWorkspaceSelection("POSITIONS",0,.array~of(id))
      if \r~ok then return r
      ctx=self~workspaceContext("POSITIONS")
      s=.table~new; s["workspaceContext"]=ctx
      status=.table~new; status["text"]="Server selected "id
      edits=.table~new; edits["inspect"]=s; edits["status"]=status
      return self~view~setSlotsAcross(edits)
    end
    otherwise return .WireUIResult~failure("ACTION_UNKNOWN")
  end

::routine windowsRows
  use strict arg start,count
  arr=.array~new
  do i=0 to count-1
    n=start+i+1
    row=.table~new; row["instanceId"]="INBOX|4242|"n; row["definitionKey"]="WINDOWS_ROW@1"
    slots=.table~new; slots["from"]="fixture "n; slots["subject"]="Server row "n; slots["date"]="2026-12-07"
    row["slots"]=slots; arr~append(row)
  end
  return arr

::requires "WireUIAll.cls"
::requires "WireWindowsEstateBridge.cls"
