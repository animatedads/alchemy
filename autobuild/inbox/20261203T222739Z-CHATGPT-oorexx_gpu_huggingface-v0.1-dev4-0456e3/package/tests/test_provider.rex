/* Actual detached native worker, no network. */
root="/tmp/rexx-hf-test-"||.GpuKitFiles~epoch||"-"||random(1,99999)
.GpuKitFiles~makeTree(root)
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
n=0
p=makeProvider(root,"normal")
gpu=.Gpu~new(p,.true)
call check gpu~quota["AVAILABLE_SECONDS"]==2400,"fixture quota"
job=gpu~submit(task,"HF-01")
call check job~state=="SUBMITTED","native detached submit"
job~wait(40,1)
say job~state
if job~state\=="SUCCEEDED" then say .GpuKitFiles~readBytes(p~journal~jobDirectory("HF-01")||"/worker.out")
call check job~state=="SUCCEEDED","verified commit"
call check job~result["C"]~payload[4]==50,"typed output"
call check wordpos(job~evidence["WORKER_HASH_PATH"],"FOREIGN_OPENSSL_SHA256 OO_REXX_SHA256")>0,"worker records actual hash path"
call check wordpos(job~evidence["CONTROLLER_HASH_PATH"],"FOREIGN_OPENSSL_SHA256 OO_REXX_SHA256")>0,"controller records actual hash path"
call check job~evidence["CHARGED_SECONDS"]=="UNKNOWN","no invented charges"
call check gpu~quota["RESERVED_SECONDS"]==0,"reservation released"
again=gpu~submit(task,"HF-01")
call check again~state=="SUCCEEDED","same id attaches to completed job"
p2=makeProvider(root,"normal")
attached=.Gpu~new(p2,.true)~attach(task,"HF-01")
call check attached~result["C"]~payload[1]==19,"fresh provider attaches"
p=makeProvider(root,"lost")
gpu=.Gpu~new(p,.true)
lost=gpu~submit(task,"HF-02")
do 20
  call SysSleep 1
  lost~refresh
  if lost~state=="UNCERTAIN" then leave
end
call check lost~state=="UNCERTAIN","remote ambiguous"
call check lost~evidence["TRANSPORT_FAILURE"]=="POLL TIMEOUT","bounded transport classification persists"
call check gpu~quota["RESERVED_SECONDS"]==20,"ambiguous reservation retained"
again=gpu~submit(task,"HF-02")
call check again~state=="UNCERTAIN","no redispatch"
busy=gpu~submit(task,"HF-03")
call check busy~state=="REJECTED","account prevents another dispatch"
lost~cancel; lost~refresh
call check lost~state=="UNCERTAIN","uncertain cancellation not claimed"
p=makeProvider(root||"/bad","bad-bytes")
gpu=.Gpu~new(p,.true)
bad=gpu~submit(task,"HF-04")
bad~wait(40,1)
call check bad~state=="FAILED","remote byte mismatch rejected"
call check gpu~quota["RESERVED_SECONDS"]==0,"terminal failure releases reservation"
p=makeProvider(root||"/cancel","hold")
gpu=.Gpu~new(p,.true)
can=gpu~submit(task,"HF-05")
can~cancel; can~wait(40,1)
call check can~state=="CANCELLED","pre-effect cancellation confirmed by worker"
call check \.GpuKitFiles~exists(p~journal~jobDirectory("HF-05")||"/dispatch.started"),"pre-effect cancellation no remote dispatch"
call check gpu~quota["RESERVED_SECONDS"]==0,"pre-effect cancel releases reservation"
/* Eligibility is tested through the managed provider itself. */
p=makeProvider(root||"/eligibility","normal")
gpu=.Gpu~new(p,.true)
param=.directory~new; param["COMPUTE_PRECISION"]="BF16"
wrong=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,param,"ANY_GPU")
call check refused(gpu,p,wrong,"HF-PRECISION"),"precision refused without dispatch"
wrong=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"INTEL_NPU")
call check refused(gpu,p,wrong,"HF-MODEL"),"model refused without dispatch"
do mode over .array~of("quota-empty","quota-paid","quota-unknown")
  p=makeProvider(root||"/"||mode,mode)
  gpu=.Gpu~new(p,.true)
  call check refused(gpu,p,task,"HF-QUOTA"),"quota refusal: "||mode
  call check gpu~quota["RESERVED_SECONDS"]==0,"quota refusal releases local reservation"
