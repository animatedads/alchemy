/* Native executable, allowlisted matrix protocol. All validation and arithmetic
   policy reside here; bridge receives typed library calls, never code strings. */
::class HFGpuMatrix public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-03"
::method validate class
  use strict arg task
  numeric digits 30
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GPU task required")
  if task~operation\=="matrix.matmul@1" | task~computePrecision\=="EXACT" then raise syntax 88.900 array("Unsupported operation or arithmetic precision")
  if task~maxGpuSeconds>120 then raise syntax 88.900 array("Duration outside first endpoint envelope")
  if task~minVramBytes>98304*1048576 then raise syntax 88.900 array("VRAM exceeds ZeroGPU envelope")
  if wordpos(task~model,"ANY ANY_GPU NVIDIA_RTX_PRO_6000_BLACKWELL")=0 then raise syntax 88.900 array("Unsupported accelerator model")
  ins=task~inputs; outs=task~outputs
  if ins~items<>2 | \ins~hasIndex("A") | \ins~hasIndex("B") then raise syntax 88.900 array("Inputs must be A and B")
  if outs~items<>1 then raise syntax 88.900 array("Output must be C")
  if outs[1]\=="C" then raise syntax 88.900 array("Output must be C")
  a=ins["A"]; b=ins["B"]
  if a~dtype\=="FLOAT32" | a~dtype\==b~dtype then raise syntax 88.900 array("Matching FLOAT32 required")
  ash=a~shape; bsh=b~shape
  if ash~items<>2 | bsh~items<>2 then raise syntax 88.900 array("Rank two required")
  if ash[1]<1 | ash[2]<1 | bsh[1]<1 | bsh[2]<1 | ash[2]<>bsh[1] then raise syntax 88.900 array("Incompatible matrix dimensions")
  if ash[1]*ash[2]>65536 | bsh[1]*bsh[2]>65536 | ash[1]*bsh[2]>65536 then raise syntax 88.900 array("Inline transport bound exceeded")
  if \a~payload~isA(.array) | \b~payload~isA(.array) then raise syntax 88.900 array("Artifact binding not yet qualified")
  if task~parameters~items>1 then raise syntax 88.900 array("Unexpected parameters")
  if task~parameters~items=1 & \task~parameters~hasIndex("COMPUTE_PRECISION") then raise syntax 88.900 array("Unexpected parameter")
  return .array~of(a,b)
