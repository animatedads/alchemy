parse arg fixtureFile transcriptFile
expectedBackend=value("WIRE_TEST_BACKEND",,"ENVIRONMENT")
if expectedBackend == "" then expectedBackend="headless"
call check wire_estate_backend() == expectedBackend, "loaded expected native backend"
say "Native probe loaded:" wire_estate_backend()
fixture = .JSON~fromJsonFile(fixtureFile)
trace = .array~new
sink = .MemorySink~new
resolver = .PublishedFixture~new(fixture["resourceBinding"]["resourceRef"])
resources = .WireResourcePublicationPort~new(resolver)
model = .WireApplicationModel~new
view = .WireCommittedView~new(fixture["viewRef"], model, sink, resources)
controller = .WireApplicationController~new(model, view)
port = .WireRendererEventPort~new(controller, model, .nil, view)
actionPort = .WireEstateActionPort~new(sink, "MAIL", "SESSION", "GTK", fixture["viewRef"])

manifest = envelope("UI_DEFINITION_MANIFEST")
entries = .array~new
defs = .table~new
do instance over fixture["snapshot"]["instances"]
  key = instance["definitionKey"]
  parse var key id "@" version
  def = envelope("UI_DEFINITION")
  def["definitionKey"] = key; def["definitionId"] = id; def["version"] = version
  def["primitive"] = "Element"
  if id == fixture["definition"]["definitionId"] then do
    def["contentAddress"] = fixture["definition"]["contentAddress"]
    def["resourceBindings"] = .array~of(fixture["resourceBinding"])
  end
  else def["contentAddress"] = "fixture-only:"key
  defs[key] = def
  entry = .table~new; entry["id"] = id; entry["version"] = version; entry["contentAddress"] = def["contentAddress"]
  entries~append(entry)
end
manifest["definitions"] = entries
call check view~applyManifest(manifest), "manifest"
primary = fixture["definition"]["definitionId"]"@"fixture["definition"]["version"]
wrong = .WireValueSnapshot~copyValue(defs[primary]); wrong["contentAddress"] = "not-exact"
call check \view~installDefinition(wrong), "wrong definition address denied"
resolver~valid = .false
call check \view~installDefinition(defs[primary]), "unpublished resource denied"
resolver~valid = .true
call check view~installDefinition(defs[primary]), "exact definition accepted"
r = record("definition.accept"); r["definitionKey"] = primary; r["contentAddress"] = defs[primary]["contentAddress"]; trace~append(r)
r = record("resource.require"); r["definitionKey"] = primary; r["role"] = resolver~role
do k over resolver~lastRef~allIndexes
  r[k] = resolver~lastRef[k]
end
trace~append(r)
do k over defs~allIndexes
  if k \== primary then call check view~installDefinition(defs[k]), "other exact definitions"
end
snapshot = envelope("UI_VIEW_SNAPSHOT"); snapshot["viewRef"] = fixture["viewRef"]; snapshot["revision"] = fixture["snapshot"]["revision"]
snapshot["instances"] = .array~new
do item over fixture["snapshot"]["instances"]
  instance = .table~new; instance["instanceId"] = item["instanceId"]; instance["definitionKey"] = item["definitionKey"]
  slots = .table~new
  do k over item~allIndexes
    if k \== "instanceId" & k \== "definitionKey" then slots[k] = item[k]
  end
  select
    when item["instanceId"] == fixture["collectionEvent"]["instanceId"] then slots["actions"] = .array~of("SelectionChanged","RangeRequested")
    when item["instanceId"] == fixture["workspaceAction"]["instanceId"] then slots["action"] = fixture["workspaceAction"]["semanticAction"]
    when item["instanceId"] == fixture["semanticActivation"]["instanceId"] then slots["action"] = fixture["semanticActivation"]["semanticAction"]
    otherwise nop
  end
  instance["slots"] = slots
  snapshot["instances"]~append(instance)
