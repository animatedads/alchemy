/* Deterministic interface conformance. No cloud calls or accelerator allocation. */
numeric digits 30
count = 0
p = .FixtureProvider~new
gpu = .Gpu~new(p,.true)
call check gpu~capabilities["OPERATIONS"] == "matrix.matmul@1", "capability lookup"
call check gpu~quota["AVAILABLE_SECONDS"] = 2400, "quota read"
call check p~dispatches = 0, "capability and quota reads do not dispatch"

shape = .array~of(2,2)
values = .array~of(1,2,3,4)
a = .GpuTensor~new("float32",shape,values)
b = .GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
shape[1] = 88
values[1] = 99
call check a~shape[1] = 2, "input shape copied"
call check a~payload[1] = 1, "input array copied"
s = a~shape; s[1] = 3
v = a~payload; v[1] = 41
call check a~shape[1] = 2 & a~payload[1] = 1, "tensor getters copied"
call check a~elements = 4 & a~dtype == "FLOAT32", "tensor descriptor"

inputs = .directory~new
inputs["A"] = a; inputs["B"] = b
outputs = .array~of("C")
params = .directory~new
params["PRECISION"] = "float32"
task = .GpuTask~new("matrix.matmul@1",inputs,outputs,20,params)
inputs~remove("A"); outputs[1] = "D"; params["PRECISION"] = "oops"
call check task~inputs~items = 2 & task~outputs[1] == "C" & task~parameters["PRECISION"] == "float32", "task input ownership"
d=task~inputs; d~remove("B")
call check task~inputs~items = 2, "task getter isolation"
call check task~maxGpuSeconds = 20 & task~model == "ANY", "explicit budget and GPU model constraint"

artifact = .GpuArtifact~new("fabric-1",copies("a",64),16,"application/x-rexx-gpu-tensor-le")
large = .GpuTensor~new("FLOAT32",.array~of(2,2),artifact)
call check large~payload~sha256 == copies("A",64), "artifact-backed tensor"
call check .GpuTensor~new("INT64",.array~of(1),.array~of("9223372036854775807"))~elements = 1, "INT64 exact upper bound"
call check .GpuTensor~new("BOOL",.array~of(0),.array~new)~elements = 0, "empty tensor"

job = gpu~submit(task,"test-001")
call check job~state == "QUEUED" & \job~terminal, "queued job"
call check p~dispatches = 1, "one dispatch"
attached = gpu~attach(task,"test-001")
call check attached~state == "QUEUED" & p~dispatches = 1, "attach does not dispatch"
job2 = gpu~submit(task,"test-001")
call check p~dispatches = 1 & job2~id == job~id, "fixture enforces idempotent submit"
call check job~wait(0)~state == "QUEUED", "zero wait does not poll"
call checkError .array~of(job,"RESULT"), "premature result"
p~advance("RUNNING")
job~refresh
call check job~state == "RUNNING", "running state"
job~cancel
call check job~state == "CANCEL_REQUESTED" & \job~terminal, "cancel request not cancellation outcome"
p~advance("SUCCEEDED")
job~refresh
call check job~terminal & job~state == "SUCCEEDED", "race: completed before cancel took effect"
out=job~result
call check out["C"]~payload[1] = 19 & out["C"]~payload[4] = 50, "known result (fixture only)"
out~remove("C")
call check job~result~items = 1, "result directory copied"
e=job~evidence; e["DEVICE_KIND"]="CPU"
call check job~evidence["DEVICE_KIND"]=="GPU" & job~evidence["CHARGED_SECONDS"]=="UNKNOWN", "evidence isolated; no invented charge"
job~cancel; job~refresh
call check job~state=="SUCCEEDED" & p~cancels=1, "terminal job immutable, no extra cancellation"

