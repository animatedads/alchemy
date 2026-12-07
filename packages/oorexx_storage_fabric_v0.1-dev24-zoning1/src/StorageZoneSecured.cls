/* Architecture Tom Dyer; coding ChatGPT.
 * Host-owned zoning administration, admitted by estate Secured Dispatch.
 * The network/gateway is never given the inbox, snapshot, store or book.
 */
::requires "ApplicationAuthorization.cls"
::requires "AlchemyObject.cls"
::requires "StorageAuthority.cls"
::requires "StoragePeer.cls"
::requires "SecurityContinuationAccessPermissionsBridge.cls"
::requires "crypto.cls"

/* Trusted evidence verifier stages immutable exact evidence with one-use
 * references. This class does not verify a provider's physical location.
 * Never populate from self-reported request geography. */
::class StorageZoneEvidenceInbox public
::method init
  expose records used
  records=.table~new; used=.table~new
::method stage
  expose records used
  use strict arg id,kind,evidence,expectedRevision,expiresAt
  numeric digits 30
  if id="" | records~hasIndex(id) | used~hasIndex(id) then return .false
  if \expiresAt~datatype("W") | expiresAt<=.DateTime~new~ticks then return .false
  select
    when kind=="CLASSIFY" then do
      if evidence~class\==.StorageZonePolicy then return .false
    end
    when kind=="ATTEST" then do
      if evidence~class\==.StorageZoneEndpoint then return .false
      if evidence~expiresAt<=.DateTime~new~ticks then return .false
    end
    when kind=="REVOKE_ENDPOINT" then do
      if evidence~class\==.String | evidence="" then return .false
    end
    otherwise return .false
  end
  records[id]=.array~of(kind,evidence,expectedRevision,expiresAt)
  return .true
::method take
  expose records used
  use strict arg id,kind,revision
  numeric digits 30
  r=records[id]
  if r==.nil then return .nil
  if r[1]\==kind then return .nil
  records~remove(id); used[id]=r[4]
  if r[3]<>revision | r[4]<=.DateTime~new~ticks then return .nil
  return r[2]

::method stillFresh
  expose used
  use strict arg evidenceId
  numeric digits 30
  expires=used[evidenceId]
  if expires==.nil then return .false
  return expires>.DateTime~new~ticks

/* Host-only adapter: obtains current continuation facts from the actual
 * trusted security resolver and commit permission-policy authority. It
 * uses the estate's v0.14 bridge, not a separate permissions engine.
 * The gateway never supplies any of these objects. Missing/invalid facts
 * fail closed, including when no host has been integrated yet. */
::class StorageZoneCommitGate public
::method init
  expose host permissionAuthority invocationGuard continuationGuard
  use strict arg host,permissionAuthority
  invocationGuard=.SecurityInvocationGuard~new
  continuationGuard=.SecurityContinuationGuard~new
::method argumentIdentity class
  use strict arg methodName,evidenceId
  return .SHA256~new("STORAGE-ZONE-ARG/1|"||length(methodName)||":"||methodName||"|"||length(evidenceId)||":"||evidenceId)~digest
::method operationIdentity class
  use strict arg objectId,methodName,evidenceId,revision
  return .SHA256~new("STORAGE-ZONE-OP/1|"||length(objectId)||":"||objectId||"|"||self~argumentIdentity(methodName,evidenceId)||"|"||revision)~digest
::method stateIdentity class
  use strict arg snapshot
  return .SHA256~new("STORAGE-ZONE-COMMIT/1|"||snapshot~revision||"|"||snapshot~zones~canonicalState)~digest
::method allowCommit
  expose host permissionAuthority invocationGuard continuationGuard
  use strict arg snapshot,objectId,methodName,evidenceId,expectedState
  signal on any name denied
  if \snapshot~zones~suspended then return .false
  if snapshot~zones~canonicalState\==expectedState then return .false
  state=.StorageZoneCommitGate~stateIdentity(snapshot)
  intent=.StorageZoneCommitGate~argumentIdentity(methodName,evidenceId)
  operation=.StorageZoneCommitGate~operationIdentity(objectId,methodName,evidenceId,snapshot~revision)
  f=host~commitFacts(objectId,methodName,evidenceId,operation,intent,state)
  if f==.nil then return .false
  origin=f["origin_binding"]; continuation=f["continuation"]
  if origin~objectId\==objectId | origin~objectClass\=="STORAGEZONEADMINSURFACE" | origin~methodName\==methodName then return .false
  if origin~argumentIdentity\==intent then return .false
  if continuation~operationId\==operation | continuation~operationIntentIdentity\==intent then return .false
  if f["context"]\==origin~contextIdentity then return .false
  prep=.SecurityContinuationAccessPermissionsBridge~new~permissionRequestForCommit(operation,origin,continuation,f["commit_evidence"],f["assessment"],f["invocation"],f["invocation_policy"],invocationGuard,f["continuation_policy"],continuationGuard,.DateTime~new,state,f["context"])
  if \prep~ok then return .false
  prepared=prep~value
  if prepared~binding~objectId\==objectId | prepared~binding~objectClass\=="STORAGEZONEADMINSURFACE" | prepared~binding~methodName\=="COMMITZONING" then return .false
  if prepared~binding~argumentIdentity\==state then return .false
  decision=permissionAuthority~decide(prepared~request,f["permission_policy"])
  if \prepared~commitIfAllowed(decision)~ok then return .false
  /* Do not publish if trusted staged state changed while evaluating. */
  return state==.StorageZoneCommitGate~stateIdentity(snapshot) & snapshot~zones~canonicalState==expectedState
