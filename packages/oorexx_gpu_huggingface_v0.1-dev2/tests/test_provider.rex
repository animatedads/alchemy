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
say "PASS" n "managed provider assertions; no physical GPU"
exit 0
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
