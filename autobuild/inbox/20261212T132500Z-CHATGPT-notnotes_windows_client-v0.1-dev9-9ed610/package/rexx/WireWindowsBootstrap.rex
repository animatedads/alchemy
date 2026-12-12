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
    heading~setProperty("text", "NotNotes / Documents / Reports / Approvals / Help Desk")
    model~addElement("heading", heading)
    button = .WireSemanticElement~new("qualifyButton", "Button")
    button~setProperty("text", "Ask NotNotes")
    button~setProperty("activationCount", 0)
    model~setRevision(0)
    model~addElement("qualifyButton", button)
    lifecycle = .WireSemanticElement~new("lifecycleHint", "Label")
    lifecycle~setProperty("text", "Press F5 to destroy and recreate only the Windows projection")
    model~addElement("lifecycleHint", lifecycle)
    messageList = .WireSemanticElement~new("messageList", "VirtualList")
    messageList~setProperty("itemCount", 0)
    model~addElement("messageList", messageList)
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
    return "WIRE_RANGE_REJECTED" /* no backing collection in this smoke client */
end

/* The intention service is an application authority, not a renderer service.
 * A failed dependency closure is reported rather than silently substituting
 * the old synthetic button demonstration. */
if source == "qualifyButton" & trigger == "Click" then do
    if detailKey <> "text" then return "WIRE_INTENTION_REJECTED"
    sessionKey = "NOTNOTES.WINDOWS.HELPDESK.SESSION"
    if .environment~hasIndex(sessionKey) then session = .environment[sessionKey]
    else do
        dataRoot = value("NOTNOTES_DATA_ROOT", , "ENVIRONMENT")
        if dataRoot = "" then return "WIRE_INTENTION_ERROR: Set NOTNOTES_DATA_ROOT to a writable persistent directory"
        session = .InitechHelpDeskSession~new(dataRoot, "windows")
        .environment[sessionKey] = session
    end
    reply = session~handle(detailValue)
    replyText = reply["TEXT"]
    replyText = changestr("|", replyText, "/")
    replyText = changestr(x2c("0D"), replyText, " ")
    replyText = changestr(x2c("0A"), replyText, " ")
    model~setElementProperty("status", "text", replyText)
    model~advanceRevision
    return "WIRE_REVISION|" || model~revision || x2c("0A") || -
           "WIRE_STATE|status|text|" || replyText
end
return "WIRE_NO_BINDING"

::requires "InitechHelpDesk.cls"

::requires "WireApplicationEvent.cls"
::requires "WireBinding.cls"
::requires "WireApplicationController.cls"
::requires "WireApplicationModel.cls"
::requires "WireSemanticElement.cls"
