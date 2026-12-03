/* Colab matrix operation and GpuProvider adapter.
   Architecture: Tom Dyer. Implementation: ChatGPT.
   This package issues only typed Python-library calls from ooRexx. */
::class ColabMatrixOperation public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-03"
::method validate class
  use strict arg task
  numeric digits 30
  if \task~isA(.GpuTask) then call cgError "Expected GpuTask"
  if task~operation\=="matrix.matmul@1" then call cgError "Unsupported Colab operation"
  if task~computePrecision\=="EXACT" then call cgError "Colab initial matrix implementation requires EXACT"
  do k over task~parameters~allIndexes
    if k\=="COMPUTE_PRECISION" then call cgError "Unsupported matmul parameter"
  end
  if task~outputs~items<>1 | task~outputs[1]\=="C" then call cgError "Expected single C output"
  ins=task~inputs
  if ins~items<>2 | \ins~hasIndex("A") | \ins~hasIndex("B") then call cgError "Expected A and B inputs"
  a=ins["A"]; b=ins["B"]
  do t over .array~of(a,b)
    if \t~isA(.GpuTensor) then call cgError "Expected tensor input"
    if t~shape~size<>2 then call cgError "Expected rank two tensor"
    if t~shape[1]<1 | t~shape[2]<1 then call cgError "Empty matrix unsupported"
    if t~elements>65536 then call cgError "Inline tensor exceeds initial transport limit"
    if \t~payload~isA(.array) then call cgError "Artifact-backed tensors require Storage Fabric adapter"
    if t~dtype\=="FLOAT32" & t~dtype\=="FLOAT64" then call cgError "Unsupported matrix dtype"
  end
  if a~dtype\==b~dtype then call cgError "Input dtypes must match"
  if a~shape[2]<>b~shape[1] then call cgError "Incompatible matrix dimensions"
  if a~shape[1]*b~shape[2]>65536 then call cgError "Inline output exceeds limit"
  if task~model\=="ANY" & task~model\=="ANY_GPU" then do
    model=task~model
    if left(model,7)=="NVIDIA_" then model=substr(model,8)
    if wordpos(model,"T4 L4 G4 A100 H100")=0 then call cgError "Unknown Colab GPU model requirement"
  end
  return .true

