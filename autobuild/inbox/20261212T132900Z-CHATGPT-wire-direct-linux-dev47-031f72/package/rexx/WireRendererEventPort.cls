/* A native callback calls capture synchronously. Delivery may occur later.
 * When attached to a committed view, the view alone supplies authority. */
::options digits 21
::class WireRendererEventPort public
::method init
  expose controller model scopes view
  use strict arg controller, model, scopes = .nil, view = .nil
::method capture
  expose model scopes view
  use strict arg source, trigger, detail = .nil, rendererContext = .nil, renderedRevision = .nil, workspaceContext = .nil, definitionId = .nil, definitionVersion = .nil
  context = detail
  if context == .nil then context = .table~new
  if \context~isA(.MapCollection) then return .nil
  if \self~validDetail(trigger, context) then return .nil
  if view \== .nil then do
    do key over context~allIndexes
      if wordpos(key, "workspaceContext renderedRevision definitionId definitionVersion rowOrdinal gtkWidget") > 0 then return .nil
    end
    if renderedRevision \== .nil | workspaceContext \== .nil | definitionId \== .nil | definitionVersion \== .nil then raise syntax 88.900 array("WIRE_VIEW_OWNS_EVENT_EVIDENCE")
    evidence = view~eventEvidence(source)
    if evidence == .nil then return .nil
    renderedRevision = evidence[1]
    workspaceContext = evidence[2]
    definitionId = evidence[3]
    definitionVersion = evidence[4]
  end
  ui = model~ui
  if scopes \== .nil then do
    /* A scoped port does not silently grant unrestricted access to unknown IDs. */
    if scopes~hasIndex(source) then ui = model~scopedUI(scopes[source])
    else ui = model~scopedUI(.directory~new)
  end
  return .WireApplicationEvent~new(source, trigger, context, 0, rendererContext, ui, renderedRevision, workspaceContext, definitionId, definitionVersion)
::method captureNative
  expose view
  use strict arg source, trigger, detail = .nil
  if view \== .nil then do
    trigger = view~semanticAction(source, trigger)
    if trigger == .nil then return .nil
  end
  return self~capture(source, trigger, detail)
::method captureRange
  use strict arg source, start, count, rendererContext = .nil
  detail = .table~new
  detail["start"] = start
  detail["count"] = count
  return self~capture(source, "RangeRequested", detail, rendererContext)
/* One contract for native capture, explicit capture and dispatch. */
::method validDetail private
  use strict arg trigger, detail
  select
    when trigger == "RangeRequested" then do
      if detail~items \= 2 then return .false
      if \detail~hasIndex("start") | \detail~hasIndex("count") then return .false
      start = detail["start"]; count = detail["count"]
      if \self~unsignedDecimal(start) | \self~unsignedDecimal(count) then return .false
      if start > 18446744073709551615 | count < 1 | count > 512 then return .false
    end
    when trigger == "SelectionChanged" then do
      if detail~items \= 1 | \detail~hasIndex("identity") then return .false
      identity = detail["identity"]
      if \identity~isA(.String) then return .false
      if identity == "" then return .false
    end
    otherwise nop
  end
  return .true
::method unsignedDecimal private
  use strict arg value
  if \value~isA(.String) then return .false
  if length(value) = 0 | length(value) > 20 then return .false
  return verify(value, "0123456789") = 0
::method deliver
  expose controller
  use strict arg event
  if event == .nil then return .array~new
  return controller~dispatch(event)
::method dispatch
  use strict arg source, trigger, detailKey = "", detailValue = .nil, rendererContext = .nil, renderedRevision = .nil, workspaceContext = .nil, definitionId = .nil, definitionVersion = .nil
  context = .table~new
  if detailKey \== "" then context[detailKey] = detailValue
  event = self~capture(source, trigger, context, rendererContext, renderedRevision, workspaceContext, definitionId, definitionVersion)
  return self~deliver(event)
::requires "WireApplicationEvent.cls"