end
call check view~commitSnapshot(snapshot), "snapshot"
r=record("snapshot.commit"); r["viewRef"]=view~viewRef; r["revision"]=view~revision; trace~append(r)
do i over snapshot["instances"]
  call check model~element(i["instanceId"]) \== .nil, "projected instance"
  r=record("instance.create"); r["instanceId"]=i["instanceId"]; r["definitionKey"]=i["definitionKey"]; trace~append(r)
  s=i["slots"]
  if s["action"] \== .nil then model~addBinding(.WireBinding~new(i["instanceId"],i["instanceId"],s["action"],actionPort,"emit"))
  if s["actions"] \== .nil then do a over s["actions"]
    model~addBinding(.WireBinding~new(i["instanceId"]a,i["instanceId"],a,actionPort,"emit"))
  end
end
old = wire_estate_native_event(port,fixture["workspaceAction"]["instanceId"],"Click",0,1,0,"unused")
call check old~renderedRevision == snapshot["revision"], "captured revision"
do p over fixture["patches"]
  patch = envelope("UI_VIEW_PATCH"); patch["viewRef"] = view~viewRef; patch["previousRevision"] = p["fromRevision"]; patch["newRevision"] = p["toRevision"]
  op=.table~new; op["op"]=p["op"]; op["instanceId"]=p["instanceId"]; op["slot"]=p["slot"]; op["value"]=p["value"]
  patch["operations"]=.array~of(op)
  call check view~applyPatch(patch), "patch"
  r=record("property.set"); r["viewRef"]=view~viewRef; r["fromRevision"]=p["fromRevision"]; r["toRevision"]=view~revision; r["instanceId"]=p["instanceId"]; r["property"]=p["slot"]; r["value"]=model~elementProperty(p["instanceId"],p["slot"]); trace~append(r)
end
call check old~renderedRevision == snapshot["revision"], "queued revision unchanged"
call check \view~authorize(old), "stale event denied"
call check \view~authorize(.WireApplicationEvent~new("messages","SelectionChanged")), "untagged event denied"
rr=fixture["rangeRequest"]
e=wire_estate_native_event(port,rr["instanceId"],"RangeRequested",rr["start"],rr["count"],0,"unused")
call check port~deliver(e)~items == 1, "range dispatch"
m=sink~last
call check m["detail"]["count"] == rr["count"], "bounded count transmitted"
call check port~captureRange(rr["instanceId"],0,513) == .nil, "oversized range denied"
r=record("collection.range-request"); r["instanceId"]=m["elementInstance"]; r["start"]=m["detail"]["start"]; r["count"]=m["detail"]["count"]; trace~append(r)
/* Native callback maps visible ordinal to stable application identity. */
ce=fixture["collectionEvent"]
e=wire_estate_native_event(port,ce["instanceId"],ce["semanticAction"],rr["start"],rr["count"],ce["nativeVisibleOrdinal"],ce["stableIdentity"])
call check port~deliver(e)~items == 1, "selection dispatched"
m=sink~last
r=record("collection.select"); r["instanceId"]=m["elementInstance"]; r["identity"]=m["detail"]["identity"]; trace~append(r)
trace~append(actionRecord(m))
wa=fixture["workspaceAction"]
e=wire_estate_native_event(port,wa["instanceId"],"Click",0,1,0,"unused")
wc=e~workspaceContext; wc["futureEvidence"]["opaque"]="mutated"
call check e~workspaceContext["futureEvidence"]["opaque"] == "kept", "capture is immutable"
call check port~deliver(e)~items == 1, "workspace dispatched"
trace~append(actionRecord(sink~last))
act=fixture["semanticActivation"]
call check port~deliver(wire_estate_native_event(port,act["instanceId"],"Click",0,1,0,"unused"))~items == 1, "semantic activation"
trace~append(actionRecord(sink~last))

obs = .WireObservationSubscription~new(sink)
plan = envelope("OBSERVATION_PLAN"); plan["subscription"]=fixture["observationPlan"]["subscriptionId"]; plan["revision"]=1
plan["points"]=.array~new
do pointId over fixture["observationPlan"]["enabled"]
  point=.table~new; point["id"]=pointId; point["purpose"]="MAIL_SERVICE_CONTEXT"; point["evidenceStrength"]="CLIENT_APPLICATION_ASSERTED"; point["allowedFields"]=.array~of("subjectIdentity"); plan["points"]~append(point)
end
call check obs~install(plan), "observation plan"
r=record("observation.subscription"); r["subscriptionId"]=plan["subscription"]; r["enabled"]=fixture["observationPlan"]["enabled"]; trace~append(r)
factory=.PayloadFactory~new(map("subjectIdentity",ce["stableIdentity"]))
do name over fixture["observationPlan"]["disabled"]
  call check \obs~emit(plan["subscription"],name,factory), "disabled observation"