denied:
  return .false

::class StorageZoneAdminSurface subclass AlchemyObject public
::method init
  expose snapshot store inbox commitGate
  use strict arg sealer,authority,snapshot,store,inbox,commitGate=.nil
  self~init:super(zoneMetadata(),sealer,authority)
::method applyClassification protected
  expose snapshot store inbox commitGate
  use strict arg evidenceId
  if commitGate==.nil then return "COMMIT_AUTHORITY_REQUIRED"
  if \commitGate~isA(.StorageZoneCommitGate) then return "COMMIT_AUTHORITY_REQUIRED"
  policy=inbox~take(evidenceId,"CLASSIFY",snapshot~revision)
  if policy==.nil then return "EVIDENCE_DENIED"
  obj=snapshot~catalogue~get(policy~objectId)
  if obj==.nil then return "OBJECT_IDENTITY_DENIED"
  if obj~ref~objectId\==policy~objectId | obj~ref~digest~lower\==policy~digest then return "OBJECT_IDENTITY_DENIED"
  prior=snapshot~zones~classification(policy~objectId)
  if prior<>.nil then do
    if \prior~global then do
      if policy~global then return "ZONE_WIDENING_DENIED"
      if \prior~permits(policy~countries) then return "ZONE_WIDENING_DENIED"
    end
  end
  if \store~beginZoneUpdate(snapshot,snapshot~revision) then return "AUTHORITY_UPDATE_DENIED"
  signal on syntax name failed
  snapshot~zones~putPolicy(policy)
  stagedState=snapshot~zones~canonicalState
  if \commitGate~allowCommit(snapshot,self~alchemyObjectId,"APPLYCLASSIFICATION",evidenceId,stagedState) | \inbox~stillFresh(evidenceId) then do
    snapshot~quarantineZones
    return "COMMIT_REVALIDATION_DENIED"
  end
  if \store~finishZoneUpdate(snapshot,stagedState) then return "AUTHORITY_UPDATE_FAILED"
  return "CLASSIFICATION_COMMITTED"
failed:
  snapshot~quarantineZones
  return "AUTHORITY_UPDATE_FAILED"
::method applyEndpoint protected
  expose snapshot store inbox commitGate
  use strict arg evidenceId
  if commitGate==.nil then return "COMMIT_AUTHORITY_REQUIRED"
  if \commitGate~isA(.StorageZoneCommitGate) then return "COMMIT_AUTHORITY_REQUIRED"
  endpoint=inbox~take(evidenceId,"ATTEST",snapshot~revision)
  if endpoint==.nil then return "EVIDENCE_DENIED"
  if endpoint~expired then return "EVIDENCE_DENIED"
  if \store~beginZoneUpdate(snapshot,snapshot~revision) then return "AUTHORITY_UPDATE_DENIED"
  signal on syntax name failed
  snapshot~zones~putEndpoint(endpoint)
  stagedState=snapshot~zones~canonicalState
  if \commitGate~allowCommit(snapshot,self~alchemyObjectId,"APPLYENDPOINT",evidenceId,stagedState) | \inbox~stillFresh(evidenceId) then do
    snapshot~quarantineZones
    return "COMMIT_REVALIDATION_DENIED"
  end
  if \store~finishZoneUpdate(snapshot,stagedState) then return "AUTHORITY_UPDATE_FAILED"
  return "ENDPOINT_COMMITTED"
failed:
  snapshot~quarantineZones
  return "AUTHORITY_UPDATE_FAILED"
