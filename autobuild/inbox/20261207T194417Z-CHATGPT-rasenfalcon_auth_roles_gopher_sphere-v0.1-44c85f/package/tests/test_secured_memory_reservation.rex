/* Actual application authorization and native Security Manager checkpoint.
 * Identity and physical location attestations are synthetic, not field proof.
 * Factory/resolver fixtures adapted from Secured Dispatch dev4's own test.
 */
numeric digits 20
call check .GatewayGuard~probe,'native package Security Manager checkpoint observed'
now=.DateTime~new
earlier=now-.TimeSpan~new(0,0,0,0,2)
ring=.CryptoMacKeyRing~new
ring~addKey('attribution','00112233445566778899aabbccddeeff')
proofRing=.CryptoMacKeyRing~new
proofRing~addKey('access','102132435465768798a9bacbdcedfe0f')
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,'access'),.AuthenticationVerifier~new(ring))
permissionAuthority=.PermissionAuthority~new
sealer=.AlchemyMacSealer~new(ring)
capAuthority=.AlchemyCapabilityAuthority~new(ring)
r=.MemoryFabricRegistry~new('ZONE-FABRIC')
a=.MemoryZoneFixture~new
clock=.MemoryZoneTestClock~new
z=.MemoryZonedFabric~new(r,.MemoryZoneGate~new(a,r~fabricId),clock)
do id over .array~of('EU','UK','US')
  p=.MemoryFabricProvider~new(id,'MU',id,'',id,id,'',32,0,'ACTIVE','ACCEPTING',1,1,'boot-'||id)
  call check r~registerProvider(p),'register' id
