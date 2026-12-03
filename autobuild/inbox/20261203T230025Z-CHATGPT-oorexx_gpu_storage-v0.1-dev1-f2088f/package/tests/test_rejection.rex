/* Synthetic provider evidence exercises the decorator's independent gate.
   Actual provider + storage integration is in test_storage.rex. */
root=SysTempFileName("/tmp/rexx-gpu-storage-negative-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root||"/authority")
.GpuKitFiles~makeTree(root||"/objects")
n=0
authority=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","FIXTURE")
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
do code over .array~of("SOURCE_RECEIPT_INVALID","SOURCE_BYTES_MISMATCH","OUTPUT_SHAPE","UNSUPPORTED_OUTPUT")
  base=.EvidenceFixture~new(code)
  p=.GpuStorageProvider~new(base,authority)
  g=.Gpu~new(p,.true)
  job=g~submit(task,code)
  call check job~state=="COMMITTING","bad output withheld:" code
  call check job~evidence["STORAGE_ERROR"]==code,"specific refusal:" code
  call check \job~evidence~hasIndex("RECEIPT"),"no fabricated Fabric receipt:" code
  job~refresh
  call check base~submissions==1,"status did not redispatch:" code
  job~cancel
  call check job~state=="COMMITTING","cancel cannot undo completed compute:" code
end
do state over .array~of("FAILED","REJECTED","CANCELLED","UNCERTAIN","RUNNING")
  base=.EvidenceFixture~new(state)
  g=.Gpu~new(.GpuStorageProvider~new(base,authority),.true)
  job=g~submit(task,state)
  call check job~state==state,"base non-success passed through:" state
  call check job~evidence["STORAGE_FABRIC"]=="NOT_COMMITTED","non-success cannot bind:" state
end
call check .StorageAuthorityStore~new(root||"/authority")~load==.nil,"negative cases made no catalogue"
base=.EvidenceFixture~new("RUNNING")
g=.Gpu~new(.GpuStorageProvider~new(base,authority),.true)
art=.GpuArtifact~new("sha256:"||"0"~copies(64),"0"~copies(64),16,"application/x-rexx-gpu-tensor-le")
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),art)
artifactTask=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
call check refused(g,artifactTask),"unbound artifact input refused before dispatch"
call check base~submissions==0,"unsupported input did not invoke compute"
.GpuKitFiles~writeText(root||"/authority/CURRENT","corrupt")
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
goodTask=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
call check refused(g,goodTask),"damaged existing authority is not an empty authority"
call check base~submissions==0,"unknown binding state did not invoke compute"
say "PASS" n "independent storage completion gate assertions"
exit 0
check: procedure expose n root
  use strict arg condition,label
  if \condition then do
    say "FAIL:" label "root" root
    exit 1
  end
  n+=1; say "PASS:" label
  return
refused: procedure
  use strict arg g,task
  signal on syntax name caught
  j=g~submit(task,"BAD-INPUT")
  return .false
caught:
  return .true

::class EvidenceFixture subclass GpuProvider
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-03"
::attribute submissions get
::method init
  expose code submissions
  use strict arg code
  submissions=0
::method id
  return "evidence-fixture"
::method executionMode
  return "FIXTURE"
::method capabilities
  return .directory~new
::method quota
  return .directory~new
::method submit
  expose submissions
  use strict arg task,requestId
  submissions+=1
  return self~snapshot(requestId)
::method status
  use strict arg requestId,task,timeoutSeconds
  return self~snapshot(requestId)
::method cancel
  use strict arg requestId,task
  return self~snapshot(requestId)
::method snapshot
  expose code
  use strict arg requestId
  d=.directory~new
  d["ID"]=requestId; d["PROVIDER"]=self~id; d["SEQUENCE"]=1; d["EXECUTION_MODE"]="FIXTURE"
  if wordpos(code,"FAILED REJECTED CANCELLED UNCERTAIN RUNNING")>0 then do
    d["STATE"]=code
    return d
  end
  d["STATE"]="SUCCEEDED"; d["DEVICE_KIND"]="GPU"; d["DEVICE_NAME"]="FIXTURE"
  d["GPU_SECONDS"]=1; d["METER_SOURCE"]="FIXTURE"; d["CHARGED_SECONDS"]="UNKNOWN"; d["ACTUAL_PRECISION"]="EXACT"
  d["RECEIPT"]="LOCAL-VERIFIED sha256="||"0"~copies(64) "bytes=16"
  if code=="SOURCE_RECEIPT_INVALID" then d["RECEIPT"]="INVALID"
  outputs=.directory~new
  dtype="FLOAT32"; dims=.array~of(2,2)
  if code=="OUTPUT_SHAPE" then dims=.array~of(1,4)
  if code=="UNSUPPORTED_OUTPUT" then dtype="FLOAT64"
  outputs["C"]=.GpuTensor~new(dtype,dims,.array~of(19,22,43,50))
  d["RESULT"]=outputs
  return d
::requires "GpuStorage.cls"
