/* Wire adapter: one instance per authenticated server-side session/access
 * point. Never accept an application id, principal, role, token, object or
 * method from detail. Wire's view availability checks remain useful UI
 * validation, but the actual authority is the secured METHOD checkpoint.
 */
::requires "RasenFalconAuth.cls"
::requires "WireUIProtocol.cls"

::class RFWireActions public
::method init
  expose application token bindings sealed
  use strict arg application,token
  bindings = .table~new
  sealed = .false
::method bind
  expose bindings sealed
  use strict arg action,route,fields = (.array~new)
  if sealed then raise syntax 88.900 array("Wire bindings sealed")
  if action~class \== .String | route~class \== .String | action == "" | route == "" then raise syntax 88.900 array("Exact action and route required")
  if bindings~hasIndex(action) then raise syntax 88.900 array("Duplicate action")
  if fields~class \== .Array | fields~dimension > 1 | fields~items \== fields~size then raise syntax 88.900 array("Invalid argument mapping")
  do field over fields
    if field~class \== .String | field == "" then raise syntax 88.900 array("Invalid detail field")
  end
  bindings[action] = .array~of(route,fields~copy)
  return self
::method seal
  expose sealed
  sealed = .true
  return self
::method dispatch
  expose application token bindings sealed
  use strict arg action,message
  if \sealed then return .WireUIResult~failure("AUTH_NOT_CONFIGURED")
  if action~class \== .String then return .WireUIResult~failure("ACTION_NOT_BOUND")
  entry = bindings[action]
  if entry == .nil then return .WireUIResult~failure("ACTION_NOT_BOUND")
  if message~class \== .Directory & message~class \== .Table then return .WireUIResult~failure("INVALID_MESSAGE")
  detail = message["detail"]
  fields = entry[2]
  args = .array~new
  if fields~items > 0 then do
    if detail~class \== .Directory & detail~class \== .Table then return .WireUIResult~failure("INVALID_DETAIL")
    do field over fields
      if \detail~hasIndex(field) then return .WireUIResult~failure("INVALID_DETAIL")
      value = detail[field]
      if value~class \== .String then return .WireUIResult~failure("INVALID_DETAIL")
      args~append(value)
    end
  end
  answer = application~invoke(token,entry[1],args)
  if \answer["OK"] then return .WireUIResult~failure(answer["CODE"])
  return .WireUIResult~success(answer["VALUE"],"SECURED_ACTION_HANDLED")