end
euScope=z~reservationScope('job',1,'EU')
ukScope=z~reservationScope('job',1,'UK')
call check euScope\==.nil & ukScope\==.nil & euScope\==ukScope,'host derived distinct exact physical scopes'
call check z~reservationScope('job',1,'US')==.nil,'foreign scope cannot be generated'
euSurface=.MemorySecuredReservation~new(sealer,capAuthority,z,'job',1,'EU',euScope)
ukSurface=.MemorySecuredReservation~new(sealer,capAuthority,z,'job',1,'UK',ukScope)
reg=.SecuredSurfaceRegistry~new
reg~admit('EU',euSurface,euScope,.array~of('RESERVE'))
reg~admit('UK',ukSurface,ukScope,.array~of('RESERVE'))
reg~seal
za=.ReservationZoneFixture~new(a,r,euSurface~alchemyObjectId,ukSurface~alchemyObjectId)
cfg=.AuthorizationConfiguration~new('MEMORY','1','SERVICE','SERVICE',earlier,.nil,.nil,za)
cfg~defineDomain('MEMORY.RESERVATION',.StorageZoneCountries~euUk)~allowSurface('MEMORY.RESERVATION','MEMORYSECUREDRESERVATION','RESERVE')
cfg~defineRole('ALLOCATOR','1','reserve in assigned sovereign scope',.StorageZoneCountries~euUk)
cfg~grant('ALLOCATOR','RESERVE',100,'ALLOW','MEMORYSECUREDRESERVATION','RESERVE','*')
cfg~entryRule('MEMORY.RESERVATION','ACTIVE',100,'ALLOW')
cfg~action('MEMORY.RESERVATION','xtp','reserve-eu','EU','RESERVE',.array~of('bytes'))
cfg~action('MEMORY.RESERVATION','xtp','reserve-uk','UK','RESERVE',.array~of('bytes'))
cfg~seal
call check cfg~bindRole('A1','ALICE','ALLOCATOR',euScope,earlier,.nil,'SERVICE','DE'),'EU role binding'
call check cfg~bindRole('B1','BOB','ALLOCATOR',ukScope,earlier,.nil,'SERVICE','GB'),'UK role binding'
identities=.FixtureIdentity~new
gatewayPackage=.Package~new('MemoryGatewayFixture',.array~of('::class Gateway public','::method bypass',' use strict arg target',' return target~reserve(1)'))
service=cfg~start('MEMORY.RESERVATION',identities,.FixtureFactory~new(reg),.FixtureResolverFactory~new,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage))
alice=service~session('alice','xtp'); bob=service~session('bob','xtp'); invalid=service~session('unknown','xtp')
detail=.table~new
detail['bytes']='1'
detail['scope']=ukScope
detail['provider']='UK'
detail['principal']='BOB'
detail['role']='ALLOCATOR'
call check alice~query('reserve-eu',detail)~ok,'EU role permitted by actual centralized query'
call check r~provider('EU')~committedBytes==0,'query never mutates allocation'
call check alice~invoke('reserve-uk',detail)~code=='METHOD_DENIED','EU role cannot reserve UK despite spoofed fields'
call check bob~invoke('reserve-eu',detail)~code=='METHOD_DENIED','UK role cannot reserve EU'
call check invalid~invoke('reserve-eu',detail)~code=='AUTHENTICATION_REQUIRED','unknown identity denied'
o=alice~invoke('reserve-eu',detail)
call check o~ok & o~value=='RESERVED','actual EU allocation under protected method'
call check r~provider('EU')~committedBytes==1 & r~provider('UK')~committedBytes==0,'exact resource changed only'
call check alice~invoke('RESERVE',detail)~code=='UNKNOWN_ACTION','raw method cannot bypass mapping'
g=gatewayPackage~findClass('Gateway')~new
call gatewayDenied g,euSurface
call check r~provider('EU')~committedBytes==1,'direct gateway no mutation'
a~zoneBook~suspend
o=alice~invoke('reserve-eu',detail)
call check o~code=='ZONE_DENIED','valid role blocked before method by pending storage update'
a~zoneBook~resume
a~backingOverride='US'
o=alice~invoke('reserve-eu',detail)
call check o~code=='ZONE_DENIED','valid role blocked before method on foreign backing'
a~backingOverride=''
a~countrySet=.StorageZoneCountries~eu
o=alice~invoke('reserve-eu',detail)
call check o~ok & o~value=='RESERVATION_DENIED','classification drift invalidates admitted resource scope even if EU still allowed'
a~countrySet=.StorageZoneCountries~euUk
call check cfg~revokeRole('A1',.DateTime~new,'SERVICE'),'role revoked'
call check alice~invoke('reserve-eu',detail)~code=='METHOD_DENIED','revocation denies next protected operation'
call check r~provider('EU')~committedBytes==1,'revoked and zoning denied operations made no change'
o=bob~invoke('reserve-uk',detail)
call check o~ok & o~value=='RESERVED','UK role can reserve UK'
call check r~provider('UK')~committedBytes==1 & r~provider('US')~committedBytes==0,'no foreign mutation'
call check service~auditEvents~items>0,'real Secured Dispatch audit available'
say 'PASS secured sovereign reservation'
return 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array('FAIL 'label)
  say 'PASS 'label
  return
gatewayDenied: procedure
  use strict arg g,target
  signal on syntax name caught
  o=g~bypass(target)
  signal off syntax
  raise syntax 88.900 array('FAIL direct gateway reached protected method')
caught:
  if condition('O')['CODE']\=='98.948' then raise propagate
  say 'PASS direct gateway blocked by 98.948'
  return
::requires 'MemorySecuredReservation.cls'
::requires 'MemoryZoneTestAuthority.cls'
::class FixtureIdentity
::method init
  expose suspended
  suspended = .directory~new
::method suspend
  expose suspended
  use strict arg p
  suspended[p] = .true
::method omitAccountState
  expose suspended
  use strict arg p
  suspended[p] = "MISSING"
::method resume
  expose suspended
  use strict arg p
  suspended~remove(p)
::method resolve
  expose suspended
  use strict arg credential,domain
  if credential \== "alice" & credential \== "bob" then return .nil
  d = .directory~new
  d["PRINCIPAL"] = credential~upper
  d["APPLICATION"] = domain
  attrs = .directory~new
  attrs["ACCOUNT_STATE"] = "ACTIVE"
  if suspended~hasIndex(credential~upper) then do
    if suspended[credential~upper] == "MISSING" then attrs~remove("ACCOUNT_STATE")
    else attrs["ACCOUNT_STATE"] = "SUSPENDED"
  end
  d["ATTRIBUTES"] = attrs
  return d
