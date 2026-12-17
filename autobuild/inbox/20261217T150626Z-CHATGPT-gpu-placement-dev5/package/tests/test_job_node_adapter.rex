/* Native fixture: GpuTask hard capability requirements flow into Job-to-Node. */
numeric digits 30
params=.directory~new
params["COMPUTE_PRECISION"]="FP16"
inputs=.directory~new
inputs["A"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(2))
inputs["B"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(3))
task=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),30,params,"ANY_GPU",0)
base=.JobNodeRequirement~new(.array~of("GB"),.array~of("FINANCE"),.nil,.nil, -
  .array~of("NETWORK"),.array~of("OO REXX"),.array~of("SECURE"), -
  "X86_64",1024,0,1,512,0,1,20,.nil,"r13938")
zoneDigest=copies("A",64)
request=.GpuJobNodeAdapter~request(task,"job-gpu-1","owner-mi-1",zoneDigest,base, -
  100,10,123456789,.array~of("APPLICATION.AUTHORIZED"))
call check request~zonePolicyDigest==zoneDigest,"current zonal policy digest retained"
call check request~requirement~jurisdictions~hasIndex("GB"),"base jurisdiction retained"
call check request~requirement~legalDomains~hasIndex("FINANCE"),"base legal domain retained"
call check request~requirement~abilities~hasIndex("NETWORK"),"base ability retained"
call check request~requirement~abilities~hasIndex("GPU_ACCELERATOR"),"GPU hard ability added"
call check request~requirement~minimumMemoryMiB=1024,"host memory constraint retained"
call check request~policyTags~hasIndex("GPU.TASK.OPERATION=MATRIX.MATMUL@1"),"exact GPU operation bound"
call check request~policyTags~hasIndex("GPU.TASK.PRECISION=FP16"),"exact GPU precision bound"
call check request~policyTags~hasIndex("GPU.TASK.MIN_VRAM_BYTES=0"),"device VRAM kept distinct from host memory"
call check request~policyTags~hasIndex("APPLICATION.AUTHORIZED"),"application policy tag retained"

assessor=.GpuJobNodeCapabilityAssessor~new
tags=.array~of("GPU.PROFILE.NPU0.KIND=NPU", -
  "GPU.PROFILE.NPU0.OPERATION=MATRIX.MATMUL@1", -
  "GPU.PROFILE.NPU0.PRECISION=FP16", -
  "GPU.PROFILE.NPU0.MODEL=ANY", -
  "GPU.PROFILE.NPU0.VRAM_BYTES=0")
cap=.NodeCapabilityStatement~new("npu-node",1,"fixture",.nil,.nil,.nil,.nil, -
  .array~of("GPU_ACCELERATOR"),.nil,tags,"X86_64",8192,0,4,"r13938")
reasons=assessor~assess(request,cap,.nil,0)
call check reasons~items=0,"NPU profile satisfies accelerator task without claiming GPU kind"

badTags=.array~of("GPU.PROFILE.GPU0.KIND=GPU", -
  "GPU.PROFILE.GPU0.OPERATION=MATRIX.MATMUL@1", -
  "GPU.PROFILE.GPU0.PRECISION=FP32", -
  "GPU.PROFILE.GPU0.MODEL=ARC", -
  "GPU.PROFILE.GPU0.VRAM_BYTES=4096")
badCap=.NodeCapabilityStatement~new("wrong-node",1,"fixture",.nil,.nil,.nil,.nil, -
  .array~of("GPU_ACCELERATOR"),.nil,badTags,"X86_64",8192,0,4,"r13938")
reasons=assessor~assess(request,badCap,.nil,0)
call check reasons~items=1 & reasons[1]=="GPU_TASK_CAPABILITY_UNAVAILABLE","precision mismatch excludes candidate"

vramTask=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),30,params,"ANY_GPU",2048)
vramRequest=.GpuJobNodeAdapter~request(vramTask,"job-gpu-2","owner-mi-1",zoneDigest)
reasons=assessor~assess(vramRequest,cap,.nil,0)
call check reasons~items=1,"NPU cannot satisfy nonzero dedicated GPU VRAM requirement"

specificTask=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),30,params,"ARC",0)
specificRequest=.GpuJobNodeAdapter~request(specificTask,"job-gpu-3","owner-mi-1",zoneDigest)
reasons=assessor~assess(specificRequest,cap,.nil,0)
call check reasons~items=1,"model-specific request excludes generic NPU model"

badDigest=.false
signal on syntax name rejected
.GpuJobNodeAdapter~request(task,"job-gpu-4","owner-mi-1","NOT-A-DIGEST")
signal off syntax
signal afterBadDigest
rejected:
  badDigest=.true
afterBadDigest:
call check badDigest,"unzoned GPU placement request refused"

badTags=.false
signal on syntax name forged
.GpuJobNodeAdapter~request(task,"job-gpu-5","owner-mi-1",zoneDigest,.nil,0,0,0, -
  .array~of("GPU.TASK.OPERATION=MATRIX.MATMUL@1"))
signal off syntax
signal afterForged
forged:
  badTags=.true
afterForged:
call check badTags,"caller cannot forge GPU requirement tags"
say "GPU_JOB_NODE_ADAPTER_PASS 16"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return

::requires "GpuJobNodeAdapter.cls"
