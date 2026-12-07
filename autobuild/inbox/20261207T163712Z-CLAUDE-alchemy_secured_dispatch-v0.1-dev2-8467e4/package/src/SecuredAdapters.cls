/* Shared semantic ingress. The host binds a credential and a dispatcher
 * to the authenticated Wire session or MCP connection. Transport fields
 * cannot replace those values. Action-to-argument mappings are server data. */
::requires "SecuredDispatch.cls"
::requires "WireUIAll.cls"

::class SecuredIngress public
::method init
  expose dispatcher credential frontDoor argumentMaps sealed
  use strict arg dispatcher,credential,frontDoor
  if frontDoor \== "wire" & frontDoor \== "mcp" then raise syntax 88.900 array("Unknown front door")
  argumentMaps = .table~new
  sealed = .false
::method bind
  expose argumentMaps sealed
  use strict arg name,fields = (.array~new)
  if sealed | argumentMaps~hasIndex(name) then raise syntax 88.900 array("Ingress bindings immutable or duplicate")
  if name~class \== .String | fields~class \== .Array then raise syntax 88.900 array("Invalid mapping")
  if fields~dimension > 1 | fields~size \== fields~items then raise syntax 88.900 array("Invalid mapping")
  do field over fields
    if field~class \== .String | field == "" then raise syntax 88.900 array("Invalid field")
  end
  argumentMaps[name] = fields~copy
  return self
::method seal
  expose sealed
  sealed = .true
  return self
::method invoke
  use strict arg name,detail
  return self~process(name,detail,.false)
::method available
  use strict arg name,detail
  return self~process(name,detail,.true)~ok
::method process private
  expose dispatcher credential frontDoor argumentMaps sealed
  use strict arg name,detail,queryOnly
  if \sealed then return .WireUIResult~failure("INGRESS_NOT_CONFIGURED")
  if name~class \== .String then return .WireUIResult~failure("UNKNOWN_ACTION")
  fields = argumentMaps[name]
  if fields == .nil then return .WireUIResult~failure("UNKNOWN_ACTION")
  args = .array~new
  if fields~items > 0 then do
    if detail~class \== .Directory & detail~class \== .Table then return .WireUIResult~failure("INVALID_DETAIL")
    do field over fields
      if \detail~hasIndex(field) then return .WireUIResult~failure("INVALID_DETAIL")
      v = detail[field]
      if v~class \== .String then return .WireUIResult~failure("INVALID_DETAIL")
      args~append(v)
    end
  end
  if queryOnly then do
    if dispatcher~wouldAllow(credential,frontDoor,name,args) then return .WireUIResult~success(.true,"ADVISORY_ALLOW")
    return .WireUIResult~failure("ADVISORY_DENY")
  end
  return dispatcher~dispatch(credential,frontDoor,name,args)

::class McpSecuredAdapter subclass SecuredIngress public
::method init
  use strict arg dispatcher,credential
  self~init:super(dispatcher,credential,"mcp")
::method toolsCall
  use strict arg name,arguments
  return self~invoke(name,arguments)

::class WireUISecuredApplication subclass WireUIApplication public
::method init
  expose securedIngress
  use strict arg aid,sid,ap,view,projection,securedIngress
  self~init:super(aid,sid,ap,view,projection)
::method dispatchSemanticAction
  expose securedIngress
  use strict arg action,message
  if message~class \== .Directory & message~class \== .Table then return .WireUIResult~failure("INVALID_MESSAGE")
  return securedIngress~invoke(action,message["detail"])

::class WireSecuredVisibilityPolicy public
::method init
  expose ingress
  use strict arg ingress
::method allows
  expose ingress
  use strict arg app,message
  return ingress~available(message["action"],message["detail"])
