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
/* A real Maths CPU reference across the same logical Queue Fabric boundary.
 * Logical country and capacity fixtures only; no physical residence proof. */
now=.DateTime~new~ticks*1000
clock=.TestClock~new(now)
cpuTag="GPU.TEST:CPU_REFERENCE/MATRIX.MATMUL@1/EXACT"
reg2=.NodeCapabilityRegistry~new
capGb=.NodeCapabilityStatement~new("CPU-GB",1,"fixture-gb",.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"),.array~of(cpuTag),"X86_64",16384,100000,8,"r1")
capUs=.NodeCapabilityStatement~new("CPU-US",1,"fixture-us",.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"),.array~of(cpuTag),"X86_64",65536,100000,32,"r1")
do c over .array~of(capGb,capUs)
  call check reg2~advertiseCapability(c),"CPU fixture capability" c~nodeId
  call check reg2~observeCapacity(.NodeCapacityObservation~new(c~nodeId,1,1,now,now+600000,c~memoryMiB,90000,c~cpuUnits,c~cpuUnits*1000,0,0,"fixture-capacity")),"CPU fixture capacity" c~nodeId
end
reqCpu=.JobNodeRequirement~new(.array~of("UK"),.nil,.nil,.nil,.nil,.array~of("OOREXX"),.array~of(cpuTag))
inputs2=.directory~new
inputs2["A"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(1,2,3,4))
inputs2["B"]=.GpuTensor~new("FLOAT32",.array~of(2,2),.array~of(5,6,7,8))
task2=.GpuTask~new("matrix.matmul@1",inputs2,.array~of("C"),10)
book=.StorageZoneBook~new
until=now%1000+600
do country over .array~of("GB","US")
  do id over .array~of("NODE:CPU-"||country,"PROVIDER:"||country,"WORKSPACE:"||country,"ROUTE:"||country)
    ignore=book~putEndpoint(.StorageZoneEndpoint~new(id,country,"fixture-endpoint",until))
  end
end
ref2=.EstateTestDataRef~new("synthetic-input",.SHA256~new(.GpuPlacementTaskKey~encode(task2))~digest)
ignore=book~putPolicy(.StorageZonePolicy~new(ref2~objectId,ref2~digest,"GB","fixture-data-policy"))
auth=.EstateTestZoneAuthority~new(book,ref2,now+300000)
alloc2=.JobNodeAllocator~new(reg2,.JobNodeEligibilityPolicy~new(.nil,auth),.JobNodePlacementPolicy~new,.nil,.EstateTestProof~new,"fixture-zoned",.nil,.JobNodeOwnershipRegistry~new,clock)
.GpuKitFiles~makeTree(root||"/cpu")
.GpuKitFiles~makeTree(root||"/cpu-recv")
cpu=.EstateTestCpu~new(root||"/cpu","ESTATE-CPU",book)
cc=.GpuCpuReferenceCandidate~new(cpu,"cpu-reference","CPU-GB")
cpuRid="CPU-A"
jobId=.GpuEstateBinding~jobId("OWNER-A",cpuRid,task2)
pol=auth~manifest(jobId,"OWNER-A")
prCpu=.GpuEstateBinding~request("OWNER-A",cpuRid,task2,reqCpu,pol~digest,"CPU_REFERENCE")
call check bindingDenied(task2,reqCpu,pol~digest,"ACCELERATOR_FIXTURE"),"CPU reference cannot advertise as accelerator fixture"
call check bindingDenied(task2,reqCpu,"","CPU_REFERENCE"),"CPU estate request requires manifest"
decCpu=alloc2~allocate(prCpu,now,120000)
call check decCpu~placed & decCpu~lease~nodeId=="CPU-GB","lawful CPU reference wins over faster US node"
call check alloc2~verifyLease(decCpu~lease,prCpu,now),"zoned CPU lease verified"
recvCpu=.GpuEstateReceiver~new(root||"/cpu-recv","CPU-GB","OWNER-A",reqCpu,alloc2,cc,clock,pol~digest)
serviceCpu=.GpuEstateFixtureQueueService~new(recvCpu,"OWNER-A",mb,"REQUEST",fb,"A.GPU.REPLY","gpu-service")
exchangeCpu=.TestQueueExchange~new(fa,fb,ma,serviceCpu)
proxyCpu=.GpuEstateFixtureProvider~new("estate-cpu-fixture","OWNER-A",cpuRid,task2,decCpu~lease,cpu~id,exchangeCpu)
jobCpu=.Gpu~new(proxyCpu,.true)~submit(task2,cpuRid)
call check jobCpu~state=="SUCCEEDED","ordinary Gpu submits real CPU reference through Queue Fabric"
vals=jobCpu~result["C"]~payload
call check vals[1]=19 & vals[2]=22 & vals[3]=43 & vals[4]=50,"Maths CPU result 19 22 43 50"
ev=jobCpu~evidence
call check ev["DEVICE_KIND"]=="CPU" & ev["TEST_FALLBACK"]=="CPU_REFERENCE","honest CPU evidence across queue"
call check ev["GPU_SECONDS"]==0 & ev["CHARGED_SECONDS"]==0,"no GPU seconds or charges"
call check ev["ESTATE_NODE"]=="CPU-GB" & ev["REMOTE_PROVIDER"]==cpu~id,"remote CPU identity retained"
wireCpu=.GpuEstateBinding~envelope("SUBMIT","OWNER-A",cpuRid,task2,decCpu~lease)
call check cpu~submissions=1,"initial CPU submitted once"
book~suspend
call check serviceCpu~handle(wireCpu)["CODE"]=="DENIED_OR_UNCERTAIN","suspended authority blocks replay and result retrieval"
book~resume
call check serviceCpu~handle(wireCpu)["CODE"]=="OBSERVED" & cpu~submissions=1,"lawful reconciliation reads without resubmitting"
/* Suspend after the provider commits, before the receiver can return.
 * A second request gets a separate fixed manifest/receiver journal. */
.GpuKitFiles~makeTree(root||"/cpu-recv2")
rid2="CPU-B"
pol2=auth~manifest(.GpuEstateBinding~jobId("OWNER-A",rid2,task2),"OWNER-A")
prCpu2=.GpuEstateBinding~request("OWNER-A",rid2,task2,reqCpu,pol2~digest,"CPU_REFERENCE")
decCpu2=alloc2~allocate(prCpu2,now,120000)
call check decCpu2~placed,"second lawful CPU reference lease"
recvCpu2=.GpuEstateReceiver~new(root||"/cpu-recv2","CPU-GB","OWNER-A",reqCpu,alloc2,cc,clock,pol2~digest)
serviceCpu2=.GpuEstateFixtureQueueService~new(recvCpu2,"OWNER-A",mb,"REQUEST",fb,"A.GPU.REPLY","gpu-service")
wireCpu2=.GpuEstateBinding~envelope("SUBMIT","OWNER-A",rid2,task2,decCpu2~lease)
cpu~suspendAfterSubmit=.true
deniedResult=serviceCpu2~handle(wireCpu2)
call check deniedResult["CODE"]=="DENIED_OR_UNCERTAIN" & deniedResult["SNAPSHOT"]==.nil,"authority lost after child commit withholds reply"
call check cpu~submissions=2,"second child ran once"
book~resume
cpu~suspendAfterSubmit=.false
reconciled=serviceCpu2~handle(wireCpu2)
call check reconciled["CODE"]=="OBSERVED" & cpu~submissions=2,"reconciliation observes committed child; no redispatch"
call check reconciled["SNAPSHOT"]["DEVICE_KIND"]=="CPU","reconciled result retains CPU evidence"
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

bindingDenied: procedure
  use strict arg task,req,digest,kind
  signal on syntax name deniedBinding
  ignore=.GpuEstateBinding~request("OWNER-A","TEST",task,req,digest,kind)
  return .false
deniedBinding:
  return .true

::class EstateTestDataRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest

::class EstateTestProof subclass JobNodeProofAuthority
::method sign
  use strict arg material
  return "FIXTURE:"||.SHA256~new(material)~digest
::method verify
  use strict arg material,signature
  return signature==self~sign(material)

/* Current shared book; fixture topology and synthetic task identity only. */
::class EstateTestZoneAuthority subclass JobNodeZoneAuthority
::method init
  expose book bridge dataRef validUntil
  use strict arg book,dataRef,validUntil
  bridge=.JobNodeStorageZoneAdapter~new(book)
::method knownCountry
  expose bridge
  use strict arg country
  return bridge~knownCountry(country)
::method manifest
  expose bridge dataRef validUntil
  use strict arg jobId,owner,gen=(bridge~generation)
  c=bridge~constraintFor(dataRef,gen)
  return .JobNodeDataZonePolicy~new("fixture-manifest",1,jobId,owner,validUntil,"fixture-policy",.array~of(c))
::method policyFor
  use strict arg request,now
  return self~manifest(request~jobId,request~ownerNodeId)
::method routeFor
  expose bridge validUntil
  use strict arg request,cap,now
  gen=bridge~generation
  policy=self~manifest(request~jobId,request~ownerNodeId,gen)
  if policy~digest\==request~zonePolicyDigest then return .nil
  parse value cap~nodeId with "CPU-" country
  e=.array~of("NODE:"||cap~nodeId,"PROVIDER:"||country,"WORKSPACE:"||country)
  return bridge~routeEvidence(request,cap,e,e,.array~of("PROVIDER:"||country),.array~of("ROUTE:"||country),"NETWORK",validUntil,"fixture-route",gen)

::class EstateTestCpu subclass GpuCpuReferenceProvider
::attribute submissions get
::attribute suspendAfterSubmit
::method init
  expose book submissions suspendAfterSubmit
  use strict arg root,id,book
  self~init:super(root,id)
  submissions=0; suspendAfterSubmit=.false
::method submit
  expose book submissions suspendAfterSubmit
  use strict arg task,requestId
  submissions+=1
  snap=self~submit:super(task,requestId)
  if suspendAfterSubmit then book~suspend
  return snap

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

::requires "GpuCpuReference.cls"
::requires "JobNodeStorageZoneAdapter.cls"

::requires "JobNodeZoning.cls"
::requires "StorageZoning.cls"