::method revokeEndpoint protected
  expose snapshot store inbox commitGate
  use strict arg evidenceId
  if commitGate==.nil then return "COMMIT_AUTHORITY_REQUIRED"
  if \commitGate~isA(.StorageZoneCommitGate) then return "COMMIT_AUTHORITY_REQUIRED"
  endpointId=inbox~take(evidenceId,"REVOKE_ENDPOINT",snapshot~revision)
  if endpointId==.nil then return "EVIDENCE_DENIED"
  if \store~beginZoneUpdate(snapshot,snapshot~revision) then return "AUTHORITY_UPDATE_DENIED"
  signal on syntax name failed
  snapshot~zones~removeEndpoint(endpointId)
  stagedState=snapshot~zones~canonicalState
  if \commitGate~allowCommit(snapshot,self~alchemyObjectId,"REVOKEENDPOINT",evidenceId,stagedState) | \inbox~stillFresh(evidenceId) then do
    snapshot~quarantineZones
    return "COMMIT_REVALIDATION_DENIED"
  end
  if \store~finishZoneUpdate(snapshot,stagedState) then return "AUTHORITY_UPDATE_FAILED"
  return "ENDPOINT_REVOKED"
failed:
  snapshot~quarantineZones
  return "AUTHORITY_UPDATE_FAILED"

/* Each surface is bound by host to one peer node and immutable object ref.
 * Role admission is against this actual object identity; request fields do
 * not select a different resource, peer, permission or route. */
::class StoragePeerObjectSurface subclass AlchemyObject public
::method init
  expose service peer ref
  use strict arg sealer,authority,service,peer,ref
  self~init:super(zoneMetadata(),sealer,authority)
::method hello protected
  expose service peer
  use strict arg requestId
  request=.StoragePeerCodec~newRequest(requestId,peer,service~nodeId,"HELLO")
  return service~handleFrom(peer,request)
::method have protected
  use strict arg requestId,objectId,digest
  return self~request("HAVE",requestId,objectId,digest)
::method stat protected
  use strict arg requestId,objectId,digest
  return self~request("STAT",requestId,objectId,digest)
::method read protected
  use strict arg requestId,objectId,digest,offset,maxBytes
  return self~request("READ",requestId,objectId,digest,offset,maxBytes)
::method request private
  expose service peer ref
  use strict arg op,requestId,objectId,digest,offset=0,maxBytes=0
  request=.StoragePeerCodec~newRequest(requestId,peer,service~nodeId,op,ref)
  if ref~objectId\==objectId | ref~digest~lower\==digest~lower then return .StoragePeerCodec~response(request,service~nodeId,"ERROR","RESOURCE_MISMATCH")
  if op=="READ" then do
    request["offset"]=offset; request["max_bytes"]=maxBytes
  end
  return service~handleFrom(peer,request)

/* Explicit protected catalogue scope. The trusted host provides a catalogue
 * service scoped to the collection this principal may see, not a request-
 * selected source or tenant. Each projected record is separately zoned. */
::class StoragePeerCatalogueSurface subclass AlchemyObject public
::method init
  expose service peer
  use strict arg sealer,authority,service,peer
  self~init:super(zoneMetadata(),sealer,authority)
::method catalogueList protected
  use strict arg requestId,query,offset,limit,expectedRevision,expectedZoneRevision
  return self~request("CATALOGUE_LIST",requestId,query,offset,limit,expectedRevision,expectedZoneRevision)
::method catalogueLocate protected
  use strict arg requestId,query
  return self~request("CATALOGUE_LOCATE",requestId,query,0,1,-1,-1)
::method request private
  expose service peer
  use strict arg op,requestId,query,offset,limit,expectedRevision,expectedZoneRevision
  request=.StoragePeerCodec~newRequest(requestId,peer,service~nodeId,op)
  request["query"]=query; request["offset"]=offset; request["limit"]=limit
  request["expected_revision"]=expectedRevision; request["expected_zone_revision"]=expectedZoneRevision
  return service~handleFrom(peer,request)

/* Drop-in named/QueueRexx ingress, constructed by a trusted host for the
 * authenticated peer and resource. No caller-supplied credential or route.
 * Register the gateway package with SessionDispatcher's gateway guard. */
::class StoragePeerSecuredIngress subclass StoragePeerNetworkIngress public
::method init
  expose ingress peer nodeId
  use strict arg ingress,peer,nodeId
  if ingress==.nil | peer="" | nodeId="" then raise syntax 88.900 array("SECURED_PEER_BINDING_REQUIRED")
