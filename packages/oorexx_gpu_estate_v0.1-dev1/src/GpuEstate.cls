/* Architecture: Tom Dyer. Implementation: ChatGPT.
   Estate accelerator operation boundary, not whole-process migration.
   This initial release is deliberately FIXTURE only. */
::options digits 30

::class GpuEstateCodec public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-07"
::method encodeTask class
  use strict arg task
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GpuTask required")
  d=.directory~new
  d["SCHEMA"]="rexx.gpu.estate.task/1"
  d["OPERATION"]=task~operation
  d["INPUTS"]=self~encodeValues(task~inputs)
  d["OUTPUTS"]=task~outputs
  d["SECONDS"]=task~maxGpuSeconds
  d["PARAMETERS"]=task~parameters
  d["MODEL"]=task~model
  d["VRAM"]=task~minVramBytes
  return d
::method decodeTask class
  use strict arg d
  call estateFields d,"SCHEMA OPERATION INPUTS OUTPUTS SECONDS PARAMETERS MODEL VRAM"
  if d["SCHEMA"]\=="rexx.gpu.estate.task/1" then raise syntax 88.900 array("Unknown task schema")
  return .GpuTask~new(d["OPERATION"],self~decodeValues(d["INPUTS"]),d["OUTPUTS"],d["SECONDS"],d["PARAMETERS"],d["MODEL"],d["VRAM"])
::method encodeValues class
  use strict arg values
  d=.directory~new
  do k over values~allIndexes
    v=values[k]
    if v~isA(.GpuArtifact) then d[k]=self~encodeArtifact(v)
    else do
      if \v~isA(.GpuTensor) then raise syntax 88.900 array("Unsupported estate value")
      t=.directory~new
      t["KIND"]="TENSOR"; t["DTYPE"]=v~dtype; t["SHAPE"]=v~shape
      p=v~payload
      if p~isA(.GpuArtifact) then t["PAYLOAD"]=self~encodeArtifact(p)
      else do
        if p~items>16384 then raise syntax 88.900 array("Inline tensor limit; use Storage Fabric")
        t["PAYLOAD"]=p
      end
      d[k]=t
    end
  end
  return d
::method decodeValues class
  use strict arg values
  if values~class\==.directory then raise syntax 88.900 array("Named values required")
  if values~items>64 then raise syntax 88.900 array("Too many named values")
  d=.directory~new
  do k over values~allIndexes
    t=values[k]
    if t~class\==.directory then raise syntax 88.900 array("Typed estate value required")
    if t["KIND"]=="ARTIFACT" then d[k]=self~decodeArtifact(t)
    else do
      call estateFields t,"KIND DTYPE SHAPE PAYLOAD"
      if t["KIND"]\=="TENSOR" then raise syntax 88.900 array("Unknown estate value")
      p=t["PAYLOAD"]
      if p~class==.directory then p=self~decodeArtifact(p)
      else do
        if p~class\==.array then raise syntax 88.900 array("Array payload required")
        if p~items>16384 then raise syntax 88.900 array("Inline tensor limit")
      end
      d[k]=.GpuTensor~new(t["DTYPE"],t["SHAPE"],p)
    end
  end
  return d
::method encodeArtifact class
  use strict arg a
  d=.directory~new
  d["KIND"]="ARTIFACT"; d["OBJECT"]=a~objectId
  d["SHA256"]=a~sha256; d["BYTES"]=a~bytes; d["MEDIA"]=a~mediaType
  return d
::method decodeArtifact class
  use strict arg d
  call estateFields d,"KIND OBJECT SHA256 BYTES MEDIA"
  if d["KIND"]\=="ARTIFACT" then raise syntax 88.900 array("Artifact required")
  return .GpuArtifact~new(d["OBJECT"],d["SHA256"],d["BYTES"],d["MEDIA"])
::method encodeSnapshot class
  use strict arg handle
  d=handle~evidence
  if handle~state=="SUCCEEDED" then d["RESULT"]=self~encodeValues(handle~result)
  return d
::method decodeSnapshot class
  use strict arg d
  if d~class\==.directory then raise syntax 88.900 array("Snapshot required")
  d=d~copy
  if d~hasIndex("RESULT") then d["RESULT"]=self~decodeValues(d["RESULT"])
  return d

::class GpuEstateBinding public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-07"
::method jobId class
  use strict arg owner,requestId,task
  call estateToken owner
  call estateToken requestId
  b=.GpuPlacementTaskKey~identity(.array~of("rexx.gpu.estate.job/1",owner,requestId,.GpuPlacementTaskKey~encode(task)))
  return "GPU-"||.SHA256~new(b)~digest~upper
