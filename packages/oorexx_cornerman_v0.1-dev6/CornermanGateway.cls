/* CornermanGateway.cls -- the front doors: the MCP door and the web user
 * channel. The only code that hands a request to the session dispatcher.
 *
 *  Architecture: Tom Dyer (7 Dec 2026): the only route is the approved
 *                route; Wire keeps the logic on the server.
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Expectations: tests/secured/expected.txt (sealed, REQ-00008323)
 *  Source zone:  GATEWAY (alchemy_secured_dispatch SourceAdmission)
 *
 *  This package runs locked: the session dispatcher attaches a deny-all
 *  Security Manager to it at start, so code here cannot call any protected
 *  method directly. It turns a request into a name plus scalar strings, in
 *  an order the server fixed, and asks the dispatcher. It names no surface
 *  class and sends no message whose name came from a request.
 */

::requires "WireUIProtocol.cls"

::class CmGateway public
::method init
  expose mcpDoor webDoor mcpFields webFields sensitive
  use strict arg mcpDoor, webDoor, mcpFields, webFields, sensitive

/* An MCP tool call. credential: the bearer token, already checked by the
   OAuth layer; caller: "provider/region" from the client registration.   */
::method mcp
  expose mcpDoor mcpFields
  use strict arg operation, args, credential, caller = ""
  fields = mcpFields[operation~upper]
  if fields == .nil then return .WireUIResult~failure("UNKNOWN_ACTION", "not a Cornerman tool:" operation)
  values = self~scalars(fields, args)
  if values == .nil then return .WireUIResult~failure("INVALID_ARGUMENTS", "arguments must be text")
  values~append(caller~string)
  return self~unpack(mcpDoor~dispatch(credential, "mcp", operation~upper, values))

/* A user-channel action from the Cornerman site. credential: the web
   session; ticket: the one-use ticket a sensitive action's page minted.  */
::method web
  expose webDoor webFields sensitive
  use strict arg action, detail, credential, ticket = ""
  fields = webFields[action~upper]
  if fields == .nil then return .WireUIResult~failure("UNKNOWN_ACTION", "not a Cornerman action:" action)
  values = self~scalars(fields, detail)
  if values == .nil then return .WireUIResult~failure("INVALID_ARGUMENTS", "fields must be text")
  if sensitive~hasIndex(action~upper) then values~append(ticket~string)
  return self~unpack(webDoor~dispatch(credential, "wire", action~upper, values))

/* Advisory only (spec R9): would this action be allowed now? Runs nothing. */
::method webAvailable
  expose webDoor webFields
  use strict arg action, detail, credential
  fields = webFields[action~upper]
  if fields == .nil then return .false
  values = self~scalars(fields, detail)
  if values == .nil then return .false
  return webDoor~wouldAllow(credential, "wire", action~upper, values)

::method scalars private
  use strict arg fields, args
  values = .array~new
  /* text only: a field's name is matched without case; a number or a JSON
     true/false arrives as its text; a list or a map is refused            */
  do f over fields
    v = ""
    if args \== .nil then do k over args~allIndexes
      if k~upper == f~upper then v = args[k]
    end
    if v == .nil then v = ""
    if v~isA(.Collection) then return .nil
    values~append(v~string)
  end
  return values

::method unpack private
  /* the dispatcher's projection back into the service's result shape */
  use strict arg r
  if r~code \== "SECURED_ACTION_HANDLED" then return r
  p = r~value
  if p~class \== .Table & p~class \== .Directory then return .WireUIResult~failure("HANDLER_ERROR")
  if p["ok"] == 1 then return .WireUIResult~success(p["value"], p["code"])
  return .WireUIResult~failure(p["code"], p["detail"], p["value"])

/* Boot check (CS10): from inside this locked package, a direct call to a
   protected method must be refused. The caller passes a probe object.     */
::method lockProbe
  use strict arg target
  return target~SLOTSEARCH("lock probe", "")
