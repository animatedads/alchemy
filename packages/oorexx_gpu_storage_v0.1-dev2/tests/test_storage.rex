/* Actual detached Hugging Face fixture + real Storage Fabric command service.
   No account, no physical GPU, no real estate storage root. */
root=SysTempFileName("/tmp/rexx-gpu-storage-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root||"/authority")
.GpuKitFiles~makeTree(root||"/objects")
.GpuKitFiles~makeTree(root||"/compute")
n=0
authority=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","FIXTURE")
conf=root||"/hf.conf"
.GpuKitFiles~writeLines(conf,.array~of("MODE FIXTURE","STATE_DIR" root||"/compute","FIXTURE_BEHAVIOUR normal"))
base=.HFGpuProvider~new(.HFGpuConfig~new(conf))
provider=.GpuStorageProvider~new(base,authority)
gpu=.Gpu~new(provider,.true)
call check provider~executionMode=="FIXTURE","fixture mode survives composition"
call check gpu~capabilities["STORAGE_FABRIC"]=="REQUIRED_SINGLE_SAFE_REPLICA","storage requirement advertised"
call check gpu~quota["AVAILABLE_SECONDS"]==2400,"quota delegates unchanged"
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
guard=root||"/authority/gpu.commit.lock"
ignore=SysMkDir(guard)
call check preflightReject(gpu,task),"unready storage refuses before dispatch"
call check \.GpuKitFiles~isDirectory(root||"/compute/requests/"||"NO-DISPATCH"~c2x),"no provider binding made"
ignore=SysRmDir(guard)
job=gpu~submit(task,"STORAGE-HF-001")
/* Hold the authority after dispatch; compute may complete but storage cannot. */
ignore=SysMkDir(guard)
do 30
  call SysSleep 1
  job~refresh
  if job~state=="COMMITTING" then leave
end
call check job~state=="COMMITTING","compute completion withheld while storage locked"
call check job~evidence["STORAGE_FABRIC"]=="NOT_COMMITTED","no false durable success"
call check job~evidence["STORAGE_ERROR"]=="STORAGE_NOT_READY","storage failure classification"
call check resultRefused(job),"result inaccessible before Storage commit"
dir=base~journal~jobDirectory("STORAGE-HF-001")
call check .GpuKitFiles~exists(dir||"/remote.terminal"),"underlying provider completed exactly one event"
event=.GpuKitFiles~firstLine(dir||"/event.id")
call check base~journal~snapshot("STORAGE-HF-001")["STATE"]=="SUCCEEDED","compute success recorded separately"
call check gpu~quota["RESERVED_SECONDS"]==0,"compute reservation not artificially retained by storage"
sequence=job~evidence["SEQUENCE"]
ignore=SysRmDir(guard)
job~refresh
call check job~state=="SUCCEEDED","status commits without new GPU dispatch"
call check job~evidence["SEQUENCE"]>sequence,"monotone wrapper sequence"
call check job~evidence["STORAGE_FABRIC"]=="FIXTURE_BOUND","fixture bound explicitly distinguished"
call check job~evidence["STORAGE_SAFE_REPLICAS"]==1,"exactly one verified safe fixture location"
call check job~evidence["RECEIPT"]~left(15)=="FABRIC-VERIFIED","real Fabric receipt"
call check job~evidence["SOURCE_RECEIPT"]~left(14)=="LOCAL-VERIFIED","source receipt retained"
c=job~result["C"]~payload
call check c[1]==19 & c[2]==22 & c[3]==43 & c[4]==50,"ordinary inline result preserved"
ev=job~evidence
digest=ev["STORAGE_SHA256"]
call check ev["STORAGE_OBJECT_ID"]=="sha256:"||digest,"content addressed identity"
filePath=root||"/objects/"||digest||".f32"
call check .GpuKitFiles~readBytes(filePath)~c2x=="000098410000B04100002C4200004842","actual canonical bytes in designated storage"
stored=authority~storedTensor(job)
call check stored~isA(.GpuTensor),"typed artifact-backed tensor"
call check stored~payload~isA(.GpuArtifact),"artifact is native GpuArtifact"
call check stored~payload~objectId==ev["STORAGE_OBJECT_ID"],"typed artifact references Fabric object"
call check stored~payload~bytes==16 & stored~shape[1]==2 & stored~shape[2]==2,"dtype/shape/bytes preserved"
call check stored~payload~sha256~lower==digest,"typed artifact preserves content hash"
disk=.StorageAuthorityStore~new(root||"/authority")~load
call check disk\==.nil,"reopened physical authority"
binding=disk~namespace("rexx-gpu")~localBinding(ev["STORAGE_BINDING"])
call check binding~writePolicy==.StorageWritePolicy~READ_ONLY,"durable read-only namespace binding"
call check binding~ref~objectId==ev["STORAGE_OBJECT_ID"],"binding points to content ID"
obj=disk~catalogue~get(binding~ref~objectId)
call check .StorageReplicaPolicy~new~assess(obj,.StorageReplicaRequirement~new(1,1,1,1))~satisfied,"actual persisted replica policy"
revision=disk~revision
/* Fresh controller and storage authority, same exact job and identity. */
base2=.HFGpuProvider~new(.HFGpuConfig~new(conf))
authority2=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","FIXTURE")
provider2=.GpuStorageProvider~new(base2,authority2)
call check provider2~id==provider~id,"stable composition identity"
gpu2=.Gpu~new(provider2,.true)
again=gpu2~attach(task,"STORAGE-HF-001")
call check again~state=="SUCCEEDED","fresh objects attach to existing Fabric commit"
call check again~evidence["STORAGE_AUTHORITY_REVISION"]==revision,"no duplicate registration on attach"
call check .GpuKitFiles~firstLine(dir||"/event.id")==event,"no repeat compute on storage retry"
again=gpu2~submit(task,"STORAGE-HF-001")
call check again~state=="SUCCEEDED","same-id submit reuses compute and storage"
call check again~evidence["STORAGE_AUTHORITY_REVISION"]==revision,"same-id submit leaves catalogue unchanged"
/* Simulate a lost compute journal without deleting the existing fixture. */
freshConf=root||"/lost-journal.conf"
.GpuKitFiles~makeTree(root||"/lost-journal")
.GpuKitFiles~writeLines(freshConf,.array~of("MODE FIXTURE","STATE_DIR" root||"/lost-journal","FIXTURE_BEHAVIOUR normal"))
freshBase=.HFGpuProvider~new(.HFGpuConfig~new(freshConf))
freshProvider=.GpuStorageProvider~new(freshBase,authority2)
call check freshProvider~id==provider~id,"same logical composition with missing journal"
freshGpu=.Gpu~new(freshProvider,.true)
call check lostJournal(freshGpu,task),"existing Fabric binding prevents redispatch with lost compute journal"
call check \.GpuKitFiles~isDirectory(root||"/lost-journal/requests/"||"STORAGE-HF-001"~c2x),"no replacement compute journal made"
call check .StorageAuthorityStore~new(root||"/authority")~load~catalogue~count==1,"one content object"
call check wrongTask(gpu2,ins),"base task identity conflict still enforced"
/* A second independently requested job may legitimately produce identical content. */
second=gpu2~submit(task,"STORAGE-HF-002")
second~wait(40,1)
call check second~state=="SUCCEEDED","second job committed"
call check second~evidence["STORAGE_OBJECT_ID"]==ev["STORAGE_OBJECT_ID"],"identical content deduplicated"
call check second~evidence["STORAGE_BINDING"]\==ev["STORAGE_BINDING"],"different request has distinct binding"
call check .StorageAuthorityStore~new(root||"/authority")~load~catalogue~count==1,"same content remains one object"
bad=authority~publish("/elsewhere", "a", .SHA256~new("a")~digest~lower)
call check bad["CODE"]=="INVALID_BINDING","authority rejects paths outside GPU namespace"
bad=authority~publish(ev["STORAGE_BINDING"],"wrong",digest)
call check bad["CODE"]=="INPUT_DIGEST_MISMATCH","authority rejects supplied wrong content digest"
bad=authority~publish(ev["STORAGE_BINDING"],"junk",.SHA256~new("junk")~digest~lower)
call check bad["CODE"]=="BOUND_INTEGRITY","existing request binding cannot be replaced"
call check wrongMode(base,root),"live/fixture authority cannot mix"
call check unsafeRoot(root),"UNKNOWN safety cannot be designated durable"
call check unsupported(gpu2,ins),"unsupported operation refuses before compute"
.GpuKitFiles~writeText(filePath,"corrupted")
call check tampered(gpu2,task),"tampered committed Fabric object fails closed"
call check artifactRefused(authority,job),"artifact extraction does not return tampered storage"
call check .GpuKitFiles~readBytes(filePath)=="corrupted","tampered object not silently overwritten"
call check .GpuKitFiles~firstLine(dir||"/event.id")==event,"no GPU replay on corruption"
say "PASS" n "managed Storage Fabric assertions; fixture compute, real local storage objects"
exit 0
check: procedure expose n root
  use strict arg condition,label
  if \condition then do
    say "FAIL:" label "root" root
    exit 1
  end
  n+=1; say "PASS:" label
  return
preflightReject: procedure
  use strict arg gpu,task
  signal on syntax name caught
  j=gpu~submit(task,"NO-DISPATCH")
  return .false
caught:
  return .true
resultRefused: procedure
  use strict arg job
  signal on syntax name caught
  r=job~result
  return .false
caught:
  return .true
wrongTask: procedure
  use strict arg gpu,ins
  signal on syntax name caught
  other=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),21,.directory~new,"ANY_GPU")
  j=gpu~attach(other,"STORAGE-HF-001")
  return .false
caught:
  return .true
wrongMode: procedure
  use strict arg base,root
  signal on syntax name caught
  a=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","LIVE")
  p=.GpuStorageProvider~new(base,a)
  return .false
caught:
  return .true
unsafeRoot: procedure
  use strict arg root
  signal on syntax name caught
  a=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","UNKNOWN","FIXTURE")
  return .false
caught:
  return .true
unsupported: procedure
  use strict arg gpu,ins
  signal on syntax name caught
  task=.GpuTask~new("other.operation@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
  j=gpu~submit(task,"UNSUPPORTED")
  return .false
caught:
  return .true
tampered: procedure
  use strict arg gpu,task
  signal on syntax name caught
  j=gpu~attach(task,"STORAGE-HF-001")
  return .false
caught:
  return .true
lostJournal: procedure
  use strict arg gpu,task
  signal on syntax name caught
  j=gpu~submit(task,"STORAGE-HF-001")
  return .false
caught:
  return .true
artifactRefused: procedure
  use strict arg authority,job
  signal on syntax name caught
  t=authority~storedTensor(job)
  return .false
caught:
  return .true
::requires "GpuStorage.cls"
::requires "HFGpuProvider.cls"
