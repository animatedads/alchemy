/* memory.fabric.zoning/0.2: fail closed, authority-injected zoning.
 * The authority is a trusted local Storage/Grid policy adapter, never a
 * request-supplied directory, IP address, XTP key or locality observation.
 * Shared StorageZoneBook owns country policy; no inference from IP or locality.
 */
::class MemoryZoneGate public
::constant API 'memory.fabric.zoning/0.2'
::method init
  expose authority fabricId
  use strict arg authority,fabricId
  if authority==.nil | fabricId=='' then raise syntax 88.900 array('zone authority and fabric required')
::method policy private
  expose authority fabricId
  use strict arg kind,subject,generation,now,expectedDigest=.nil
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if kind\=='JOB' & kind\=='BLOCK' then return .nil
  if subject=='' | \datatype(generation,'W') | generation<1 then return .nil
  p=authority~policyFor(fabricId,kind,subject,generation)
  if \self~fresh(p,now) then return .nil
  if p['FABRIC']\==fabricId | p['KIND']\==kind | p['SUBJECT']\==subject | p['GENERATION']\==generation then return .nil
  if p['REVISION']==.nil | p['REVISION']=='' | p['WORKGROUP']==.nil | p['WORKGROUP']=='' | p['PROFILE']==.nil | p['PROFILE']=='' then return .nil
  if kind=='BLOCK' & expectedDigest==.nil then return .nil
  digest=.MemoryZoneDataRef~canonicalDigest(p['DIGEST'])
  if expectedDigest\==.nil then do
    if digest\==.MemoryZoneDataRef~canonicalDigest(expectedDigest) then return .nil
  end
  ref=.MemoryZoneDataRef~new(fabricId,kind,subject,generation,digest)
  book=authority~zoneBook
  if \book~isA(.StorageZoneBook) then return .nil
  policy=book~policy(ref)
  if policy==.nil then return .nil
  if policy~evidenceRef\==p['POLICY_EVIDENCE'] then return .nil
  /* The authority-authenticated metadata is additional, not a substitute
   * for the shared digest-bound country policy and endpoint book. */
  out=p~copy
  out['DATA_REF']=ref
  out['BOOK']=book
  out['STORAGE_POLICY']=policy
  return out
  denied: return .nil
::method allowsCarryForward
  use strict arg kind,subject,oldGeneration,newGeneration,now,oldDigest,newDigest
  signal on syntax name denied
  old=self~policy(kind,subject,oldGeneration,now,oldDigest)
  next=self~policy(kind,subject,newGeneration,now,newDigest)
  if old==.nil | next==.nil then return .false
  if old['WORKGROUP']\==next['WORKGROUP'] | old['PROFILE']\==next['PROFILE'] then return .false
  if next['STORAGE_POLICY']~global then return old['STORAGE_POLICY']~global
  if old['STORAGE_POLICY']~global then return .true
  return old['STORAGE_POLICY']~permits(next['STORAGE_POLICY']~countries)
  denied: return .false
::method fresh private
  use strict arg e,now
  if e==.nil then return .false
  if \e~isA(.Directory) then return .false
  if e['VERIFIED']\==.true then return .false
  if \datatype(now,'W') | \datatype(e['FROM'],'W') | \datatype(e['UNTIL'],'W') then return .false
  return now>=0 & e['FROM']<=now & now<e['UNTIL']
::method member private
  use strict arg p,e,now
  if \self~fresh(e,now) then return .false
  if e['ID']==.nil | e['ID']=='' | e['BOOT']==.nil | e['BOOT']=='' then return .false
  if \datatype(e['EPOCH'],'W') | \datatype(e['GENERATION'],'W') then return .false
  if e['EPOCH']<1 | e['GENERATION']<1 then return .false
  if e['WORKGROUP']\==p['WORKGROUP'] | e['PROFILE']\==p['PROFILE'] then return .false
  endpoint=e['ENDPOINT_ID']
  if \endpoint~isA(.String) then return .false
  if endpoint~left(5)\=='NODE:' then return .false
  return self~bookAllows(p,.array~of(endpoint))
::method providerLocation private
  expose authority
  use strict arg provider,p,now
  if provider==.nil then return .nil
  e=authority~providerFor(provider~providerId,provider~membershipEpoch,provider~providerGeneration,provider~bootId)
  if \self~member(p,e,now) then return .nil
  if e['ID']\==provider~providerId | e['EPOCH']\==provider~membershipEpoch | e['GENERATION']\==provider~providerGeneration | e['BOOT']\==provider~bootId then return .nil
  return e
::method allowsProvider
  use strict arg kind,subject,generation,provider,now,expectedDigest=.nil
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  p=self~policy(kind,subject,generation,now,expectedDigest)
  if p==.nil then return .false
  return self~providerLocation(provider,p,now)\==.nil
  denied: return .false
::method allowsRead
  expose authority
  use strict arg block,source,principal,proof,now
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if proof==.nil | principal=='' | principal==.nil then return .false
  p=self~policy('BLOCK',block~blockId,block~generation,now,block~digest)
  if p==.nil then return .false
  s=self~providerLocation(source,p,now)
  if s==.nil then return .false
  if block~providerId\==source~providerId | block~ownerEpoch\==source~membershipEpoch then return .false
  d=authority~peerFor(principal,proof)
  if \self~member(p,d,now) then return .false
  if d['PRINCIPAL']\==principal then return .false
  return self~route('READ',p,s,d,principal,proof,now)
  denied: return .false