::method encode class
  use strict arg task,id
  tensors=self~validate(task)
  if \id~isA(.string) then raise syntax 88.900 array("Invalid request identity")
  if length(id)<1 | length(id)>128 | verify(id,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-@")<>0 then raise syntax 88.900 array("Invalid request identity")
  p=.directory~new
  p["schema"]="rexx-gpu.matrix/2"; p["id"]=.JsonString~new(id)
  p["operation"]=task~operation; p["precision"]=task~computePrecision
  p["model"]=task~model; p["min_vram_bytes"]=task~minVramBytes
  p["max_gpu_seconds"]=task~maxGpuSeconds
  p["dtype"]=tensors[1]~dtype
  p["a_shape"]=tensors[1]~shape; p["a_values"]=tensors[1]~payload
  p["b_shape"]=tensors[2]~shape; p["b_values"]=tensors[2]~payload
  do prefix over .array~of("a","b")
    values=.array~new
    do v over p[prefix||"_values"]
      values~append(.JsonString~new(v))
    end
    p[prefix||"_values"]=values
    p[prefix||"_hex"]=.JsonString~new(.GpuFloat32~encodeAll(values)~c2x)
  end
  return p
::method decode class
  use strict arg p
  if \p~isA(.directory) then raise syntax 88.900 array("Matrix request object required")
  if p["schema"]\=="rexx-gpu.matrix/2" | p["operation"]\=="matrix.matmul@1" then raise syntax 88.900 array("Unsupported matrix protocol")
  a=.GpuTensor~new(p["dtype"],p["a_shape"],p["a_values"])
  b=.GpuTensor~new(p["dtype"],p["b_shape"],p["b_values"])
  inputs=.directory~new; inputs["A"]=a; inputs["B"]=b
  parameters=.directory~new; parameters["COMPUTE_PRECISION"]=p["precision"]
  task=.GpuTask~new(p["operation"],inputs,.array~of("C"),p["max_gpu_seconds"],parameters,p["model"],p["min_vram_bytes"])
  check=self~encode(task,p["id"])
  do prefix over .array~of("a","b")
    if p[prefix||"_hex"]\==check[prefix||"_hex"] then raise syntax 88.900 array("Input byte binding mismatch")
  end
  return task
::method verifyOutput class
  use strict arg task,id,response
  numeric digits 30
  tensors=self~validate(task)
  if \response~isA(.directory) then raise syntax 88.900 array("Missing observation")
  if response["schema"]\=="rexx-gpu.matrix-result/2" | response["id"]\==id then raise syntax 88.900 array("Observation binding mismatch")
  if response["status"]\=="COMPLETED" | response["cleanup"]\=="DONE" then raise syntax 88.900 array("Incomplete observation")
  if response["operation_id"]\=="REXX_GPU_MATRIX_MATMUL_V2" then raise syntax 88.900 array("Operation mismatch")
  if response["device_kind"]\=="GPU" | response["device_type"]\=="cuda" | response["actual_precision"]\==task~computePrecision then raise syntax 88.900 array("Accelerator or precision mismatch")
  name=response["device_name"]
  if \name~isA(.string) then raise syntax 88.900 array("Device name required")
  if name~strip=="" | length(name)>128 then raise syntax 88.900 array("Device name required")
  if pos("NVIDIA",name~upper)=0 then raise syntax 88.900 array("Expected NVIDIA GPU")
  if task~model=="NVIDIA_RTX_PRO_6000_BLACKWELL" then if pos("RTX PRO 6000",name~upper)=0 | pos("BLACKWELL",name~upper)=0 then raise syntax 88.900 array("Exact accelerator mismatch")
  vram=response["vram_bytes"]
  if \datatype(vram,"W") | vram<task~minVramBytes | vram<=0 then raise syntax 88.900 array("Insufficient observed VRAM")
  sec=response["gpu_seconds"]
  if \datatype(sec,"N") | sec<=0 | sec>task~maxGpuSeconds then raise syntax 88.900 array("Invalid device timing")
  if response["meter_source"]\=="TORCH_CUDA_EVENT" then raise syntax 88.900 array("Device meter not recognised")
  if response["dtype"]\==tensors[1]~dtype then raise syntax 88.900 array("Output dtype mismatch")
  shape=response["shape"]
  if \shape~isA(.array) then raise syntax 88.900 array("Output shape missing")
  if shape~items<>2 then raise syntax 88.900 array("Output rank mismatch")
  if shape[1]<>tensors[1]~shape[1] | shape[2]<>tensors[2]~shape[2] then raise syntax 88.900 array("Output shape mismatch")
  c=.GpuTensor~new(response["dtype"],shape,response["values"])
  hx=response["bytes_hex"]
  if \hx~isA(.string) then raise syntax 88.900 array("Missing canonical output bytes")
  if length(hx)<>8*c~payload~items | verify(hx~upper,"0123456789ABCDEF")<>0 then raise syntax 88.900 array("Invalid canonical output bytes")
  raw=hx~x2c
  do i=1 to c~payload~items
    if \.GpuFloat32~agrees(c~payload[i],raw~substr(i*4-3,4)) then raise syntax 88.900 array("Output byte/value mismatch")
  end
  ev=.directory~new; ev["CANONICAL_BYTES"]=raw; outputs=.directory~new; outputs["C"]=c
  ev["DEVICE_KIND"]="GPU"; ev["DEVICE_NAME"]=name
  ev["ACTUAL_PRECISION"]=task~computePrecision
  ev["GPU_SECONDS"]=sec; ev["METER_SOURCE"]="TORCH_CUDA_EVENT"
  ev["CHARGED_SECONDS"]="UNKNOWN"; ev["VRAM_BYTES"]=vram
  ev["RESULT"]=outputs; ev["STATUS"]="UNCOMMITTED_OBSERVATION"
  return ev
::requires "Gpu.cls"
::requires "json.cls"

::requires "GpuProviderKit.cls"
