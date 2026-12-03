/* Colab matrix operation, executed through resident library calls.
   Architecture: Tom Dyer. Implementation: ChatGPT (0.1-dev1); Claude (Opus 5.5) from 0.1-dev2.
   This package issues only typed Python-library calls from ooRexx.

   0.1-dev2 (Claude): FLOAT32 inputs travel as their exact canonical bytes
   (torch.frombuffer), the output comes back both as values and as the VM's
   own little-endian bytes so the provider can check one against the other,
   and FLOAT64 waits for a FLOAT64 receipt check. The GpuProvider now lives in
   ColabGpuProvider.cls, on oorexx_gpu_provider_kit. */
::class ColabMatrixOperation public
::constant module_version "0.1-dev2"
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
    if t~dtype\=="FLOAT32" then call cgError "Unsupported matrix dtype: 0.1-dev2 verifies FLOAT32 receipts only"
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
  /* Exact inputs: the canonical little-endian FLOAT32 bytes, rounded from the
     decimal text once, in ooRexx (ties to even), then copied to the GPU. */
  fb=.directory~new; fb["dtype"]=dtype
  to=.directory~new; to["device"]=.JsonString~new("cuda:0")
  x=torch~invoke("frombuffer",.array~of(.ColabBytes~new(.GpuFloat32~encodeAll(a~payload))),fb)~invoke("reshape",a~shape)~invoke("to",.array~new,to)
  y=torch~invoke("frombuffer",.array~of(.ColabBytes~new(.GpuFloat32~encodeAll(b~payload))),fb)~invoke("reshape",b~shape)~invoke("to",.array~new,to)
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
  flat=c~invoke("flatten")~invoke("cpu")
  data=flat~invoke("tolist")~value
  /* The same output as the VM's own bytes: the provider checks the values
     against them and hashes them for the receipt. */
  bytesHex=flat~invoke("numpy")~invoke("tobytes")~invoke("hex")~value
  outputsData=.directory~new
  outputsData["C"]=.GpuTensor~new(a~dtype,.array~of(a~shape[1],b~shape[2]),data)
  ev=.directory~new
  ev["DEVICE_KIND"]="GPU"; ev["DEVICE_NAME"]=device; ev["ACTUAL_PRECISION"]="EXACT"
  ev["GPU_SECONDS"]=sec; ev["METER_SOURCE"]="PYTORCH_CUDA_EVENT"
  ev["CHARGED_SECONDS"]="UNKNOWN"; ev["VRAM_BYTES"]=vram
  ev["RESULT"]=outputsData
  ev["RESULT_BYTES_HEX"]=bytesHex
  /* This is an uncommitted measurement, not a SUCCEEDED snapshot. */
  return ev

::class ColabGpuWorker public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-03"
::method execute class
  /* Attach to the named session, run the operation, release the remote
     namespace and close the transport. The session itself is released by the
     caller (ColabSessionControl), not here. */
  use strict arg factory,sessionName,namespace,task
  .ColabMatrixOperation~validate(task)
  transport=.nil; k=.nil
  signal on syntax name ambiguous
  transport=factory~connect(sessionName)
  k=.ColabKernel~new(transport,namespace)
  ev=.ColabMatrixOperation~execute(k,task)
  ev["SESSION"]=sessionName
  ev["ENDPOINT"]=transport~endpoint
  k~releaseAll
  transport~close
  return ev
ambiguous:
  signal off syntax
  co=condition("O")
  self~disconnect(transport,k)
  if co\==.nil then call cgError "Colab execution failed:" co~message
  call cgError "Colab execution failed"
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

::requires "GpuProviderKit.cls"
::requires "ColabKernel.cls"
::requires "json.cls"
