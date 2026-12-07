/* Bounded CPU reference test; no accelerator or cloud usage. */
numeric digits 30
root=SysTempFileName("/tmp/gpu-cpu-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root)
.GpuKitFiles~makeTree(root||"/cpu")
.GpuKitFiles~makeTree(root||"/router")
cpu=.GpuCpuReferenceProvider~new(root||"/cpu")
gpu=.Gpu~new(cpu,.true)
inputs=.directory~new
inputs["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
inputs["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),10)
call check deniedFixture(cpu),"fixture requires explicit opt-in"
job=gpu~submit(task,"CPU-1")
call check job~state=="SUCCEEDED","CPU reference executed"
vals=job~result["C"]~payload
call check vals[1]=19 & vals[2]=22 & vals[3]=43 & vals[4]=50,"actual Maths matrix result"
ev=job~evidence
call check ev["DEVICE_KIND"]=="CPU" & ev["TEST_FALLBACK"]=="CPU_REFERENCE" & ev["EXECUTION_MODE"]=="FIXTURE","honest CPU fixture evidence"
call check ev["GPU_SECONDS"]==0 & ev["CHARGED_SECONDS"]==0,"no GPU minutes or charges"
call check gpu~quota["CONSUMED_SECONDS"]==0,"GPU quota untouched"
cpu=.GpuCpuReferenceProvider~new(root||"/cpu")
gpu=.Gpu~new(cpu,.true)
job2=gpu~attach(task,"CPU-1")
call check job2~state=="SUCCEEDED" & job2~evidence["RECEIPT"]==ev["RECEIPT"],"restart retrieves verified committed output"
other=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),11)
call check changed(gpu,other,"CPU-1"),"changed task binding denied"
strict=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),10,.directory~new,"ANY_GPU")
call check gpu~submit(strict,"CPU-2")~state=="REJECTED","GPU-only contract refused"
params=.directory~new; params["COMPUTE_PRECISION"]="FP16"
reduced=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),10,params)
call check gpu~submit(reduced,"CPU-3")~state=="REJECTED","unimplemented reduced precision refused"
bad=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),10,.directory~new,"ANY",1)
call check gpu~submit(bad,"CPU-4")~state=="REJECTED","VRAM requirement refused"
inputs2=.directory~new
inputs2["A"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(0.1))
inputs2["B"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(0.2))
frac=.GpuTask~new("matrix.matmul@1",inputs2,.array~of("C"),10)
val=gpu~submit(frac,"CPU-5")~result["C"]~payload[1]
call check .GpuFloat32~encode(val)~c2x=="0BD7A33C","FLOAT32 input and output rounding"
lc=.AbsentCandidate~new(.UnavailableProvider~new,"local","LOCAL","test-local")
cc=.GpuCpuReferenceCandidate~new(cpu,"cpu",root||"/cpu")
router=.GpuPlacement~new(root||"/router","CPU-TEST-ROUTER","FIXTURE",.array~of(cc,lc))
call check router~plan(task)["TIER"]=="CPU_REFERENCE","last tier chosen only after local refusal"
r=.Gpu~new(router,.true)~submit(task,"AUTO-CPU")
call check r~state=="SUCCEEDED" & r~evidence["PLACEMENT_TIER"]=="CPU_REFERENCE" & r~result["C"]~payload[4]=50,"ordinary Gpu automatic fixture fallback"
call check router~plan(strict)["DISPOSITION"]=="REJECTED","GPU-only route not relaxed"
/* CPU reference is last and cannot rescue an ambiguous dispatch. */
.GpuKitFiles~makeTree(root||"/router2")
accelerator=.TestAccelerator~new
higher=.ToggleCandidate~new(accelerator,"included","INCLUDED","fixture-included")
router2=.GpuPlacement~new(root||"/router2","CPU-TEST-ROUTER2","FIXTURE",.array~of(cc,lc,higher))
call check router2~plan(task)["TIER"]=="INCLUDED","eligible included accelerator wins over CPU fixture"
r2=.Gpu~new(router2,.true)~submit(task,"AMBIG")
call check r2~state=="UNCERTAIN","ambiguous primary cannot fall through to CPU"
call check \SysIsFileDirectory(root||"/cpu/requests/"||"AMBIG"~c2x),"no CPU dispatch after ambiguous submit"
outpath=root||"/cpu/requests/"||"CPU-1"~c2x||"/result.bin"
.GpuKitFiles~writeText(outpath,"tampered")
call check changed(gpu,task,"CPU-1"),"tampered output refused"
say "PASS CPU reference fallback suite"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
changed: procedure
  use strict arg gpu,task,rid
  signal on syntax name refused
  ignore=gpu~attach(task,rid)
  return .false
refused:
  return .true
deniedFixture: procedure
  use strict arg cpu
  signal on syntax name refused
  ignore=.Gpu~new(cpu)
  return .false
refused:
  return .true

::class UnavailableProvider subclass GpuProvider
::constant id "NO-ACCELERATOR"
::constant executionMode "FIXTURE"
::method capabilities
  return .directory~new
::method quota
  return .directory~new
::method submit
  raise syntax 88.900 array("must not submit unavailable provider")
::method status
  raise syntax 88.900 array("must not inspect unavailable provider")
::method cancel
  raise syntax 88.900 array("must not cancel unavailable provider")
::class TestAccelerator subclass GpuProvider
::constant id "ELIGIBLE-INCLUDED"
::constant executionMode "FIXTURE"
::method capabilities
  return .directory~new
::method quota
  return .directory~new
::method submit
  raise syntax 88.900 array("Ambiguous fixture dispatch")
::method status
  raise syntax 88.900 array("Ambiguous fixture status")
::method cancel
  raise syntax 88.900 array("Ambiguous fixture cancel")
::class ToggleCandidate subclass GpuPlacementCandidate
::method observe
  use strict arg task
  return self~verdict(.true,"INCLUDED_FIXTURE_ELIGIBLE")
::class AbsentCandidate subclass GpuPlacementCandidate
::method observe
  use strict arg task
  return self~verdict(.false,"NO_ACCELERATOR")

::requires "GpuCpuReference.cls"
::requires "GpuPlacement.cls"
::requires "GpuProviderKit.cls"
::requires "Gpu.cls"