end
call check factory~calls == 0, "disabled observation never constructs payload"
call check obs~emit(plan["subscription"],plan["points"][1]["id"],factory), "positive observation"
m=sink~last
r=record("observation.emit"); r["subscriptionId"]=m["subscription"]; r["event"]=m["point"]; r["subjectIdentity"]=m["observation"]["subjectIdentity"]; trace~append(r)
bad=.PayloadFactory~new(map("unapproved","x"))
call check \obs~emit(plan["subscription"],plan["points"][1]["id"],bad), "unapproved observation field"
obs~revoke(plan["subscription"])
call check \obs~emit(plan["subscription"],plan["points"][1]["id"],factory), "revoked observation"
queued=wire_estate_native_event(port,ce["instanceId"],ce["semanticAction"],rr["start"],rr["count"],ce["nativeVisibleOrdinal"],ce["stableIdentity"])
nextManifest=.WireValueSnapshot~copyValue(manifest); nextManifest["definitions"]=.array~new
do entry over entries
  if entry["id"]"@"entry["version"] \== primary then nextManifest["definitions"]~append(entry)
end
call check view~applyManifest(nextManifest), "deauthorise committed instance"
call check \view~ready, "deauthorisation closes entire view"
n=sink~count
call check port~deliver(queued)~items == 0, "queued revoked event cannot dispatch"
call check sink~count == n, "no queued action or resync storm"
m=sink~last
r=record("definition.deauthorised"); r["definitionKey"]=fixture["deauthorisation"]["definitionKey"]; r["committedInstanceId"]=queued~source; r["actionsBlocked"]=.JsonBoolean~true; trace~append(r)
r=record("resync.request"); r["viewRef"]=m["viewRef"]; r["reason"]=m["reason"]; trace~append(r)
call check m["reason"] == "COMMITTED_VIEW_DEAUTHORISED", "resync reason"
.JSON~toJsonFile(transcriptFile,trace)
say "PASS executable estate view: exact identities, captured revision, immutable context, bounded demand, positive observations, revocation"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  return
envelope: procedure
  use strict arg kind
  m=.table~new; m["type"]=kind; m["protocolVersion"]="WIRE-UI/0.1"; return m
record: procedure
  use strict arg kind
  m=.table~new; m["op"]=kind; return m
map: procedure
  use strict arg key,val
  m=.table~new; m[key]=val; return m
actionRecord: procedure
  use strict arg m
  r=record("action.emit"); r["viewRef"]=m["viewRef"]; r["sourceId"]=m["elementInstance"]; r["action"]=m["action"]; r["renderedRevision"]=m["renderedRevision"]; r["detail"]=m["detail"]
  return r

::class MemorySink
::method init
  expose messages
  messages=.array~new
::method sendMessage
  expose messages
  use strict arg message
  messages~append(message)
  return .true
::method last
  expose messages
  return messages[messages~items]
::method count
  expose messages
  return messages~items
::class PublishedFixture
::method init
  expose publishedRef valid
  use strict arg publishedRef
  valid=.true
::attribute valid
::attribute role get
::attribute lastRef get
::method resolve
  expose publishedRef valid lastRef role
  use strict arg lastRef,role
  publication=.table~new
  publication["resourceRef"]=publishedRef
  publication["verified"]=valid
  publication["published"]=valid
  return publication
::class PayloadFactory
::method init
  expose data calls
  use strict arg data
  calls=0
::attribute calls get
::method payload
  expose data calls
  calls+=1
  return data
::requires "../rexx/WireApplicationModel.cls"
::requires "../rexx/WireApplicationController.cls"
::requires "../rexx/WireCommittedView.cls"
::requires "../rexx/WireRendererEventPort.cls"
::requires "../rexx/WireResourcePublicationPort.cls"
::requires "../rexx/WireObservationSubscription.cls"
::requires "../rexx/WireEstateActionPort.cls"
::requires "../rexx/WireBinding.cls"

::routine wire_estate_native_event external "LIBRARY wire_estate_native_probe wire_estate_native_event"

::routine wire_estate_backend external "LIBRARY wire_estate_native_probe wire_estate_backend"