::class FixtureFactory
::method init
  expose reg
  use strict arg reg
::method forPrincipal
  expose reg
  use strict arg p,d
  return reg
::class FixtureResolverFactory
::method forPrincipal
  use strict arg p,d
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new("SNAP",p,now)~seal
  framework = .SecurityPolicyFramework~new("SECURITY","1",now - .TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  return .FixtureResolver~new(p,snapshot,framework)
::class FixtureResolver
::method init
  expose p snapshot framework
  use strict arg p,snapshot,framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal,obj,methodName,args,info
  if p \== principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action = .SecurityActionSurface~new("INVOKE",p,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",obj~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)


/* Only a test adapter: use actual memory fixture book and provider
 * footprints; real deployment must authenticate the connection and route. */
::class ReservationZoneFixture
::method init
  expose fixture registry targets
  use strict arg fixture,registry,euId,ukId
  targets=.table~new
  targets[euId]='EU'; targets[ukId]='UK'
::method zoneBook
  expose fixture
  return fixture~zoneBook
::method contextFor
  expose fixture registry targets
  use strict arg credential,principal,domain,door,action,target,methodName,args
  if principal=='ALICE' then sid='EU'
  else if principal=='BOB' then sid='UK'
  else return .nil
  did=targets[target~alchemyObjectId]
  if did==.nil then return .nil
  src=registry~provider(sid); dst=registry~provider(did)
  e=fixture~providerFor(src~providerId,src~membershipEpoch,src~providerGeneration,src~bootId)
  d=fixture~providerFor(dst~providerId,dst~membershipEpoch,dst~providerGeneration,dst~bootId)
  p=fixture~policyFor(registry~fabricId,'JOB','job',1)
  if p==.nil then return .nil
  ref=.MemoryZoneDataRef~new(registry~fabricId,'JOB','job',1,p['DIGEST'])
  out=.directory~new
  now=.DateTime~new
  out['VERIFIED']=.true; out['FROM']=now-.TimeSpan~new(0,0,0,5); out['UNTIL']=now+.TimeSpan~new(0,0,0,5)
  out['PRINCIPAL']=principal; out['DOMAIN']=domain; out['FRONT_DOOR']=door; out['ACTION']=action
  out['OBJECT_ID']=target~alchemyObjectId; out['METHOD']=methodName
  out['REVISION']=p['REVISION']; out['WORKGROUP']=p['WORKGROUP']; out['PROFILE']=p['PROFILE']
  out['INGRESS_ENDPOINT']=e['ENDPOINT_ID']; out['EXECUTION_ENDPOINT']=d['ENDPOINT_ID']
  out['INGRESS_FOOTPRINT']=e['FOOTPRINT']; out['EXECUTION_FOOTPRINT']=d['FOOTPRINT']
  if sid==did then do
    out['FORWARD_ROUTE']=.array~of(e['ENDPOINT_ID'])
    out['REVERSE_ROUTE']=.array~of(e['ENDPOINT_ID'])
  end
  else do
    out['FORWARD_ROUTE']=.array~of(e['ENDPOINT_ID'],'ROUTE:EU',d['ENDPOINT_ID'])
    out['REVERSE_ROUTE']=.array~of(d['ENDPOINT_ID'],'ROUTE:EU',e['ENDPOINT_ID'])
  end
  input=.directory~new
  input['REF']=ref; input['SOURCE_ENDPOINT']=d['ENDPOINT_ID']; input['SOURCE_FOOTPRINT']=d['FOOTPRINT']
  input['FORWARD_ROUTE']=.array~of(d['ENDPOINT_ID']); input['REVERSE_ROUTE']=.array~of(d['ENDPOINT_ID'])
  out['DATA']=.array~of(input)
  return out
