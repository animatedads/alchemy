/* Policy and restart qualification. No hardware or cloud calls. */
root=SysTempFileName("/tmp/gpu-placement-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root)
n=0
inp=.directory~new
inp["A"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(2))
inp["B"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(3))
task=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),10)
localp=.PlacementTestProvider~new("local",root)
remote=.PlacementTestProvider~new("remote",root)
lc=.PlacementTestCandidate~new(localp,"intel","LOCAL","node-a",.true)
rcand=.PlacementTestCandidate~new(remote,"hf","INCLUDED","account-a",.true)
router=.GpuPlacement~new(root,"placement","FIXTURE",.array~of(rcand,lc))
gpu=.Gpu~new(router,.true)
call check router~plan(task)["ROUTE"]=="intel","local preferred over earlier remote"
call check rcand~observations=0,"no lower tier observation"
call check gpu~quota["AVAILABLE_SECONDS"]=="UNKNOWN","quotas not summed"
job=gpu~submit(task,"A")
call check job~state=="SUBMITTED","dispatch after route"
call check localp~sawRoute,"child observed persisted route before submit"
call check localp~submissions=1 & remote~submissions=0,"single chosen dispatch"
call check SysFileExists(root||"/requests/"||"A"~c2x||".claim"),"durable sibling claim marker exists"
call check job~evidence["PLACEMENT_ROUTE"]=="intel","projected placement evidence"
localp~state="RUNNING"; localp~seq=2
again=gpu~submit(task,"A")
call check again~state=="RUNNING" & localp~submissions=1,"repeat submit uses status"
router=.GpuPlacement~new(root,"placement","FIXTURE",.array~of(lc,rcand))
gpu=.Gpu~new(router,.true)
localp~state="SUCCEEDED"; localp~seq=3
job=gpu~attach(task,"A")
call check job~state=="SUCCEEDED" & job~result["C"]~payload[1]=6,"restart verifies child result"
call check job~evidence["SEQUENCE"]>again~evidence["SEQUENCE"],"monotonic journal sequence"
call check job~evidence["RECEIPT"]=="fixture-receipt","child receipt preserved"
param=.directory~new; param["X"]="one"||"0a"x||"Y=two"
other=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),10,param)
call check denied(gpu,other,"A"),"changed task cannot attach or submit"
pa=.directory~new; pa["X"]="one"; pa["Y"]="two"
third=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),10,pa)
call check .GpuPlacementTaskKey~encode(other)\==.GpuPlacementTaskKey~encode(third),"length framing distinguishes newline ambiguity"
call check denied(gpu,task,"MISSING","ATTACH"),"unknown status cannot create dispatch"
localp~state="SUBMITTED"; localp~seq=1
lc~eligible=.false
job=gpu~submit(task,"B")
call check job~state=="SUBMITTED" & job~evidence["PLACEMENT_ROUTE"]=="hf","ineligible local selects included"
call check remote~submissions=1,"included candidate exactly once"
wrong=.PlacementTestCandidate~new(remote,"hf","INCLUDED","different-account",.true)
r2=.GpuPlacement~new(root,"placement","FIXTURE",.array~of(lc,wrong))
job=.Gpu~new(r2,.true)~attach(task,"B")
call check job~state=="UNCERTAIN" & job~evidence["PLACEMENT_ERROR"]=="BOUND_PROVIDER_IDENTITY_CHANGED","changed account blocked"
r2=.GpuPlacement~new(root,"placement","FIXTURE",.array~of(lc))
job=.Gpu~new(r2,.true)~attach(task,"B")
call check job~state=="UNCERTAIN" & job~evidence["PLACEMENT_ERROR"]=="BOUND_PROVIDER_UNAVAILABLE","missing provider no alternative"
remote~state="RUNNING"; remote~seq=2
job=gpu~attach(task,"B")
call check job~state=="RUNNING","original provider recovers"
remote~state="SUBMITTED"; remote~seq=1
call check denied(gpu,task,"B","ATTACH"),"stale child sequence refused"
remote~state="SUBMITTED"; remote~seq=2
call check denied(gpu,task,"B","ATTACH"),"same sequence conflict refused"
remote~state="RUNNING"; remote~seq=3
job=gpu~attach(task,"B"); job~cancel
call check job~state=="CANCELLED" & remote~cancellations=1,"cancel reaches bound child only"
call check localp~cancellations=0,"no local cancellation"
lc~eligible=.true; localp~throwSubmit=.true
job=gpu~submit(task,"C")
call check job~state=="UNCERTAIN","possible effect becomes uncertain"
call check remote~submissions=1,"no fallback on ambiguous dispatch"
localp~throwSubmit=.false; localp~throwStatus=.true
job=gpu~submit(task,"C")
call check job~state=="UNCERTAIN" & localp~submissions=2,"no replay after exception"
localp~throwStatus=.false
localp~state="REJECTED"; localp~seq=1
job=gpu~submit(task,"D")
call check job~state=="REJECTED" & remote~submissions=1,"child refusal does not fall through"
lc~eligible=.false; rcand~eligible=.false
job=gpu~submit(task,"E")
call check job~state=="REJECTED" & job~evidence["ERROR_CODE"]=="NO_ELIGIBLE_ROUTE","policy refusal persisted"
rcand~eligible=.true
job=gpu~submit(task,"E")
call check job~state=="REJECTED" & remote~submissions=1,"refusal immutable for same request"
dir=root||"/requests/"||"F"~c2x
ignore=SysMkDir(dir)
.GpuKitFiles~writeText(dir||"/task.binding",.GpuPlacementTaskKey~encode(task))
job=gpu~submit(task,"F")
call check job~state=="UNCERTAIN" & job~evidence["PLACEMENT_ERROR"]=="UNROUTED_CLAIM","orphan claim not redispatched"
dir=root||"/requests/"||"B"~c2x
.GpuKitFiles~writeText(dir||"/route.txt","corrupt")
call check denied(gpu,task,"B","ATTACH"),"corrupt route fails closed"
call check localp~submissions=3 & remote~submissions=1,"exact final dispatch counts"
call check badRouter(root,"wrong",.array~of(lc)),"different placement identity refused"
router=.GpuPlacement~new(root,"placement","FIXTURE",.array~of(lc,rcand))
call check router~id=="placement","wrong identity did not brick authority"
call check badRouter(root,"placement",.array~of(lc,lc)),"duplicate route refused"
guard=root||"/dispatch.guard"; ignore=SysMkDir(guard)
call check denied(gpu,task,"G"),"interrupted dispatch guard fails closed"
ignore=SysRmDir(guard)
job=gpu~submit(task,"G")
call check job~state=="UNCERTAIN" & remote~submissions=1,"interrupted fresh claim not replayed"
legacy=root||"/old-dev1"
.GpuKitFiles~makeTree(legacy||"/"||"OLD-ID"~c2x)
.GpuKitFiles~writeText(legacy||"/"||"OLD-ID"~c2x||"/route.log","TRYING 1 local LOCAL")
call check badRouter(legacy,"placement",.array~of(lc)),"legacy dev1 journal cannot be reinitialized"
call check \SysFileExists(legacy||"/placement.identity"),"legacy journal remains untouched"
/* A durable marker outliving its directory must never become a new claim. */
lostRoot=root||"/lost-claim-fixture"
.GpuKitFiles~makeTree(lostRoot)
j=.GpuPlacementJournal~new(lostRoot,"claim-fixture","FIXTURE")
lost=j~directory("LOST")
call check j~claim(lost),"fresh request directory durably claimed"
call check SysFileExists(lost||".claim"),"claim marker persisted before effect"
call check SysRmDir(lost)==0,"simulate lost empty request directory"
call check claimDenied(j,lost),"orphan durable marker refuses fresh claim"
call check \SysIsFileDirectory(lost),"lost directory not recreated"
say "PASS" n "placement policy and journal assertions (synthetic children)"
exit 0
claimDenied: procedure
  use strict arg journal,dir
  signal on syntax name blockedClaim
  ignore=journal~claim(dir)
  return .false
