/* Real native HF worker + real local Storage Fabric; cloud/device are fixtures. */
root=SysTempFileName("/tmp/placement-managed-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root||"/routes")
.GpuKitFiles~makeTree(root||"/authority")
.GpuKitFiles~makeTree(root||"/objects")
n=0
inp=.directory~new
inp["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
inp["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),20,.directory~new,"ANY_GPU")
hf=makeHF(root||"/hf","normal")
hc=.GpuHFIncludedCandidate~new(hf,"huggingface","fixture-account")
.GpuKitFiles~makeTree(root||"/colab")
conf=root||"/colab/config"
.GpuKitFiles~writeLines(conf,.array~of("MODE FIXTURE","STATE_DIR" root||"/colab","WORKER_REXX rexx"))
colab=.ColabGpuProvider~new(.ColabGpuConfig~new(conf))
cc=.GpuColabIncludedCandidate~new(colab,"colab","fixture-colab")
providersFile=root||"/providers.txt"
.GpuKitFiles~writeLines(providersFile,.array~of("state_dir" root||"/routes","placement_id placement","included colab" conf "fixture-colab","included huggingface" root||"/hf/config fixture-account"))
router=.GpuPlacement~fromFile(providersFile)
call check router~providers~items=2,"dev1 fromFile entry point preserved"
call check router~executionMode=="FIXTURE","fixture mode inferred, not live"
call check router~stateDir==root||"/routes","original stateDir accessor retained"
rejectFile=root||"/reject.conf"
.GpuKitFiles~writeLines(rejectFile,.array~of("state_dir" root||"/routes","placement_id placement","paid huggingface" root||"/hf/config fixture-account"))
call check badFile(rejectFile),"paid route config refused"
.GpuKitFiles~writeLines(rejectFile,.array~of("state_dir" root||"/routes","placement_id placement","included huggingface" root||"/hf/config"))
call check badFile(rejectFile),"missing explicit account identity refused"
plan=router~plan(task)
call check plan["ROUTE"]=="huggingface","HF included eligible"
call check plan["TRACE"]=="colab:COLAB_INCLUDED_QUOTA_UNPROVEN;huggingface:HF_INCLUDED_OBSERVED;","Colab unit balance is not included seconds"
call check router~quotaFor("huggingface")["AVAILABLE_SECONDS"]=2400,"per-account real fixture quota"
authority=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","FIXTURE")
store=.GpuStorageProvider~new(router,authority)
gpu=.Gpu~new(store,.true)
job=gpu~submit(task,"MANAGED-01")
job~wait(60,1)
if job~state\=="SUCCEEDED" then do
  say job~state job~evidence["STORAGE_ERROR"]
  say .GpuKitFiles~readBytes(hf~journal~jobDirectory("MANAGED-01")||"/worker.out")
end
call check job~state=="SUCCEEDED","managed placement plus storage committed"
c=job~result["C"]~payload
call check c[1]=19 & c[2]=22 & c[3]=43 & c[4]=50,"matrix oracle"
call check job~evidence["PLACEMENT_ROUTE"]=="huggingface","placement route preserved across storage gate"
call check job~evidence["PLACED_ON"]==hf~id & job~evidence["PLACEMENT_ATTEMPT"]=1,"dev1 evidence names preserved"
call check job~evidence["EXECUTION_MODE"]=="FIXTURE","no physical GPU claim"
artifact=authority~storedTensor(job)
call check artifact~isA(.GpuTensor) & artifact~payload~isA(.GpuArtifact),"real Fabric artifact"
call check router~quotaFor("huggingface")["RESERVED_SECONDS"]=0,"fixture reservation released"
dir=hf~journal~jobDirectory("MANAGED-01")
event=.GpuKitFiles~firstLine(dir||"/event.id")
call check event\=="","fixture event bound"
router2=.GpuPlacement~new(root||"/routes","placement","FIXTURE",.array~of(hc,cc))
job=.Gpu~new(.GpuStorageProvider~new(router2,authority),.true)~attach(task,"MANAGED-01")
call check job~state=="SUCCEEDED" & job~result["C"]~payload[4]=50,"fresh route and storage composition attaches"
call check .GpuKitFiles~firstLine(dir||"/event.id")==event,"no second event"
do mode over .array~of("quota-empty","quota-paid","quota-unknown")
  p=makeHF(root||"/"||mode,mode)
  path=root||"/routes-"||mode
  .GpuKitFiles~makeTree(path)
  candidate=.GpuHFIncludedCandidate~new(p,"hf","fixture-account")
  r=.GpuPlacement~new(path,"placement","FIXTURE",.array~of(candidate))
  planned=r~plan(task)
  call check planned["DISPOSITION"]=="REJECTED","pre-dispatch quota refusal: "||mode
  j=.Gpu~new(r,.true)~submit(task,"REFUSED")
  call check j~state=="REJECTED","persistent no-route refusal: "||mode
  call check \.GpuKitFiles~isDirectory(p~journal~jobDirectory("REFUSED")),"no child claim: "||mode
end
params=.directory~new; params["COMPUTE_PRECISION"]="BF16"
bf=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),20,params,"ANY")
call check hc~observe(bf)["CODE"]=="HF_TASK_INELIGIBLE","no unsupported precision fallback"
p=makeHF(root||"/busy","normal")
ignore=SysMkDir(root||"/busy/account.lock")
.GpuKitFiles~writeText(root||"/busy/account.lock/seconds","20")
candidate=.GpuHFIncludedCandidate~new(p,"hf","fixture-account")
call check candidate~observe(task)["CODE"]=="HF_ACCOUNT_BUSY","exclusive reservation blocks admission"
limited=.HFLimitedQuotaFixture~new(.HFGpuConfig~new(root||"/hf/config"))
candidate=.GpuHFIncludedCandidate~new(limited,"hf","fixture-account")
xlarge=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),20,.directory~new,"ANY_GPU",60000000000)
call check candidate~observe(task)["ELIGIBLE"],"ordinary quota fits 30 included seconds"
call check candidate~observe(xlarge)["CODE"]=="HF_INCLUDED_INSUFFICIENT","xlarge requires twice the included seconds"
say "PASS" n "managed placement assertions; fixture compute, real storage"
exit 0
badFile: procedure
  use strict arg path
  signal on syntax name rejected
  router=.GpuPlacement~fromFile(path)
  return .false
rejected:
  return .true
makeHF: procedure
  use strict arg root,behaviour
  .GpuKitFiles~makeTree(root)
  conf=root||"/config"
  .GpuKitFiles~writeLines(conf,.array~of("MODE FIXTURE","STATE_DIR" root,"FIXTURE_BEHAVIOUR" behaviour))
  return .HFGpuProvider~new(.HFGpuConfig~new(conf))
check: procedure expose n root
  use strict arg condition,label
  if \condition then do
    say "FAIL:" label "root" root
    exit 1
  end
  n+=1
  say "PASS:" label
  return
::class HFLimitedQuotaFixture subclass HFGpuProvider
::method quota
  q=self~quota:super
  q["AVAILABLE_SECONDS"]=30
  return q
::requires "GpuPlacementHuggingFace.cls"
::requires "GpuPlacementColab.cls"
::requires "GpuStorage.cls"
