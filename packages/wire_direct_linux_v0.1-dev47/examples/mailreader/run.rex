/* Runnable ordinary ooRexx application. No native handles or toolkit API. */
parse arg definition mode
if definition == "" then definition = "examples/mailreader/mailreader.xml"
if mode == "" then mode = "gtk4"
app = .MailApplication~new
rc = wire_host_run(definition, app, mode)
if rc \= 0 then exit rc
if mode == "headless-test" then do
  if app~lastIdentity \== "message:199999" then exit 1
  if app~messages~largestRequest > 100 then exit 2
  if app~messages~bodyReads \= 1 then exit 3
  say "ooRexx MailReader host PASS stable identity="app~lastIdentity "max range="app~messages~largestRequest
end
exit 0

::requires "WireElementState.cls"
::requires "WireApplicationModel.cls"
::requires "WireBinding.cls"
::requires "WireApplicationController.cls"
::requires "WireRendererEventPort.cls"
::requires "WireHostEffects.cls"
::requires "wire_application_host" library

::class MailApplication
::method init
  expose sources port projection messages lastIdentity
  model = .WireApplicationModel~new
  model~addElement("messages", .WireElementState~new("messages", "VirtualList"))
  model~addElement("folders", .WireElementState~new("folders", "VirtualList"))
  model~addElement("message", .WireElementState~new("message", "Document"))
  projection = .WireHostEffects~new
  model~projection = projection
  messages = .MailRows~new(200000, "message")
  sources = .directory~new
  sources["messages"] = messages
  sources["folders"] = .MailRows~new(12, "folder")
  allowed = .directory~new
  allowed["message"] = .true
  scopes = .directory~new
  scopes["messages"] = allowed
  model~addBinding(.WireBinding~new("mail.select", "messages", "SelectionChanged", self, "selectionChanged"))
  model~addBinding(.WireBinding~new("mail.range", "messages", "RangeRequested", self, "rangeRequested"))
  controller = .WireApplicationController~new(model)
  port = .WireRendererEventPort~new(controller, model, scopes)
  lastIdentity = ""
::attribute sources get
::attribute port get
::attribute projection get
::attribute messages get
::attribute lastIdentity get
::method selectionChanged
  expose messages lastIdentity
  use strict arg event
  lastIdentity = event~context["identity"]
  event~ui~byId("message")~value = messages~message(lastIdentity)
  return .true
::method rangeRequested
  expose projection
  use strict arg event
  return projection~requestRange(event~source, event~context["start"], event~context["count"])

::class MailRows
::method init
  expose count prefix largestRequest bodyReads
  use strict arg count, prefix
  largestRequest = 0
  bodyReads = 0
::attribute count get
::attribute largestRequest get
::attribute bodyReads get
::method range
  expose count prefix largestRequest
  use strict arg start, requested
  largestRequest = max(largestRequest, requested)
  if requested > 100 then raise syntax 88.900 array("MAIL_WINDOW_TOO_LARGE")
  rows = .array~new
  do n = start for min(requested, max(0, count-start))
    row = .directory~new
    row["IDENTITY"] = n
    row["STABLEID"] = prefix||":"||n
    row["FROM"] = "sender@example.invalid"
    row["SUBJECT"] = prefix||" "||n
    row["DATE"] = "2026-12-12"
    rows~append(row)
  end
  return rows
::method message
  expose bodyReads
  use strict arg identity
  bodyReads += 1
  return "Selected message: "||identity
