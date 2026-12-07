/* Per-view authority for the WIRE-UI/0.1 renderer boundary.
 * The authenticated session feeds manifests, definitions, snapshots and patches.
 * It is not a second application/server or a resource publisher. */
::options digits 20
::class WireCommittedView public
::method init
  expose viewRef model sink resources manifest definitions instances revision ready pending
  use strict arg viewRef, model, sink, resources = .nil
  manifest = .table~new
  definitions = .table~new
  instances = .table~new
  revision = -1
  ready = .false
  pending = .queue~new
::attribute viewRef get
::attribute revision get
::attribute ready get
::method applyManifest
  expose manifest definitions instances ready
  use strict arg message
  if \self~envelope(message, "UI_DEFINITION_MANIFEST") then return .false
  next = .table~new
  do entry over message["definitions"]
    key = self~definitionKey(entry["id"], entry["version"])
    if key == .nil | entry["contentAddress"] == .nil | entry["contentAddress"] == "" then return .false
    if next~hasIndex(key) then return .false
    next[key] = entry["contentAddress"]
  end
  manifest = next
  invalid = .false
  do key over definitions~allIndexes
    if \manifest~hasIndex(key) then definitions~remove(key)
    else if manifest[key] \== definitions[key]["contentAddress"] then definitions~remove(key)
  end
  do id over instances~allIndexes
    if \definitions~hasIndex(instances[id]["definitionKey"]) then invalid = .true
  end
  if invalid & ready then self~fault("COMMITTED_VIEW_DEAUTHORISED")
  if ready then self~drain
  return .true
::method installDefinition
  expose manifest definitions resources
  use strict arg definition
  if \self~envelope(definition, "UI_DEFINITION") then return .false
  key = self~definitionKey(definition["definitionId"], definition["version"])
  if key == .nil then return .false
  if definition["definitionKey"] \== key then return .false
  if \manifest~hasIndex(key) then return .false
  if manifest[key] \== definition["contentAddress"] then return .false
  if definitions~hasIndex(key) then return .WireValueSnapshot~same(definitions[key], definition)
  if definition~hasIndex("resourceBindings") then do
    if resources == .nil then return .false
    do binding over definition["resourceBindings"]
      if resources~require(binding) == .nil then return .false
    end
  end
  definitions[key] = .WireValueSnapshot~copyValue(definition)
  self~drain
  return .true
::method commitSnapshot
  expose viewRef instances revision ready pending
  use strict arg snapshot
  if \self~envelope(snapshot, "UI_VIEW_SNAPSHOT") then return .false
  if snapshot["viewRef"] \== viewRef then return .false
  nextRevision = snapshot["revision"]
  if \self~validRevision(nextRevision) then return .false
  if nextRevision < revision then return .false
  next = .table~new
  do instance over snapshot["instances"]
    if \self~validInstance(instance, next) then return .false
    next[instance["instanceId"]] = .WireValueSnapshot~copyValue(instance)
  end
  /* Only commit after every instance has a valid exact definition. */
  ready = .false
  signal on any name projectionFault
  self~projectSnapshot(snapshot["instances"])
  instances = next
  revision = nextRevision
  ready = .true
  pending = .queue~new
  return .true
projectionFault:
  self~fault("PROJECTION_FAILED")
  return .false
::method applyPatch
  expose viewRef revision ready pending
  use strict arg patch
  if \self~envelope(patch, "UI_VIEW_PATCH") then return .false
  if patch["viewRef"] \== viewRef | \ready then return .false
  from = patch["previousRevision"]; to = patch["newRevision"]
  if \self~validRevision(from) | \self~validRevision(to) then return self~fault("REVISION_GAP")
  expected = revision
  if pending~items > 0 then expected = pending[pending~items]["newRevision"]
  if from \= expected | to \= from + 1 then return self~fault("REVISION_GAP")
  if pending~items >= 64 then return self~fault("DEFINITION_BARRIER_LIMIT")
  pending~queue(.WireValueSnapshot~copyValue(patch))
  return self~drain