end
/* Non-square signed arithmetic, duplicate binding mismatch, committed tamper. */
signed=.directory~new
signed["A"]=.GpuTensor~new("FLOAT32",.array~of(2,3),.array~of(-1,2,-3,4,-5,6))
signed["B"]=.GpuTensor~new("FLOAT32",.array~of(3,2),.array~of(2,-1,0,3,-2,4))
other=.GpuTask~new("matrix.matmul@1",signed,.array~of("C"),20,.directory~new,"ANY_GPU")
p=makeProvider(root||"/signed","normal")
gpu=.Gpu~new(p,.true)
j=gpu~submit(other,"HF-SIGNED"); j~wait(40,1)
call check j~state=="SUCCEEDED","non-square signed fixture succeeds"
oracle=.array~of(4,-5,-4,5)
c=j~result["C"]~payload
do k=1 to 4
  call check c[k]=oracle[k],"signed row-major oracle value "||k
end
call check conflict(gpu,task,"HF-SIGNED"),"same ID with different task raises"
dir=p~journal~jobDirectory("HF-SIGNED")
.GpuKitFiles~writeText(dir||"/C.f32","tampered")
call check conflict(gpu,other,"HF-SIGNED"),"tampered committed receipt cannot reattach"
/* Remote terminal status is real information; timeout is not. */
p=makeProvider(root||"/remote-failed","remote-failed")
gpu=.Gpu~new(p,.true)
j=gpu~submit(task,"HF-FAILED"); j~wait(40,1)
call check j~state=="FAILED","remote confirmed failure"
call check .GpuKitFiles~exists(p~journal~jobDirectory("HF-FAILED")||"/remote.terminal"),"terminal event persisted"
call check gpu~quota["RESERVED_SECONDS"]==0,"confirmed remote termination releases reservation"
/* Cancellation after possible dispatch never claims remote cancellation. */
p=makeProvider(root||"/postcancel","poll-hold")
gpu=.Gpu~new(p,.true)
j=gpu~submit(task,"HF-POSTCANCEL")
dir=p~journal~jobDirectory("HF-POSTCANCEL")
call check waitMarker(dir),"post-effect cancellation marker observed"
j~cancel
call check j~state=="CANCEL_REQUESTED","post-effect cancel requests, does not assert release"
call check gpu~quota["RESERVED_SECONDS"]==20,"post-effect reservation held"
j~wait(40,1)
call check j~state=="SUCCEEDED","already dispatched remote completion reconciled"
call check gpu~quota["RESERVED_SECONDS"]==0,"completion releases held reservation"
/* Process death is not remote completion. Kill only the test worker. */
p=makeProvider(root||"/killed","poll-hold")
gpu=.Gpu~new(p,.true)
j=gpu~submit(task,"HF-KILLED")
dir=p~journal~jobDirectory("HF-KILLED")
call check waitMarker(dir),"killed worker had possible remote dispatch"
pid=.GpuKitFiles~firstLine(dir||"/worker.pid")
call check .GpuKitFiles~workerAlive(pid,dir),"verified fixture worker identity"
.GpuKitFiles~killWorker(pid)
do 20
  call SysSleep 1
  j~refresh
  if j~state=="UNCERTAIN" then leave
end
call check j~state=="UNCERTAIN","worker death leaves remote event uncertain"
call check gpu~quota["RESERVED_SECONDS"]==20,"worker death retains reservation"
say "PASS" n "managed provider assertions; no physical GPU"
exit 0
refused: procedure
  use strict arg gpu,p,task,id
  j=gpu~submit(task,id)
  dir=p~journal~jobDirectory(id)
  return j~state=="REJECTED" & \.GpuKitFiles~exists(dir||"/dispatch.started")
conflict: procedure
  use strict arg gpu,task,id
  signal on syntax name caught
  j=gpu~submit(task,id)
  return .false
caught:
  return .true
waitMarker: procedure
  use strict arg dir
  do 100
    if .GpuKitFiles~exists(dir||"/event.id") then return .true
    call SysSleep 0.1
  end
  return .false
makeProvider: procedure
  use strict arg root,behaviour
  .GpuKitFiles~makeTree(root)
  config=root||"/config"
  .GpuKitFiles~writeLines(config,.array~of("MODE FIXTURE","STATE_DIR" root,"FIXTURE_BEHAVIOUR" behaviour))
  return .HFGpuProvider~new(.HFGpuConfig~new(config))
check: procedure expose n root
  use strict arg ok,label
  if \ok then do
    say "FAIL:" label "state at" root
    exit 1
  end
  n+=1; say "PASS:" label
  return
::requires "HFGpuProvider.cls"
