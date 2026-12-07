/* Synthetic authority, never installed as a production policy source. */
::class MemoryZoneFixture public
::attribute revoked
::attribute transit
::attribute reverseTransit
::attribute peerZone
::attribute peerGroup
::attribute peerProfile
::attribute providerStale
::attribute revision
::attribute expires
::attribute wrongRoute
::attribute widen
::attribute countrySet
::attribute zoneBook get
::attribute backingOverride
::attribute peerBackingOverride
::attribute omitFootprint
::attribute mutateOnRoute
::attribute expireOnRoute
::attribute extraHop
::attribute jobSourceMissing
::attribute dataDigest
::method init
  expose revoked transit reverseTransit peerZone peerGroup peerProfile providerStale revision expires wrongRoute widen zoneBook countrySet backingOverride peerBackingOverride omitFootprint expireOnRoute mutateOnRoute extraHop dataDigest jobSourceMissing
  revoked=.false; transit='EU'; reverseTransit='EU'; peerZone='UK'; peerGroup='WG1'; peerProfile='SOV1'
  providerStale=.false; revision='r1'; expires=110000; wrongRoute=.false; widen=.false
  countrySet=.StorageZoneCountries~euUk
  backingOverride=""; peerBackingOverride=""; omitFootprint=.false; expireOnRoute=.false; mutateOnRoute=.false; extraHop=""
  jobSourceMissing=.false
  dataDigest='sha256:'||copies('a',64)
  zoneBook=.StorageZoneBook~new
  numeric digits 20
  expiry=.DateTime~new~ticks+3600
  do id over .array~of('EU','P-MU','P5','P7','OTHER','NON-SOV')
    zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:'||id,'DE','fixture',expiry))
  end
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:UK','GB','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:US','US','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:MIXED','GB US','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:REMOTE-UK','GB','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:REMOTE-EU','DE','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('NODE:REMOTE-US','US','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('ROUTE:EU','DE','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('ROUTE:UK','GB','fixture',expiry))
  zoneBook~putEndpoint(.StorageZoneEndpoint~new('ROUTE:US','US','fixture',expiry))
  do ep over zoneBook~allEndpoints
    if ep~endpointId~left(5)\=='NODE:' then iterate
    id=ep~endpointId~substr(6)
    zoneBook~putEndpoint(.StorageZoneEndpoint~new('PROVIDER:'||id,ep~countries,'fixture',expiry))
    zoneBook~putEndpoint(.StorageZoneEndpoint~new('WORKSPACE:'||id,ep~countries,'fixture',expiry))
  end
::method base
  expose expires
  d=.directory~new; d['VERIFIED']=.true; d['FROM']=1; d['UNTIL']=expires
  return d
::method policyFor
  expose revoked revision widen zoneBook countrySet dataDigest
  use strict arg fabric,kind,subject,generation
  if revoked | subject=='missing' then return .nil
  d=self~base
  d['FABRIC']=fabric; d['KIND']=kind; d['SUBJECT']=subject; d['GENERATION']=generation
  d['REVISION']=revision; d['WORKGROUP']='WG1'; d['PROFILE']='SOV1'
  d['DIGEST']=dataDigest
  d['POLICY_EVIDENCE']=revision
  ref=.MemoryZoneDataRef~new(fabric,kind,subject,generation,d['DIGEST'])
  countries=countrySet
  if widen & generation>1 then countries=countries 'US'
  old=zoneBook~recordedPolicy(ref)
  if old==.nil then zoneBook~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,countries,revision))
  else if old~countries\==countries | old~evidenceRef\==revision then zoneBook~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,countries,revision))
  return d
::method providerFor
  expose providerStale backingOverride omitFootprint
  use strict arg id,epoch,generation,boot
  d=self~base
  d['ID']=id; d['EPOCH']=epoch; d['GENERATION']=generation; d['BOOT']=boot
  d['ENDPOINT_ID']='NODE:'||id; d['WORKGROUP']='WG1'; d['PROFILE']='SOV1'
  if id=='OTHER' then d['WORKGROUP']='WG2'
  if id=='NON-SOV' then d['PROFILE']='PUBLIC'
  if providerStale then d['EPOCH']=epoch+1
  backing=id
  if backingOverride\=='' then backing=backingOverride
  if \omitFootprint then d['FOOTPRINT']=.array~of(d['ENDPOINT_ID'],'PROVIDER:'||backing,'WORKSPACE:'||id)
  return d
