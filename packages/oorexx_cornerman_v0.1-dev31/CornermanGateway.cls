/* CornermanGateway.cls -- the front doors: the MCP door and the web user
 * channel. The only code that hands a request to a sealed ingress.
 *
 *  Architecture: Tom Dyer (7 Dec 2026): the only route is the approved
 *                route; Wire keeps the logic on the server. dev9 (19:57,
 *                23:32): both doors under zonal role authorization.
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          alchemy_secured_dispatch_v0.1-dev6 SecuredIngress and
 *                McpSecuredAdapter (ChatGPT)
 *  Expectations: tests/secured/expected.txt (REQ-00008323);
 *                tests/doors/expected.txt DZ01, DZ14 (REQ-00008609)
 *  Source zone:  GATEWAY (alchemy_secured_dispatch SourceAdmission)
 *
 *  This package runs locked: each door's ApplicationAuthorization service
 *  attaches a deny-all Security Manager to it at start, so code here cannot
 *  call any protected method directly. It holds no credential, service,
 *  configuration or authority: the host hands it one sealed ingress per
 *  request, bound by the server to the verified credential. It turns a
 *  request into named scalar strings, in an order the server fixed, and
 *  asks the ingress. It names no surface class and sends no message whose
 *  name came from a request.
 */

::requires "WireUIProtocol.cls"

::class CmGateway public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
::method init
  expose mcpFields webFields sensitive
  use strict arg mcpFields, webFields, sensitive

/* An MCP tool call. ingress: the MCP session's sealed ingress; caller:
   "provider/region" as the client gave it (testimony for SOVEREIGN_DATA
   hops, never zone evidence).                                           */
::method mcp
  expose mcpFields
  use strict arg operation, args, ingress, caller = ""
  fields = mcpFields[operation~upper]
  if fields == .nil then return .WireUIResult~failure("UNKNOWN_ACTION", "not a Cornerman tool:" operation)
  detail = self~detailOf(fields, args)
  if detail == .nil then return .WireUIResult~failure("INVALID_ARGUMENTS", "arguments must be text")
  detail["caller"] = caller~string
  return self~unpack(ingress~toolsCall(operation~upper, detail))

/* A user-channel action from the Cornerman site. ingress: the web
   session's sealed ingress; ticket: the one-use ticket a sensitive
   action's page minted.                                                 */
::method web
  expose webFields sensitive
  use strict arg action, detail, ingress, ticket = ""
  fields = webFields[action~upper]
  if fields == .nil then return .WireUIResult~failure("UNKNOWN_ACTION", "not a Cornerman action:" action)
  d = self~detailOf(fields, detail)
  if d == .nil then return .WireUIResult~failure("INVALID_ARGUMENTS", "fields must be text")
  if sensitive~hasIndex(action~upper) then d["ticket"] = ticket~string
  return self~unpack(ingress~invoke(action~upper, d))

/* Advisory only (spec R9): would this action be allowed now? Runs nothing. */
::method webAvailable
  expose webFields sensitive
  use strict arg action, detail, ingress
  fields = webFields[action~upper]
  if fields == .nil then return .false
  d = self~detailOf(fields, detail)
  if d == .nil then return .false
  if sensitive~hasIndex(action~upper) then d["ticket"] = ""
  return ingress~available(action~upper, d)

::method detailOf private
  use strict arg fields, args
  d = .directory~new
  /* text only: a field's name is matched without case; a number or a JSON
     true/false arrives as its text; a list or a map is refused            */
  do f over fields
    v = ""
    if args \== .nil then do k over args~allIndexes
      if k~upper == f~upper then v = args[k]
    end
    if v == .nil then v = ""
    if v~isA(.Collection) then return .nil
    d[f] = v~string
  end
  return d

::method unpack private
  /* the ingress's projection back into the service's result shape */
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
