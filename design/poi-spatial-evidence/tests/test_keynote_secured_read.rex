/* Qualification of the actual canonical ApplicationAuthorization API.
   Fixture identity and policy resolver are test-only; no LDAP or live data. */
numeric digits 30
call check .GatewayGuard~probe,'native gateway guard observed'
now = .DateTime~new
earlier = now - .TimeSpan~new(0,0,0,0,2)
ring = .CryptoMacKeyRing~new
ring~addKey('attribution','00112233445566778899aabbccddeeff')
proofRing = .CryptoMacKeyRing~new
proofRing~addKey('access','102132435465768798a9bacbdcedfe0f')
accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,'access'),.AuthenticationVerifier~new(ring))
permissionAuthority = .PermissionAuthority~new
model = .KeynoteNocFixture~makeModel
clock = .KeynoteFixtureClock~new(.TimeClockInterval~new(1859284820,1859284825,'fixture-clock','POLICY_AUTHORISED'))
surface = .KeynoteNocReadSurface~new(.AlchemyMacSealer~new(ring),.AlchemyCapabilityAuthority~new(ring),model,clock)
reg = .SecuredSurfaceRegistry~new
reg~admit('NOCFIXTURE',surface,'TENANT:FIXTURE',.array~of('READ'))
reg~seal
/* This is a test role and domain. Real access administration owns live rules. */
cfg = .AuthorizationConfiguration~new('NOCFIXTURE','1','SERVICE','SERVICE',earlier)
cfg~defineDomain('NOCFIXTURE.WEB')~allowSurface('NOCFIXTURE.WEB','KEYNOTENOCREADSURFACE','READ')
cfg~defineRole('FIXTUREVIEWER','1','Synthetic NOC read')~grant('FIXTUREVIEWER','READ',100,'ALLOW','KEYNOTENOCREADSURFACE','READ','TENANT:{TENANT}')
cfg~entryRule('NOCFIXTURE.WEB','FIXTURE:ACTIVE',100,'ALLOW')
cfg~action('NOCFIXTURE.WEB','wire','noc.read','NOCFIXTURE','READ')
cfg~seal
call check cfg~bindRole('A1','ALICE','FIXTUREVIEWER','TENANT:FIXTURE',earlier,.nil,'SERVICE'),'fixture grant via central authority'
identities = .FixtureIdentity~new
gatewayPackage = .Package~new('KeynoteGatewayFixture',.array~of('::class Gateway public','::method direct',' use strict arg target',' return target~read'))
svc = cfg~start('NOCFIXTURE.WEB',identities,.FixtureFactory~new(reg),.FixtureResolverFactory~new,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage))
alice = svc~session('alice','wire')
bob = svc~session('bob','wire')
unknown = svc~session('invalid','wire')
detail=.table~new
detail['principal']='ALICE'; detail['role']='FIXTUREVIEWER'; detail['clock']='0'; detail['method']='READ'
call check \unknown~invoke('noc.read',detail)~ok,'unauthenticated denied'
call check \bob~invoke('noc.read',detail)~ok,'forged role and principal denied'
call check alice~available('noc.read',detail),'central advisory query'
answer = alice~invoke('noc.read',detail)
call check answer~ok,'authorized protected read via central dispatcher'
p=.JSON~fromJson(answer~value)
call check p['evidence']=='QUALIFICATION_FIXTURE','fixture provenance survives secured dispatch'
call check p['clockLowerPosix']==1859284820,'browser clock ignored'
call check p['centres'][1]['queueDepth']==7,'native collector gauge survives secured dispatch'
call check \alice~invoke('READ',detail)~ok,'raw method name rejected'
call check \alice~invoke('noc.restart',detail)~ok,'control action absent'
g = gatewayPackage~findClass('Gateway')~new
call rejectDirect g,surface
identities~suspend('ALICE')
call check \alice~invoke('noc.read',detail)~ok,'suspended principal denied'
identities~resume('ALICE')
call check alice~available('noc.read',detail),'resume allowed by central query'
call check cfg~revokeRole('A1',.DateTime~new,'SERVICE'),'central revoke'
call check \alice~invoke('noc.read',detail)~ok,'stale advisory allow cannot authorize read'
call check svc~auditEvents~items > 0,'host audit supplied by central dispatcher'
say 'PASS Keynote canonical application authorization'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array('FAIL 'label)
  say 'PASS' label
  return
rejectDirect: procedure
  use strict arg gateway,surface
  signal on syntax name caught
  r=gateway~direct(surface)
  signal off syntax
  raise syntax 88.900 array('FAIL gateway direct send reached protected read')
caught:
  if condition('O')['CODE'] \== '98.948' then raise propagate
  say 'PASS direct gateway send denied 98.948'
  return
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


::requires 'ApplicationAuthorization.cls'
::requires 'KeynoteNocReadSurface.cls'
::requires 'KeynoteNocFixture.cls'
::requires 'json.cls'
