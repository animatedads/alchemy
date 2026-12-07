/* memory.fabric.zoning/0.6: fail closed, authority-injected zoning.
 * The authority is a trusted local Storage/Grid policy adapter, never a
 * request-supplied directory, IP address, XTP key or locality observation.
 * Shared StorageZoneBook owns country policy; no inference from IP or locality.
 */
::options digits 30
::class MemoryZoneGate public
::constant API 'memory.fabric.zoning/0.6'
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
  bookGeneration=book~generation
  policy=book~policy(ref)
  if policy==.nil then return .nil
  if policy~evidenceRef\==p['POLICY_EVIDENCE'] then return .nil
  /* The authority-authenticated metadata is additional, not a substitute
   * for the shared digest-bound country policy and endpoint book. */
  out=p~copy
  out['DATA_REF']=ref
  if book~generation\==bookGeneration | authority~zoneBook\==book then return .nil
  out['BOOK']=book
  out['BOOK_GENERATION']=bookGeneration
  out['STORAGE_POLICY']=policy
  return out
  denied: return .nil
::method allowsCarryForward
  use strict arg kind,subject,oldGeneration,newGeneration,now,oldDigest,newDigest
  signal on syntax name denied
  old=self~policy(kind,subject,oldGeneration,now,oldDigest)
  next=self~policy(kind,subject,newGeneration,now,newDigest)
  if old==.nil | next==.nil then return .false
  if old['BOOK']\==next['BOOK'] | old['BOOK_GENERATION']\==next['BOOK_GENERATION'] then return .false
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
  /* Host attestation must also name the actual backing MI/MU provider
   * and workspace, not merely the compliant node where the request arrived.
   * All exposures (cache, spill, backing, staging) belong in FOOTPRINT. */
  footprint=e['FOOTPRINT']
  if \self~typedPath(footprint) then return .false
  if footprint~items<3 then return .false
  if footprint~firstItem\==endpoint then return .false
  hasProvider=.false; hasWorkspace=.false
  do item over footprint
    if \item~isA(.String) then return .false
    parse var item kind ':' id
    if id=='' | wordpos(kind,'NODE PROVIDER WORKSPACE STAGE ROUTE')=0 then return .false
    if kind=='PROVIDER' then hasProvider=.true
    if kind=='WORKSPACE' then hasWorkspace=.true
  end
  if \hasProvider | \hasWorkspace then return .false
  return self~bookAllows(p,footprint)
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
/* Host-only exact scope for estate Access Roles. This describes one
 * resource, incarnation, workgroup, profile, classification and physical
 * footprint; it is NOT a grant or a client-supplied geography. A change in
 * scope invalidates a previously admitted surface. */
::method providerScope
  expose authority
  use strict arg kind,subject,generation,provider,now,expectedDigest=.nil,wantContext=.false
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  p=self~policy(kind,subject,generation,now,expectedDigest)
  if p==.nil then return .nil
  e=self~providerLocation(provider,p,now)
  if e==.nil then return .nil
  book=p['BOOK']
  scope='MEMORY:'||p['WORKGROUP']~c2x||':'||p['PROFILE']~c2x||':'||p['STORAGE_POLICY']~countries~c2x
  scope=scope||':'||p['DATA_REF']~objectId~c2x||':'||p['DATA_REF']~digest~c2x
  scope=scope||':'||e['ID']~c2x||':'||e['EPOCH']||':'||e['GENERATION']||':'||e['BOOT']~c2x
  records=.table~new
  do item over e['FOOTPRINT']
    ep=book~endpoint(item)
    if ep==.nil then return .nil
    records[item]=ep
    scope=scope||':'||item~c2x||':'||ep~countries~c2x
  end
  if \self~bookAllows(p,e['FOOTPRINT']) then return .nil
  do item over e['FOOTPRINT']
    if book~endpoint(item)\==records[item] then return .nil
  end
  until=min(p['UNTIL'],e['UNTIL'],book~routeExpiryMillis(e['FOOTPRINT']))
  if until<=now | book~generation\==p['BOOK_GENERATION'] | authority~zoneBook\==book then return .nil
  if \wantContext then return scope
  return self~context(p,scope,until)
  denied: return .nil
::method allowsRead
  use strict arg block,source,principal,proof,now
  return self~readAdmission(block,source,principal,proof,now,.false)==.true
::method readScope
  use strict arg block,source,principal,proof,now
  return self~readAdmission(block,source,principal,proof,now,.true)
::method readZoneContext
  use strict arg block,source,principal,proof,now
  return self~readAdmission(block,source,principal,proof,now,'CONTEXT')