call checkError .array~of(.Gpu,"NEW",.nil), "provider mandatory"
call checkError .array~of(.Gpu,"NEW",p), "fixture requires explicit opt-in"
call checkError .array~of(.GpuTask,"NEW","matrix.matmul@1.0",task~inputs,task~outputs,20), "version must be canonical integer"
call checkError .array~of(.GpuTensor,"NEW","FLOAT32",.array~of(2),.array~of(1)), "wrong shape"
call checkError .array~of(.GpuTensor,"NEW","UINT8",.array~of(1),.array~of(256)), "UINT8 overflow"
call checkError .array~of(.GpuTensor,"NEW","INT64",.array~of(1),.array~of("9223372036854775808")), "INT64 overflow"
call checkError .array~of(.GpuTensor,"NEW","FLOAT32",.array~of(1),.array~of("NaN")), "nonfinite input"
call checkError .array~of(.GpuTensor,"NEW","FLOAT32",.array~of(1),artifact), "artifact size mismatch"
call checkError .array~of(.GpuArtifact,"NEW","x","not-a-hash",1,"x"), "invalid hash"
call checkError .array~of(.GpuTask,"NEW","matmul",task~inputs,task~outputs,20), "operation version mandatory"
call checkError .array~of(.GpuTask,"NEW","matrix.matmul@1",task~inputs,task~outputs,0), "budget mandatory"
call checkError .array~of(.GpuTask,"NEW","matrix.matmul@1",task~inputs,.array~of("C","C"),20), "duplicate output"
call checkError .array~of(gpu,"ATTACH",task,"missing"), "unknown job not dispatched"
call check p~dispatches=1, "negative tests caused no new dispatch"

do mode over .array~of("wrong-id","cpu","zero-gpu","over-budget","missing-receipt","missing-output","bad-charge","early-result","unknown-state","wrong-mode","space-state","wrong-precision","missing-precision")
  p2=.FixtureProvider~new(mode)
  gpu2=.Gpu~new(p2,.true)
  call checkError .array~of(gpu2,"SUBMIT",task,"bad-001"), "reject provider snapshot:" mode