::method handleFrom
  expose ingress peer nodeId
  use strict arg authenticatedPeer,request
  if request==.nil | \request~isA(.Directory) then return .StoragePeerCodec~response(.directory~new,nodeId,"ERROR","REQUEST_INVALID")
  if authenticatedPeer\==peer | request["from_node"]\==peer then return .StoragePeerCodec~response(request,nodeId,"ERROR","PEER_IDENTITY_MISMATCH")
  if request["to_node"]\==nodeId then return .StoragePeerCodec~response(request,nodeId,"ERROR","DESTINATION_MISMATCH")
  if request["schema"]\==.StoragePeerContract~REQUEST_SCHEMA | request["api"]\==.StoragePeerContract~API then return .StoragePeerCodec~response(request,nodeId,"ERROR","CONTRACT_MISMATCH")
  requestId=.StoragePeerCodec~value(request,"request_id","")
  if requestId="" then return .StoragePeerCodec~response(request,nodeId,"ERROR","IDENTITY_REQUIRED")
  op=.StoragePeerCodec~value(request,"operation","")
  detail=.directory~new; detail["request_id"]=requestId
  select
    when op=="HELLO" then nop
    when op=="HAVE" | op=="STAT" | op=="READ" then do
      ref=.StoragePeerCodec~refFromDirectory(request["ref"])
      if ref==.nil then return .StoragePeerCodec~response(request,nodeId,"ERROR","REF_REQUIRED")
      detail["object_id"]=ref~objectId; detail["digest"]=ref~digest
      if op=="READ" then do
        offset=.StoragePeerCodec~whole(request,"offset",-1)
        maxBytes=.StoragePeerCodec~whole(request,"max_bytes",-1)
        /* Secured Dispatch limits detached transport strings to 1 MiB;
         * hex encodes every byte as two characters. */
        if offset<0 | maxBytes<1 | maxBytes>524288 then return .StoragePeerCodec~response(request,nodeId,"ERROR","READ_RANGE_INVALID")
        detail["offset"]=offset~string; detail["max_bytes"]=maxBytes~string
      end
    end
    when op=="CATALOGUE_LIST" | op=="CATALOGUE_LOCATE" then do
      detail["query"]=.StoragePeerCodec~value(request,"query","")~string
      if detail["query"]~length>1024 then return .StoragePeerCodec~response(request,nodeId,"ERROR","QUERY_TOO_LONG")
      if op=="CATALOGUE_LIST" then do
        detail["offset"]=.StoragePeerCodec~whole(request,"offset",0)~string
        detail["limit"]=.StoragePeerCodec~whole(request,"limit",50)~string
        detail["expected_revision"]=.StoragePeerCodec~whole(request,"expected_revision",-1)~string
        detail["expected_zone_revision"]=.StoragePeerCodec~whole(request,"expected_zone_revision",-1)~string
      end
    end
    otherwise return .StoragePeerCodec~response(request,nodeId,"ERROR","OPERATION_UNSUPPORTED")
  end
  outcome=ingress~invoke(op,detail)
  if \outcome~ok then return .StoragePeerCodec~response(request,nodeId,"ERROR",outcome~code)
  response=self~directoryProjection(outcome~value)
  if \response~isA(.Directory) then return .StoragePeerCodec~response(request,nodeId,"ERROR","SECURED_RESPONSE_INVALID")
  if response["schema"]\==.StoragePeerContract~RESPONSE_SCHEMA | response["api"]\==.StoragePeerContract~API then return .StoragePeerCodec~response(request,nodeId,"ERROR","SECURED_RESPONSE_INVALID")
  if response["from_node"]\==peer | response["to_node"]\==nodeId | response["source_node"]\==nodeId | response["request_id"]\==requestId | response["operation"]\==op then return .StoragePeerCodec~response(request,nodeId,"ERROR","SECURED_RESPONSE_MISMATCH")
  if op=="HELLO" & response["status"]=="OK" then do
    if response["payload"]["max_read_bytes"]>524288 then response["payload"]["max_read_bytes"]=524288
  end
  return response
::method directoryProjection private
  use strict arg value
  if value~class==.Array then do
    a=.array~new
    do item over value
      a~append(self~directoryProjection(item))
    end
    return a
  end
  if value~class\==.Table then return value
  d=.directory~new
  do key over value~allIndexes
    d[key]=self~directoryProjection(value[key])
  end
  return d

::routine zoneMetadata
  d=.directory~new
  d["PURPOSE"]="Storage Fabric zoning and protected peer surfaces"
  d["PACKAGE_VERSION"]="0.1-dev24-zoning1"
  d["AUTHORSHIP"]=.array~of("Tom Dyer (architecture)","ChatGPT (coding)")
  d["STANDARDS"]=.array~of("Alchemy Secured Dispatch","Storage Fabric data zoning")
  d["DESIGN_LIMITATIONS"]=.array~of("Single resident writer; trusted physical endpoint evidence and gateway manager required")
  return d
