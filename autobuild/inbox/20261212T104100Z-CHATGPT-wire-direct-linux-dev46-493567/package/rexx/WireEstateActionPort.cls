::class WireEstateActionPort public
::method init
  expose sink applicationId sessionId accessPointId viewRef
  use strict arg sink, applicationId, sessionId, accessPointId, viewRef
::method emit
  expose sink applicationId sessionId accessPointId viewRef
  use strict arg event
  detail = event~context
  if event~workspaceContext \== .nil then detail["workspaceContext"] = event~workspaceContext
  message = .table~new
  message["type"] = "UI_ACTION"
  message["protocolVersion"] = "WIRE-UI/0.1"
  message["applicationId"] = applicationId
  message["sessionId"] = sessionId
  message["accessPointId"] = accessPointId
  message["viewRef"] = viewRef
  message["elementInstance"] = event~source
  message["action"] = event~trigger
  message["renderedRevision"] = event~renderedRevision
  message["detail"] = detail
  return sink~sendMessage(message)
