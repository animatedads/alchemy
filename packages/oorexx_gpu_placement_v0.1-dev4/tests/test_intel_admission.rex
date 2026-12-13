/* The actual Intel admission adapter with controlled device/quota observations.
   No claim of hardware probing or device execution. */
root=SysTempFileName("/tmp/placement-intel-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root)
n=0
p=.IntelAdmissionFixture~new(.IntelAccelConfig~new("",root))
candidate=.GpuIntelLocalCandidate~new(p,"intel","node-a")
unmetered=.GpuIntelLocalCandidate~new(p,"intel","node-a",.true)
inp=.directory~new
inp["A"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(2))
inp["B"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(3))
task=.GpuTask~new("matrix.matmul@1",inp,.array~of("C"),10)
p~engine=.false
call check candidate~observe(task)["CODE"]=="LOCAL_TASK_INELIGIBLE","unsupported engine skipped"
p~engine=.true; p~precision="BF16"
call check candidate~observe(task)["CODE"]=="LOCAL_PRECISION_MISMATCH","precision never relaxed"
p~precision="EXACT"; p~charged="UNKNOWN"
call check candidate~observe(task)["CODE"]=="LOCAL_BILLING_UNKNOWN","unknown local billing refused"
p~charged=1
call check candidate~observe(task)["CODE"]=="LOCAL_BILLING_UNKNOWN","nonzero charge refused"
p~charged=0; p~available="UNKNOWN"
call check candidate~observe(task)["CODE"]=="LOCAL_LIMIT_UNKNOWN","unknown local budget refused by default"
call check unmetered~observe(task)["CODE"]=="LOCAL_UNMETERED_AUTHORIZED","explicit unmetered local authority"
p~available=9
call check candidate~observe(task)["CODE"]=="LOCAL_LIMIT_INSUFFICIENT","insufficient local seconds"
p~available=10
call check candidate~observe(task)["CODE"]=="LOCAL_ELIGIBLE","sufficient local seconds"
call check candidate~binding\==unmetered~binding,"authority policy bound with route"
actual=.IntelAcceleratorProvider~new(.IntelAccelConfig~new("",root||"/actual"))
liveCandidate=.GpuIntelLocalCandidate~new(actual,"intel","actual-node")
unsupported=.GpuTask~new("wrong.operation@1",inp,.array~of("C"),10)
call check liveCandidate~observe(unsupported)["CODE"]=="LOCAL_TASK_INELIGIBLE","actual provider signature check before hardware probe"
say "PASS" n "Intel placement admission assertions; no hardware claims"
exit 0
check: procedure expose n
  use strict arg condition,label
  if \condition then do
    say "FAIL:" label
    exit 1
  end
  n+=1
  say "PASS:" label
  return
::class IntelAdmissionFixture subclass IntelAcceleratorProvider
::attribute engine
::attribute precision
::attribute charged
::attribute available
::method init
  expose engine precision charged available
  use strict arg cfg
  self~init:super(cfg)
  engine=.true; precision="EXACT"; charged=0; available=10
::method executionMode
  return "FIXTURE"
::method choose
  expose engine precision
  use strict arg task
  d=.directory~new
  if engine then d["ENGINE"]="fixture-engine"
  d["PRECISION"]=precision
  return d
::method quota
  expose charged available
  d=.directory~new
  d["CHARGED_SECONDS"]=charged
  d["AVAILABLE_SECONDS"]=available
  return d
::requires "GpuPlacementIntel.cls"
