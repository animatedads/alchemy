/* Use real accepted estate server classes, not a reimplementation. */
serverView=.WireUIView~new("MAIL.READER","root")
root=.WireUIElementDefinition~new("ROOT",1,"Panel")
button=.WireUIElementDefinition~new("BUTTON",1,"Button","WorkspaceCommand")
cold=.WireUIElementDefinition~new("COLD",1,"Label")
app=.TestApp~new("MAIL","SESSION","GTK",serverView,.WireUIProjection~new)
call must app~registerWorkspace("MAIL.WORKSPACE")
call must app~publishWorkspaceResult("MAIL.WORKSPACE",200000,.table~new,"RESULT-1")
call must app~setWorkspaceSelection("MAIL.WORKSPACE",0,.array~of("INBOX|4242|8738"))
slots=.table~new; slots["visible"]=.true; slots["enabled"]=.true
call must serverView~createInstance("root",root~definitionKey,slots)
slots=.table~new; slots["action"]="WorkspaceCommand"; slots["workspaceRef"]="MAIL.WORKSPACE"; slots["workspaceContext"]=app~workspaceContext("MAIL.WORKSPACE"); slots["visible"]=.true; slots["enabled"]=.true
call must serverView~createInstance("button",button~definitionKey,slots,"root")
serverView~setActionAvailable("button","WorkspaceCommand",.true)
sink=.ServerSink~new(app)
model=.WireApplicationModel~new
view=.WireCommittedView~new(serverView~viewRef,model,sink)
controller=.WireApplicationController~new(model,view)
port=.WireRendererEventPort~new(controller,model,.nil,view)
actions=.WireEstateActionPort~new(sink,app~applicationId,app~sessionId,app~accessPointId,serverView~viewRef)
model~addBinding(.WireBinding~new("command","button","WorkspaceCommand",actions,"emit"))
manifest=.WireUIDefinitionManifest~new("MAIL","generic",.array~of(root,button,cold))
call check view~applyManifest(.WireUIProtocol~message("UI_DEFINITION_MANIFEST",manifest~asWire)), "actual estate manifest"
do def over .array~of(root,button)
  call check view~installDefinition(.WireUIProtocol~message("UI_DEFINITION",def~asWire)), "actual estate definition"
end
call check view~commitSnapshot(serverView~snapshot), "actual estate snapshot"
event=wire_estate_native_event(port,"button","Click",0,1,0,"unused")
call check port~deliver(event)~items == 1, "action delivered"
call check sink~lastResult~ok, "server accepted current event and workspace result"
call check app~calls == 1, "server behaviour called"
queued=wire_estate_native_event(port,"button","Click",0,1,0,"unused")
/* AUTHORISED cold definition + subsequent patch must wait, not resync. */
r=serverView~createInstancePatch("cold",cold~definitionKey,.table~new,"root"); call must r
call check view~applyPatch(r~value), "cold patch accepted into barrier"
r=serverView~setSlot("cold","visible",.false); call must r
call check view~applyPatch(r~value), "later patch queued"
call check view~revision == 0 & model~element("cold") == .nil, "no premature commit"
call check view~installDefinition(.WireUIProtocol~message("UI_DEFINITION",cold~asWire)), "cold exact definition"
call check view~revision == serverView~revision, "cold patches replay in order"
call check model~elementProperty("cold","visible") == .false, "later patch replayed"
call check queued~renderedRevision == 0 & \view~authorize(queued), "old event cannot inherit new revision"
call check port~deliver(wire_estate_native_event(port,"button","Click",0,1,0,"unused"))~items == 1, "fresh action"
call check sink~lastResult~ok & app~calls == 2, "server accepted second current action"
/* Only the server may certify a fresh business result. */
call must app~publishWorkspaceResult("MAIL.WORKSPACE",200000,.table~new,"RESULT-2")
call check port~deliver(wire_estate_native_event(port,"button","Click",0,1,0,"unused"))~items == 1, "old business context forwarded unchanged"
call check \sink~lastResult~ok & sink~lastResult~code == "WORKSPACE_RESULT_REVISION_MISMATCH", "server rejected stale business context"
call check app~calls == 2, "no stale command behavior"
r=serverView~setSlot("button","workspaceContext",app~workspaceContext("MAIL.WORKSPACE")); call must r
call check view~applyPatch(r~value), "server republishes current workspace context"
call check port~deliver(wire_estate_native_event(port,"button","Click",0,1,0,"unused"))~items == 1, "new command"
call check sink~lastResult~ok & app~calls == 3, "server accepted refreshed context"
obsDef=.WireUIObservationDefinition~new("message.opened",1,"MAIL_FOCUS",.array~of("subjectIdentity"))
call must app~registerObservationDefinition(obsDef)
sub=.WireUISubscription~new("MAIL.OBS",1,"Mail focus","POLICY.MAIL")
call check sub~addObservation(obsDef~exactKey), "bind observation"
app~addSubscription(sub)
call must app~activateSubscription("MAIL.OBS")
r=app~observationPlanMessage("MAIL.OBS"); call must r
obs=.WireObservationSubscription~new(sink)
call check obs~install(r~value), "actual observation plan installed"
factory=.Payload~new
call check \obs~emit("MAIL.OBS","scroll.depth",factory), "disabled is silent"
call check factory~calls == 0, "lazy factory"
call check obs~emit("MAIL.OBS","message.opened",factory), "authorised observation"
call check sink~lastResult~ok, "actual server accepted observation"
call check app~drainObservations~items == 1, "one factual server observation"
/* A real gap requests resync instead of committing fabricated state. */
patch=.WireUIProtocol~message("UI_VIEW_PATCH")
patch["viewRef"]=view~viewRef; patch["previousRevision"]=view~revision+2; patch["newRevision"]=view~revision+3; patch["operations"]=.array~new
call check \view~applyPatch(patch), "gap rejected"
call check \view~ready & sink~lastResult~code == "RESYNC_SNAPSHOT", "actual server resync response"
say "PASS actual estate Wire UI server v0.17 action/observation/resync roundtrip; cold barrier and stale business authority"
exit 0
must: procedure
  use strict arg r
  if \r~ok then do; say "FAIL server" r~code r~detail; exit 1; end
  return
check: procedure
  use strict arg ok,msg
  if \ok then do; say "FAIL" msg; exit 1; end
  return
::class TestApp subclass WireUIApplication
::method init
  expose calls
  forward class (super) continue
  calls=0
::attribute calls get
::method dispatchSemanticAction
  expose calls
  use strict arg action,message
  calls+=1
  return .WireUIResult~success(action)
::class ServerSink
::method init
  expose app
  use strict arg app
::attribute lastResult get
::method sendMessage
  expose app lastResult
  use strict arg m
  lastResult=app~receive(m)
  return lastResult~ok
::class Payload
::method init
  expose calls
  calls=0
::attribute calls get
::method payload
  expose calls
  calls+=1
  p=.table~new; p["subjectIdentity"]="INBOX|4242|8738"; return p
::requires "WireUIAll.cls"
::requires "../rexx/WireApplicationModel.cls"
::requires "../rexx/WireApplicationController.cls"
::requires "../rexx/WireCommittedView.cls"
::requires "../rexx/WireRendererEventPort.cls"
::requires "../rexx/WireObservationSubscription.cls"
::requires "../rexx/WireEstateActionPort.cls"
::requires "../rexx/WireBinding.cls"

::routine wire_estate_native_event external "LIBRARY wire_estate_native_probe wire_estate_native_event"
