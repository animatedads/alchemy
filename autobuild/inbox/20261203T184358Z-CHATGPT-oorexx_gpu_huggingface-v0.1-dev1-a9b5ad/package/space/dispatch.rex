/* Installed, fixed routine; never evaluate a caller's code. Invoked by
   the upstream ooRexx.Interpreter inside the decorated ZeroGPU function. */
use strict arg requestJson,controlJson,actualTier
signal on syntax name failed
req=.json~fromJSON(requestJson)
control=.json~fromJSON(controlJson)
task=.HFGpuMatrix~decode(req)
if control["job_id"]\==req["id"] | control["operation_id"]\=="REXX_GPU_MATRIX_MATMUL_V1" then signal failed
if control["tier"]\==actualTier | control["expected_gpu_seconds"]<>task~maxGpuSeconds then signal failed
numeric digits 30
if actualTier=="ZEROGPU_LARGE" & task~minVramBytes>49152*1048576 then signal failed
observation=.HFGpuTorchBridge~new~run(task,req["id"])
return .json~toJSON(observation)
failed:
  /* No native condition descriptions or caller payloads in remote error. */
  d=.directory~new; d["status"]="FAILED"; d["code"]="REXX_GPU_DISPATCH_FAILED"
  return .json~toJSON(d)
::requires "HFGpuMatrix.cls"
::requires "HFGpuTorchBridge.cls"