::method execute class
  use strict arg kernel,task
  numeric digits 30
  self~validate(task)
  ins=task~inputs; a=ins["A"]; b=ins["B"]
  torch=kernel~module("torch")
  cuda=torch~get("cuda")
  available=cuda~invoke("is_available")~value
  if available\==.json~true then call cgError "CUDA unavailable; CPU fallback forbidden"
  device=cuda~invoke("get_device_name",.array~of(0))~value
  if \device~isA(.string) | strip(device)="" then call cgError "GPU identity missing"
  props=cuda~invoke("get_device_properties",.array~of(0))
  vram=props~get("total_memory")~value
  if \datatype(vram,"W") | vram<1 | vram<task~minVramBytes then call cgError "GPU VRAM requirement not met"
  if task~model\=="ANY" & task~model\=="ANY_GPU" then do
    model=task~model
    if left(model,7)=="NVIDIA_" then model=substr(model,8)
    actual=translate(translate(device), "   ","-_/")
    if wordpos(model,actual)=0 then call cgError "Allocated GPU model differs from task requirement"
  end
  /* Prevent TF32 reduced-precision substitution on NVIDIA accelerators. */
  torch~invoke("set_float32_matmul_precision",.array~of(.JsonString~new("highest")))
  accuracy=torch~invoke("get_float32_matmul_precision")~value
  if accuracy\=="highest" then call cgError "Unable to establish exact matmul precision policy"
  dtype=torch~get(translate(a~dtype,"abcdefghijklmnopqrstuvwxyz","ABCDEFGHIJKLMNOPQRSTUVWXYZ"))
  kw=.directory~new; kw["device"]=.JsonString~new("cuda:0"); kw["dtype"]=dtype
  ax=.array~new; by=.array~new
  do v over a~payload; ax~append(v+0); end
  do v over b~payload; by~append(v+0); end
  x=torch~invoke("tensor",.array~of(ax),kw)~invoke("reshape",a~shape)
  y=torch~invoke("tensor",.array~of(by),kw)~invoke("reshape",b~shape)
  if x~get("is_cuda")~value\==.json~true | y~get("is_cuda")~value\==.json~true then call cgError "Input tensors are not CUDA resident"
  eventKw=.directory~new; eventKw["enable_timing"]=.json~true
  s=cuda~invoke("Event",.array~new,eventKw)
  f=cuda~invoke("Event",.array~new,eventKw)
  c=kernel~timedMatmul(torch,x,y,s,f)
  if c~get("is_cuda")~value\==.json~true then call cgError "Matmul did not return a CUDA tensor"
  gotType=c~get("dtype")~text
  wanted="torch."||translate(a~dtype,"abcdefghijklmnopqrstuvwxyz","ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  if gotType\==wanted then call cgError "Output dtype mismatch"
  shape=c~get("shape")~value
  if \shape~isA(.array) then call cgError "Invalid output shape"
  if shape~items<>2 | shape[1]<>a~shape[1] | shape[2]<>b~shape[2] then call cgError "Unexpected output shape"
  ms=s~invoke("elapsed_time",.array~of(f))~value
  if \datatype(ms,"N") then call cgError "CUDA event timing not numeric"
  sec=ms/1000
  if sec<=0 | sec>task~maxGpuSeconds then call cgError "Measured accelerator budget exceeded or not observed"
  data=c~invoke("flatten")~invoke("cpu")~invoke("tolist")~value
  outputsData=.directory~new
  outputsData["C"]=.GpuTensor~new(a~dtype,.array~of(a~shape[1],b~shape[2]),data)
  ev=.directory~new
  ev["DEVICE_KIND"]="GPU"; ev["DEVICE_NAME"]=device; ev["ACTUAL_PRECISION"]="EXACT"
  ev["GPU_SECONDS"]=sec; ev["METER_SOURCE"]="PYTORCH_CUDA_EVENT"
  ev["CHARGED_SECONDS"]="UNKNOWN"; ev["VRAM_BYTES"]=vram
  ev["RESULT"]=outputsData
  /* This is an uncommitted measurement, not a SUCCEEDED snapshot. */
  return ev

::class ColabGpuProvider public subclass GpuProvider
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-03"
::method init
  expose factory authority
  use strict arg factory,authority
  if \factory~hasMethod("CONNECT") | \factory~hasMethod("EXECUTIONMODE") then call cgError "Colab session factory required"
  do methodName over "BEGIN LAUNCH LOOKUP UNCERTAIN CANCEL QUOTA"~makeArray(" ")
    if \authority~hasMethod(methodName) then call cgError "Missing admission/receipt authority method:" methodName
  end
::method id
  return "colab"
::method executionMode
  expose factory
  return factory~executionMode
::method capabilities
  d=.directory~new
  d["PROVIDER"]=self~id; d["EXECUTION_MODE"]=self~executionMode
  d["OPERATIONS"]="matrix.matmul@1"
  d["DEVICE_KINDS"]="GPU"; d["COMPUTE_PRECISIONS"]="EXACT"; d["DTYPES"]="FLOAT32 FLOAT64"
  d["MODELS"]="T4 L4 G4 A100 H100"; d["MAX_INLINE_ELEMENTS"]=65536
  d["ADMISSION"]="EXTERNAL_AUTHORITY_REQUIRED"
  d["LIVE_CAPACITY"]="UNKNOWN"
  return d
::method quota
  expose authority
  return authority~quota
::method submit
  expose factory authority
  use strict arg task,requestId
  .ColabMatrixOperation~validate(task)
  /* The authority owns atomic exact identity, entitlement, budget, dispatch claim
     and the named session lease. No allocation, retry or status inference here. */
  permit=authority~begin(task,requestId)
  if permit["DISPOSITION"]=="EXISTING" then return permit["SNAPSHOT"]
  if permit["DISPOSITION"]\=="DISPATCH" then call cgError "No authorised dispatch claim"
  if permit["HARD_BUDGET_BOUND"]\=="YES" then return authority~uncertain(task,requestId,"NO_ENFORCEABLE_BUDGET_AFTER_CLAIM")
  /* Launch through the authority's managed worker interface. Production launch
     returns the durable queued/running snapshot without waiting for Python/CUDA. */
  signal on syntax name ambiguous
  return authority~launch(task,requestId,permit,factory)
ambiguous:
  signal off syntax
  return authority~uncertain(task,requestId,"COLAB_WORKER_LAUNCH_UNCERTAIN")
::method status
  expose authority
  use strict arg requestId,task,timeout
  return authority~lookup(task,requestId,timeout)
::method cancel
  expose authority
  use strict arg requestId,task
  return authority~cancel(task,requestId)

::class ColabGpuWorker public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-03"
::method execute class
  use strict arg factory,task,permit
  .ColabMatrixOperation~validate(task)
  if permit["HARD_BUDGET_BOUND"]\=="YES" then call cgError "Permit has no enforceable budget"
  transport=.nil; k=.nil
  signal on syntax name ambiguous
  transport=factory~connect(permit["SESSION"])
  k=.ColabKernel~new(transport,permit["NAMESPACE"])
  ev=.ColabMatrixOperation~execute(k,task)
  ev["SESSION"]=permit["SESSION"]
  ev["ENDPOINT"]=transport~endpoint
  k~releaseAll
  transport~close
  return ev
ambiguous:
  signal off syntax
  self~disconnect(transport,k)
  call cgError "Colab execution or disconnect uncertain; reconcile lease"
::method disconnect class
  use strict arg transport,k
  if transport==.nil then return
  signal on syntax name closeOnly
  if k\==.nil then k~releaseAll
closeOnly:
  signal on syntax name done
  transport~close
done:
  signal off syntax
  return

::routine cgError
  use strict arg msg
  raise syntax 88.900 array(msg)

::requires "Gpu.cls"
::requires "ColabKernel.cls"
::requires "json.cls"
