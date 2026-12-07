/* Native interpreter qualification; no GPU, cloud, network or billing. */
numeric digits 30
root=SysTempFileName("/tmp/gpu-estate-????????")
ignore=SysFileDelete(root)
.GpuKitFiles~makeTree(root)
now=100000
clock=.TestClock~new(now)
tag="GPU.OP:MATRIX.MATMUL@1/EXACT"
reg=.NodeCapabilityRegistry~new
cap=.NodeCapabilityStatement~new("NODE-B",1,"proof-b",.array~of("UK"),.nil,.array~of("TRUSTED"),.nil,.nil,.array~of("OOREXX"),.array~of(tag),"X86_64",16384,100000,8,"r1")
call check reg~advertiseCapability(cap),"capability"
call check reg~observeCapacity(.NodeCapacityObservation~new("NODE-B",1,1,now,now+600000,12000,90000,7,9000,0,0,"obs-b")),"capacity"
own=.JobNodeOwnershipRegistry~new
alloc=.JobNodeAllocator~new(reg,.JobNodeEligibilityPolicy~new,.JobNodePlacementPolicy~new,.TestDigest~new,.nil,"fixture",.nil,own)
req=.JobNodeRequirement~new(.array~of("UK"),.nil,.array~of("TRUSTED"),.nil,.nil,.array~of("OOREXX"),.array~of(tag))
p=.TestProvider~new
candidate=.TestCandidate~new(p,"INTEL","LOCAL","NODE-B")
recv=.GpuEstateReceiver~new(root,"NODE-B","OWNER-A",req,alloc,candidate,clock)
codec=.QueueGraphPayloadCodec~new
inputs=.directory~new
inputs["A"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(2))
inputs["B"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(3))
task=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),10)
copyTask=.GpuEstateCodec~decodeTask(codec~decode(codec~encode(.GpuEstateCodec~encodeTask(task))))
call check .GpuPlacementTaskKey~encode(copyTask)==.GpuPlacementTaskKey~encode(task),"exact wire roundtrip"
pr=.GpuEstateBinding~request("OWNER-A","REQUEST-A",task,req)
dec=alloc~allocate(pr,now,30000)
call check dec~placed,"allocator places exact GPU operation"
lease=dec~lease
env=.GpuEstateBinding~envelope("SUBMIT","OWNER-A","REQUEST-A",task,lease)
wire=codec~decode(codec~encode(env))
call check refused(recv,wire,"OTHER"),"owner rejected"
call check p~submissions=0,"no effect from unauthorised owner"
bad=wire~copy
bad["REQUEST"]="OTHER"
call check refused(recv,bad,"OWNER-A"),"lease binds exact request ID"
bad=wire~copy
changed=.GpuTask~new("matrix.matmul@1",inputs,.array~of("C"),11)
bad["TASK"]=.GpuEstateCodec~encodeTask(changed)
call check refused(recv,bad,"OWNER-A"),"lease binds exact task"
transport=.QueueInProcessTransport~new
ma=.ObjectQueueManager~new("",.QueueGraphPayloadCodec~new,"admin")
mb=.ObjectQueueManager~new("",.QueueGraphPayloadCodec~new,"admin")
call must ma~createQueue("XMIT.B","TEMPORARY","GPU",100,"admin"), "create A xmit"
call must ma~createQueue("REPLY","TEMPORARY","GPU",100,"admin"), "create A reply"
call must ma~grant("REPLY","wire-a",.QueueAccess~PUT,"admin"), "grant A reply wire"
call must ma~grant("REPLY","client-a",.QueueAccess~GET,"admin"), "grant A reply get"
call must mb~createQueue("REQUEST","TEMPORARY","GPU",100,"admin"), "create B request"
call must mb~createQueue("XMIT.A","TEMPORARY","GPU",100,"admin"), "create B xmit"
call must mb~grant("REQUEST","wire-b",.QueueAccess~PUT,"admin"), "grant B request wire"
call must mb~grant("REQUEST","gpu-service",.QueueAccess~GET,"admin"), "grant B request get"
fa=.QueueChannelFabric~new("QM.A",ma,transport,"admin")
fb=.QueueChannelFabric~new("QM.B",mb,transport,"admin")
ignore=transport~registerEndpoint("QM.A",fa)
ignore=transport~registerEndpoint("QM.B",fb)
call must fa~defineSenderChannel("A.TO.B","XMIT.B","QM.B","A.TO.B","admin","wire-b",0,"TEMPORARY","admin"), "sender A-B"
call must fb~defineReceiverChannel("A.TO.B","QM.A","wire-b","TEMPORARY","admin"), "receiver A-B"
call must fb~defineSenderChannel("B.TO.A","XMIT.A","QM.A","B.TO.A","admin","wire-a",0,"TEMPORARY","admin"), "sender B-A"
call must fa~defineReceiverChannel("B.TO.A","QM.B","wire-a","TEMPORARY","admin"), "receiver B-A"
call must fa~startSenderChannel("A.TO.B","admin"), "start sender A-B"
call must fb~startReceiverChannel("A.TO.B","admin"), "start recv A-B"
call must fb~startSenderChannel("B.TO.A","admin"), "start sender B-A"
call must fa~startReceiverChannel("B.TO.A","admin"), "start recv B-A"
call must fa~defineRemoteQueue("B.GPU.REQUEST","REQUEST","QM.B","XMIT.B","A.TO.B","GPU","TEMPORARY","admin","admin"), "remote request"
call must fa~grantRemotePut("B.GPU.REQUEST","client-a","admin"), "grant remote request"
call must fb~defineRemoteQueue("A.GPU.REPLY","REPLY","QM.A","XMIT.A","B.TO.A","GPU","TEMPORARY","admin","admin"), "remote reply"
call must fb~grantRemotePut("A.GPU.REPLY","gpu-service","admin"), "grant remote reply"

