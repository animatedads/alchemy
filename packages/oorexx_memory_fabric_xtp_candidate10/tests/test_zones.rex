numeric digits 20
r=.MemoryFabricRegistry~new('ZONE-FABRIC')
a=.MemoryZoneFixture~new
gate=.MemoryZoneGate~new(a,r~fabricId)
clock=.MemoryZoneTestClock~new
z=.MemoryZonedFabric~new(r,gate,clock)
do id over .array~of('EU','UK','US','UNKNOWN','OTHER','NON-SOV','MIXED')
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
call must \z~reserve('job',1,'MIXED',1),'mixed GB/US endpoint footprint denied'
/* The exact shared country-set logic distinguishes GB and the EU. */
a~countrySet=.StorageZoneCountries~eu
call must \gate~allowsProvider('JOB','job',1,r~provider('UK'),100000),'EU-only excludes GB'
call must gate~allowsProvider('JOB','job',1,r~provider('EU'),100000),'EU-only allows DE'
a~countrySet='GB'
call must \gate~allowsProvider('JOB','job',1,r~provider('EU'),100000),'GB-only excludes DE'
call must gate~allowsProvider('JOB','job',1,r~provider('UK'),100000),'GB-only allows GB'
a~countrySet='GLOBAL'
call must gate~allowsProvider('JOB','job',1,r~provider('US'),100000),'explicit GLOBAL permits known US'
call must \gate~allowsProvider('JOB','job',1,r~provider('UNKNOWN'),100000),'GLOBAL still denies unknown'
a~countrySet=.StorageZoneCountries~euUk
call must z~reserve('job',1,'EU',1),'allowed reserve'
call must r~provider('EU')~committedBytes==1,'only allowed reservation mutates'
call must r~provider('US')~committedBytes==0,'no US mutation'
b=.MemoryZonedBlockRef~new('BLOCK',1,'EU',0,16,'VOLATILE','',1,'sha256:'||copies('a',64))
call must z~publishBlock(b),'allowed publication'
call must z~allowsLocalAccess('BLOCK',1,'job',1,'EU'),'resident local attachment checks job and block'
call must \z~allowsLocalAccess('BLOCK',1,'missing',1,'EU'),'local job without policy denied'
call must \z~allowsLocalAccess('BLOCK',1,'job',1,'US'),'foreign local attachment denied'
call must b~canonical~pos('sha256:')>0,'fenced reference includes digest'
forged=.MemoryZonedBlockRef~new('BLOCK',1,'EU',0,16,'VOLATILE','',1,'sha256:'||copies('b',64))
call must \gate~allowsRead(forged,r~provider('EU'),'peer','proof',100000),'substituted resident digest denied'
legacy=.MemoryFabricBlockRef~new('LEGACY',1,'EU',0,16,'VOLATILE','',1)
call must \z~publishBlock(legacy),'legacy undigested publication denied'
call must \gate~allowsRead(legacy,r~provider('EU'),'peer','proof',100000),'legacy undigested read denied'
/* Derive from exact Storage and Memory reference policies in one book. */
src1=.ZoneStorageRef~new('storage:original','sha256:'||copies('c',64))
src2=.MemoryZoneDataRef~new('ZONE-FABRIC','BLOCK','input',1,'sha256:'||copies('d',64))
out=.MemoryZoneDataRef~new('ZONE-FABRIC','BLOCK','derived',1,'sha256:'||copies('e',64))
a~zoneBook~putPolicy(.StorageZonePolicy~new(src1~objectId,src1~digest,.StorageZoneCountries~euUk,'storage-policy'))
a~zoneBook~putPolicy(.StorageZonePolicy~new(src2~objectId,src2~digest,'GB','memory-policy'))
derived=.MemoryZoneDerivedPolicy~derive(a~zoneBook,out,.array~of(src1,src2),'derived-policy')
call must derived~countries=='GB','storage/memory derived policy intersection'
a~zoneBook~putPolicy(derived)
call must a~zoneBook~check(out,.array~of('NODE:UK'))~allowed,'derived GB output admitted'
call must \a~zoneBook~check(out,.array~of('NODE:EU'))~allowed,'derived DE output denied'
mismatch=.ZoneStorageRef~new(src1~objectId,'sha256:'||copies('f',64))
call must \canDerive(a~zoneBook,out,.array~of(mismatch,src2)),'wrong input digest denies derived output'
usInput=.ZoneStorageRef~new('storage:us','sha256:'||copies('f',64))
a~zoneBook~putPolicy(.StorageZonePolicy~new(usInput~objectId,usInput~digest,'US','storage-us'))
call must \canDerive(a~zoneBook,out,.array~of(usInput,src2)),'empty intersection denies derived output'
bad=.MemoryZonedBlockRef~new('BLOCK',2,'US',0,16,'VOLATILE','',1,'sha256:'||copies('a',64))
call must \z~publishBlock(bad),'no foreign residency'
call must r~resolveBlock('BLOCK',1)\==.nil,'old owner preserved'
a~widen=.true
call must \z~publishBlock(bad),'generation cannot widen explicit zone list'
a~widen=.false
call must gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'EU to UK read'
/* Endpoint book's trusted UTC seconds expiry is independent of fixture
 * millisecond clock, rejects pre-expiry schema and pending snapshots. */
