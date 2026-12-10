/* Shared scenario for both real process carriers. */
::routine witnessRun public
  use strict arg root,digest,size,mode,transport
ref=witnessRef(digest); book=witnessBook(ref)
obj=.StorageObject~new(ref,'synthetic',size); paths=.table~new
do node over .array~of('ED209M','STOCKHOLM','ED209F','ED209A')
  obj~addLocation(.StorageLocation~new(node,'logical:'||node,'','AVAILABLE','',.true,ref~digest,'SAFE','STABLE',node,node,node,node))
  paths[node]=.array~of('ROUTE:'||node)
end
if .StorageReplicaPolicy~new(book)~durableReplicaCount(obj)<>2 then exit 13
say 'PASS only two GB replicas count'
if book~check(ref,.array~of('ROUTE:MIXED'))~allowed then exit 14
if book~check(ref,.array~of('NODE:STOCKHOLM'))~allowed then exit 14
say 'PASS mixed US transit and Sweden denied'
client=.StoragePeerClient~new('MIJOB',transport)
obs=.WitnessObserver~new(root,mode)
reader=.SovereignReplicaReader~new(book,obj,client,'MIJOB',paths,obs)
jobResult=.SovereignReadJob~new~run(ref,reader,size)
if mode=='loss' then do
  if jobResult\==.nil then exit 21
  say 'PASS all GB storage unavailable: no output released'
end
else do
  if jobResult==.nil then exit 22
  if jobResult[1]<>size | jobResult[3]\==digest then exit 23
  derived=.StorageZonePolicy~derive('fixture:derived','sha256:'||jobResult[3],.array~of(book~policy(ref)),'fixture-lineage')
  book~putPolicy(derived); derivedRef=.StorageRef~new(derived~objectId,derived~digest)
  if derived~countries\=='GB' | book~check(derivedRef,.array~of('NODE:ED209M'))~allowed | book~check(derivedRef,.array~of('NODE:STOCKHOLM'))~allowed then exit 24
  say 'PASS verified full object bytes='jobResult[1] 'blocks='jobResult[2] 'derived=GB; no export'
end
if obs~fromPrimary<>8192 then exit 25
if obs~fromBackup<1 then exit 26
say 'PASS primary bytes='obs~fromPrimary 'backup bytes='obs~fromBackup
return 0
::class WitnessObserver public
::attribute fromPrimary get
::attribute fromBackup get
::method init
  expose root mode fromPrimary fromBackup
  use strict arg root,mode
  fromPrimary=0; fromBackup=0
::method denied
  use strict arg node
  say 'DENIED before transport' node
::method unavailable
  use strict arg node,offset
  say 'UNAVAILABLE' node 'same offset='offset
::method refused
  use strict arg node,code
  say 'REFUSED' node code
::method accepted
  expose root mode fromPrimary fromBackup
  use strict arg node,offset,bytes
  if node=='ED209F' then fromPrimary+=bytes
  else if node=='ED209A' then fromBackup+=bytes
  else raise syntax 88.900 array('UNLAWFUL_DELIVERY')
  say 'ACCEPTED' node offset bytes
  if offset==4096 | (mode=='loss' & offset==8192) then do
    flag=root'/barrier.'offset
    call lineout flag,node; call lineout flag
    do 400 while \SysFileExists(flag'.release'); call SysSleep 0.05; end
    if \SysFileExists(flag'.release') then raise syntax 88.900 array('FAULT_BARRIER_TIMEOUT')
  end
::requires 'WitnessFixture.cls'
::requires 'SovereignReplicaReader.cls'
::requires 'SovereignReadJob.cls'
