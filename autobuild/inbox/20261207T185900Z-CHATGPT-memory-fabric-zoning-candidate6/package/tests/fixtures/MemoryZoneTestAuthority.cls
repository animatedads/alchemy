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
::method init
  expose revoked transit reverseTransit peerZone peerGroup peerProfile providerStale revision expires wrongRoute widen
  revoked=.false; transit='EU'; reverseTransit='EU'; peerZone='UK'; peerGroup='WG1'; peerProfile='SOV1'
  providerStale=.false; revision='r1'; expires=110000; wrongRoute=.false; widen=.false
::method base
  expose expires
  d=.directory~new; d['VERIFIED']=.true; d['FROM']=1; d['UNTIL']=expires
  return d
::method policyFor
  expose revoked revision widen
  use strict arg fabric,kind,subject,generation
  if revoked | subject=='missing' then return .nil
  d=self~base
  d['FABRIC']=fabric; d['KIND']=kind; d['SUBJECT']=subject; d['GENERATION']=generation
  d['REVISION']=revision; d['WORKGROUP']='WG1'; d['PROFILE']='SOV1'
  d['ZONES']=.array~of('EU','UK')
  if widen & generation>1 then d['ZONES']=.array~of('EU','UK','US')
  return d
::method providerFor
  expose providerStale
  use strict arg id,epoch,generation,boot
  d=self~base
  d['ID']=id; d['EPOCH']=epoch; d['GENERATION']=generation; d['BOOT']=boot
  d['ZONE']='EU'; d['WORKGROUP']='WG1'; d['PROFILE']='SOV1'
  if id=='UK' then d['ZONE']='UK'
  if id=='US' then d['ZONE']='US'
  if id=='UNKNOWN' then d['ZONE']='UNKNOWN'
  if id=='OTHER' then d['WORKGROUP']='WG2'
  if id=='NON-SOV' then d['PROFILE']='PUBLIC'
  if providerStale then d['EPOCH']=epoch+1
  return d
::method peerFor
  expose peerZone peerGroup peerProfile
  use strict arg principal,proof
  if proof==.nil then return .nil
  d=self~base
  d['ID']='REMOTE'; d['EPOCH']=2; d['GENERATION']=3; d['BOOT']='boot-r'
  d['PRINCIPAL']=principal; d['ZONE']=peerZone; d['WORKGROUP']=peerGroup; d['PROFILE']=peerProfile
  return d
::method routeFor
  expose transit reverseTransit revision wrongRoute
  use strict arg operation,p,s,d,peer,proof
  if proof==.nil then return .nil
  r=self~base
  r['FABRIC']=p['FABRIC']; r['KIND']=p['KIND']; r['SUBJECT']=p['SUBJECT']; r['POLICY_GENERATION']=p['GENERATION']
  r['WORKGROUP']=p['WORKGROUP']; r['PROFILE']=p['PROFILE']
  r['OPERATION']=operation; r['PEER']=peer; r['POLICY_REVISION']=revision
  r['SOURCE']=s['ID']; r['SOURCE_EPOCH']=s['EPOCH']; r['SOURCE_GENERATION']=s['GENERATION']; r['SOURCE_BOOT']=s['BOOT']
  r['DESTINATION']=d['ID']; r['DESTINATION_EPOCH']=d['EPOCH']; r['DESTINATION_GENERATION']=d['GENERATION']; r['DESTINATION_BOOT']=d['BOOT']
  r['SOURCE_ZONE']=s['ZONE']; r['DESTINATION_ZONE']=d['ZONE']
  if wrongRoute then r['DESTINATION']='wrong'
  r['TRANSIT_ZONES']=.array~of(s['ZONE'],transit,d['ZONE'])
  r['REVERSE_TRANSIT_ZONES']=.array~of(d['ZONE'],reverseTransit,s['ZONE'])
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
