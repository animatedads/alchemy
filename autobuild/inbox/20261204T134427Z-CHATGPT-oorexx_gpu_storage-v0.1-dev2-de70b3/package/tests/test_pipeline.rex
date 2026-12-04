/* Real Storage Fabric, native placement and managed HF fixture (no network).
   The application chains artifact-backed results without scalar extraction. */
root=SysTempFileName("/tmp/rexx-gpu-pipeline-????????")
ignore=SysFileDelete(root)
do leaf over .array~of("authority","objects","compute","routes","inputs","cancel-compute","cancel-inputs")
  .GpuKitFiles~makeTree(root||"/"||leaf)
end
n=0
storage=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","FIXTURE")
conf=root||"/hf.conf"
.GpuKitFiles~writeLines(conf,.array~of("MODE FIXTURE","STATE_DIR" root||"/compute","FIXTURE_BEHAVIOUR normal"))
hf=.HFGpuProvider~new(.HFGpuConfig~new(conf))
candidate=.GpuHFIncludedCandidate~new(hf,"hf","fixture-account")
router=.GpuPlacement~new(root||"/routes","pipeline-placement","FIXTURE",.array~of(candidate))
provider=.GpuStoragePipelineProvider~new(router,storage,root||"/inputs","fixture-compute-authority")
gpu=.Gpu~new(provider,.true)
call check gpu~capabilities["STORAGE_INPUTS"]=="VERIFIED_LOCAL_FLOAT32_SNAPSHOT","pipeline advertises exact input capability"
call check gpu~capabilities["STORAGE_INPUT_TRANSPORT"]=="MATERIALISED_INLINE_CURRENT_PROVIDER_ENVELOPE","transport limit disclosed"
call check gpu~quota["AVAILABLE_SECONDS"]=="UNKNOWN","placement quota not misrepresented"
ins=.directory~new
ins["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
ins["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task=.GpuTask~new("matrix.matmul@1",ins,.array~of("C"),20,.directory~new,"ANY_GPU")
job=gpu~submit(task,"FIRST")
job~wait(40,1)
call check job~state=="SUCCEEDED","first managed matrix bound to Fabric"
call check job~evidence["STORAGE_INPUT_PROOF"]=="INLINE_ONLY","inline origin distinguished"
call check job~evidence["PLACEMENT_ROUTE"]=="hf","real placement evidence survives"
stored=storage~storedTensor(job)
call check stored~payload~isA(.GpuArtifact),"typed stored C without array extraction"
sourceDigest=stored~payload~sha256~lower
sourcePath=root||"/objects/"||sourceDigest||".f32"
sourceBytes=.GpuKitFiles~readBytes(sourcePath)
call check storage~readArtifact(stored~payload)==sourceBytes,"actual verified catalogue object bytes"
both=.directory~new
both["A"]=stored
both["B"]=stored
chain=.GpuTask~new("matrix.matmul@1",both,.array~of("C"),20,.directory~new,"ANY_GPU")
second=gpu~submit(chain,"SQUARE")
second~wait(40,1)
if second~state\=="SUCCEEDED" then say second~state second~evidence["STORAGE_ERROR"] second~evidence["PLACEMENT_ERROR"]
call check second~state=="SUCCEEDED","artifact C times artifact C through managed provider"
c=second~result["C"]~payload
call check c[1]=1307 & c[2]=1518 & c[3]=2967 & c[4]=3446,"all four independently calculated matrix values"
ev=second~evidence
call check ev["STORAGE_INPUT_COUNT"]==2,"two artifact inputs recorded"
call check ev["STORAGE_INPUT_A_OBJECT_ID"]==stored~payload~objectId & ev["STORAGE_INPUT_B_SHA256"]==sourceDigest,"input evidence follows original objects"
call check ev["STORAGE_INPUT_PROOF"]=="VERIFIED_RETAINED_SNAPSHOT","proof describes input snapshot"
call check ev["INPUT_COMPUTE_REQUEST"]\=="SQUARE","separate child request namespace"
call check ev["INPUT_COMPUTE_REQUEST"]==provider~inputProvider~childRequestId("SQUARE"),"deterministic inner identifier"
call check ev["STORAGE_FABRIC"]=="FIXTURE_BOUND" & ev["DEVICE_KIND"]=="GPU","fixture distinguished; device evidence retained"
call check storage~storedTensor(second)~payload~sha256\==stored~payload~sha256,"chained output a new content object"
dir=root||"/inputs/requests/"||"SQUARE"~c2x
call check .GpuKitFiles~readBytes(dir||"/A.f32")==sourceBytes & .GpuKitFiles~readBytes(dir||"/B.f32")==sourceBytes,"exact input bytes persisted before dispatch"
call check SysFileExists(dir||"/task.binding") & SysFileExists(dir||"/task.materialized"),"original and materialised exact bindings retained"
childDir=hf~journal~jobDirectory(ev["INPUT_COMPUTE_REQUEST"])
event=.GpuKitFiles~firstLine(childDir||"/event.id")
call check event\=="","one actual fixture event recorded"
/* New instances, same exact durable input and placement authority. */
hf2=.HFGpuProvider~new(.HFGpuConfig~new(conf))
r2=.GpuPlacement~new(root||"/routes","pipeline-placement","FIXTURE",.array~of(.GpuHFIncludedCandidate~new(hf2,"hf","fixture-account")))
store2=.GpuFabricOutputAuthority~new(root||"/authority",root||"/objects","fixture-node","fixture-vendor","fixture-site","SAFE","FIXTURE")
p2=.GpuStoragePipelineProvider~new(r2,store2,root||"/inputs","fixture-compute-authority")
g2=.Gpu~new(p2,.true)
call check p2~id==provider~id,"pipeline identity survives restart"
again=g2~submit(chain,"SQUARE")
call check again~state=="SUCCEEDED","restart and repeated submit reattach"
call check .GpuKitFiles~firstLine(childDir||"/event.id")==event,"same event after repeat"
call check .StorageAuthorityStore~new(root||"/authority")~load~catalogue~count==2,"two distinct content objects only"
inline=.directory~new
inline["A"]=job~result["C"]; inline["B"]=job~result["C"]
equivalent=.GpuTask~new("matrix.matmul@1",inline,.array~of("C"),20,.directory~new,"ANY_GPU")
call check refused(g2,equivalent,"SQUARE"),"equivalent inline values cannot replace original artifact binding"
call check refused(g2,task,"SQUARE"),"different original task refused"
/* Bound input snapshot is authoritative for existing request, not a fresh
   Fabric read; source unavailability cannot trigger a new computation. */
.GpuKitFiles~writeText(sourcePath,"bad")
again=g2~attach(chain,"SQUARE")
call check again~state=="SUCCEEDED","reattach from retained snapshot with source unavailable"
call check refused(g2,chain,"CORRUPT-SOURCE"),"new request refuses corrupted source"
badId=p2~inputProvider~childRequestId("CORRUPT-SOURCE")
call check \SysIsFileDirectory(root||"/routes/requests/"||badId~c2x),"corrupted source never reaches placement"
.GpuKitFiles~writeText(sourcePath,sourceBytes)
call check refused(g2,chain,"CORRUPT-SOURCE"),"incomplete input claim not silently replayed"
call check \SysIsFileDirectory(root||"/routes/requests/"||badId~c2x),"no dispatch after repair under incomplete claim"
.GpuKitFiles~writeText(dir||"/A.f32",reverse(sourceBytes))
call check attachRefused(g2,chain,"SQUARE"),"tampered retained input refuses attach"
.GpuKitFiles~writeText(dir||"/A.f32",sourceBytes)
call check g2~attach(chain,"SQUARE")~state=="SUCCEEDED","exact restored snapshot permits attach"
call check .GpuKitFiles~firstLine(childDir||"/event.id")==event,"source or snapshot trouble never generated second event"
/* A plausible content-addressed file without a verified catalogue location
   is not a Fabric input. */
unknownRaw="0000803F0000803F0000803F0000803F"~x2c
unknownDigest=.SHA256~new(unknownRaw)~digest~lower
unknownPath=root||"/objects/"||unknownDigest||".f32"
.GpuKitFiles~writeText(unknownPath,unknownRaw)
unknown=.GpuArtifact~new("sha256:"||unknownDigest,unknownDigest,16,"application/x-rexx-gpu-tensor-le")
missing=.directory~new
missing["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),unknown)
missing["B"]=stored
badTask=.GpuTask~new("matrix.matmul@1",missing,.array~of("C"),20)
call check refused(g2,badTask,"UNREGISTERED"),"existing bytes without catalogue rejected"
badId=p2~inputProvider~childRequestId("UNREGISTERED")
call check \SysIsFileDirectory(root||"/routes/requests/"||badId~c2x),"unregistered object did not reach placement"
other=.StorageCommandService~new(root||"/authority","different-node","SAFE","other-vendor","other-site")
registered=other~registerFile(unknownPath,"foreign.f32","application/x-rexx-gpu-tensor-le")
call check registered["ok"],"actual wrong-node catalogue registration"
call check refused(g2,badTask,"WRONG-REPLICA"),"correct digest but unqualified location rejected"
badId=p2~inputProvider~childRequestId("WRONG-REPLICA")
call check \SysIsFileDirectory(root||"/routes/requests/"||badId~c2x),"wrong location never reached dispatch"
/* Canonical finite binary32 round-trip incl signed zero, subnormals,
   normal boundary, powers and max finite value. */
patterns="000000000000008001000000FFFF7F00000080000000803F000080BF00000040FFFF7F7FFFFF7FFF"~x2c
decoded=.GpuFabricFloat32~decodeAll(patterns)
call check decoded~items==10,"ten binary32 edge patterns"
call check decoded[1]=="0" & decoded[2]=="-0","signed zero preserved"
call check .GpuFloat32~encodeAll(decoded)==patterns,"finite edge patterns exact round-trip"
numeric digits 30
seed=1729
bitsBuffer=.mutableBuffer~new
do i=1 to 256
  seed=(1664525*seed+1013904223)//4294967296
  if (seed//2147483648)%8388608=255 then seed=seed-8388608
  bitsBuffer~append(reverse(d2c(seed,4)))
end
sample=bitsBuffer~string
call check .GpuFloat32~encodeAll(.GpuFabricFloat32~decodeAll(sample))==sample,"deterministic 256 finite patterns exact round-trip"
call check decodeRefused("0000807F"~x2c),"positive infinity refused"
call check decodeRefused("000080FF"~x2c),"negative infinity refused"
call check decodeRefused("0100C07F"~x2c),"NaN refused"
call check decodeRefused("abc"),"partial word refused"
/* Cancel through a separate real held fixture even after source disappears.
   The preserved snapshots allow cancellation without a new Fabric read. */
cancelConf=root||"/cancel.conf"
.GpuKitFiles~writeLines(cancelConf,.array~of("MODE FIXTURE","STATE_DIR" root||"/cancel-compute","FIXTURE_BEHAVIOUR hold"))
cancelBase=.HFGpuProvider~new(.HFGpuConfig~new(cancelConf))
cancelProvider=.GpuStoragePipelineProvider~new(cancelBase,storage,root||"/cancel-inputs","cancel-fixture-authority")
cancelGpu=.Gpu~new(cancelProvider,.true)
held=cancelGpu~submit(chain,"CANCEL")
.GpuKitFiles~writeText(sourcePath,"bad")
held~cancel
held~wait(40,1)
call check held~state=="CANCELLED","cancellation reaches original child without source replica"
heldDir=cancelBase~journal~jobDirectory(cancelProvider~inputProvider~childRequestId("CANCEL"))
call check \SysFileExists(heldDir||"/dispatch.started"),"held fixture cancelled before remote effect"
call check cancelGpu~quota["RESERVED_SECONDS"]==0,"cancel released fixture reservation"
.GpuKitFiles~writeText(sourcePath,sourceBytes)
call check rootRefused(router,storage,root||"/authority"),"input journal cannot alias Fabric authority"
/* Mixed artifact/inline values and a separately requested result. */
mixed=.directory~new
mixed["A"]=stored; mixed["B"]=ins["B"]
mt=.GpuTask~new("matrix.matmul@1",mixed,.array~of("C"),20,.directory~new,"ANY_GPU")
j=g2~submit(mt,"MIXED")
j~wait(40,1)
call check j~state=="SUCCEEDED","mixed typed inputs succeed"
mc=j~result["C"]~payload
call check mc[1]=249 & mc[2]=290 & mc[3]=565 & mc[4]=658,"mixed matrix result verified"
call check j~evidence["STORAGE_INPUT_COUNT"]==1,"mixed input proof counts only artifact"
/* The controller must not call submit again after an ambiguous child effect. */
.GpuKitFiles~makeTree(root||"/probe-inputs")
probe=.PipelineEffectProbe~new(root||"/probe-inputs")
probeP=.GpuStoragePipelineProvider~new(probe,storage,root||"/probe-inputs","probe-authority")
probeG=.Gpu~new(probeP,.true)
call check attachRefused(probeG,chain,"UNSEEN"),"status cannot claim a new request"
call check probe~submissions==0,"unknown status has no effect"
call check refused(probeG,chain,"AMBIGUOUS"),"ambiguous submit raises condition"
call check probe~submissions==1 & probe~sawBinding,"original binding persisted before possible effect"
j=probeG~submit(chain,"AMBIGUOUS")
call check j~state=="RUNNING" & probe~submissions==1 & probe~observations==1,"repeat reaches only status after possible effect"
j~cancel
call check j~state=="CANCELLED" & probe~cancellations==1,"cancel preserves mapped child identity"
/* Verify native and independent fallback against the same bytes. */
hasher=.GpuFabricDigest~new
fallback=.GpuFabricDigest~new(.false)
fast=hasher~digest(sourceBytes)
slow=fallback~digest(sourceBytes)
call check fast["DIGEST"]==sourceDigest & slow["DIGEST"]==sourceDigest,"resident and fallback digest agree"
call check slow["PATH"]=="ESTATE_SHA256","fallback path transparent"
call check wordpos(fast["PATH"],"FOREIGN_OPENSSL_SHA256 ESTATE_SHA256")>0,"observed hash path transparent"
say "INPUT HASH PATH" fast["PATH"]
say "PASS" n "verified Fabric input pipeline assertions; no physical GPU"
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
  use strict arg gpu,task,requestId
  signal on syntax name rejected
  j=gpu~submit(task,requestId)
  return .false
rejected:
  return .true
attachRefused: procedure
  use strict arg gpu,task,requestId
  signal on syntax name rejected
  j=gpu~attach(task,requestId)
  return .false
rejected:
  return .true
decodeRefused: procedure
  use strict arg raw
  signal on syntax name rejected
  d=.GpuFabricFloat32~decodeAll(raw)
  return .false
rejected:
  return .true
rootRefused: procedure
  use strict arg child,storage,path
  signal on syntax name rejected
  p=.GpuStoragePipelineProvider~new(child,storage,path,"bad-root")
  return .false
rejected:
  return .true
::class PipelineEffectProbe subclass GpuProvider
::attribute submissions get
::attribute observations get
::attribute cancellations get
::attribute sawBinding get
::method init
  expose root submissions observations cancellations sawBinding innerId
  use strict arg root
  submissions=0; observations=0; cancellations=0; sawBinding=.false; innerId=""
::method id
  return "pipeline-effect-probe"
::method executionMode
  return "FIXTURE"
::method capabilities
  return .directory~new
::method quota
  return .directory~new
::method submit
  expose root submissions sawBinding innerId
  use strict arg task,requestId
  submissions+=1; innerId=requestId
  dir=root||"/requests/"||"AMBIGUOUS"~c2x
  sawBinding=SysFileExists(dir||"/task.binding") & SysFileExists(dir||"/task.materialized") & SysFileExists(dir||"/A.f32")
  raise syntax 88.900 array("Fixture unknown possible effect")
::method status
  expose observations innerId
  use strict arg requestId,task,timeoutSeconds
  if requestId\==innerId then raise syntax 88.900 array("Unknown inner identity")
  observations+=1
  return self~snapshot(requestId,"RUNNING",1)
::method cancel
  expose cancellations innerId
  use strict arg requestId,task
  if requestId\==innerId then raise syntax 88.900 array("Unknown inner identity")
  cancellations+=1
  return self~snapshot(requestId,"CANCELLED",2)
::method snapshot
  use strict arg requestId,state,seq
  d=.directory~new
  d["ID"]=requestId; d["PROVIDER"]=self~id; d["EXECUTION_MODE"]="FIXTURE"
  d["STATE"]=state; d["SEQUENCE"]=seq
  return d
::requires "GpuStorageInputs.cls"
::requires "GpuPlacementHuggingFace.cls"