::method allowsMovement
  use strict arg operation,kind,subject,generation,source,destination,peer,proof,now,expectedDigest=.nil
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if proof==.nil | peer==.nil | peer=='' then return .false
  if words(operation)<>1 then return .false
  if wordpos(operation,'READ_PULL REPLICA MOVE CHECKPOINT RESTORE MIGRATE SPILL WRITE ATTACH')=0 then return .false
  p=self~policy(kind,subject,generation,now,expectedDigest)
  if p==.nil then return .false
  s=self~providerLocation(source,p,now); d=self~providerLocation(destination,p,now)
  if s==.nil | d==.nil then return .false
  return self~route(operation,p,s,d,peer,proof,now)
  denied: return .false
::method route private
  expose authority
  use strict arg operation,p,s,d,peer,proof,now
  r=authority~routeFor(operation,p,s,d,peer,proof)
  if \self~fresh(r,now) then return .false
  if r['FABRIC']\==p['FABRIC'] | r['KIND']\==p['KIND'] | r['SUBJECT']\==p['SUBJECT'] | r['POLICY_GENERATION']\==p['GENERATION'] then return .false
  if r['DIGEST']\==p['DATA_REF']~digest | r['OBJECT_ID']\==p['DATA_REF']~objectId then return .false
  if r['WORKGROUP']\==p['WORKGROUP'] | r['PROFILE']\==p['PROFILE'] then return .false
  if r['OPERATION']\==operation | r['PEER']\==peer | r['POLICY_REVISION']\==p['REVISION'] then return .false
  if r['SOURCE']\==s['ID'] | r['SOURCE_EPOCH']\==s['EPOCH'] | r['SOURCE_GENERATION']\==s['GENERATION'] | r['SOURCE_BOOT']\==s['BOOT'] then return .false
  if r['DESTINATION']\==d['ID'] | r['DESTINATION_EPOCH']\==d['EPOCH'] | r['DESTINATION_GENERATION']\==d['GENERATION'] | r['DESTINATION_BOOT']\==d['BOOT'] then return .false
  if r['SOURCE_ENDPOINT']\==s['ENDPOINT_ID'] | r['DESTINATION_ENDPOINT']\==d['ENDPOINT_ID'] then return .false
  path=r['FORWARD_ROUTE']; reverse=r['REVERSE_ROUTE']
  if \path~isA(.Array) | \reverse~isA(.Array) then return .false
  if path~items<3 | reverse~items<3 then return .false
  if path[1]\==s['ENDPOINT_ID'] | path[path~items]\==d['ENDPOINT_ID'] then return .false
  if reverse[1]\==d['ENDPOINT_ID'] | reverse[reverse~items]\==s['ENDPOINT_ID'] then return .false
  /* The full typed endpoint/route footprint, not a region label or chosen
   * country, is subject to the same StorageZoneBook semantics. */
  if \self~hasRoute(path) | \self~hasRoute(reverse) then return .false
  if \self~bookAllows(p,path) then return .false
  return self~bookAllows(p,reverse)
::method hasRoute private
  use strict arg path
  do item over path
    if item~isA(.String) then
      if item~left(6)=='ROUTE:' & item~length>6 then return .true
  end
  return .false
::method bookAllows private
  expose authority
  use strict arg p,path
  book=p['BOOK']; ref=p['DATA_REF']; prior=p['STORAGE_POLICY']
  if authority~zoneBook\==book then return .false
  current=book~policy(ref)
  if current==.nil then return .false
  if current~evidenceRef\==prior~evidenceRef | current~countries\==prior~countries then return .false
  if book~check(ref,path)~allowed\==.true then return .false
  /* Detect authority/evidence replacement around the country check. Live
   * multi-process transactional policy fencing is a deployment gate. */
  if authority~zoneBook\==book then return .false
  current=book~policy(ref)
  if current==.nil then return .false
  return current~evidenceRef==prior~evidenceRef & current~countries==prior~countries

/* Trusted local pull context. Route proof resolved afresh for each offer and
 * before every send; no caller-supplied country/endpoint label is accepted. */
::class MemoryZonePullContext public
::method init
  expose gate registry receiverId routes clock
  use strict arg gate,registry,receiverId,routes,clock
::method allows
  expose gate registry receiverId routes clock
  use strict arg request,offer
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if registry~fabricId\==request~fabricId then return .false
  b=registry~resolveBlock(request~blockId,request~blockGeneration)
  if b==.nil then return .false
  s=registry~provider(offer~providerId); d=registry~provider(receiverId)
  if s==.nil | d==.nil then return .false
  proof=routes~proofFor(offer~peerId,s,d)
  return gate~allowsMovement('READ_PULL','BLOCK',request~blockId,request~blockGeneration,s,d,offer~peerId,proof,clock~epochMilliseconds,b~digest)
  denied: return .false

::method allowsSocket
  expose gate registry receiverId routes clock
  use strict arg request,offer,service,socket
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if registry~fabricId\==request~fabricId then return .false
  b=registry~resolveBlock(request~blockId,request~blockGeneration)
  if b==.nil then return .false
  s=registry~provider(offer~providerId); d=registry~provider(receiverId)
  if s==.nil | d==.nil then return .false
  /* Provider must attest the ACTUAL socket's fenced route including every
   * permitted failover transport; pre-open route selection is insufficient. */
  proof=routes~proofForSocket(offer~peerId,s,d,service,socket)
  return gate~allowsMovement('READ_PULL','BLOCK',request~blockId,request~blockGeneration,s,d,offer~peerId,proof,clock~epochMilliseconds,b~digest)
  denied: return .false

::requires 'MemoryZoneDataRef.cls'
