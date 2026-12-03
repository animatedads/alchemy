/* This is invoked inside the Space's allocated GPU function. CPython is the
   existing host runtime; the upstream bridge is bidirectional, not forked.
   No Python execution strings, CLI or child processes. */
::class HFGpuTorchBridge public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method run
  use strict arg task,id
  numeric digits 30
  ab=.HFGpuMatrix~validate(task)
  torch=.py~import("torch")
  cuda=torch~cuda
  if cuda~is_available~string\=="1" then raise syntax 88.900 array("CUDA unavailable")
  device=cuda~get_device_properties(0)
  name=device~name~string; vram=device~total_memory~string
  if \datatype(vram,"W") | vram<task~minVramBytes then raise syntax 88.900 array("VRAM requirement not met")
  if task~model=="NVIDIA_RTX_PRO_6000_BLACKWELL" then if pos("RTX PRO 6000",name~upper)=0 | pos("BLACKWELL",name~upper)=0 then raise syntax 88.900 array("Model requirement not met")
  torch~set_float32_matmul_precision("highest")
  if torch~get_float32_matmul_precision~string\=="highest" then raise syntax 88.900 array("Precision policy not established")
  a=ab[1]; b=ab[2]; dt=torch~float32
  if .py~import("sys")~byteorder~string\=="little" then raise syntax 88.900 array("Unsupported byte order")
  kw=.py~kw("dtype",dt)
  ap=torch~frombuffer(.py~getattr("bytearray")~fromhex(.GpuFloat32~encodeAll(a~payload)~c2x),kw)~reshape(a~shape[1],a~shape[2])~to("cuda")
  bp=torch~frombuffer(.py~getattr("bytearray")~fromhex(.GpuFloat32~encodeAll(b~payload)~c2x),kw)~reshape(b~shape[1],b~shape[2])~to("cuda")
  if ap~device~type~string\=="cuda" | bp~device~type~string\=="cuda" then raise syntax 88.900 array("Inputs are not on CUDA")
  startEv=cuda~Event(.py~kw("enable_timing",.py~bool(1)))
  endEv=cuda~Event(.py~kw("enable_timing",.py~bool(1)))
  startEv~record
  cp=torch~matmul(ap,bp)
  endEv~record; endEv~synchronize
  sec=startEv~elapsed_time(endEv)~string/1000
  if cp~device~type~string\=="cuda" | cp~dtype~string\==dt~string then raise syntax 88.900 array("CPU or dtype fallback")
  shape=.array~new
  do dim over cp~shape~makeArrayProxy
    shape~append(dim~string)
  end
  vals=.array~new
  flat=cp~cpu~contiguous~flatten
  raw=flat~numpy~tobytes
  do value over flat~tolist~makeArrayProxy
    vals~append(value~string)
  end
  /* No result files or per-job scratch directory created. Python object
     lifetimes end with the isolated call; ZeroGPU releases on return. */
  observation=.directory~new
  observation["schema"]="rexx-gpu.matrix-result/2"; observation["id"]=.JsonString~new(id)
  observation["operation_id"]="REXX_GPU_MATRIX_MATMUL_V2"
  observation["status"]="COMPLETED"; observation["cleanup"]="DONE"
  observation["device_kind"]="GPU"; observation["device_type"]="cuda"
  observation["device_name"]=name; observation["vram_bytes"]=vram
  observation["gpu_seconds"]=sec; observation["meter_source"]="TORCH_CUDA_EVENT"
  observation["dtype"]=a~dtype; observation["actual_precision"]="EXACT"
  observation["shape"]=shape; observation["values"]=vals; observation["bytes_hex"]=.JsonString~new(raw~c2x)
  discard=.HFGpuMatrix~verifyOutput(task,id,observation)
  return observation
::requires "HFGpuMatrix.cls"
::requires "python.cls"
