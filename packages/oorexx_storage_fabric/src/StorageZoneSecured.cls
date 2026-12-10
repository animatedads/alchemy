/* Architecture Tom Dyer; coding ChatGPT.
 * Host-owned zoning administration, admitted by estate Secured Dispatch.
 * The network/gateway is never given the inbox, snapshot, store or book.
 */
::requires "SecuredDispatch.cls"
::requires "AlchemyObject.cls"
::requires "StorageAuthority.cls"
::requires "StoragePeer.cls"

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
  records~remove(id); used[id]=.true
  if r[3]<>revision | r[4]<=.DateTime~new~ticks then return .nil
  return r[2]

::class StorageZoneAdminSurface subclass AlchemyObject public
::method init
  expose snapshot store inbox
  use strict arg sealer,authority,snapshot,store,inbox
  self~init:super(zoneMetadata(),sealer,authority)
::method applyClassification protected
  expose snapshot store inbox
  use strict arg evidenceId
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
  if \store~finishZoneUpdate(snapshot) then return "AUTHORITY_UPDATE_FAILED"
  return "CLASSIFICATION_COMMITTED"
failed:
  snapshot~quarantineZones
  return "AUTHORITY_UPDATE_FAILED"
::method applyEndpoint protected
  expose snapshot store inbox
  use strict arg evidenceId
  endpoint=inbox~take(evidenceId,"ATTEST",snapshot~revision)
  if endpoint==.nil then return "EVIDENCE_DENIED"
  if endpoint~expired then return "EVIDENCE_DENIED"
  if \store~beginZoneUpdate(snapshot,snapshot~revision) then return "AUTHORITY_UPDATE_DENIED"
  signal on syntax name failed
  snapshot~zones~putEndpoint(endpoint)
  if \store~finishZoneUpdate(snapshot) then return "AUTHORITY_UPDATE_FAILED"
  return "ENDPOINT_COMMITTED"
failed:
  snapshot~quarantineZones
  return "AUTHORITY_UPDATE_FAILED"
::method revokeEndpoint protected
  expose snapshot store inbox
  use strict arg evidenceId
  endpointId=inbox~take(evidenceId,"REVOKE_ENDPOINT",snapshot~revision)
  if endpointId==.nil then return "EVIDENCE_DENIED"
  if \store~beginZoneUpdate(snapshot,snapshot~revision) then return "AUTHORITY_UPDATE_DENIED"
  signal on syntax name failed
  snapshot~zones~removeEndpoint(endpointId)
  if \store~finishZoneUpdate(snapshot) then return "AUTHORITY_UPDATE_FAILED"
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

/* Drop-in named/QueueRexx ingress, constructed by a trusted host for the
 * authenticated peer and resource. No caller-supplied credential or route.
 * Register the gateway package with SessionDispatcher's gateway guard. */
::class StoragePeerSecuredIngress subclass StoragePeerNetworkIngress public
::method init
  expose dispatcher peer credential nodeId
  use strict arg dispatcher,peer,credential,nodeId
  if peer="" | credential="" | nodeId="" then raise syntax 88.900 array("SECURED_PEER_BINDING_REQUIRED")
::method handleFrom
  expose dispatcher peer credential nodeId
  use strict arg authenticatedPeer,request
  if request==.nil | \request~isA(.Directory) then return .StoragePeerCodec~response(.directory~new,nodeId,"ERROR","REQUEST_INVALID")
  if authenticatedPeer\==peer | request["from_node"]\==peer then return .StoragePeerCodec~response(request,nodeId,"ERROR","PEER_IDENTITY_MISMATCH")
  if request["to_node"]\==nodeId then return .StoragePeerCodec~response(request,nodeId,"ERROR","DESTINATION_MISMATCH")
  if request["schema"]\==.StoragePeerContract~REQUEST_SCHEMA | request["api"]\==.StoragePeerContract~API then return .StoragePeerCodec~response(request,nodeId,"ERROR","CONTRACT_MISMATCH")
  requestId=.StoragePeerCodec~value(request,"request_id","")
  if requestId="" then return .StoragePeerCodec~response(request,nodeId,"ERROR","IDENTITY_REQUIRED")
  op=.StoragePeerCodec~value(request,"operation","")
  select
    when op=="HELLO" then args=.array~of(requestId)
    when op=="HAVE" | op=="STAT" | op=="READ" then do
      ref=.StoragePeerCodec~refFromDirectory(request["ref"])
      if ref==.nil then return .StoragePeerCodec~response(request,nodeId,"ERROR","REF_REQUIRED")
      args=.array~of(requestId,ref~objectId,ref~digest)
      if op=="READ" then do
        offset=.StoragePeerCodec~whole(request,"offset",-1)
        maxBytes=.StoragePeerCodec~whole(request,"max_bytes",-1)
        /* Secured Dispatch limits detached transport strings to 1 MiB;
         * hex encodes every byte as two characters. */
        if offset<0 | maxBytes<1 | maxBytes>524288 then return .StoragePeerCodec~response(request,nodeId,"ERROR","READ_RANGE_INVALID")
        args~append(offset~string); args~append(maxBytes~string)
      end
    end
    otherwise return .StoragePeerCodec~response(request,nodeId,"ERROR","OPERATION_UNSUPPORTED")
  end
  outcome=dispatcher~dispatch(credential,"storage-peer",op,args)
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
  if value~class\==.Table then return value
  d=.directory~new
  do key over value~allIndexes
    d[key]=self~directoryProjection(value[key])
  end
  return d

::routine zoneMetadata
  d=.directory~new
  d["PURPOSE"]="Storage Fabric zoning and protected peer surfaces"
  d["PACKAGE_VERSION"]="zoning-candidate-20261207"
  d["AUTHORSHIP"]=.array~of("Tom Dyer (architecture)","ChatGPT (coding)")
  d["STANDARDS"]=.array~of("Alchemy Secured Dispatch","Storage Fabric data zoning")
  d["DESIGN_LIMITATIONS"]=.array~of("Single resident writer; trusted physical endpoint evidence and gateway manager required")
  return d