::method request class
  use strict arg owner,requestId,task,requirement
  if \requirement~isA(.JobNodeRequirement) then raise syntax 88.900 array("Trusted node requirement needed")
  tag="GPU.OP:"||task~operation~upper||"/"||task~computePrecision
  if requirement~tags[tag]==.nil then raise syntax 88.900 array("Operation and precision tag required")
  return .JobPlacementRequest~new(self~jobId(owner,requestId,task),requirement,owner)
::method envelope class
  use strict arg action,owner,requestId,task,lease
  d=.directory~new
  d["SCHEMA"]="rexx.gpu.estate.request/1"; d["ACTION"]=action
  d["OWNER"]=owner; d["REQUEST"]=requestId
  d["TASK"]=.GpuEstateCodec~encodeTask(task)
  d["LEASE"]=.JobNodeNetworkCodec~encodeLease(lease)
  return d

/* Authority is the allocator, not a node ID or lease string from the wire.
   The trusted composition root provides owner, node, requirement and clock.
   No new allocation, renewal, release or second execution is performed here. */
::class GpuEstateReceiver public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-07"
::method init
  expose node owner requirement allocator candidate clock journal
  use strict arg root,node,owner,requirement,allocator,candidate,clock
  call estateToken node
  call estateToken owner
  if \allocator~isA(.JobNodeAllocator) then raise syntax 88.900 array("Allocator required")
  if \candidate~isA(.GpuPlacementCandidate) then raise syntax 88.900 array("Local admission candidate required")
  if candidate~tier\=="LOCAL" | candidate~provider~executionMode\=="FIXTURE" then raise syntax 88.900 array("Estate dev1 permits only fixture local candidates")
  if \requirement~isA(.JobNodeRequirement) then raise syntax 88.900 array("Requirement required")
  identity=.GpuPlacementTaskKey~identity(.array~of(node,owner,candidate~binding,requirement~canonical))
  journal=.GpuPlacementJournal~new(root,"ESTATE-"||.SHA256~new(identity)~digest~upper,"FIXTURE")
::method receive
  expose node owner requirement allocator candidate clock journal
  use strict arg envelope,authenticatedOwner
  call estateFields envelope,"SCHEMA ACTION OWNER REQUEST TASK LEASE"
  if envelope["SCHEMA"]\=="rexx.gpu.estate.request/1" then raise syntax 88.900 array("Unknown estate schema")
  if authenticatedOwner\==owner | envelope["OWNER"]\==owner then raise syntax 88.900 array("Owner not authorised")
  action=envelope["ACTION"]
  if wordpos(action,"SUBMIT STATUS CANCEL")=0 | words(action)\=1 then raise syntax 88.900 array("Unsupported estate action")
  task=.GpuEstateCodec~decodeTask(envelope["TASK"])
  requestId=envelope["REQUEST"]
  request=.GpuEstateBinding~request(owner,requestId,task,requirement)
  lease=.JobNodeNetworkCodec~decodeLease(envelope["LEASE"])
  if lease==.nil then raise syntax 88.900 array("Lease required")
  if lease~nodeId\==node then raise syntax 88.900 array("Wrong execution node")
  if \allocator~verifyLease(lease,request,clock~nowEpochMs) then raise syntax 88.900 array("Invalid or expired placement lease")
  /* Artifacts are recognised by the codec but cannot be staged yet. */
  do name over task~inputs~allIndexes
    v=task~inputs[name]
    if v~isA(.GpuArtifact) then raise syntax 88.900 array("Remote artifact staging not connected")
    if v~payload~isA(.GpuArtifact) then raise syntax 88.900 array("Remote artifact staging not connected")
  end
  if task~minVramBytes>0 then raise syntax 88.900 array("Remote VRAM admission not connected")
  jobId=request~jobId
  dir=journal~directory(requestId)
  fresh=.false
  if action=="SUBMIT" then fresh=journal~claim(dir)
  else if \SysIsFileDirectory(dir) then raise syntax 88.900 array("Unknown estate GPU job")
  journal~lock(dir)
  signal on syntax name failed
  canonical=.GpuPlacementTaskKey~identity(.array~of(request~canonical,lease~placementId,.GpuPlacementTaskKey~encode(task)))
  journal~bindTask(dir,canonical,fresh)
  provider=candidate~provider
  if fresh then do
    verdict=candidate~observe(task)
    if verdict["ELIGIBLE"]\==.true then raise syntax 88.900 array("Local accelerator admission refused")
    /* Initial claim is durable before calling the provider. A lost response
       or process restart changes all subsequent SUBMIT to STATUS. */
    if \allocator~verifyLease(lease,request,clock~nowEpochMs) then raise syntax 88.900 array("Lease changed before dispatch")
    snap=provider~submit(task,jobId)
  end
  else if action=="CANCEL" then snap=provider~cancel(jobId,task)
  else snap=provider~status(jobId,task,10)
  handle=.GpuJob~new(provider,task,jobId,snap)
  if handle~state=="SUCCEEDED" then do
    evidence=handle~evidence
    if evidence["CHARGED_SECONDS"]\==0 then raise syntax 88.900 array("Estate operation is not verified uncharged")
    outputs=handle~result
    do name over outputs~allIndexes
      v=outputs[name]
      if v~isA(.GpuArtifact) then raise syntax 88.900 array("Remote artifact retrieval not connected")
      if v~payload~isA(.GpuArtifact) then raise syntax 88.900 array("Remote artifact retrieval not connected")
    end
  end
  out=.GpuEstateCodec~encodeSnapshot(handle)
  out["ESTATE_NODE"]=node; out["ESTATE_OWNER"]=owner
  out["ESTATE_PLACEMENT"]=lease~placementId; out["ESTATE_REQUEST"]=requestId
  last=journal~last(dir)
  if out["SEQUENCE"]<last["CHILD_SEQUENCE"] then raise syntax 88.900 array("Stale accelerator observation")
  if out["SEQUENCE"]==last["CHILD_SEQUENCE"] & out["STATE"]\==last["CHILD_STATE"] then raise syntax 88.900 array("Conflicting accelerator observation")
  if wordpos(last["STATE"],"SUCCEEDED FAILED CANCELLED REJECTED")>0 then if out["STATE"]\==last["STATE"] then raise syntax 88.900 array("Terminal accelerator state changed")
  last["CHILD_SEQUENCE"]=out["SEQUENCE"]; last["CHILD_STATE"]=out["STATE"]
  last["STATE"]=out["STATE"]; last["SEQUENCE"]+=1
  journal~saveObservation(dir,last)
  signal off syntax
  journal~unlock(dir)
  return out