::method peerFor
  expose peerZone peerGroup peerProfile peerBackingOverride omitFootprint
  use strict arg principal,proof
  if proof==.nil then return .nil
  d=self~base
  d['ID']='REMOTE'; d['EPOCH']=2; d['GENERATION']=3; d['BOOT']='boot-r'
  d['PRINCIPAL']=principal; d['ENDPOINT_ID']='NODE:REMOTE-'||peerZone; d['WORKGROUP']=peerGroup; d['PROFILE']=peerProfile
  backing='REMOTE-'||peerZone
  if peerBackingOverride\=='' then backing=peerBackingOverride
  if \omitFootprint then d['FOOTPRINT']=.array~of(d['ENDPOINT_ID'],'PROVIDER:'||backing,'WORKSPACE:REMOTE-'||peerZone)
  return d
::method routeFor
  expose transit reverseTransit revision wrongRoute expireOnRoute mutateOnRoute zoneBook extraHop jobSourceMissing
  use strict arg operation,p,s,d,peer,proof
  if proof==.nil then return .nil
  r=self~base
  r['FABRIC']=p['FABRIC']; r['KIND']=p['KIND']; r['SUBJECT']=p['SUBJECT']; r['POLICY_GENERATION']=p['GENERATION']
  r['WORKGROUP']=p['WORKGROUP']; r['PROFILE']=p['PROFILE']
  r['OPERATION']=operation; r['PEER']=peer; r['POLICY_REVISION']=revision
  r['SOURCE']=s['ID']; r['SOURCE_EPOCH']=s['EPOCH']; r['SOURCE_GENERATION']=s['GENERATION']; r['SOURCE_BOOT']=s['BOOT']
  r['DESTINATION']=d['ID']; r['DESTINATION_EPOCH']=d['EPOCH']; r['DESTINATION_GENERATION']=d['GENERATION']; r['DESTINATION_BOOT']=d['BOOT']
  r['SOURCE_ENDPOINT']=s['ENDPOINT_ID']; r['DESTINATION_ENDPOINT']=d['ENDPOINT_ID']
  r['DIGEST']=p['DATA_REF']~digest; r['OBJECT_ID']=p['DATA_REF']~objectId
  if operation=='RESERVE' & \jobSourceMissing then do
    r['JOB_SOURCE_ENDPOINT']=d['ENDPOINT_ID']; r['JOB_SOURCE_FOOTPRINT']=d['FOOTPRINT']~copy
  end
  if wrongRoute then r['DESTINATION']='wrong'
  if expireOnRoute then zoneBook~suspend
  if mutateOnRoute then do
    zoneBook~suspend
    zoneBook~resume
  end
  r['FORWARD_ROUTE']=.array~of(s['ENDPOINT_ID'],'ROUTE:'||transit,d['ENDPOINT_ID'])
  r['REVERSE_ROUTE']=.array~of(d['ENDPOINT_ID'],'ROUTE:'||reverseTransit,s['ENDPOINT_ID'])
  if extraHop\=='' then r['FORWARD_ROUTE']=.array~of(s['ENDPOINT_ID'],'ROUTE:'||transit,extraHop,d['ENDPOINT_ID'])
  return r
::class MemoryZoneTestClock public
::attribute now
::method init
  expose now
  now=100000
::method epochMilliseconds
  expose now
  return now
::class MemoryZoneTestRoutes public
::attribute socketAllowed
::method init
  expose socketAllowed
  socketAllowed=.true
::method proofFor
  use strict arg peer,s,d
  return 'fixture-route-proof'

::method proofForSocket
  expose socketAllowed
  use strict arg peer,s,d,service,socket
  if \socketAllowed then return .nil
  return 'fixture-selected-socket-proof'

::requires 'MemoryZoneDataRef.cls'