::method readAdmission private
  expose authority
  use strict arg block,source,principal,proof,now,wantScope
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if proof==.nil | principal=='' | principal==.nil then return .nil
  p=self~policy('BLOCK',block~blockId,block~generation,now,block~digest)
  if p==.nil then return .nil
  s=self~providerLocation(source,p,now)
  if s==.nil then return .nil
  if block~providerId\==source~providerId | block~ownerEpoch\==source~membershipEpoch then return .nil
  d=authority~peerFor(principal,proof)
  if \self~member(p,d,now) then return .nil
  if d['PRINCIPAL']\==principal then return .nil
  result=self~route('READ',p,s,d,principal,proof,now,wantScope)
  if result==.false then return .nil
  return result
  denied: return .nil
/* The trusted job-manifest authority must attest its actual source at
 * the requesting peer. A reservation is still a data-classified operation. */
::method reservationZoneContext
  expose authority
  use strict arg job,generation,provider,principal,proof,now
  signal on any name rejected
  if principal==.nil | principal=='' | proof==.nil then return .nil
  p=self~policy('JOB',job,generation,now)
  if p==.nil then return .nil
  s=self~providerLocation(provider,p,now)
  if s==.nil then return .nil
  d=authority~peerFor(principal,proof)
  if \self~member(p,d,now) then return .nil
  if d['PRINCIPAL']\==principal then return .nil
  c=self~route('RESERVE',p,s,d,principal,proof,now,'CONTEXT')
  if c==.false then return .nil
  return c
  rejected: return .nil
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
  use strict arg operation,p,s,d,peer,proof,now,wantScope=.false
  r=authority~routeFor(operation,p,s,d,peer,proof)
  if \self~fresh(r,now) then return .false
  if r['FABRIC']\==p['FABRIC'] | r['KIND']\==p['KIND'] | r['SUBJECT']\==p['SUBJECT'] | r['POLICY_GENERATION']\==p['GENERATION'] then return .false
  if r['DIGEST']\==p['DATA_REF']~digest | r['OBJECT_ID']\==p['DATA_REF']~objectId then return .false
  if r['WORKGROUP']\==p['WORKGROUP'] | r['PROFILE']\==p['PROFILE'] then return .false
  if r['OPERATION']\==operation | r['PEER']\==peer | r['POLICY_REVISION']\==p['REVISION'] then return .false
  if r['SOURCE']\==s['ID'] | r['SOURCE_EPOCH']\==s['EPOCH'] | r['SOURCE_GENERATION']\==s['GENERATION'] | r['SOURCE_BOOT']\==s['BOOT'] then return .false
  if r['DESTINATION']\==d['ID'] | r['DESTINATION_EPOCH']\==d['EPOCH'] | r['DESTINATION_GENERATION']\==d['GENERATION'] | r['DESTINATION_BOOT']\==d['BOOT'] then return .false
  if r['SOURCE_ENDPOINT']\==s['ENDPOINT_ID'] | r['DESTINATION_ENDPOINT']\==d['ENDPOINT_ID'] then return .false
  if operation=='RESERVE' then do
    if r['JOB_SOURCE_ENDPOINT']\==d['ENDPOINT_ID'] then return .false
    if \self~samePath(r['JOB_SOURCE_FOOTPRINT'],d['FOOTPRINT']) then return .false
  end
  path=r['FORWARD_ROUTE']; reverse=r['REVERSE_ROUTE']
  if \self~typedPath(path) | \self~typedPath(reverse) then return .false
  if path~items<3 | reverse~items<3 then return .false
  if path[1]\==s['ENDPOINT_ID'] | path[path~items]\==d['ENDPOINT_ID'] then return .false
  if reverse[1]\==d['ENDPOINT_ID'] | reverse[reverse~items]\==s['ENDPOINT_ID'] then return .false
  /* The full typed endpoint/route footprint, not a region label or chosen
   * country, is subject to the same StorageZoneBook semantics. */
  if \self~hasRoute(path) | \self~hasRoute(reverse) then return .false
  /* Check the actual physical footprint again AFTER route resolution:
   * a matching node alone cannot stand in for its backing provider. */
  if \self~bookAllows(p,s['FOOTPRINT']) | \self~bookAllows(p,d['FOOTPRINT']) then return .false
  if \self~bookAllows(p,path) | \self~bookAllows(p,reverse) then return .false
  /* A single final combined check observes pending suspension and expiry
   * across all involved endpoints, not just the last reverse hop. */
  allPaths=.array~new
  do segment over .array~of(s['FOOTPRINT'],d['FOOTPRINT'],path,reverse)
    do item over segment
      allPaths~append(item)
    end
  end
  if \self~bookAllows(p,allPaths) then return .false
  book=p['BOOK']
  until=min(p['UNTIL'],s['UNTIL'],d['UNTIL'],r['UNTIL'],book~routeExpiryMillis(allPaths))
  if until<=now | book~generation\==p['BOOK_GENERATION'] | authority~zoneBook\==book then return .false
  if wantScope==.false then return .true
  /* Exact role scope binds both incarnations, principal, country policy,
   * and every typed physical exposure in both directions. No request label. */
  scope='MEMORY'||operation||':'||p['WORKGROUP']~c2x||':'||p['PROFILE']~c2x||':'||p['STORAGE_POLICY']~countries~c2x
  scope=scope||':'||p['DATA_REF']~objectId~c2x||':'||p['DATA_REF']~digest~c2x||':'||peer~c2x
  do e over .array~of(s,d)
    scope=scope||':'||e['ID']~c2x||':'||e['EPOCH']||':'||e['GENERATION']||':'||e['BOOT']~c2x
  end
  book=p['BOOK']; records=.table~new
  do segment over .array~of(s['FOOTPRINT'],d['FOOTPRINT'],path,reverse)
    scope=scope||':'||segment~items
    do item over segment
      ep=book~endpoint(item)
      if ep==.nil then return .false
      records[item]=ep
      scope=scope||':'||item~c2x||':'||ep~countries~c2x
    end
  end
  if \self~bookAllows(p,allPaths) then return .false
  do item over records~allIndexes
    if book~endpoint(item)\==records[item] then return .false
  end
  if book~generation\==p['BOOK_GENERATION'] | authority~zoneBook\==book then return .false
  if wantScope=='CONTEXT' then do
    c=self~context(p,scope,until)
    c['FROM']=max(p['FROM'],s['FROM'],d['FROM'],r['FROM'])
    c['WORKGROUP']=p['WORKGROUP']; c['PROFILE']=p['PROFILE']
    c['REVISION']=p['REVISION']
    c['REF']=p['DATA_REF']
    c['INGRESS_ENDPOINT']=d['ENDPOINT_ID']; c['INGRESS_FOOTPRINT']=d['FOOTPRINT']~copy
    c['EXECUTION_ENDPOINT']=s['ENDPOINT_ID']; c['EXECUTION_FOOTPRINT']=s['FOOTPRINT']~copy
    c['FORWARD_ROUTE']=reverse~copy; c['REVERSE_ROUTE']=path~copy
    data=.directory~new
    data['REF']=p['DATA_REF']
    if operation=='RESERVE' then do
      data['SOURCE_ENDPOINT']=d['ENDPOINT_ID']; data['SOURCE_FOOTPRINT']=d['FOOTPRINT']~copy
      data['FORWARD_ROUTE']=reverse~copy; data['REVERSE_ROUTE']=path~copy
    end
    else do
      data['SOURCE_ENDPOINT']=s['ENDPOINT_ID']; data['SOURCE_FOOTPRINT']=s['FOOTPRINT']~copy
      data['FORWARD_ROUTE']=.array~of(s['ENDPOINT_ID']); data['REVERSE_ROUTE']=.array~of(s['ENDPOINT_ID'])
    end
    c['DATA']=.array~of(data)
    return c
  end
  return scope
