/* Architecture: Tom Dyer. Code: ChatGPT.
   Native verified input materialisation over Storage Fabric and the
   published placement journal/task-key primitive. No Python job scripts. */
::options digits 30

::class GpuFabricFloat32 public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::method decodeAll class
  use strict arg raw
  numeric digits 120
  if \raw~isA(.string) then raise syntax 88.900 array("FLOAT32 byte string required")
  if raw~length<4 | raw~length//4\=0 | raw~length>262144 then raise syntax 88.900 array("Invalid FLOAT32 byte count")
  factors=.array~new(255)
  values=.array~new
  do offset=1 to raw~length by 4
    bits=c2d(reverse(substr(raw,offset,4)))
    sign=bits%2147483648
    rest=bits//2147483648
    exponent=rest%8388608
    mantissa=rest//8388608
    if exponent=255 then raise syntax 88.900 array("Non-finite tensor element refused")
    if exponent=0 & mantissa=0 then do
      if sign=1 then values~append("-0")
      else values~append("0")
      iterate
    end
    idx=exponent+1
    if \factors~hasIndex(idx) then do
      if exponent=0 then factors[idx]=2**-149
      else factors[idx]=2**(exponent-150)
    end
    if exponent>0 then mantissa+=8388608
    v=mantissa*factors[idx]
    if sign=1 then v=-v
    values~append(v)
  end
  return values

/* New opt-in input composition. Client still sees the exact original
   GpuTask and external request ID; the child gets independently bound
   materialised input and a deterministic, separate request identity. */