service=.GpuEstateFixtureQueueService~new(recv,"OWNER-A",mb,"REQUEST",fb,"A.GPU.REPLY","gpu-service")
options=.table~new; options["securityDomain"]="GPU"; options["persistent"]=.true
call must fa~put("B.GPU.REQUEST",wire,options,"client-a"),"queue request"
call must fa~pump("A.TO.B",1,"admin"),"request channel"
call must service~processOne,"worker receiver"
call must fb~pump("B.TO.A",1,"admin"),"reply channel"
response=ma~get("REPLY","client-a")
call must response,"reply receive"
call check response~value~payload["CODE"]=="OBSERVED","queue round trip observed"
out=response~value~payload["SNAPSHOT"]
call check out["STATE"]=="RUNNING" & p~submissions=1,"receiver dispatches once"
call check out["ESTATE_NODE"]=="NODE-B","execution node evidence"
recv=.GpuEstateReceiver~new(root,"NODE-B","OWNER-A",req,alloc,candidate,clock)
out=recv~receive(wire,"OWNER-A")
call check out["STATE"]=="RUNNING" & p~submissions=1 & p~statuses=1,"restart duplicate is status"
p~state="SUCCEEDED"; p~seq=2
wire["ACTION"]="STATUS"
out=recv~receive(wire,"OWNER-A")
out=.GpuEstateCodec~decodeSnapshot(codec~decode(codec~encode(out)))
job=.GpuJob~new(p,task,pr~jobId,out)
call check job~state=="SUCCEEDED" & job~result["C"]~payload[1]=6,"typed result validated by GpuJob"
call check job~evidence["RECEIPT"]=="fixture-receipt","receipt preserved"
p~seq=1
call check refused(recv,wire,"OWNER-A"),"stale child sequence refused"
p~seq=2; p~state="RUNNING"
call check refused(recv,wire,"OWNER-A"),"terminal conflict refused"
/* An ordinary .Gpu caller uses the fixture provider, not the wire API. */
p~state="RUNNING"; p~seq=1
pr2=.GpuEstateBinding~request("OWNER-A","REQUEST-B",task,req)
dec2=alloc~allocate(pr2,now,30000)
call check dec2~placed,"second pre-admitted fixture request"
exchange=.TestQueueExchange~new(fa,fb,ma,service)
proxy=.GpuEstateFixtureProvider~new("estate-fixture","OWNER-A","REQUEST-B",task,dec2~lease,p~id,exchange)
gpu=.Gpu~new(proxy,.true)
j2=gpu~submit(task,"REQUEST-B")
call check j2~state=="RUNNING" & p~submissions=2,"ordinary Gpu submit across queue"
p~state="SUCCEEDED"; p~seq=2
j2~refresh
call check j2~state=="SUCCEEDED" & j2~result["C"]~payload[1]=6,"ordinary Gpu refresh returns typed result"
call check j2~evidence["REMOTE_PROVIDER"]==p~id & j2~evidence["ESTATE_NODE"]=="NODE-B","caller preserves actual provider and node"
clock~nowEpochMs=now+30001
call check refused(recv,wire,"OWNER-A"),"expired lease refused"
call check p~submissions=2,"no resubmission"
say "PASS estate GPU codec, allocator binding, custody, restart, typed result and fail-closed gates"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return

