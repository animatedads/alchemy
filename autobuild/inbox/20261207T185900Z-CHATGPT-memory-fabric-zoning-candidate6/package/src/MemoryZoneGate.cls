/* memory.fabric.zoning/0.1: fail closed, authority-injected zoning.
 * The authority is a trusted local Storage/Grid policy adapter, never a
 * request-supplied directory, IP address, XTP key or locality observation.
 * No network calls, wildcard expansion, implicit worldwide or zone guessing.
 */
::class MemoryZoneGate public
::constant API 'memory.fabric.zoning/0.1'
::method init
  expose authority fabricId
  use strict arg authority,fabricId
  if authority==.nil | fabricId=='' then raise syntax 88.900 array('zone authority and fabric required')
::method policy
  expose authority fabricId
  use strict arg kind,subject,generation,now
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if kind\=='JOB' & kind\=='BLOCK' then return .nil
  if subject=='' | \datatype(generation,'W') | generation<1 then return .nil
  p=authority~policyFor(fabricId,kind,subject,generation)
  if \self~fresh(p,now) then return .nil
  if p['FABRIC']\==fabricId | p['KIND']\==kind | p['SUBJECT']\==subject | p['GENERATION']\==generation then return .nil
  if p['REVISION']==.nil | p['REVISION']=='' | p['WORKGROUP']==.nil | p['WORKGROUP']=='' | p['PROFILE']==.nil | p['PROFILE']=='' then return .nil
  zones=p['ZONES']
  if \zones~isA(.Array) then return .nil
  if zones~items<1 then return .nil
  do z over zones
    if \self~zoneName(z) then return .nil
  end
  return p
  denied: return .nil
::method allowsCarryForward
  use strict arg kind,subject,oldGeneration,newGeneration,now
  old=self~policy(kind,subject,oldGeneration,now)
  next=self~policy(kind,subject,newGeneration,now)
  if old==.nil | next==.nil then return .false
  if old['WORKGROUP']\==next['WORKGROUP'] | old['PROFILE']\==next['PROFILE'] then return .false
  do z over next['ZONES']
    if \self~includes(old,z) then return .false
  end
  return .true
::method zoneName private
  use strict arg z
  if \z~isA(.String) then return .false
  if z=='' | z~length>64 | z~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-')<>0 then return .false
  return z\=='UNKNOWN' & z\=='GLOBAL' & z\=='ANY' & z\=='WORLD'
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
  return self~includes(p,e['ZONE'])
::method includes private
  use strict arg p,z
  if \self~zoneName(z) then return .false
  do allowed over p['ZONES']
    if z==allowed then return .true
  end
  return .false
::method providerLocation private
  expose authority
  use strict arg provider,p,now
  if provider==.nil then return .nil
  e=authority~providerFor(provider~providerId,provider~membershipEpoch,provider~providerGeneration,provider~bootId)
  if \self~member(p,e,now) then return .nil
  if e['ID']\==provider~providerId | e['EPOCH']\==provider~membershipEpoch | e['GENERATION']\==provider~providerGeneration | e['BOOT']\==provider~bootId then return .nil
  return e
::method allowsProvider
  use strict arg kind,subject,generation,provider,now
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  p=self~policy(kind,subject,generation,now)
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
  p=self~policy('BLOCK',block~blockId,block~generation,now)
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
  use strict arg operation,kind,subject,generation,source,destination,peer,proof,now
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if proof==.nil | peer==.nil | peer=='' then return .false
  if words(operation)<>1 then return .false
  if wordpos(operation,'READ_PULL REPLICA MOVE CHECKPOINT RESTORE MIGRATE')=0 then return .false
  p=self~policy(kind,subject,generation,now)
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
  if r['WORKGROUP']\==p['WORKGROUP'] | r['PROFILE']\==p['PROFILE'] then return .false
  if r['OPERATION']\==operation | r['PEER']\==peer | r['POLICY_REVISION']\==p['REVISION'] then return .false
  if r['SOURCE']\==s['ID'] | r['SOURCE_EPOCH']\==s['EPOCH'] | r['SOURCE_GENERATION']\==s['GENERATION'] | r['SOURCE_BOOT']\==s['BOOT'] then return .false
  if r['DESTINATION']\==d['ID'] | r['DESTINATION_EPOCH']\==d['EPOCH'] | r['DESTINATION_GENERATION']\==d['GENERATION'] | r['DESTINATION_BOOT']\==d['BOOT'] then return .false
  if r['SOURCE_ZONE']\==s['ZONE'] | r['DESTINATION_ZONE']\==d['ZONE'] then return .false
  path=r['TRANSIT_ZONES']
  if \path~isA(.Array) then return .false
  if path~items<2 then return .false
  if path[1]\==s['ZONE'] | path[path~items]\==d['ZONE'] then return .false
  do z over path
    if \self~includes(p,z) then return .false
  end
  /* Control and acknowledgements can disclose restricted metadata too.
   * Reverse route must be independently covered, not assumed symmetric. */
  reverse=r['REVERSE_TRANSIT_ZONES']
  if \reverse~isA(.Array) then return .false
  if reverse~items<2 then return .false
  if reverse[1]\==d['ZONE'] | reverse[reverse~items]\==s['ZONE'] then return .false
  do z over reverse
    if \self~includes(p,z) then return .false
  end
  return .true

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
  s=registry~provider(offer~providerId); d=registry~provider(receiverId)
  if s==.nil | d==.nil then return .false
  proof=routes~proofFor(offer~peerId,s,d)
  return gate~allowsMovement('READ_PULL','BLOCK',request~blockId,request~blockGeneration,s,d,offer~peerId,proof,clock~epochMilliseconds)
  denied: return .false

::method allowsSocket
  expose gate registry receiverId routes clock
  use strict arg request,offer,service,socket
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if registry~fabricId\==request~fabricId then return .false
  s=registry~provider(offer~providerId); d=registry~provider(receiverId)
  if s==.nil | d==.nil then return .false
  /* Provider must attest the ACTUAL socket's fenced route including every
   * permitted failover transport; pre-open route selection is insufficient. */
  proof=routes~proofForSocket(offer~peerId,s,d,service,socket)
  return gate~allowsMovement('READ_PULL','BLOCK',request~blockId,request~blockGeneration,s,d,offer~peerId,proof,clock~epochMilliseconds)
  denied: return .false
