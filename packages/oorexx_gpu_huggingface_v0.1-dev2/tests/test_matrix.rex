n=0
a=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
b=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
ins=.directory~new; ins["A"]=a; ins["B"]=b
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
wire=.HFGpuMatrix~encode(task,"HF-01")
roundtrip=.HFGpuMatrix~decode(.json~fromJSON(.json~toJSON(wire)))
call check roundtrip~operation==task~operation,"wire operation"
call check roundtrip~inputs["A"]~payload[4]==4,"wire values"
call check roundtrip~inputs["B"]~shape[2]==2,"wire shape"
call check roundtrip~maxGpuSeconds==20,"wire budget"
call check roundtrip~model=="ANY_GPU","wire device requirement"
obs=.FixtureObservation~make
ev=.HFGpuMatrix~verifyOutput(task,"HF-01",obs)
call check ev["STATUS"]=="UNCOMMITTED_OBSERVATION","uncommitted result"
call check ev["RESULT"]["C"]~payload[4]==50,"typed result"
call check ev["CHARGED_SECONDS"]=="UNKNOWN","no fabricated billable time"
call check ev["DEVICE_KIND"]=="GPU","observed accelerator kind"
do field over "id device_type dtype meter_source cleanup actual_precision operation_id"~makeArray(" ")
  obs=.FixtureObservation~make
  obs[field]="WRONG"
  call check reject(task,obs),"reject mismatched" field
end
obs=.FixtureObservation~make; obs["gpu_seconds"]=0
call check reject(task,obs),"reject zero duration"
obs=.FixtureObservation~make; obs["gpu_seconds"]=21
call check reject(task,obs),"reject over budget"
obs=.FixtureObservation~make; obs["shape"]=.array~of(1,4)
call check reject(task,obs),"reject shape mismatch"
obs=.FixtureObservation~make; obs["values"]=.array~of(19,22,43)
call check reject(task,obs),"reject output count mismatch"
bad=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"INTEL_NPU")
call check badTask(bad),"reject unsupported model before dispatch"
param=.directory~new; param["COMPUTE_PRECISION"]="BF16"
bad=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,param)
call check badTask(bad),"reject unsupported precision before dispatch"
bad=.GpuTask~new("matrix.matmul@1",ins,.array~of("X"),20)
call check badTask(bad),"reject wrong output before dispatch"
bad=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),121)
call check badTask(bad),"reject duration above envelope before dispatch"
say "PASS" n "native matrix protocol assertions. Fixture only."
exit 0
check: procedure expose n
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  n+=1; say "PASS:" label
  return
reject: procedure
  use strict arg task,obs
  signal on syntax name rejected
  x=.HFGpuMatrix~verifyOutput(task,"HF-01",obs)
  return .false
rejected:
  return .true
badTask: procedure
  use strict arg task
  signal on syntax name refused
  x=.HFGpuMatrix~encode(task,"HF-01")
  return .false
refused:
  return .true
::class FixtureObservation
::method make class
  d=.directory~new
  d["schema"]="rexx-gpu.matrix-result/2"; d["id"]="HF-01"
  d["operation_id"]="REXX_GPU_MATRIX_MATMUL_V2"
  d["status"]="COMPLETED"; d["cleanup"]="DONE"
  d["device_kind"]="GPU"; d["device_type"]="cuda"
  d["device_name"]="NVIDIA RTX PRO 6000 Blackwell"; d["vram_bytes"]=50000000000
  d["gpu_seconds"]=0.0002; d["meter_source"]="TORCH_CUDA_EVENT"
  d["dtype"]="FLOAT32"; d["actual_precision"]="EXACT"
  d["shape"]=.array~of(2,2); d["values"]=.array~of(19,22,43,50); d["bytes_hex"]="000098410000B04100002C4200004842"
  return d
::requires "HFGpuMatrix.cls"
