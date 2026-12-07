/* Real native bag and real Secured Dispatch. XTP accepted socket, LDAP key,
 * physical geography, identities and resolver are local qualification fixtures. */
numeric digits 20
call check .GatewayGuard~probe,'native Security Manager observed'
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
registry=.MemoryFabricRegistry~new('ZONE-FABRIC')
p=.MemoryFabricProvider~new('EU','MU','EU','','EU','EU','',4096,0,'ACTIVE','ACCEPTING',1,1,'boot-EU')
call check registry~registerProvider(p),'source MI/MU registered'
bag=.MemoryBlockBag~new('owner-bag','EU',value('MF_NATIVE_BAG',,'ENVIRONMENT'),4096,32,1,.true)
h=bag~allocate(64)
attach=bag~attachMI('owner-service',1)
payload=copies('A',32)||copies('B',32)
call check bag~writeBytesFor(attach,h,payload)==64,'actual resident native data written'
digest='sha256:'||.SHA256~new(payload)~digest
call check digest=='sha256:9e2d1f68a3f98059c3c8e6f77de863be7f5865c0f5f304d785c345833b47f249','whole content digest matches independent vector'
b=.MemoryZonedBlockRef~new(h~blockId,h~generation,'EU',h~offset,h~length,'VOLATILE','',1,digest)
a=.MemoryZoneFixture~new; a~dataDigest=digest
gate=.MemoryZoneGate~new(a,registry~fabricId)
clock=.MemoryZoneTestClock~new
startMs=.DateTime~new~ticks*1000; clock~now=startMs; a~expires=startMs+60000
z=.MemoryZonedFabric~new(registry,gate,clock)
call check z~publishBlock(b),'digest-bound resident block published under current zoning'
bad=.MemoryZonedBlockRef~new(h~blockId,h~generation,'EU',h~offset,h~length,'VOLATILE','',1,'sha256:'||copies('f',64))
call check rejectsSource(bag,h,attach,bad,p),'mismatched authoritative whole-block digest denied'
bad=.MemoryZonedBlockRef~new('different',h~generation,'EU',h~offset,h~length,'VOLATILE','',1,digest)
call check rejectsSource(bag,h,attach,bad,p),'different handle identity denied'
source=.MemoryVerifiedNativePages~new(bag,h,attach,b,p,32)
call sourceDenied source
services=.ServiceRegistry~new(value('MF_TEST_REGISTRY',,'ENVIRONMENT'))
services~register(.ServiceDescriptor~new('memory.block.read.eu','normal.memory','eu-memory'))
keys=.FixtureKeys~new; keyClock=.FixtureClock~new
auth=.MemoryXtp34KeyAuthenticator~new(keys,keyClock,'memory.block.read.eu')
acl=.FixtureAcl~new
ingress=.MemoryXtpReadIngress~new(registry,services,auth,acl,'EU','eu-memory',16777216,60000,gate)
bridge=.MemoryXtp34ReadBridge~new(ingress,'memory.block.read.eu')
intent=.MemoryXtpReadIntent~new('ZONE-FABRIC',b~blockId,b~generation,0,64,32,'request_1234567890abcdef',startMs+60000)
frame=.MemoryXtp34ReadWire~encode(intent)
socket=.XtpNamedAcceptedSocket~new('memory.block.read.eu','encrypt','0000000000000001','ALICE',frame)
permit=bridge~admitReceived(socket,clock~epochMilliseconds)
call check permit\==.nil,'protected accepted socket yields bounded read permit'
scope=permit~readContext(clock~epochMilliseconds)['SCOPE']
call check scope~left(11)=='MEMORYREAD:','exact source, destination, route, principal scope'
proofs=.MemoryRoleProofFixture~new
proofs~set('alice',socket)
proofs~set('bob',.object~new)
zones=.MemoryRoleZoneAuthority~new(a,proofs)
factory=.MemoryReadSurfaceFactory~new(sealer,capAuthority,permit,source,clock,'MEMORY.PAGE',zones)
zones~seal
cfg=.AuthorizationConfiguration~new('MEMORY','1','SERVICE','SERVICE',earlier,.nil,.nil,zones)
cfg~defineDomain('MEMORY.PAGE',.StorageZoneCountries~euUk)~allowSurface('MEMORY.PAGE','MEMORYSECUREDPAGEREAD','READPAGE')
cfg~defineRole('READER','1','read pages over approved sovereign path',.StorageZoneCountries~euUk)
cfg~defineRole('GBREADER','1','GB only','GB')
cfg~defineRole('GLOBALREADER','1','global reader','GLOBAL')
cfg~grant('READER','READ',100,'ALLOW','MEMORYSECUREDPAGEREAD','READPAGE','*')
cfg~grant('GBREADER','READ',100,'ALLOW','MEMORYSECUREDPAGEREAD','READPAGE','*')
cfg~grant('GLOBALREADER','READ',100,'ALLOW','MEMORYSECUREDPAGEREAD','READPAGE','*')
cfg~entryRule('MEMORY.PAGE','ACTIVE',100,'ALLOW')
cfg~action('MEMORY.PAGE','xtp','read-page','PAGE','READPAGE',.array~of('offset','length'))
cfg~seal
identities=.FixtureIdentity~new
gatewayPackage=.Package~new('MemoryPageGatewayFixture',.array~of('::class Gateway public','::method bypass',' use strict arg target',' return target~readPage(0,32)'))
service=cfg~start('MEMORY.PAGE',identities,factory,.FixtureResolverFactory~new,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage))
alice=service~session('alice','xtp'); bob=service~session('bob','xtp')
d=.table~new; d['offset']='0'; d['length']='32'
d['principal']='BOB'; d['scope']='FAKE'; d['provider']='US'
if value('MF_ROLE_SMOKE',,'ENVIRONMENT')=='1' then do
  call check cfg~bindRole('A1','ALICE','READER',scope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'portable role bound'
  o=alice~invoke('read-page',d)
  call check o~ok & o~value==copies('41',32),'portable protected native read'
  proofs~set('alice',.object~new)
  call check alice~invoke('read-page',d)~code=='ZONE_DENIED','portable wrong session proof denied'
  call check bag~close,'native bag closed'
  say 'PASS portable secured page read smoke'
  return 0
end
call check alice~invoke('read-page',d)~code=='METHOD_DENIED','authenticated socket without role denied'
call check cfg~bindRole('G1','ALICE','GBREADER',scope,earlier,.nil,'SERVICE','GB'),'GB-only role on EU+GB data scope'
call check alice~query('read-page',d)~code=='ADVISORY_DENY','GB role cannot cover actual EU source'
call check alice~invoke('read-page',d)~code=='METHOD_DENIED','actual METHOD rejects geographically ineligible role'
call check \cfg~bindRole('G2','ALICE','GBREADER',scope,earlier,.nil,'SERVICE','GLOBAL'),'binding cannot widen role geography'
call check cfg~bindRole('G3','ALICE','GLOBALREADER',scope,earlier,.nil,'SERVICE','GB'),'global role with narrowed binding'
call check alice~invoke('read-page',d)~code=='METHOD_DENIED','narrowed binding independently denies EU source'
call check cfg~revokeRole('G1',.DateTime~new,'SERVICE') & cfg~revokeRole('G3',.DateTime~new,'SERVICE'),'remove test bindings'
call check cfg~bindRole('A1','ALICE','READER',scope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'exact zone read role bound'
call check cfg~bindRole('B1','BOB','READER',scope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'second role deliberately granted same scope in fixture'
call check bob~invoke('read-page',d)~code=='SURFACE_UNAVAILABLE','different credential cannot reuse ALICE transport permit'
proofs~set('alice',.object~new)
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','same principal but different session proof denied'
proofs~set('alice',socket)
call check alice~query('read-page',d)~ok,'central query is advisory'
o=alice~invoke('read-page',d)
call check o~ok & o~value==copies('41',32),'actual protected native page matches data, spoofed fields ignored'
d['offset']='32'; o=alice~invoke('read-page',d)
call check o~ok & o~value==copies('42',32),'next verified native page'
d['offset']='64'; call check alice~invoke('read-page',d)~code=='ZONE_DENIED','no out-of-window bytes'
d['offset']='1'; call check alice~invoke('read-page',d)~code=='ZONE_DENIED','unaligned page denied'
d['offset']='0'; d['length']='31'; call check alice~invoke('read-page',d)~code=='ZONE_DENIED','partial page denied'
d['length']='32'
g=gatewayPackage~findClass('Gateway')~new
call gatewayDenied g,factory~forPrincipal('ALICE','MEMORY.PAGE')~resolve('PAGE','READPAGE')
a~transit='UK'
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','changed permitted route still invalidates exact role scope'
a~transit='EU'; a~peerZone='EU'
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','changed recipient zone invalidates exact role scope'
a~peerZone='UK'; a~backingOverride='US'
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','foreign backing denies read even with live role'
a~backingOverride=''; keys~revoked=.true
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','key revoked denies read'
keys~revoked=.false; acl~allowed=.false
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','ACL revoked denies read'
acl~allowed=.true; clock~now=startMs+60001
call check alice~invoke('read-page',d)~code=='ZONE_DENIED','expired permit denies read'
clock~now=startMs
call check cfg~revokeRole('A1',.DateTime~new,'SERVICE'),'role revoked'
call check alice~invoke('read-page',d)~code=='METHOD_DENIED','role revocation denies next page at checkpoint'
call check cfg~bindRole('A2','ALICE','READER',scope,earlier,.nil,'SERVICE',.StorageZoneCountries~euUk),'rebind exact role by host'
call check bag~writeBytesFor(attach,h,'Z',0)==1,'simulate corruption in actual bag'
call check alice~invoke('read-page',d)~value=='READ_DENIED','tampered native page never returned'
d['offset']='32'
call check alice~invoke('read-page',d)~value=='READ_DENIED','corrupt source quarantined for all further pages'
call check bag~writeBytesFor(attach,h,'A',0)==1,'restore fixture bytes'
call check alice~invoke('read-page',d)~value=='READ_DENIED','quarantine unaffected by byte restoration'
a~zoneBook~suspend
call check permit~readContext(clock~epochMilliseconds)==.nil,'pending policy denies read context'
a~zoneBook~resume
call check permit~readContext(clock~epochMilliseconds)==.nil,'old native permit remains fenced after resume'
call check service~auditEvents[1]~hasIndex('ZONE_EVIDENCE'),'canonical detached zone audit recorded'
call check bag~close,'native bag closed'
say 'PASS secured verified native page reads'
return 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array('FAIL 'label)
  say 'PASS 'label
  return
rejectsSource: procedure
  use strict arg bag,h,attach,b,p
  signal on syntax name sourceRejected
  source=.MemoryVerifiedNativePages~new(bag,h,attach,b,p,32)
  return .false
sourceRejected:
  if condition('O')['CODE']\=='88.900' then raise propagate
  return .true
sourceDenied: procedure
  use strict arg source
  signal on syntax name sourceBoundaryDenied
  bytes=source~readVerified(0,32)
  signal off syntax
  raise syntax 88.900 array('FAIL internal native page reader exposed')
sourceBoundaryDenied:
  if condition('O')['CODE']\=='97.3' then raise propagate
  say 'PASS native reader package boundary rejects outside callers' condition('O')['CODE']
  return
gatewayDenied: procedure
  use strict arg g,target
  signal on syntax name gatewayCaught
  o=g~bypass(target)
  signal off syntax
  raise syntax 88.900 array('FAIL direct gateway reached protected read')
gatewayCaught:
  if condition('O')['CODE']\=='98.948' then raise propagate
  say 'PASS direct gateway protected page call denied'
  return
::requires 'MemorySecuredPageRead.cls'
::requires 'MemoryZonedFabric.cls'
::requires 'MemoryZoneTestAuthority.cls'
::requires 'MemoryRoleProofFixture.cls'
::requires 'ServiceDescriptors.cls'
::requires 'MemoryXtp34ProtectedRead.cls'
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

::class FixtureKeys
::attribute revoked
::attribute source
::method init
 expose revoked source
 revoked=.false; source='ldap'
::method list
 expose revoked source
 a=.array~new
 if revoked then return a
 k=.directory~new
 k['SERVICE']='memory.block.read.eu'; k['KEYID']='0000000000000001'; k['PRINCIPAL']='ALICE'
 k['PROTECTION']='encrypt';k['SOURCE']=source;k['STATE']='ACTIVE';k['NOTBEFORE']='900';k['NOTAFTER']='1500'
 a~append(k)
 return a
::class FixtureClock
::attribute now
::method init
 expose now
 now=1000
::method epochSeconds
 expose now
 return now
::class FixtureAcl
::attribute allowed
::method init
 expose allowed
 allowed=.true
::method canRead
 expose allowed
 use strict arg principal,intent,block,provider
 return allowed & principal='ALICE' & block~blockId=intent~blockId & provider~providerId='EU'
