/* Deployment-facing zoned capacity and residency service. Internal dev10
 * registry is not an application capability. Job-to-Node still chooses the
 * actual execution lease; this returns hard-filtered feasibility evidence. */
::class MemoryZonedFabric public
::method init
  expose registry gate clock
  use strict arg registry,gate,clock
  if registry==.nil | gate==.nil | clock==.nil then raise syntax 88.900 array('zoned fabric requires trusted authorities')
::method publishBlock
  expose registry gate clock
  use strict arg block
  if \block~isA(.MemoryZonedBlockRef) then return .false
  p=registry~provider(block~providerId)
  if \gate~allowsProvider('BLOCK',block~blockId,block~generation,p,clock~epochMilliseconds,block~digest) then return .false
  old=registry~block(block~blockId)
  if old\==.nil then do
    if \old~isA(.MemoryZonedBlockRef) then return .false
    if old~providerId\==block~providerId | old~ownerEpoch\==block~ownerEpoch then return .false
    if \gate~allowsCarryForward('BLOCK',block~blockId,old~generation,block~generation,clock~epochMilliseconds,old~digest,block~digest) then return .false
  end
  return registry~publishBlock(block)
::method publishMovedBlock
  expose registry gate clock
  use strict arg block,peer,proof
  if \block~isA(.MemoryZonedBlockRef) then return .false
  old=registry~block(block~blockId)
  if old==.nil then return .false
  if \old~isA(.MemoryZonedBlockRef) then return .false
  if block~digest\==old~digest then return .false
  if block~generation<=old~generation then return .false
  if registry~resolveBlock(old~blockId,old~generation)==.nil then return .false
  if \gate~allowsCarryForward('BLOCK',block~blockId,old~generation,block~generation,clock~epochMilliseconds,old~digest,block~digest) then return .false
  source=registry~provider(old~providerId); dest=registry~provider(block~providerId)
  if \gate~allowsProvider('BLOCK',block~blockId,block~generation,dest,clock~epochMilliseconds,block~digest) then return .false
  /* This authorizes registry publication, not proof of data copy/commit.
   * Caller must already be Memory Fabric's verified resident-owner service. */
  if \gate~allowsMovement('MOVE','BLOCK',old~blockId,old~generation,source,dest,peer,proof,clock~epochMilliseconds,old~digest) then return .false
  return registry~publishBlock(block)
::method plan
  expose registry gate clock
  use strict arg jobId,jobGeneration,mu,machine,site,requiredBytes,allowSpare=.false,maxProviders=8,maxLocality=100
  numeric digits 20
  if \datatype(requiredBytes,'W') | requiredBytes<1 | \datatype(maxProviders,'W') | maxProviders<1 then raise syntax 88.900 array('invalid capacity request')
  plan=.MemoryFabricCapacityPlan~new(requiredBytes)
  used=.directory~new
  do while plan~totalBytes<requiredBytes & plan~providerCount<maxProviders
    best=.nil; bestCost=999999; bestAvail=0
    do p over registry~providers
      if used[p~providerId]\==.nil then iterate
      if \gate~allowsProvider('JOB',jobId,jobGeneration,p,clock~epochMilliseconds) then iterate
      eligible=p~acceptsGeneralAllocation
      if allowSpare==.true then eligible=eligible | p~eligibleAsSpare
      if \eligible | p~availableBytes<=0 then iterate
      cost=registry~localityCost(mu,machine,site,p)
      if cost>maxLocality then iterate
      if best==.nil | cost<bestCost | (cost=bestCost & p~availableBytes>bestAvail) then do
        best=p; bestCost=cost; bestAvail=p~availableBytes
      end
    end
    if best==.nil then leave
    used[best~providerId]=.true
    plan~addFragment(.MemoryFabricCapacityFragment~new(best,min(bestAvail,requiredBytes-plan~totalBytes),bestCost))
  end
  return plan
/* Exact resource scope for trusted Security Manager surface registration.
 * No public request selects a country, role, scope or provider. */