::method context private
  use strict arg p,scope,until
  d=.directory~new
  d['SCOPE']=scope; d['BOOK']=p['BOOK']; d['BOOK_GENERATION']=p['BOOK_GENERATION']; d['UNTIL']=until
  return d
::method samePath private
  use strict arg a,b
  if \self~typedPath(a) | \self~typedPath(b) then return .false
  if a~items\==b~items then return .false
  do i=1 to a~items
    if a[i]\==b[i] then return .false
  end
  return .true
::method typedPath private
  use strict arg path
  if \path~isA(.Array) then return .false
  if path~items\==path~size | path~items>128 then return .false
  do item over path
    if \item~isA(.String) then return .false
    parse var item kind ':' id
    if id=='' | wordpos(kind,'NODE PROVIDER WORKSPACE STAGE ROUTE')=0 then return .false
  end
  return .true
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
  if authority~zoneBook\==book | book~generation\==p['BOOK_GENERATION'] then return .false
  current=book~policy(ref)
  if current==.nil then return .false
  if current~evidenceRef\==prior~evidenceRef | current~countries\==prior~countries then return .false
  if book~check(ref,path)~allowed\==.true then return .false
  /* Detect authority/evidence replacement around the country check. Live
   * multi-process transactional policy fencing is a deployment gate. */
  if authority~zoneBook\==book | book~generation\==p['BOOK_GENERATION'] then return .false
  current=book~policy(ref)
  if current==.nil then return .false
  if current~evidenceRef\==prior~evidenceRef | current~countries\==prior~countries then return .false
  if book~check(ref,path)~allowed\==.true then return .false
  return authority~zoneBook==book & book~generation==p['BOOK_GENERATION']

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