end
p3=.FixtureProvider~new
gpu3=.Gpu~new(p3,.true)
j3=gpu3~submit(task,"stale-job")
p3~advance("RUNNING")
j3~refresh
p3~rewind
call checkError .array~of(j3,"REFRESH"), "reject stale sequence"
call check j3~state=="RUNNING", "bad snapshot leaves previous state"
p4=.FixtureProvider~new
gpu4=.Gpu~new(p4,.true)
j4=gpu4~submit(task,"lost-job")
p4~advance("UNCERTAIN")
j4~refresh
call check j4~state=="UNCERTAIN" & \j4~terminal, "uncertain is not cancellation or failure"
p4~advance("CANCELLED")
call check j4~wait(2)~state=="CANCELLED", "wait observes authoritative cancellation"
p5=.FixtureProvider~new("ambiguous")
gpu5=.Gpu~new(p5,.true)
call checkError .array~of(gpu5,"SUBMIT",task,"ambiguous-job"), "ambiguous submit raises"
call check p5~dispatches=1, "ambiguous call not retried"
j5=gpu5~attach(task,"ambiguous-job")
call check j5~state=="QUEUED" & p5~dispatches=1, "ambiguous submission reconciled without dispatch"
other=.GpuTask~new("matrix.matmul@1",task~inputs,task~outputs,21)
call checkError .array~of(gpu5,"ATTACH",other,"ambiguous-job"), "attach cannot bind a different task"
call checkError .array~of(gpu5,"SUBMIT",other,"ambiguous-job"), "request ID cannot change payload"
call check p5~dispatches=1, "identity conflict does not dispatch"
p5~advance("LOST")
j5~refresh
call check j5~state=="LOST" & \j5~terminal, "lost is unresolved, not terminal"
p5~advance("FAILED")
j5~refresh
call check j5~terminal & j5~state=="FAILED", "authoritative failure"
call checkError .array~of(j5,"RESULT"), "failed job has no result"
call check gpu~quota["CHARGED_SECONDS"]=="UNKNOWN", "quota uncertainty preserved"
badquota=.Gpu~new(.FixtureProvider~new("bad-quota"),.true)
call checkError .array~of(badquota,"QUOTA"), "negative quota rejected"
amxParams=.directory~new; amxParams["COMPUTE_PRECISION"]="BF16"
amxTask=.GpuTask~new("matrix.matmul@1",task~inputs,task~outputs,20,amxParams)
call check amxTask~computePrecision=="BF16", "compute precision explicit"
amxP=.FixtureProvider~new("amx")
amxGpu=.Gpu~new(amxP,.true)
amxJob=amxGpu~submit(amxTask,"amx-job")
call check amxJob~state=="SUCCEEDED" & amxJob~evidence["DEVICE_KIND"]=="MATRIX_ENGINE", "AMX accelerator (fixture evidence) accepted"
call check amxJob~evidence["ACTUAL_PRECISION"]=="BF16", "AMX explicit reduced precision"
gpuOnlyTask=.GpuTask~new("matrix.matmul@1",task~inputs,task~outputs,20,amxParams,"ANY_GPU")
call checkError .array~of(.Gpu~new(.FixtureProvider~new("amx"),.true),"SUBMIT",gpuOnlyTask,"gpu-only"), "GPU-only task refuses AMX"
call checkError .array~of(.Gpu~new(.FixtureProvider~new("amx"),.true),"SUBMIT",task,"exact-amx"), "AMX precision reduction not implicit"
npuParams=.directory~new; npuParams["COMPUTE_PRECISION"]="FP16"
npuTask=.GpuTask~new("matrix.matmul@1",task~inputs,task~outputs,20,npuParams)
npuJob=.Gpu~new(.FixtureProvider~new("npu"),.true)~submit(npuTask,"npu")
call check npuJob~state=="SUCCEEDED" & npuJob~evidence["DEVICE_KIND"]=="NPU", "NPU evidence accepted"
badParams=.directory~new; badParams["COMPUTE_PRECISION"]="AUTO"
call checkError .array~of(.GpuTask,"NEW","matrix.matmul@1",task~inputs,task~outputs,20,badParams), "invalid precision rejected"
call check task~computePrecision=="EXACT", "default exact precision"
call check .Gpu~module_version=="0.1-dev2" & gpu~module_version=="0.1-dev2", "module_version class and instance"
call check .GpuTask~module_lastChanged=="2026-12-03" & task~module_lastChanged=="2026-12-03", "module_lastChanged class and instance"
.Gpu~configureDefault(p)
call checkError .array~of(.Gpu,"NEW"), "default fixture still requires explicit opt-in"
defaultGpu=.Gpu~new(.nil,.true)
call check defaultGpu~capabilities["OPERATIONS"]=="matrix.matmul@1", "default composition binding"
.Gpu~configureDefault(.nil)
call checkError .array~of(.Gpu,"NEW"), "unconfigured default rejected"
say "PASS" count "native ooRexx interface assertions; GPU usage: ZERO (fixture)"
exit 0

check:
  use arg passed,label
  if passed \= 1 then do
    say "FAIL:" label
    exit 1
  end
  count += 1
  say "PASS:" label
  return

checkError:
  use arg args,label
  signal on syntax name trapExpected
  receiver=args[1]; method=args[2]
  rest=args~section(3)
  receiver~sendWith(method,rest)
  signal off syntax
  say "FAIL (accepted invalid case):" label
  exit 1
trapExpected:
  signal off syntax
  if rc \= 88 then do
    say "FAIL (unexpected syntax)" label rc condition("D")
    exit 1
  end
  count+=1
  say "PASS:" label
  return

::requires "Gpu.cls"

::class FixtureProvider subclass GpuProvider
::attribute dispatches get
::attribute cancels get
::method init
  expose current sequence dispatches cancels savedTask savedId mode
  use strict arg mode="normal"
  current="QUEUED"; sequence=0; dispatches=0; cancels=0; savedTask=.nil; savedId=""
::method id
  return "fixture"
::method executionMode
  return "FIXTURE"
::method capabilities
  d=.directory~new
  d["OPERATIONS"]="matrix.matmul@1"
  d["LIVE"]=0
  return d