::method reservationScope
  expose registry gate clock
  use strict arg jobId,jobGeneration,providerId
  return gate~providerScope('JOB',jobId,jobGeneration,registry~provider(providerId),clock~epochMilliseconds)
::method reservationRoleContext
  expose registry gate clock
  use strict arg jobId,generation,providerId,principal,proof
  now=clock~epochMilliseconds
  p=registry~provider(providerId)
  if p==.nil then return .nil
  c=gate~reservationZoneContext(jobId,generation,p,principal,proof,now)
  if c==.nil then return .nil
  local=gate~providerScope('JOB',jobId,generation,p,now,.nil,.true)
  if local==.nil then return .nil
  if local['BOOK']\==c['BOOK'] | local['BOOK_GENERATION']\==c['BOOK_GENERATION'] then return .nil
  if c['BOOK']~generation\==c['BOOK_GENERATION'] then return .nil
  c['PROVIDER_SCOPE']=local['SCOPE']; c['NOW']=now
  return c
::method reservationLeaseUntil
  expose registry gate clock
  use strict arg jobId,jobGeneration,providerId,requestedUntil
  numeric digits 30
  if \datatype(requestedUntil,'W') then return 0
  now=clock~epochMilliseconds
  if requestedUntil<=now then return 0
  c=gate~providerScope('JOB',jobId,jobGeneration,registry~provider(providerId),now,.nil,.true)
  if c==.nil then return 0
  return min(c['UNTIL'],requestedUntil)
::method reserve
  expose registry gate clock
  use strict arg jobId,jobGeneration,providerId,bytes,expectedScope=.nil,expectedBook=.nil,expectedGeneration=.nil
  numeric digits 20
  if \datatype(bytes,'W') | bytes<1 then return .false
  p=registry~provider(providerId)
  if p==.nil then return .false
  if \p~acceptsGeneralAllocation | p~availableBytes<bytes then return .false
  if expectedScope==.nil then do
    if \gate~allowsProvider('JOB',jobId,jobGeneration,p,clock~epochMilliseconds) then return .false
  end
  else do
    c=gate~providerScope('JOB',jobId,jobGeneration,p,clock~epochMilliseconds,.nil,.true)
    if c==.nil then return .false
    if c['SCOPE']\==expectedScope then return .false
    if expectedBook\==.nil then do
      if c['BOOK']\==expectedBook | c['BOOK_GENERATION']\==expectedGeneration | expectedBook~generation\==expectedGeneration then return .false
    end
  end
  return registry~registerProvider(p~withCommitted(p~committedBytes+bytes))
/* Before exposing a local resident window to a job/MI, bind both the
 * workload and resident block policies to the actual provider. The ordinary
 * job lease, memory attachment lease, ACL and page fencing still apply. */
::method allowsLocalAccess
  expose registry gate clock
  use strict arg blockId,generation,jobId,jobGeneration,providerId
  b=registry~resolveBlock(blockId,generation)
  if b==.nil then return .false
  if \b~isA(.MemoryZonedBlockRef) then return .false
  if b~providerId\==providerId then return .false
  p=registry~provider(providerId)
  if p==.nil then return .false
  now=clock~epochMilliseconds
  j=gate~providerScope('JOB',jobId,jobGeneration,p,now,.nil,.true)
  if j==.nil then return .false
  c=gate~providerScope('BLOCK',blockId,generation,p,now,b~digest,.true)
  if c==.nil then return .false
  return j['BOOK']==c['BOOK'] & j['BOOK_GENERATION']==c['BOOK_GENERATION'] & c['BOOK']~generation==c['BOOK_GENERATION']
::method allowsMovement
  expose registry gate clock
  use strict arg operation,blockId,generation,destinationId,peer,proof
  b=registry~resolveBlock(blockId,generation)
  if b==.nil then return .false
  if \b~isA(.MemoryZonedBlockRef) then return .false
  s=registry~provider(b~providerId); d=registry~provider(destinationId)
  return gate~allowsMovement(operation,'BLOCK',blockId,generation,s,d,peer,proof,clock~epochMilliseconds,b~digest)
::requires 'MemoryFabric.cls'
::requires 'MemoryZoneGate.cls'
