numeric digits 20
r=.MemoryFabricRegistry~new('ZONE-FABRIC')
a=.MemoryZoneFixture~new
gate=.MemoryZoneGate~new(a,r~fabricId)
clock=.MemoryZoneTestClock~new
z=.MemoryZonedFabric~new(r,gate,clock)
do id over .array~of('EU','UK','US','UNKNOWN','OTHER','NON-SOV')
  p=.MemoryFabricProvider~new(id,'MU',id,'',id,id,'',32,0,'ACTIVE','ACCEPTING',1,1,'boot-'||id)
  call must r~registerProvider(p),'register' id
end
plan=z~plan('job',1,'US','US','US',64)
call must plan~complete,'EU and UK supply two fragments'
call must plan~providerCount==2,'two fragments'
do f over plan~fragments
  call must f~providerId=='EU' | f~providerId=='UK','no locality shortcut'
end
call must \z~plan('job',1,'US','US','US',65)~complete,'outside-zone capacity excluded'
call must \z~plan('missing',1,'EU','EU','EU',1)~complete,'missing policy denies'
call must \z~reserve('job',1,'US',1),'US reservation denied'
call must \z~reserve('job',1,'UNKNOWN',1),'unknown denied'
call must \z~reserve('job',1,'OTHER',1),'wrong workgroup denied'
call must \z~reserve('job',1,'NON-SOV',1),'wrong sovereign profile denied'
call must z~reserve('job',1,'EU',1),'allowed reserve'
call must r~provider('EU')~committedBytes==1,'only allowed reservation mutates'
call must r~provider('US')~committedBytes==0,'no US mutation'
b=.MemoryFabricBlockRef~new('BLOCK',1,'EU',0,16,'VOLATILE','',1)
call must z~publishBlock(b),'allowed publication'
bad=.MemoryFabricBlockRef~new('BLOCK',2,'US',0,16,'VOLATILE','',1)
call must \z~publishBlock(bad),'no foreign residency'
call must r~resolveBlock('BLOCK',1)\==.nil,'old owner preserved'
a~widen=.true
call must \z~publishBlock(bad),'generation cannot widen explicit zone list'
a~widen=.false
call must gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'EU to UK read'
a~peerZone='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'US recipient denied'
a~peerZone='UK'; a~peerGroup='WG2'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'wrong group denied'
a~peerGroup='WG1'; a~peerProfile='PUBLIC'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'profile denied'
a~peerProfile='SOV1'; a~transit='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'US transit denied even UK endpoint'
a~transit='EU'; a~reverseTransit='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'US reverse control transit denied'
a~reverseTransit='EU'; a~wrongRoute=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'misbound route denied'
a~wrongRoute=.false
call must \gate~allowsRead(b,r~provider('EU'),'peer',.nil,100000),'no route proof denied'
a~providerStale=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'stale provider incarnation denied'
a~providerStale=.false
do op over .array~of('MOVE','REPLICA','CHECKPOINT','RESTORE','MIGRATE','READ_PULL')
  call must z~allowsMovement(op,'BLOCK',1,'UK','peer','proof'),'allowed' op
  call must \z~allowsMovement(op,'BLOCK',1,'US','peer','proof'),'denied' op
end
a~revoked=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'revoked policy denies'
call must \z~reserve('job',1,'EU',1),'revoked reservation denied'
a~revoked=.false; clock~now=110000
call must \z~reserve('job',1,'UK',1),'expired evidence denied'
req=.MemoryXtpWindowRequest~new('ZONE-FABRIC','BLOCK',1,0,16,4)
offer=.MemoryXtpResidentOffer~new('ZONE-FABRIC','BLOCK',1,'eu-memory','EU',1,1,0,16,'owner')
clock~now=100000
routes=.MemoryZoneTestRoutes~new
ctx=.MemoryZonePullContext~new(gate,r,'UK',routes,clock)
d=.directory~new
d['PER_CONTEXT_CAP_PERCENT']=30; d['MAX_PARALLEL_CONTEXTS']=2; d['AGGREGATE_CAP_PERCENT']=60; d['TRANSMIT']=1; d['TRANSFORM']=0
policy=.MemoryXtpTransferPolicy~new('normal.memory','normal',d)
plan=.MemoryXtpTransferPlanner~new~plan(req,.array~of(offer),policy,r,ctx)
auth=.MemoryXtpAuthority~new(r,.nil,ctx)
call must auth~current(req,plan~slices[1]),'sender authorized'
call must auth~currentForSocket(req,plan~slices[1],'read-service',.Object~new),'selected socket rechecked'
routes~socketAllowed=.false
call must auth~current(req,plan~slices[1]),'candidate route still admissible'
call must \auth~currentForSocket(req,plan~slices[1],'read-service',.Object~new),'unattested actual socket denied'
routes~socketAllowed=.true
call must \.MemoryXtpAuthority~new(r)~current(req,plan~slices[1]),'missing sender zoning denied'
a~transit='US'
call must \auth~current(req,plan~slices[1]),'sender route drift denied before dispatch'
call must \auth~currentForSocket(req,plan~slices[1],'read-service',.Object~new),'selected socket denied after drift'
a~transit='EU'
foreign=.MemoryZonePullContext~new(gate,r,'US',.MemoryZoneTestRoutes~new,clock)
call must \foreign~allows(req,offer),'sender foreign destination denied'
call must \.MemoryXtpAuthority~new(r,.nil,foreign)~current(req,plan~slices[1]),'sender authority denies foreign route'
moved=.MemoryFabricBlockRef~new('BLOCK',2,'UK',0,16,'VOLATILE','',1)
call must \z~publishBlock(moved),'owner-change requires movement authorization'
call must \z~publishMovedBlock(moved,'peer',.nil),'owner change without proof denied'
a~transit='US'
call must \z~publishMovedBlock(moved,'peer','proof'),'owner change through US denied'
a~transit='EU'
call must z~publishMovedBlock(moved,'peer','proof'),'allowed owner publication by trusted owner service'
call must r~resolveBlock('BLOCK',1)==.nil,'old generation fenced'
say 'PASS zoning: capacity, reserve, publish, source/destination/transit, workgroup, sovereignty, freshness, movement'
say 'ASSERTIONS' count
exit 0
must:
  use arg ok,label
  if ok\==.true then do
    say 'FAIL' label
    exit 77
  end
  if symbol('count')<>'VAR' then count=0
  count+=1
  return
::requires 'MemoryZonedFabric.cls'
::requires 'MemoryZoneTestAuthority.cls'

::requires 'MemoryXtpTransferPlanning.cls'
::requires 'MemoryXtpAdmission.cls'