must: procedure
  use strict arg r,label
  if \r~ok then do
    say "FAIL" label r~code r~detail
    exit 2
  end
  say "PASS" label
  return
refused: procedure
  use strict arg recv,wire,owner
  signal on syntax name refusedOK
  ignore=recv~receive(wire,owner)
  return .false
refusedOK:
  return .true

::class TestQueueExchange
::method init
  expose fa fb ma service
  use strict arg fa,fb,ma,service
::method transact
  expose fa fb ma service
  use strict arg wire
  options=.table~new; options["securityDomain"]="GPU"; options["persistent"]=.true
  if \fa~put("B.GPU.REQUEST",wire,options,"client-a")~ok then raise syntax 88.900 array("Request staging failed")
  if \fa~pump("A.TO.B",1,"admin")~ok then raise syntax 88.900 array("Request pump failed")
  if \service~processOne~ok then raise syntax 88.900 array("Service failed")
  if \fb~pump("B.TO.A",1,"admin")~ok then raise syntax 88.900 array("Response pump failed")
  r=ma~get("REPLY","client-a")
  if \r~ok then raise syntax 88.900 array("Reply get failed")
  return r~value~payload

::class TestClock
::attribute nowEpochMs
::method init
  expose nowEpochMs
  use strict arg nowEpochMs
::class TestDigest
::method digest
  use strict arg data
  return .SHA256~new(data)~digest
::class TestCandidate subclass GpuPlacementCandidate
::method observe
  use strict arg task
  return self~verdict(.true,"FIXTURE_ONLY")
::class TestProvider subclass GpuProvider
::constant id "fixture-intel"
::constant executionMode "FIXTURE"
::attribute submissions get
::attribute statuses get
::attribute state
::attribute seq
::method init
  expose submissions statuses state seq
  submissions=0; statuses=0; state="RUNNING"; seq=1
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
  expose statuses
  use strict arg requestId,task,timeoutSeconds
  statuses+=1
  return self~snapshot(requestId)
::method cancel
  expose state seq
  use strict arg requestId,task
  state="CANCELLED"; seq+=1
  return self~snapshot(requestId)
::method snapshot
  expose state seq
  use strict arg requestId
  d=.directory~new
  d["ID"]=requestId; d["PROVIDER"]=self~id; d["EXECUTION_MODE"]=self~executionMode
  d["SEQUENCE"]=seq; d["STATE"]=state
  if state=="SUCCEEDED" then do
    d["DEVICE_KIND"]="GPU"; d["DEVICE_NAME"]="Fixture only"
    d["GPU_SECONDS"]=1; d["METER_SOURCE"]="FIXTURE"; d["CHARGED_SECONDS"]=0
    d["RECEIPT"]="fixture-receipt"; d["ACTUAL_PRECISION"]="EXACT"
    d["RESULT"]=.directory~new
    d["RESULT"]["C"]=.GpuTensor~new("FLOAT32",.array~of(1,1),.array~of(6))
  end
  return d

::requires "GpuEstate.cls"
::requires "JobNodeLiveness.cls"
::requires "ObjectQueueChannels.cls"
::requires "ObjectQueueFabric.cls"