::class GpuFabricInputProvider public subclass GpuProvider
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::attribute id get
::method init
  expose child storage journal id accessGate
  use strict arg child,storage,root,authorityIdentity
  if \child~isA(.GpuProvider) | \storage~isA(.GpuFabricOutputAuthority) then raise syntax 88.900 array("Real provider and Storage authority required")
  if child~executionMode\==storage~executionMode then raise syntax 88.900 array("Pipeline mode mismatch")
  if \authorityIdentity~isA(.string) then raise syntax 88.900 array("Stable compute authority identity required")
  if authorityIdentity=="" | verify(authorityIdentity,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-@")\=0 | length(authorityIdentity)>128 then raise syntax 88.900 array("Stable compute authority token required")
  storage~validateInputRoot(root)
  id="fabric-input@"||.SHA256~new(.GpuPlacementTaskKey~identity(.array~of(child~id,storage~id,root,authorityIdentity,child~executionMode)))~digest~lower
  journal=.GpuPlacementJournal~new(root,id,child~executionMode)
  accessGate=.object~new
::method executionMode
  expose child
  return child~executionMode
::method capabilities
  expose child
  caps=child~capabilities~copy
  caps["PROVIDER"]=self~id
  caps["STORAGE_INPUTS"]="VERIFIED_LOCAL_FLOAT32_SNAPSHOT"
  caps["STORAGE_INPUT_MAX_ELEMENTS"]=65536
  caps["STORAGE_INPUT_TRANSPORT"]="MATERIALISED_INLINE_CURRENT_PROVIDER_ENVELOPE"
  return caps
::method quota
  expose child
  return child~quota
::method validateTask
  use strict arg task
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GpuTask required")
  if task~operation\=="matrix.matmul@1" then raise syntax 88.900 array("Matrix pipeline supports matrix.matmul@1")
  expected=task~outputs
  if expected~items\=1 then raise syntax 88.900 array("Matrix pipeline supports C only")
  if expected[1]\=="C" then raise syntax 88.900 array("Matrix pipeline supports C only")
  inputs=task~inputs
  if inputs~items\=2 | \inputs~hasIndex("A") | \inputs~hasIndex("B") then raise syntax 88.900 array("A and B required")
  do name over .array~of("A","B")
    tensor=inputs[name]
    if \tensor~isA(.GpuTensor) then raise syntax 88.900 array("Typed FLOAT32 tensors required")
    if tensor~dtype\=="FLOAT32" then raise syntax 88.900 array("FLOAT32 tensors required")
    if tensor~shape~items\=2 then raise syntax 88.900 array("Rank-two matrices required")
    if tensor~elements<1 | tensor~elements>65536 then raise syntax 88.900 array("Matrix exceeds current provider envelope")
    payload=tensor~payload
    if payload~isA(.GpuArtifact) then do
      if payload~objectId\=="sha256:"||payload~sha256~lower then raise syntax 88.900 array("Canonical content-addressed artifact required")
      if payload~mediaType\=="application/x-rexx-gpu-tensor-le" then raise syntax 88.900 array("Canonical tensor format required")
      if payload~bytes\=tensor~elements*4 then raise syntax 88.900 array("Artifact size mismatch")
    end
    else if \payload~isA(.array) then raise syntax 88.900 array("Invalid tensor payload")
  end
  if inputs["A"]~shape[2]\=inputs["B"]~shape[1] then raise syntax 88.900 array("Incompatible matrix dimensions")
  if inputs["A"]~shape[1]*inputs["B"]~shape[2]>65536 then raise syntax 88.900 array("Output exceeds current provider envelope")
::method submit
  expose accessGate
  use strict arg task,requestId
  return self~operate("SUBMIT",task,requestId,10,accessGate)
::method status
  expose accessGate
  use strict arg requestId,task,timeoutSeconds
  return self~operate("STATUS",task,requestId,timeoutSeconds,accessGate)
::method cancel
  expose accessGate
  use strict arg requestId,task
  return self~operate("CANCEL",task,requestId,10,accessGate)
::method childRequestId
  use strict arg requestId
  return "fabric-input-"||.SHA256~new(.GpuPlacementTaskKey~identity(.array~of(self~id,requestId)))~digest~lower
::method operate
  expose journal accessGate
  use strict arg action,task,requestId,timeoutSeconds,gate
  if gate\==accessGate then raise syntax 88.900 array("Input dispatch gate is internal")
  self~validateTask(task)
  canonical=.GpuPlacementTaskKey~encode(task)
  dir=journal~directory(requestId)
  isNew=.false
  if action=="SUBMIT" then isNew=journal~claim(dir)
  else if \SysIsFileDirectory(dir) then raise syntax 88.900 array("Unknown pipeline request")
  journal~lock(dir)
  signal on syntax name interrupted
  journal~bindTask(dir,canonical,isNew)
  answer=self~operateLocked(action,task,requestId,timeoutSeconds,dir,isNew,accessGate)
  signal off syntax
  journal~unlock(dir)
  return answer
interrupted:
  detail=condition("O")~message
  journal~unlock(dir)
  raise syntax 88.900 array("Pipeline request preserved; no dispatch replay:" detail)
::method operateLocked
  expose child storage journal accessGate
  use strict arg action,task,requestId,timeoutSeconds,dir,isNew,gate
  if gate\==accessGate then raise syntax 88.900 array("Input dispatch gate is internal")
  projected=self~materialize(task,dir,isNew,gate)
  key=.GpuPlacementTaskKey~encode(projected)
  binding=dir||"/task.materialized"
  if isNew then do
    if SysFileExists(binding) then raise syntax 88.900 array("Unexpected materialised binding")
    journal~write(binding,key)
  end
  else do
    if \SysFileExists(binding) then raise syntax 88.900 array("Incomplete input binding; no replay")
    if .GpuKitFiles~readBytes(binding)\==key then raise syntax 88.900 array("Materialised task changed")
  end
  innerId=self~childRequestId(requestId)
  last=journal~last(dir)
  select
    when isNew & action=="SUBMIT" then snap=child~submit(projected,innerId)
    when action=="CANCEL" then snap=child~cancel(innerId,projected)
    otherwise snap=child~status(innerId,projected,timeoutSeconds)
  end
  handle=.GpuJob~new(child,projected,innerId,snap)
  out=handle~evidence
  childSeq=out["SEQUENCE"]
  if childSeq<last["CHILD_SEQUENCE"] then raise syntax 88.900 array("Stale input child observation")
  if childSeq=last["CHILD_SEQUENCE"] & out["STATE"]\==last["CHILD_STATE"] then raise syntax 88.900 array("Conflicting input child observation")
  if last["STATE"]\=="" then if wordpos(last["STATE"],"SUCCEEDED FAILED CANCELLED REJECTED")>0 then if last["STATE"]\==out["STATE"] then raise syntax 88.900 array("Terminal input child changed")
  last["CHILD_SEQUENCE"]=childSeq; last["CHILD_STATE"]=out["STATE"]
  last["SEQUENCE"]+=1; last["STATE"]=out["STATE"]
  journal~saveObservation(dir,last)
  out["ID"]=requestId
  out["PROVIDER"]=self~id
  out["INPUT_COMPUTE_PROVIDER"]=child~id
  out["INPUT_COMPUTE_REQUEST"]=innerId
  out["INPUT_STORAGE_AUTHORITY"]=storage~id
  count=0
  inputs=task~inputs
  do name over .array~of("A","B")
    payload=inputs[name]~payload
    if \payload~isA(.GpuArtifact) then iterate
    stem="STORAGE_INPUT_"||name||"_"
    out[stem||"OBJECT_ID"]=payload~objectId
    out[stem||"SHA256"]=payload~sha256~lower
    out[stem||"BYTES"]=payload~bytes
    count+=1
  end
  out["STORAGE_INPUT_COUNT"]=count
  out["STORAGE_INPUT_PROOF"]="VERIFIED_RETAINED_SNAPSHOT"
  if count=0 then out["STORAGE_INPUT_PROOF"]="INLINE_ONLY"
  if handle~state=="SUCCEEDED" then out["RESULT"]=handle~result
  return out
::method materialize
  expose storage journal accessGate
  use strict arg task,dir,isNew,gate
  if gate\==accessGate then raise syntax 88.900 array("Input materialisation is internal")
  inputs=task~inputs
  do name over .array~of("A","B")
    tensor=inputs[name]
    payload=tensor~payload
    if \payload~isA(.GpuArtifact) then iterate
    path=dir||"/"||name||".f32"
    if isNew then do
      if SysFileExists(path) then raise syntax 88.900 array("Unexpected input snapshot")
      raw=storage~readArtifact(payload)
      journal~write(path,raw)
    end
    else do
      if \SysFileExists(path) then raise syntax 88.900 array("Input snapshot missing; no replay")
      if stream(path,"C","QUERY SIZE")\=payload~bytes then raise syntax 88.900 array("Input snapshot size mismatch")
      raw=.GpuKitFiles~readBytes(path)
    end
    if raw~length\=payload~bytes | storage~digestBytes(raw)["DIGEST"]\==payload~sha256~lower then raise syntax 88.900 array("Input snapshot integrity mismatch")
    values=.GpuFabricFloat32~decodeAll(raw)
    inputs[name]=.GpuTensor~new("FLOAT32",tensor~shape,values)
  end
  return .GpuTask~new(task~operation,inputs,task~outputs,task~maxGpuSeconds,task~parameters,task~model,task~minVramBytes)

/* Combined input + output pipeline; same .Gpu / .GpuJob public API and
   same storedTensor(job) extraction. Dev1 constructor is unchanged. */
::class GpuStoragePipelineProvider public subclass GpuStorageProvider
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::attribute inputProvider get
::method init
  expose inputProvider
  use strict arg child,storage,inputRoot,authorityIdentity
  inputProvider=.GpuFabricInputProvider~new(child,storage,inputRoot,authorityIdentity)
  self~init:super(inputProvider,storage)
::method checkTask
  expose inputProvider
  use strict arg task
  inputProvider~validateTask(task)

::requires "GpuStorage.cls"
::requires "GpuPlacement.cls"