::method badQuota
  expose mode
  return mode=="bad-quota"
::method quota
  d=.directory~new
  d["AVAILABLE_SECONDS"]=2400
  d["LIMIT_SECONDS"]=2400
  d["RESERVED_SECONDS"]=0
  d["CONSUMED_SECONDS"]=0
  d["CHARGED_SECONDS"]="UNKNOWN"
  d["SOURCE"]="FIXTURE"
  d["OBSERVED_AT"]="2026-12-02T00:00:00Z"
  d["PERIOD_START"]="2026-12-02T00:00:00Z"
  d["PERIOD_END"]="2026-12-03T00:00:00Z"
  if self~badQuota then d["AVAILABLE_SECONDS"]=-1
  return d
::method submit
  expose dispatches savedTask savedId mode current
  use strict arg task,id
  if savedTask==.nil then do
    dispatches+=1
    savedTask=task; savedId=id
  end
  if savedTask\==task | savedId\==id then raise syntax 88.900 array("Fixture identity mismatch")
  if mode=="ambiguous" then raise syntax 88.900 array("Ambiguous simulated transport")
  if mode\=="normal" & mode\=="early-result" & mode\=="unknown-state" & mode\=="wrong-id" then current="SUCCEEDED"
  return self~snapshot
::method status
  expose savedTask savedId
  use strict arg id,task,timeout
  if savedTask\==task | savedId\==id then raise syntax 88.900 array("Unknown binding")
  return self~snapshot
::method cancel
  expose cancels
  use strict arg id,task
  cancels+=1
  self~advance("CANCEL_REQUESTED")
  return self~status(id,task,1)
::method advance
  expose current sequence
  use strict arg current
  sequence+=1
::method rewind
  expose sequence
  sequence-=1
::method snapshot
  expose current sequence savedId mode
  d=.directory~new
  d["ID"]=savedId; d["PROVIDER"]=self~id; d["SEQUENCE"]=sequence; d["STATE"]=current; d["EXECUTION_MODE"]=self~executionMode
  if current=="SUCCEEDED" | mode=="early-result" then do
    d["DEVICE_KIND"]="GPU"; d["DEVICE_NAME"]="SYNTHETIC-ONLY"; d["ACTUAL_PRECISION"]="EXACT"
    d["GPU_SECONDS"]="0.4"; d["METER_SOURCE"]="FIXTURE"; d["CHARGED_SECONDS"]="UNKNOWN"; d["RECEIPT"]="fixture-not-live"
    r=.directory~new
    r["C"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(19,22,43,50))
    d["RESULT"]=r
  end
  select
    when mode=="wrong-id" then d["ID"]="wrong"
    when mode=="cpu" then d["DEVICE_KIND"]="CPU"
    when mode=="zero-gpu" then d["GPU_SECONDS"]=0
    when mode=="over-budget" then d["GPU_SECONDS"]=21
    when mode=="missing-receipt" then d~remove("RECEIPT")
    when mode=="missing-output" then d["RESULT"]~remove("C")
    when mode=="bad-charge" then d["CHARGED_SECONDS"]=-1
    when mode=="unknown-state" then d["STATE"]="PLANNED"
    when mode=="wrong-mode" then d["EXECUTION_MODE"]="LIVE"
    when mode=="space-state" then d["STATE"]=" SUCCEEDED "
    when mode=="wrong-precision" then d["ACTUAL_PRECISION"]="BF16"
    when mode=="missing-precision" then d~remove("ACTUAL_PRECISION")
    when mode=="amx" then do
      d["DEVICE_KIND"]="MATRIX_ENGINE"; d["DEVICE_NAME"]="INTEL_AMX"; d["ACTUAL_PRECISION"]="BF16"
    end
    when mode=="npu" then do
      d["DEVICE_KIND"]="NPU"; d["DEVICE_NAME"]="INTEL_NPU"; d["ACTUAL_PRECISION"]="FP16"
    end
    otherwise nop
  end
  return d