::method drain private
  expose pending ready instances revision manifest definitions
  if \ready then return .true
  do while pending~items > 0
    patch = pending[1]
    next = .WireValueSnapshot~copyValue(instances)
    do op over patch["operations"]
      select
        when op["op"] == "CREATE_INSTANCE" then do
          item = op["instance"]
          key = item["definitionKey"]
          if \manifest~hasIndex(key) then return self~fault("DEFINITION_NOT_AUTHORISED")
          /* Cold exact definition. Queue remains intact; no false resync. */
          if \definitions~hasIndex(key) then return .true
          if \self~validInstance(item, next) then return self~fault("INVALID_INSTANCE")
          next[item["instanceId"]] = .WireValueSnapshot~copyValue(item)
        end
        when op["op"] == "SET_SLOT" then do
          id = op["instanceId"]
          if \next~hasIndex(id) then return self~fault("UNKNOWN_INSTANCE")
          if op["slot"] == "definitionKey" then return self~fault("INVALID_SLOT")
          next[id]["slots"][op["slot"]] = .WireValueSnapshot~copyValue(op["value"])
        end
        otherwise return self~fault("UNSUPPORTED_PATCH")
      end
    end
    ready = .false
    signal on any name projectionFault
    do op over patch["operations"]
      if op["op"] == "CREATE_INSTANCE" then self~projectInstance(op["instance"])
      else self~projectSlot(op["instanceId"], op["slot"], op["value"])
    end
    instances = next
    revision = patch["newRevision"]
    pending~pull
    ready = .true
  end
  return .true
projectionFault:
  return self~fault("PROJECTION_FAILED")
::method semanticAction
  expose instances
  use strict arg source, trigger
  if self~eventEvidence(source) == .nil then return .nil
  if trigger == "Click" then return instances[source]["slots"]["action"]
  return trigger
::method eventEvidence
  expose instances definitions ready revision
  use strict arg source
  if \ready | \instances~hasIndex(source) then return .nil
  instance = instances[source]
  key = instance["definitionKey"]
  if \definitions~hasIndex(key) then return .nil
  slots = instance["slots"]
  if slots~hasIndex("visible") then if \slots["visible"] then return .nil
  if slots~hasIndex("enabled") then if \slots["enabled"] then return .nil
  if slots~hasIndex("workspaceRef") then do
    if slots["workspaceRef"] \== "" then do
      if slots["workspaceContext"] == .nil then return .nil
    end
  end
  d = definitions[key]
  return .array~of(revision, .WireValueSnapshot~copyValue(slots["workspaceContext"]), d["definitionId"], d["version"])
::method authorize
  expose instances definitions
  use strict arg event
  evidence = self~eventEvidence(event~source)
  if evidence == .nil then return .false
  if event~renderedRevision \== evidence[1] | event~definitionId \== evidence[3] | event~definitionVersion \== evidence[4] then return .false
  if \.WireValueSnapshot~same(event~workspaceContext, evidence[2]) then return .false
  slots = instances[event~source]["slots"]
  if slots["action"] == event~trigger then return .true
  if slots["actions"] \== .nil then do action over slots["actions"]
    if action == event~trigger then return .true
  end
  return .false
::method requestResync
  expose ready
  use strict arg event
  if ready then self~fault("STALE_UI_ACTION")
  return .true
::method fault private
  expose ready pending sink viewRef revision
  ready = .false
  pending = .queue~new
  message = .table~new
  message["type"] = "UI_RESYNC_REQUEST"
  message["protocolVersion"] = "WIRE-UI/0.1"
  message["viewRef"] = viewRef
  message["renderedRevision"] = revision
  use strict arg reason
  message["reason"] = reason
  sink~sendMessage(message)
  return .false
::method validInstance private
  expose definitions
  use strict arg instance, prior
  id = instance["instanceId"]
  if id == .nil | id == "" | prior~hasIndex(id) then return .false
  if \definitions~hasIndex(instance["definitionKey"]) then return .false
  if instance["slots"] == .nil then return .false
  parent = instance["parentId"]
  if parent \== .nil & parent \== "" then if \prior~hasIndex(parent) then return .false
  return .true
::method projectSnapshot private
  expose model
  use strict arg rows
  do instance over rows
    self~projectInstance(instance)
  end
::method projectInstance private
  expose model definitions
  use strict arg instance
  id = instance["instanceId"]
  if model~element(id) == .nil then model~addElement(id, .WireElementState~new(id, definitions[instance["definitionKey"]]["primitive"]))
  do slot over instance["slots"]~allIndexes
    self~projectSlot(id, slot, instance["slots"][slot])
  end
::method projectSlot private
  expose model
  use strict arg id, slot, value
  /* Context and action are event authority, not widget properties. */
  if wordpos(slot, "workspaceRef workspaceContext action actions") > 0 then return
  model~setElementProperty(id, slot, value)
::method definitionKey private
  use strict arg id, version
  if id == .nil | version == .nil | id == "" | version == "" then return .nil
  if pos("@", id) > 0 | pos("@", version) > 0 then return .nil
  return id"@"version
::method envelope private
  use strict arg message, kind
  return message["type"] == kind & message["protocolVersion"] == "WIRE-UI/0.1"
::method validRevision private
  use strict arg value
  return datatype(value, "W") & value >= 0
::requires "WireValueSnapshot.cls"
::requires "WireElementState.cls"
