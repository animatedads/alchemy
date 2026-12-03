t=.HFSpaceTarget~new("test/rexx-gpu","https://test-rexx-gpu.hf.space",.nil,.nil, -
 .HFSpaceEndpoint~new("rexx_gpu_large","V1_DATA"),.HFSpaceEndpoint~new("rexx_gpu_xlarge","V1_DATA"),"_job","request")
adapter=.FixtureAdapter~new(t)
budget=.HFZeroGpuQuotaBudget~new(2400,2400,.false,"TEST")
runner=.HFSpaceJobRunner~new(adapter,budget)
worker=.HFGpuSpaceWorker~new(runner)
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
ev=worker~execute(task,"job-001")
if ev["STATUS"]\=="UNCOMMITTED_OBSERVATION" then exit 2
if ev["RESULT"]["C"]~payload[4]<>50 then exit 3
if ev["EVENT_ID"]\=="event-1" then exit 4
if adapter~calls<>1 | budget~remainingIncludedSeconds<>2380 then exit 5
say "PASS: actual HFSpaceJobRunner, fixed operation, endpoint and included accounting"
say "PASS: exact worker evidence and typed output"
bad=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),121)
if \refused(worker,bad,"job-bad") | adapter~calls<>1 then exit 6
say "PASS: invalid task did not dispatch"
empty=.HFZeroGpuQuotaBudget~new(2400,1,.false,"TEST")
worker2=.HFGpuSpaceWorker~new(.HFSpaceJobRunner~new(adapter,empty))
if \refused(worker2,task,"out-of-quota") | adapter~calls<>1 then exit 7
say "PASS: insufficient quota did not dispatch"
adapter~mode="LOST"
if \refused(worker,task,"lost") | adapter~calls<>2 then exit 8
say "PASS: ambiguous result stays unresolved, no resubmission"
say "PASS 5 worker assertions. Existing runner executed over fixture, no remote GPU."
exit 0
refused: procedure
  use strict arg worker,task,id
  signal on syntax name nope
  x=worker~execute(task,id)
  return .false
nope:
  return .true
::class FixtureAdapter
::attribute target get
::attribute calls get
::attribute mode
::method init
  expose target calls mode payload
  use strict arg target
  calls=0; mode="OK"; payload=.nil
::method submit
  expose calls payload
  use strict arg endpoint,payload
  calls+=1
  if endpoint~name\=="rexx_gpu_large" then raise syntax 88.900 array("Wrong endpoint")
  if payload["_job"]["operation_id"]\=="REXX_GPU_MATRIX_MATMUL_V2" then raise syntax 88.900 array("Wrong operation")
  if payload["_job"]["job_id"]\==payload["request"]["id"] then raise syntax 88.900 array("Wrong binding")
  if payload["_job"]["expected_gpu_seconds"]<>20 then raise syntax 88.900 array("Wrong budget")
  return .array~of(.true,"OK","event-1")
::method poll
  expose mode payload
  use strict arg endpoint,eventId
  if mode=="LOST" then return .array~of(.false,"TIMEOUT","")
  d=.directory~new
  d["schema"]="rexx-gpu.matrix-result/2"; d["id"]=payload["request"]["id"]
  d["operation_id"]="REXX_GPU_MATRIX_MATMUL_V2"
  d["status"]="COMPLETED"; d["cleanup"]="DONE"
  d["device_kind"]="GPU"; d["device_type"]="cuda"
  d["device_name"]="NVIDIA RTX PRO 6000 Blackwell"; d["vram_bytes"]=50000000000
  d["gpu_seconds"]=0.0002; d["meter_source"]="TORCH_CUDA_EVENT"
  d["dtype"]="FLOAT32"; d["actual_precision"]="EXACT"
  d["shape"]=.array~of(2,2); d["values"]=.array~of(19,22,43,50); d["bytes_hex"]="000098410000B04100002C4200004842"
  return .array~of(.true,"OK",.json~toJSON(.array~of(d)))
::requires "HFGpuSpaceWorker.cls"
