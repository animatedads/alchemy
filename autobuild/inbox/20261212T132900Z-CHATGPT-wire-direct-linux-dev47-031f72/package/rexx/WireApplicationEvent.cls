/* A semantic event freezes wire data at ingress, not at queue-drain time. */
::class WireApplicationEvent public
::method init
  expose source trigger contextData timestamp rendererContext ui renderedRevision workspaceData definitionId definitionVersion
  use strict arg source, trigger, context = .nil, timestamp = 0, rendererContext = .nil, ui = .nil, renderedRevision = .nil, workspaceContext = .nil, definitionId = .nil, definitionVersion = .nil
  if source == "" | trigger == "" then raise syntax 88.900 array("WIRE_EVENT_INVALID", source, trigger)
  if context == .nil then context = .directory~new
  if (definitionId == .nil) \== (definitionVersion == .nil) then raise syntax 88.900 array("WIRE_DEFINITION_ID_VERSION_PAIR_REQUIRED")
  contextData = .WireValueSnapshot~copyValue(context)
  workspaceData = .WireValueSnapshot~copyValue(workspaceContext)
::attribute source get
::attribute trigger get
::method context
  expose contextData
  return .WireValueSnapshot~copyValue(contextData)
::attribute timestamp get
::attribute rendererContext get
::attribute ui get
::attribute renderedRevision get
::method workspaceContext
  expose workspaceData
  return .WireValueSnapshot~copyValue(workspaceData)
::attribute definitionId get
::attribute definitionVersion get
::requires "WireValueSnapshot.cls"
