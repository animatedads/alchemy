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
clock~now=.DateTime~new~ticks*1000; a~expires=clock~now+360000
z=.MemoryZonedFabric~new(r,.MemoryZoneGate~new(a,r~fabricId),clock)
do id over .array~of('EU','UK','US')
  p=.MemoryFabricProvider~new(id,'MU',id,'',id,id,'',32,0,'ACTIVE','ACCEPTING',1,1,'boot-'||id)
  call check r~registerProvider(p),'register' id
end
euScope=z~reservationScope('job',1,'EU')
ukScope=z~reservationScope('job',1,'UK')
call check euScope\==.nil & ukScope\==.nil & euScope\==ukScope,'host derived distinct exact physical scopes'
call check z~reservationScope('job',1,'US')==.nil,'foreign scope cannot be generated'
ap=.object~new; bp=.object~new
proofs=.MemoryRoleProofFixture~new(a~zoneBook)
proofs~set('alice',ap); proofs~set('bob',bp)
zones=.MemoryRoleZoneAuthority~new(a,proofs)
euAdmission=.MemoryReservationAdmission~new(z,'job',1,'EU','ALICE',ap)
ukAdmission=.MemoryReservationAdmission~new(z,'job',1,'UK','BOB',bp)
ukAlice=.MemoryReservationAdmission~new(z,'job',1,'UK','ALICE',ap)
euScope=euAdmission~scope; ukScope=ukAdmission~scope
euSurface=.MemorySecuredReservation~new(sealer,capAuthority,euAdmission,zones,'MEMORY.RESERVATION','xtp','reserve-eu')
ukSurface=.MemorySecuredReservation~new(sealer,capAuthority,ukAdmission,zones,'MEMORY.RESERVATION','xtp','reserve-uk')
otherSurface=.MemorySecuredReservation~new(sealer,capAuthority,ukAlice,zones,'MEMORY.RESERVATION','xtp','reserve-uk-alice')
gbSurface=.MemorySecuredReservation~new(sealer,capAuthority,euAdmission,zones,'MEMORY.GB','xtp','reserve-eu')
zones~seal
reg=.SecuredSurfaceRegistry~new
reg~admit('EU',euSurface,euScope,.array~of('RESERVE'))
reg~admit('UK',ukSurface,ukScope,.array~of('RESERVE'))
reg~admit('OTHER',otherSurface,ukAlice~scope,.array~of('RESERVE'))
reg~admit('GB',gbSurface,euScope,.array~of('RESERVE'))
reg~seal
cfg=.AuthorizationConfiguration~new('MEMORY','1','SERVICE','SERVICE',earlier,.nil,.nil,zones)
cfg~defineDomain('MEMORY.RESERVATION',.StorageZoneCountries~euUk)~allowSurface('MEMORY.RESERVATION','MEMORYSECUREDRESERVATION','RESERVE')
cfg~defineDomain('MEMORY.GB','GB')~allowSurface('MEMORY.GB','MEMORYSECUREDRESERVATION','RESERVE')
cfg~entryRule('MEMORY.GB','ACTIVEGB',100,'ALLOW')
cfg~action('MEMORY.GB','xtp','reserve-eu','GB','RESERVE',.array~of('bytes'))
cfg~defineRole('ALLOCATOR','1','reserve in assigned sovereign scope',.StorageZoneCountries~euUk)
cfg~defineRole('GBALLOCATOR','1','GB only','GB')
cfg~grant('GBALLOCATOR','RESERVE',100,'ALLOW','MEMORYSECUREDRESERVATION','RESERVE','*')
cfg~grant('ALLOCATOR','RESERVE',100,'ALLOW','MEMORYSECUREDRESERVATION','RESERVE','*')
cfg~entryRule('MEMORY.RESERVATION','ACTIVE',100,'ALLOW')
cfg~action('MEMORY.RESERVATION','xtp','reserve-eu','EU','RESERVE',.array~of('bytes'))
cfg~action('MEMORY.RESERVATION','xtp','reserve-uk','UK','RESERVE',.array~of('bytes'))
cfg~action('MEMORY.RESERVATION','xtp','reserve-uk-alice','OTHER','RESERVE',.array~of('bytes'))
cfg~seal
call check cfg~bindRole('G1','ALICE','GBALLOCATOR',euScope,earlier,.nil,'SERVICE','GB'),'GB-only allocator bound'
call check cfg~bindRole('B1','BOB','ALLOCATOR',ukScope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'UK role binding'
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
if value('MF_ROLE_SMOKE',,'ENVIRONMENT')=='1' then do
  call check cfg~bindRole('A1','ALICE','ALLOCATOR',euScope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'portable role bound'
  o=alice~invoke('reserve-eu',detail)
  call check o~ok & o~value=='RESERVED','portable protected reservation'
  call check r~provider('EU')~committedBytes==1,'portable exact mutation'
  proofs~set('alice',bp)
  call check alice~invoke('reserve-eu',detail)~code=='ZONE_DENIED','portable wrong session proof denied'
  say 'PASS portable secured reservation smoke'
  return 0
end
call check alice~query('reserve-eu',detail)~code=='ADVISORY_DENY','GB-only role cannot allocate EU provider'
call check alice~invoke('reserve-eu',detail)~code=='METHOD_DENIED','zone compiler denies allocation before mutation'
call check cfg~revokeRole('G1',.DateTime~new,'SERVICE'),'remove restricted test role'
call check cfg~bindRole('A1','ALICE','ALLOCATOR',euScope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'EU+GB role binding'
call check alice~query('reserve-eu',detail)~ok,'EU role permitted by actual centralized query'
gb=cfg~start('MEMORY.GB',identities,.FixtureFactory~new(reg),.FixtureResolverFactory~new,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage))
call check gb~session('alice','xtp')~invoke('reserve-eu',detail)~code=='ZONE_DENIED','GB domain cannot permit EU provider despite valid role'
proofs~set('alice',bp)
call check alice~invoke('reserve-eu',detail)~code=='ZONE_DENIED','same principal foreign proof denied'
proofs~set('alice',ap)
a~jobSourceMissing=.true
call check alice~invoke('reserve-eu',detail)~code=='ZONE_DENIED','missing attested job manifest source denied'
a~jobSourceMissing=.false
call check alice~invoke('reserve-uk-alice',detail)~code=='METHOD_DENIED','same principal cannot allocate different exact scope'
call check r~provider('EU')~committedBytes==0,'query never mutates allocation'
call check alice~invoke('reserve-uk',detail)~code=='ZONE_DENIED','EU role cannot reserve UK despite spoofed fields'
call check bob~invoke('reserve-eu',detail)~code=='ZONE_DENIED','UK role cannot reserve EU'
call check invalid~invoke('reserve-eu',detail)~code=='AUTHENTICATION_REQUIRED','unknown identity denied'
o=alice~invoke('reserve-eu',detail)
call check o~ok & o~value=='RESERVED','actual EU allocation under protected method'
call check r~provider('EU')~committedBytes==1 & r~provider('UK')~committedBytes==0,'exact resource changed only'
call check alice~invoke('RESERVE',detail)~code=='UNKNOWN_ACTION','raw method cannot bypass mapping'
g=gatewayPackage~findClass('Gateway')~new
call gatewayDenied g,euSurface
call check r~provider('EU')~committedBytes==1,'direct gateway no mutation'
a~backingOverride='US'
o=alice~invoke('reserve-eu',detail)
call check o~code=='ZONE_DENIED','valid role cannot allocate on foreign backing'
a~backingOverride=''
a~transit='US'
call check alice~invoke('reserve-eu',detail)~code=='ZONE_DENIED','foreign transit denied even if both resource and role allow'
a~transit='EU'
call check cfg~revokeRole('A1',.DateTime~new,'SERVICE'),'role revoked'
call check alice~invoke('reserve-eu',detail)~code=='METHOD_DENIED','revocation denies next protected operation'
call check r~provider('EU')~committedBytes==1,'revoked and zoning denied operations made no change'
o=bob~invoke('reserve-uk',detail)
call check o~ok & o~value=='RESERVED','UK role can reserve UK'
call check r~provider('UK')~committedBytes==1 & r~provider('US')~committedBytes==0,'no foreign mutation'
proofs~mutateAt(2)
call check bob~invoke('reserve-uk',detail)~code=='METHOD_DENIED','book generation changed within actual METHOD checkpoint'
call check service~auditEvents[service~auditEvents~items]['REASON']=='ZONE_DENIED','checkpoint records generation-fenced admission'
call check r~provider('UK')~committedBytes==1,'no mutation on suspend/resume ABA'
proofs~mutateAt(0)
call check bob~invoke('reserve-uk',detail)~code=='ZONE_DENIED','old reservation surface remains fenced after resume'
a~zoneBook~suspend
call check z~reservationRoleContext('job',1,'UK','BOB',bp)==.nil,'pending storage update denies fresh reservation evidence'
a~zoneBook~resume
a~countrySet=.StorageZoneCountries~eu
call check z~reservationRoleContext('job',1,'EU','ALICE',ap)==.nil,'new EU classification excludes GB requesting peer'
a~countrySet=.StorageZoneCountries~euUk
fresh=.MemoryReservationAdmission~new(z,'job',1,'UK','BOB',bp)
call check fresh~scope==ukScope & fresh~current('BOB',bp,.array~of(1))\==.nil,'fresh authority generation can admit new exact reservation surface'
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
::requires 'MemoryRoleProofFixture.cls'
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