blockedClaim:
  return .true
check: procedure expose n root
  use strict arg condition,label
  if \condition then do
    say "FAIL:" label "root" root
    exit 1
  end
  n+=1
  say "PASS:" label
  return
denied: procedure
  use strict arg gpu,task,requestId,action="SUBMIT"
  signal on syntax name caught
  if action=="SUBMIT" then j=gpu~submit(task,requestId)
  else j=gpu~attach(task,requestId)
  return .false
caught:
  return .true
badRouter: procedure
  use strict arg root,identity,choices
  signal on syntax name caught
  r=.GpuPlacement~new(root,identity,"FIXTURE",choices)
  return .false
caught:
  return .true
::class PlacementTestCandidate subclass GpuPlacementCandidate
::attribute eligible
::attribute observations get
::method init
  expose eligible observations
  use strict arg provider,routeKey,tier,bindingIdentity,eligible
  observations=0
  self~init:super(provider,routeKey,tier,bindingIdentity)
::method observe
  expose eligible observations
  use strict arg task
  observations+=1
  if eligible then return self~verdict(.true,"TEST_ELIGIBLE")
  return self~verdict(.false,"TEST_INELIGIBLE")
::class PlacementTestProvider subclass GpuProvider
::attribute id get
::attribute submissions get
::attribute cancellations get
::attribute sawRoute get
::attribute state
::attribute seq
::attribute throwSubmit
::attribute throwStatus
::method init
  expose id root submissions cancellations sawRoute state seq throwSubmit throwStatus
  use strict arg id,root
  submissions=0; cancellations=0; sawRoute=.false
  state="SUBMITTED"; seq=1; throwSubmit=.false; throwStatus=.false
::method executionMode
  return "FIXTURE"
::method capabilities
  return .directory~new
::method quota
  return .directory~new
::method submit
  expose root submissions sawRoute throwSubmit
  use strict arg task,requestId
  submissions+=1
  path=root||"/requests/"||requestId~c2x||"/route.txt"
  sawRoute=(.GpuKitFiles~readBytes(path)~pos("CHILD="||self~id||"0a"x)>0)
  if throwSubmit then raise syntax 88.900 array("Test ambiguous submission")
  return self~snapshot(requestId)
::method status
  expose throwStatus
  use strict arg requestId,task,timeoutSeconds
  if throwStatus then raise syntax 88.900 array("Test missing observation")
  return self~snapshot(requestId)
::method cancel
  expose state seq cancellations
  use strict arg requestId,task
  cancellations+=1; state="CANCELLED"; seq+=1
  return self~snapshot(requestId)
::method snapshot
  expose state seq
  use strict arg requestId
  s=.directory~new
  s["ID"]=requestId; s["PROVIDER"]=self~id; s["STATE"]=state
  s["EXECUTION_MODE"]="FIXTURE"; s["SEQUENCE"]=seq
  if state=="SUCCEEDED" then do
    s["DEVICE_KIND"]="GPU"; s["DEVICE_NAME"]="synthetic"; s["GPU_SECONDS"]=1
    s["ACTUAL_PRECISION"]="EXACT"; s["CHARGED_SECONDS"]="UNKNOWN"
    s["METER_SOURCE"]="fixture"; s["RECEIPT"]="fixture-receipt"
    d=.directory~new
    d["C"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(6))
    s["RESULT"]=d
  end
  return s
::requires "GpuPlacement.cls"
