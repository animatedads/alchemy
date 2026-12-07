/* Real Server v0.17 objects; adapter consumes canonical .table messages. */
fixture=.WireWindowsEstateFixture~new
app=fixture~app; bridge=fixture~bridge; view=fixture~view
call check fixture~connect,"hello -> manifest -> deferred snapshot -> exact definitions"
call check bridge~revision==view~revision,"revision committed"
call check pos("inspect|BUTTON|workspace|",bridge~layout)>0,"native definition plan"
call check pos("WIRE_STATE|inspect|text|Inspect selected rows",bridge~stateEnvelope)>0,"native state"
rev=bridge~revision
a=bridge~captureAction("inspect","Click",rev)
call check a\==.nil,"capture action"
call check a["type"]=="UI_ACTION" & a["action"]=="WORKSPACE.INSPECT","canonical action"
ctx=a["detail"]["workspaceContext"]
call check ctx["selectedIds"][1]=="INBOX|4242|8738","stable server identity"
call check ctx["futureEvidence"]["opaque"]=="preserve exact nested evidence","opaque deep field"
call check ctx["resultRevision"]==app~workspaceContext("POSITIONS")["resultRevision"],"result revision"
/* A captured action is immutable across new server projection. */
queued=bridge~captureAction("inspect","Click",rev)
r=app~receive(a); call check r~ok,"real server accepted current workspace action"
call check bridge~accept(r~value),"apply real server patch"
call check bridge~revision==rev+1,"patch advanced"
r=app~receive(queued); call check \r~ok & r~code=="STALE_UI_ACTION","server stale rejection"
call check bridge~captureAction("inspect","Click",rev)==.nil,"native stale fenced"
/* A server policy denial stays authoritative. */
fixture~policy~allowed=.false
a=bridge~captureAction("inspect","Click",bridge~revision)
r=app~receive(a); call check \r~ok & r~code=="ACTION_GUARD_REJECTED","server guard denial"
fixture~policy~allowed=.true
/* Positive-list observation: no unknown point or extra fields. */
payload=.table~new; payload["elementInstance"]="inspect"
rev=bridge~revision
call check bridge~captureObservation("WINDOWS.VIEW","pointer.hover",rev,payload)==.nil,"unsubscribed point"
obs=bridge~captureObservation("WINDOWS.VIEW","WINDOWS_ACTION_ACTIVATED",rev,payload)
call check obs\==.nil,"authorised observation"
r=app~receive(obs); call check r~ok & r~code=="INTERACTION_OBSERVATION_ACCEPTED","server accepted observation"
payload["privateText"]="must not send"
call check bridge~captureObservation("WINDOWS.VIEW","WINDOWS_ACTION_ACTIVATED",rev,payload)==.nil,"extra observation field"
call check app~drainObservations~items==1,"only factual positive-list event"
/* Server manifest removes committed definitions: disable capture immediately. */
call check app~deactivateSubscription("WINDOWS.VIEW")~ok,"deactivate subscription"
call check app~refreshDefinitionManifest(.true)~ok,"server refresh manifest"
do m over app~drainOutbound
  call check \bridge~accept(m),"deauthorisation rejects committed view"
end
call check bridge~faultCode=="COMMITTED_VIEW_DEAUTHORISED","deauthorisation reason"
call check bridge~blocked & bridge~layout=="","no stale native materialisation"
call check bridge~captureAction("inspect","Click",rev)==.nil,"deauthorised action blocked"
call check bridge~captureObservation("WINDOWS.VIEW","WINDOWS_ACTION_ACTIVATED",rev,payload)==.nil,"deauthorised observation blocked"
out=bridge~drainOutbound
call check out~items==1 & out[1]["type"]=="UI_RESYNC_REQUEST","exact resync request"
call check \bridge~accept(app~snapshot),"snapshot cannot reauthorise removed definition"
call check bridge~drainOutbound~items==0,"coalesced faults"
/* New actual server: hold all definitions until after the next view patch. */
fixture=.WireWindowsEstateFixture~new; app=fixture~app; bridge=fixture~bridge; view=fixture~view
call check app~receive(bridge~hello)~ok,"second hello"
do m over app~drainOutbound; call check bridge~accept(m),"cold message"; end
call check bridge~blocked & bridge~revision==-1,"cold snapshot blocked"
call check bridge~captureAction("inspect","Click",view~revision)==.nil,"cold action blocked"
r=view~setSlot("status","text","queued server patch")
call check r~ok & bridge~accept(r~value),"queue server patch while cold"
call check bridge~blocked,"patch cannot overtake cold snapshot"
do m over bridge~drainOutbound; call check app~receive(m)~ok,"request exact definitions"; end
defs=app~drainOutbound
do m over defs; call check bridge~accept(m),"exact definition"; end
call check \bridge~blocked & bridge~revision==view~revision,"cold barrier replayed in order"
call check pos("queued server patch",bridge~stateEnvelope)>0,"queued patch committed"
/* Repeat same identity/address, altered content: never mutate cache. */
m=defs[1]; m["primitive"]="UNQUALIFIED_PRIMITIVE"
call check \bridge~accept(m),"immutable definition rejected"
call check bridge~faultCode=="DEFINITION_IMMUTABILITY_VIOLATION","immutable reason"
/* Resource-bound definition must not be projected as local copy. */
fixture=.WireWindowsEstateFixture~new; app=fixture~app; bridge=fixture~bridge
call check app~receive(bridge~hello)~ok,"third hello"
do m over app~drainOutbound; call check bridge~accept(m),"resource cold message"; end
do m over bridge~drainOutbound; call check app~receive(m)~ok,"resource definition request"; end
defs=app~drainOutbound; m=defs[1]
m["contentAddress"]="incorrect"
call check \bridge~accept(m),"mismatched exact address blocked"
call check bridge~faultCode=="DEFINITION_ADDRESS_MISMATCH","address reason"
fixture=.WireWindowsEstateFixture~new; app=fixture~app; bridge=fixture~bridge
call check app~receive(bridge~hello)~ok,"fourth hello"
do m over app~drainOutbound; call check bridge~accept(m),"resource cold message"; end
do m over bridge~drainOutbound; call check app~receive(m)~ok,"resource definition request"; end
defs=app~drainOutbound; m=defs[1]
metadata=.table~new; bindings=.table~new; bindings["text"]="published-resource"; metadata["resourceBindings"]=bindings; m["metadata"]=metadata
call check \bridge~accept(m),"unsupported resource binding blocked"
call check bridge~faultCode=="RESOURCE_AUTHORITY_UNAVAILABLE","resource reason"
call check bridge~layout=="","no fallback copy"
say "PASS real estate v0.17 server manifest, workspace action/revision, guard, observation, cold barrier, deauthorisation, immutable definitions, resource rejection"
exit 0
check:
  use strict arg ok,what
  if \ok then do; say "FAIL" what; exit 1; end
  return
::requires "WireWindowsEstateFixture.cls"
