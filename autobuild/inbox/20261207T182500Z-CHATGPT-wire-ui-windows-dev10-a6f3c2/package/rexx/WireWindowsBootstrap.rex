/* Windows qualification entrypoint.
 * dev8 exercises destruction/recreation of the native projection while this
 * resident model remains alive. F5 never enters application behaviour.
 * dev7 adds an explicit authoritative Snapshot request used at renderer startup
 * and after projection replacement. No synthetic application event is required.
 * dev5 keeps the semantic application model resident in the embedded ooRexx
 * interpreter. Native controls are projections; the model is authoritative.
 */
use strict arg source, trigger, detailKey = "", detailValue = "", renderedRevision = ""

modelKey = "WIRE.WINDOWS.QUALIFICATION.MODEL"
if .environment~hasIndex(modelKey) then do
    model = .environment[modelKey]
end
else do
    model = .WireApplicationModel~new
    status = .WireSemanticElement~new("status", "Label")
    status~setProperty("text", "Ready")
    model~addElement("status", status)
    heading = .WireSemanticElement~new("heading", "Label")
    heading~setProperty("text", "Same Wire application. Native Windows renderer.")
    model~addElement("heading", heading)
    button = .WireSemanticElement~new("qualifyButton", "Button")
    button~setProperty("text", "Run ooRexx Wire event")
    button~setProperty("activationCount", 0)
    model~setRevision(0)
    model~addElement("qualifyButton", button)
    lifecycle = .WireSemanticElement~new("lifecycleHint", "Label")
    lifecycle~setProperty("text", "Press F5 to destroy and recreate only the Windows projection")
    model~addElement("lifecycleHint", lifecycle)
    messageList = .WireSemanticElement~new("messageList", "VirtualList")
    messageList~setProperty("itemCount", 200000)
    model~addElement("messageList", messageList)
    target = .WireWindowsQualificationBehaviour~new
    model~addBinding(.WireBinding~new("windows.qualify", "qualifyButton", "Click", target, "onEvent"))
    .environment[modelKey] = model
end

/* Projection lifecycle is not an application click.  Snapshot asks the resident
 * model for its current authoritative state without invoking any binding. */
if source == "WIRE.SYSTEM" & trigger == "Snapshot" then do
    return "WIRE_REVISION|" || model~revision || x2c("0A") || -
           "WIRE_STATE|heading|text|" || model~elementProperty("heading", "text") || x2c("0A") || -
           "WIRE_STATE|status|text|" || model~elementProperty("status", "text") || x2c("0A") || -
           "WIRE_STATE|qualifyButton|text|" || model~elementProperty("qualifyButton", "text") || x2c("0A") || -
           "WIRE_STATE|lifecycleHint|text|" || model~elementProperty("lifecycleHint", "text") || x2c("0A") || -
           "WIRE_STATE|messageList|itemCount|" || model~elementProperty("messageList", "itemCount")
end


/* An action may not be re-stamped with the latest model revision. */
if renderedRevision == "" then return "WIRE_ACTION_REJECTED"
if renderedRevision \== model~revision then return "WIRE_ACTION_REJECTED"

/* dev9: the renderer requests only a bounded visible window.  It never receives
 * a callback capable of traversing application backing state. */
if source == "messageList" & trigger == "RangeRequested" then do
    if detailKey <> "range" then return "WIRE_RANGE_REJECTED"
    parse var detailValue start "," count
    if \datatype(start, "W") | \datatype(count, "W") then return "WIRE_RANGE_REJECTED"
    if start < 0 | count < 1 | count > 100 then return "WIRE_RANGE_REJECTED"
    total = model~elementProperty("messageList", "itemCount")
    if start >= total then count = 0
    else if start + count > total then count = total - start
    answer = "WIRE_RANGE|messageList|" || model~revision || "|" || start || "|" || count || "|" || total
    do offset = 0 to count - 1
        n = start + offset + 1
        stableId = "mailbox:inbox:uidvalidity:1:uid:" || n
        answer ||= x2c("0A") || "WIRE_ROW|messageList|" || offset || "|" || c2x(stableId) || -
                  "|" || c2x("sender" || n || "@example.test") || "|" || c2x("Message " || n) || "|" || c2x("2026-09-28")
    end
    return answer
end

if source == "messageList" & trigger == "SelectionChanged" then do
    if detailKey \== "identity" | detailValue == "" then return "WIRE_ACTION_REJECTED"
    prefix = "mailbox:inbox:uidvalidity:1:uid:"
    if left(detailValue, length(prefix)) \== prefix then return "WIRE_ACTION_REJECTED"
    uid = substr(detailValue, length(prefix)+1)
    if \datatype(uid, "W") then return "WIRE_ACTION_REJECTED"
    if uid < 1 | uid > model~elementProperty("messageList", "itemCount") then return "WIRE_ACTION_REJECTED"
    model~setElementProperty("status", "text", "Selected " || detailValue)
    model~advanceRevision
    return "WIRE_REVISION|" || model~revision || x2c("0A") || -
           "WIRE_STATE|status|text|" || model~elementProperty("status", "text")
end

context = .directory~new
if detailKey <> "" then context[detailKey] = detailValue
context["renderedRevision"] = renderedRevision
ui = model~ui
event = .WireApplicationEvent~new(source, trigger, context, 0, .nil, ui)
controller = .WireApplicationController~new(model)
results = controller~dispatch(event)
if results~items = 0 then return "WIRE_NO_BINDING"
model~advanceRevision

/* dev6: authoritative state projection.  The renderer receives a revisioned
 * semantic snapshot, not a sequence of native-widget instructions.  Replaying
 * this envelope is sufficient to resynchronise a replacement projection. */
return "WIRE_REVISION|" || model~revision || x2c("0A") || -
       "WIRE_STATE|heading|text|" || model~elementProperty("heading", "text") || x2c("0A") || -
       "WIRE_STATE|status|text|" || model~elementProperty("status", "text") || x2c("0A") || -
       "WIRE_STATE|qualifyButton|text|" || model~elementProperty("qualifyButton", "text") || x2c("0A") || -
       "WIRE_STATE|lifecycleHint|text|" || model~elementProperty("lifecycleHint", "text") || x2c("0A") || -
           "WIRE_STATE|messageList|itemCount|" || model~elementProperty("messageList", "itemCount")

::class WireWindowsQualificationBehaviour public
::method onEvent
  use strict arg event
  button = event~ui~byId("qualifyButton")
  count = button~getProperty("activationCount")
  if count == .nil then count = 0
  count += 1
  button~setProperty("activationCount", count)
  event~ui~byId("status")~text = "ooRexx handled " || event~source || "." || event~trigger || -
      " - semantic activation " || count
  if count = 1 then button~text = "Run it again"
  else button~text = "Run it again (" || count || ")"
  return .true

::requires "WireApplicationEvent.cls"
::requires "WireBinding.cls"
::requires "WireApplicationController.cls"
::requires "WireApplicationModel.cls"
::requires "WireSemanticElement.cls"
