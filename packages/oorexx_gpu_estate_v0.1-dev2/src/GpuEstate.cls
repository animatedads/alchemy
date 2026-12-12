/* Architecture: Tom Dyer. Implementation: ChatGPT.
   Estate accelerator operation boundary, not whole-process migration.
   This initial release is deliberately FIXTURE only. */
::options digits 30

::class GpuEstateCodec public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-12"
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
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-12"
::method jobId class
  use strict arg owner,requestId,task
  call estateToken owner
  call estateToken requestId
  b=.GpuPlacementTaskKey~identity(.array~of("rexx.gpu.estate.job/1",owner,requestId,.GpuPlacementTaskKey~encode(task)))
  return "GPU-"||.SHA256~new(b)~digest~upper
::method request class
  use strict arg owner,requestId,task,requirement,zoneDigest="",computeClass="ACCELERATOR_FIXTURE"
  if \requirement~isA(.JobNodeRequirement) then raise syntax 88.900 array("Trusted node requirement needed")
  select
    when computeClass=="ACCELERATOR_FIXTURE" then tag="GPU.OP:"||task~operation~upper||"/"||task~computePrecision
    when computeClass=="CPU_REFERENCE" then do
      if zoneDigest=="" then raise syntax 88.900 array("CPU estate fixture requires explicit data manifest")
      tag="GPU.TEST:CPU_REFERENCE/"||task~operation~upper||"/"||task~computePrecision
    end
    otherwise raise syntax 88.900 array("Unknown fixture compute class")
  end
  if requirement~tags[tag]==.nil then raise syntax 88.900 array("Exact compute class, operation and precision tag required")
  return .JobPlacementRequest~new(self~jobId(owner,requestId,task),requirement,owner,0,0,0,.nil,zoneDigest)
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
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-12"
::method init
  expose node owner requirement allocator candidate clock journal zoneDigest computeClass
  use strict arg root,node,owner,requirement,allocator,candidate,clock,zoneDigest=""
  call estateToken node
  call estateToken owner
  if \allocator~isA(.JobNodeAllocator) then raise syntax 88.900 array("Allocator required")
  if \candidate~isA(.GpuPlacementCandidate) then raise syntax 88.900 array("Local admission candidate required")
  if candidate~provider~executionMode\=="FIXTURE" then raise syntax 88.900 array("Estate provider is fixture only")
  computeClass="ACCELERATOR_FIXTURE"
  if candidate~tier=="CPU_REFERENCE" then do
    if \candidate~isA(.GpuCpuReferenceCandidate) then raise syntax 88.900 array("Actual Maths CPU reference candidate required")
    if \allocator~eligibilityPolicy~requiresZoning then raise syntax 88.900 array("Zoned allocator required for estate CPU fixture")
    computeClass="CPU_REFERENCE"
  end
  else if candidate~tier\=="LOCAL" then raise syntax 88.900 array("Local fixture candidate required")
  if allocator~eligibilityPolicy~requiresZoning then do
    if length(zoneDigest)\=64 | verify(zoneDigest,"0123456789ABCDEF")\=0 then raise syntax 88.900 array("Trusted exact data manifest digest required")
  end
  else if zoneDigest\=="" then raise syntax 88.900 array("Zoned manifest cannot use an unzoned allocator")
  if \requirement~isA(.JobNodeRequirement) then raise syntax 88.900 array("Requirement required")
  identity=.GpuPlacementTaskKey~identity(.array~of(node,owner,candidate~binding,requirement~canonical,zoneDigest,computeClass))
  journal=.GpuPlacementJournal~new(root,"ESTATE-"||.SHA256~new(identity)~digest~upper,"FIXTURE")
::method receive
  expose node owner requirement allocator candidate clock journal zoneDigest computeClass
  use strict arg envelope,authenticatedOwner
  call estateFields envelope,"SCHEMA ACTION OWNER REQUEST TASK LEASE"
  if envelope["SCHEMA"]\=="rexx.gpu.estate.request/1" then raise syntax 88.900 array("Unknown estate schema")
  if authenticatedOwner\==owner | envelope["OWNER"]\==owner then raise syntax 88.900 array("Owner not authorised")
  action=envelope["ACTION"]
  if wordpos(action,"SUBMIT STATUS CANCEL")=0 | words(action)\=1 then raise syntax 88.900 array("Unsupported estate action")
  task=.GpuEstateCodec~decodeTask(envelope["TASK"])
  requestId=envelope["REQUEST"]
  request=.GpuEstateBinding~request(owner,requestId,task,requirement,zoneDigest,computeClass)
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
  /* A completed child is not permission to publish its result. Recheck
     current authority after potentially long provider operations. */
  if \allocator~verifyLease(lease,request,clock~nowEpochMs) then raise syntax 88.900 array("Lease changed before result observation")
  handle=.GpuJob~new(provider,task,jobId,snap)
  if handle~state=="SUCCEEDED" then do
    evidence=handle~evidence
    if computeClass=="CPU_REFERENCE" & evidence["DEVICE_KIND"]\=="CPU" then raise syntax 88.900 array("CPU reference evidence mismatch")
    if computeClass\=="CPU_REFERENCE" & evidence["DEVICE_KIND"]=="CPU" then raise syntax 88.900 array("Accelerator fixture cannot downgrade to CPU")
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
  if \allocator~verifyLease(lease,request,clock~nowEpochMs) then raise syntax 88.900 array("Lease changed before reply")
  signal off syntax
  journal~unlock(dir)
  return out
