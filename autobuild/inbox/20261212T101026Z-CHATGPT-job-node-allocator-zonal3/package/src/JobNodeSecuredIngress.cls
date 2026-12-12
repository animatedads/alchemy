/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Adapter to the canonical ApplicationAuthorization interface. No role table,
 * password, client-selected subject, dynamic target or alternate permission
 * engine. The host admits one fixed job/owner/scope per registry entry.
 */
::options digits 30
::class JobNodeRoleSurface subclass AlchemyObject public
::method init
  expose service permit clientId owner jobId principal scope codec
  use strict arg sealer,capabilityAuthority,service,permit,clientId,owner,jobId,principal
  if service~class\==.JobNodeNetworkAllocatorService then raise syntax 88.900 array("Trusted protected allocator service required")
  scope=service~securedScope(permit)
  if scope=="" then raise syntax 98.948 array("Protected allocator scope unavailable")
  do id over .array~of(clientId,owner,jobId,principal)
    if id~class\==.String then raise syntax 88.900 array("Fixed resource identity required")
    if id=="" | id~length>2048 then raise syntax 88.900 array("Fixed resource identity required")
  end
  principal=.RoleCanonical~exact(principal)
  metadata=.directory~new
  metadata["PURPOSE"]="Exact job allocator operation under estate authorization"
  metadata["PACKAGE_VERSION"]="0.6-network1-zonal3"
  metadata["AUTHORSHIP"]=.array~of("CHATGPT")
  metadata["STANDARDS"]=.array~of("APPLICATION_AUTHORIZATION","DATA_ZONING")
  metadata["DESIGN_LIMITATIONS"]=.array~of("Trusted host composition; no untrusted Rexx")
  codec=.QueueGraphPayloadCodec~new
  self~init:super(metadata,sealer,capabilityAuthority)
::method plan protected
  use strict arg encoded
  return self~operate("PLAN",encoded)
::method allocate protected
  use strict arg encoded
  return self~operate("ALLOCATE",encoded)
::method check protected
  use strict arg encoded
  return self~operate("CHECK",encoded)
::method renew protected
  use strict arg encoded
  return self~operate("RENEW",encoded)
::method release protected
  use strict arg encoded
  return self~operate("RELEASE",encoded)
::method operate private
  expose service permit clientId owner jobId principal scope codec
  use strict arg operation,encoded
  signal on syntax name malformed
  if encoded~class\==.String then return deny("INVALID_REQUEST")
  if encoded~length>131072 then return deny("INVALID_REQUEST")
  /* Empty type registry; copyValue allows only bounded, detached primitive
   * values, rejects cycles, non-scalar keys and arbitrary Rexx objects. */
  body=.RFTransportValue~new~copyValue(codec~decode(encoded))
  if body~class\==.Table then return deny("INVALID_REQUEST")
  do key over body~allIndexes
    if \.array~of("requestId","placementRequest","lease","leaseDurationMs")~hasItem(key) then return deny("INVALID_REQUEST_FIELD")
  end
  rid=body["requestId"]
  if rid~class\==.String then return deny("INVALID_REQUEST_ID")
  if rid=="" | rid~length>128 | verify(rid,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.")>0 then return deny("INVALID_REQUEST_ID")
  req=.JobNodeNetworkCodec~decodePlacementRequest(body["placementRequest"])
  lease=.JobNodeNetworkCodec~decodeLease(body["lease"])
  if operation\=="RELEASE" & req==.nil then return deny("PLACEMENT_REQUEST_REQUIRED")
  if req\==.nil then if req~ownerNodeId\==owner | req~jobId\==jobId then return deny("RESOURCE_MISMATCH")
  if lease\==.nil then if lease~ownerNodeId\==owner | lease~jobId\==jobId then return deny("RESOURCE_MISMATCH")
  if wordpos(operation,"CHECK RENEW RELEASE")>0 & lease==.nil then return deny("LEASE_REQUIRED")
  if wordpos(operation,"PLAN ALLOCATE")>0 & lease\==.nil then return deny("INVALID_REQUEST")
  duration=30000
  if body~hasIndex("leaseDurationMs") then duration=body["leaseDurationMs"]
  if \datatype(duration,"W") | duration<1 | duration>3600000 then return deny("INVALID_LEASE_DURATION")
  wire=.table~new
  wire["schema"]=.JobNodeNetworkBuild~REQUEST_SCHEMA
  wire["api"]=.JobNodeNetworkBuild~API
  /* Namespaced by authenticated principal and fixed resource. Request ID
   * cannot poison another principal's replay ledger. */
  wire["requestId"]=.SHA256~new(frame(principal)||frame(scope)||frame(owner)||frame(jobId)||frame(rid))~digest~upper
  wire["clientId"]=clientId
  wire["operation"]=operation
  wire["placementRequest"]=.JobNodeNetworkCodec~encodePlacementRequest(req)
  wire["lease"]=.JobNodeNetworkCodec~encodeLease(lease)
  wire["nowEpochMs"]=0
  wire["leaseDurationMs"]=duration
  answer=service~handle(wire,permit)
  answer=answer~copy
  answer["requestId"]=rid
  return answer
malformed:
  return deny("INVALID_REQUEST")

/* Host-owned surface factory: admission uses actual allocator's configured
 * scope, never a caller's role/zone claim or arbitrary scope at the gateway.
 * One exact job per kind per authenticated principal/domain. */
::class JobNodeRoleSurfaceFactory public
::method init
  expose registries sealed
  registries=.table~new
  sealed=.false
::method bind
  expose registries sealed
  use strict arg principal,domain,kind,service,permit,clientId,owner,jobId,sealer,capabilityAuthority
  if sealed then raise syntax 98.948 array("Surface factory sealed")
  principal=.RoleCanonical~exact(principal)
  domain=.RoleCanonical~exact(domain)
  scope=service~securedScope(permit)
  if scope=="" then raise syntax 98.948 array("Exact secured scope required")
  k=frame(principal)||frame(domain)
  reg=registries[k]
  if reg==.nil then do
    reg=.SecuredSurfaceRegistry~new
    registries[k]=reg
  end
  target=.JobNodeRoleSurface~new(sealer,capabilityAuthority,service,permit,clientId,owner,jobId,principal)
  reg~admit(kind,target,scope,.array~of("PLAN","ALLOCATE","CHECK","RENEW","RELEASE"))
  return self
::method seal
  expose registries sealed
  do reg over registries~allItems
    reg~seal
  end
  sealed=.true
  return self
::method forPrincipal
  expose registries sealed
  use strict arg principal,domain
  if \sealed then return .nil
  return registries[frame(.RoleCanonical~exact(principal))||frame(.RoleCanonical~exact(domain))]

::routine frame
  use strict arg v
  return v~length||":"||v
::routine deny
  use strict arg code
  d=.table~new
  d["status"]="DENIED"; d["code"]=code
  return d
::requires "JobNodeNetworkService.cls"
::requires "ApplicationAuthorization.cls"
::requires "AlchemyObject.cls"