failed:
  journal~unlock(dir)
  raise syntax 88.900 array("Estate operation not verified; preserve binding; do not redispatch")

/* Fixed owner queue fixture. Queue provisioning (including sender ACL)
   is outside this class. It never derives identity from the payload.
   Reply is staged before ack; a redelivery cannot re-submit the GPU task. */
::class GpuEstateFixtureQueueService public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-07"
::method init
  expose receiver owner manager queue fabric replyAlias principal
  use strict arg receiver,owner,manager,queue,fabric,replyAlias,principal
  if \receiver~isA(.GpuEstateReceiver) then raise syntax 88.900 array("Estate fixture receiver required")
  call estateToken owner
::method processOne
  expose receiver owner manager queue fabric replyAlias principal
  use strict arg
  claimed=manager~claim(queue,principal)
  if \claimed~ok then return claimed
  pkg=claimed~value
  response=self~handle(pkg~payload)
  options=.table~new
  options["securityDomain"]="GPU"; options["persistent"]=.true
  staged=fabric~put(replyAlias,response,options,principal)
  if \staged~ok then do
    ignore=manager~release(queue,pkg~packageId,pkg~claimToken,principal)
    return staged
  end
  acked=manager~ack(queue,pkg~packageId,pkg~claimToken,principal)
  if \acked~ok then return acked
  return .QueueOperationResult~success(response)
::method handle
  expose receiver owner
  use strict arg envelope
  out=.directory~new
  out["SCHEMA"]="rexx.gpu.estate.response/1"
  out["CODE"]="DENIED_OR_UNCERTAIN"; out["SNAPSHOT"]=.nil
  signal on syntax name unavailable
  out["SNAPSHOT"]=receiver~receive(envelope,owner)
  out["CODE"]="OBSERVED"
unavailable:
  return out

::routine estateFields
  use strict arg d,fields
  if d~class\==.directory then raise syntax 88.900 array("Directory required")
  names=fields~makeArray(" ")
  if d~items\=names~items then raise syntax 88.900 array("Wrong estate field count")
  do k over names
    if \d~hasIndex(k) then raise syntax 88.900 array("Missing estate field" k)
  end
::routine estateToken
  use strict arg s
  if \s~isA(.string) then raise syntax 88.900 array("Scalar identity required")
  if s=="" | length(s)>128 | verify(s,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")\=0 then raise syntax 88.900 array("Invalid estate identity")

::requires "GpuPlacement.cls"
::requires "JobNodeNetworkService.cls"
::requires "ObjectQueueFabric.cls"