failed:
  journal~unlock(dir)
  raise syntax 88.900 array("Estate operation not verified; preserve binding; do not redispatch")

/* Pre-admitted, single-request caller fixture. A transport exchange must
   return the exact response from this dedicated owner's Queue Fabric reply
   route. Allocation/release and cross-host authority are not emulated. */
::class GpuEstateFixtureProvider public subclass GpuProvider
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-12"
::constant executionMode "FIXTURE"
::attribute id get
::method init
  expose id owner requestId taskKey lease exchange remoteProvider jobId
  use strict arg id,owner,requestId,task,lease,remoteProvider,exchange
  call estateToken id
  call estateToken remoteProvider
  taskKey=.GpuPlacementTaskKey~encode(task)
  jobId=.GpuEstateBinding~jobId(owner,requestId,task)
  if lease~jobId\==jobId | lease~ownerNodeId\==owner then raise syntax 88.900 array("Lease identity does not bind fixture request")
::method capabilities
  expose lease
  d=.directory~new
  d["PROVIDER"]=self~id; d["EXECUTION_MODE"]="FIXTURE"
  d["ESTATE_NODE"]=lease~nodeId
  d["ADMISSION"]="PREALLOCATED_FIXTURE_ONLY"
  return d
::method quota
  d=.directory~new
  d["SOURCE"]="Fixture: not a billable allocation"
  d["OBSERVED_AT"]=.GpuKitFiles~stamp
  do key over "PERIOD_START PERIOD_END LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
    d[key]="UNKNOWN"
  end
  return d
::method submit
  use strict arg task,rid
  return self~operate("SUBMIT",task,rid)
::method status
  use strict arg rid,task,timeoutSeconds
  return self~operate("STATUS",task,rid)
::method cancel
  use strict arg rid,task
  return self~operate("CANCEL",task,rid)
::method operate
  expose owner requestId taskKey lease exchange remoteProvider jobId
  use strict arg action,task,rid
  if wordpos(action,"SUBMIT STATUS CANCEL")=0 | words(action)\=1 then raise syntax 88.900 array("Estate action")
  if rid\==requestId | .GpuPlacementTaskKey~encode(task)\==taskKey then raise syntax 88.900 array("Fixture lease bound to a different request")
  response=exchange~transact(.GpuEstateBinding~envelope(action,owner,rid,task,lease))
  call estateFields response,"SCHEMA CODE SNAPSHOT"
  if response["SCHEMA"]\=="rexx.gpu.estate.response/1" | response["CODE"]\=="OBSERVED" then raise syntax 88.900 array("Estate dispatch not observed; do not fall through")
  out=.GpuEstateCodec~decodeSnapshot(response["SNAPSHOT"])
  if out["ID"]\==jobId | out["PROVIDER"]\==remoteProvider | out["EXECUTION_MODE"]\=="FIXTURE" then raise syntax 88.900 array("Remote provider identity mismatch")
  if out["ESTATE_OWNER"]\==owner | out["ESTATE_NODE"]\==lease~nodeId | out["ESTATE_PLACEMENT"]\==lease~placementId | out["ESTATE_REQUEST"]\==rid then raise syntax 88.900 array("Remote placement identity mismatch")
  out["REMOTE_JOB_ID"]=out["ID"]; out["REMOTE_PROVIDER"]=out["PROVIDER"]
  out["ID"]=rid; out["PROVIDER"]=self~id
  return out

/* Fixed owner queue fixture. Queue provisioning (including sender ACL)
   is outside this class. It never derives identity from the payload.
   Reply is staged before ack; a redelivery cannot re-submit the GPU task. */
::class GpuEstateFixtureQueueService public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-12"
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

::requires "GpuCpuReference.cls"