a~backingOverride='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'EU node with US backing denied'
call must \z~reserve('job',1,'EU',1),'EU allocation with US backing denied'
a~backingOverride='UNKNOWN'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'unknown backing denied'
a~backingOverride=''
a~peerBackingOverride='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'UK peer with US backing denied'
a~peerBackingOverride=''
a~omitFootprint=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'missing footprint denied'
a~omitFootprint=.false
ep=a~zoneBook~endpoint('PROVIDER:EU')
a~zoneBook~putEndpoint(.StorageZoneEndpoint~new('PROVIDER:EU','DE','legacy-undated'))
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'undated backing endpoint denied'
a~zoneBook~putEndpoint(.StorageZoneEndpoint~new('PROVIDER:EU','DE','expired',.DateTime~new~ticks-1))
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'expired backing endpoint denied'
a~zoneBook~putEndpoint(ep)
a~zoneBook~suspend
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'pending shared authority update fences read'
call must \z~reserve('job',1,'EU',1),'pending authority fences allocation'
a~zoneBook~resume
call must gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'resumed shared authority allows fresh read'
call must z~reservationLeaseUntil('job',1,'EU',200000)==110000,'reservation lease capped by authority metadata'
call must z~reservationLeaseUntil('job',1,'US',200000)==0,'foreign allocation lease denies'
realNow=.DateTime~new~ticks*1000
clock~now=realNow; a~expires=realNow+60000
short=a~zoneBook~endpoint('WORKSPACE:EU')
a~zoneBook~putEndpoint(.StorageZoneEndpoint~new('WORKSPACE:EU','DE','short-workspace',realNow%1000+2))
call must z~reservationLeaseUntil('job',1,'EU',realNow+30000)==realNow+2000,'allocation lease capped to backing footprint UTC expiry'
a~zoneBook~putEndpoint(short)
clock~now=100000; a~expires=110000
a~expireOnRoute=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'pending change during route resolution denies'
a~expireOnRoute=.false; a~zoneBook~resume
a~mutateOnRoute=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'suspend and resume during route resolution changes generation and denies'
a~mutateOnRoute=.false
a~peerZone='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'US recipient denied'
a~peerZone='UK'; a~peerGroup='WG2'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'wrong group denied'
a~peerGroup='WG1'; a~peerProfile='PUBLIC'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'profile denied'
a~peerProfile='SOV1'; a~transit='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'US transit denied even UK endpoint'
a~transit='EU'
a~zoneBook~putEndpoint(.StorageZoneEndpoint~new('untyped','DE','fixture',.DateTime~new~ticks+3600))
a~extraHop='untyped'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'untyped route hop denied even if present in book'
a~extraHop=''
a~zoneBook~removeEndpoint('ROUTE:EU')
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'revoked shared endpoint denied'
a~zoneBook~putEndpoint(.StorageZoneEndpoint~new('ROUTE:EU','DE','fixture-renewed',.DateTime~new~ticks+3600))
a~reverseTransit='US'
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'US reverse control transit denied'
a~reverseTransit='EU'; a~wrongRoute=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'misbound route denied'
a~wrongRoute=.false
call must \gate~allowsRead(b,r~provider('EU'),'peer',.nil,100000),'no route proof denied'
a~providerStale=.true
call must \gate~allowsRead(b,r~provider('EU'),'peer','proof',100000),'stale provider incarnation denied'
a~providerStale=.false
do op over .array~of('MOVE','REPLICA','CHECKPOINT','RESTORE','MIGRATE','READ_PULL','SPILL','WRITE','ATTACH')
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
moved=.MemoryZonedBlockRef~new('BLOCK',2,'UK',0,16,'VOLATILE','',1,'sha256:'||copies('a',64))
call must \z~publishBlock(moved),'owner-change requires movement authorization'
wrongMove=.MemoryZonedBlockRef~new('BLOCK',2,'UK',0,16,'VOLATILE','',1,'sha256:'||copies('b',64))
call must \z~publishMovedBlock(wrongMove,'peer','proof'),'MOVE cannot substitute data digest'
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
canDerive: procedure
  use strict arg book,out,inputs
  signal on syntax name no
  policy=.MemoryZoneDerivedPolicy~derive(book,out,inputs,'test')
  return policy\==.nil
  no: return .false
::requires 'MemoryZonedFabric.cls'
::requires 'MemoryZoneTestAuthority.cls'

::requires 'MemoryXtpTransferPlanning.cls'
::requires 'MemoryXtpAdmission.cls'

::class ZoneStorageRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest
