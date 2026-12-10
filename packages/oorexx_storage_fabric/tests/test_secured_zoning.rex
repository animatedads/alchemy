/* Architecture Tom Dyer; coding ChatGPT. Real estate classes, synthetic evidence/bytes. */
numeric digits 30
now=.DateTime~new; earlier=now-.TimeSpan~new(0,0,0,0,2)
expiry=now~ticks+3600
ring=.CryptoMacKeyRing~new; ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing=.CryptoMacKeyRing~new; proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority=.PermissionAuthority~new
sealer=.AlchemyMacSealer~new(ring); capAuthority=.AlchemyCapabilityAuthority~new(ring)
ref=.StorageRef~new("restricted","sha256:"||copies("a",64))
root=SysTempFileName("/tmp/storage-secured-zoning-??????")
snapshot=.StorageAuthoritySnapshot~new
snapshot~catalogue~put(.StorageObject~new(ref,"fixture",8))
snapshot~zones~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,.StorageZoneCountries~euUk,"original"))
do ep over .array~of("NODE:A","NODE:B","ROUTE:AB","PROVIDER:source")
  snapshot~zones~putEndpoint(.StorageZoneEndpoint~new(ep,"GB","synthetic",expiry))
end
authorityStore=.StorageAuthorityStore~new(root)
call check authorityStore~save(snapshot)=1,"initial authority"
inbox=.StorageZoneEvidenceInbox~new
adminSurface=.StorageZoneAdminSurface~new(sealer,capAuthority,snapshot,authorityStore,inbox)
tmp=SysTempFileName("/tmp/storage-zoning-bytes-??????")
call charout tmp,"01234567"; call stream tmp,"c","close"
exports=.StoragePeerExportRegistry~new
exports~publish(.StoragePeerExport~new(ref,8,.StoragePeerLocalFileSourceFactory~new(tmp),"application/octet-stream","AVAILABLE",.array~of("PROVIDER:source")))
routes=.table~new; routes["A"]=.array~of("ROUTE:AB")
peerService=.StoragePeerService~new("B",exports,8,snapshot~zones,routes)
peerSurface=.StoragePeerObjectSurface~new(sealer,capAuthority,peerService,"A",ref)
reg=.SecuredSurfaceRegistry~new
reg~admit("ZONE",adminSurface,"TENANT:T1",.array~of("APPLYCLASSIFICATION","APPLYENDPOINT","REVOKEENDPOINT"))
reg~admit("PEER",peerSurface,"TENANT:T1",.array~of("HELLO","HAVE","STAT","READ"))
reg~seal
catalogue=.RoleCatalogue~new("STORAGE","1")
reader=.RoleDefinition~new("READER","1","peer only")
reader~addGrant(.RoleGrant~new("PEER",100,"ALLOW","STORAGEPEEROBJECTSURFACE","*","TENANT:{TENANT}")~seal)
catalogue~addRole(reader~seal)
admin=.RoleDefinition~new("ADMIN","1","zone admin")
admin~addGrant(.RoleGrant~new("ZONE",100,"ALLOW","STORAGEZONEADMINSURFACE","*","TENANT:{TENANT}")~seal)
catalogue~addRole(admin~seal)~seal
bindings=.RoleBindingStore~new
call check bindings~bind(.RoleBinding~new("A1","ALICE","READER","TENANT:T1",earlier,.nil,"SERVICE")~seal),"reader role"
call check bindings~bind(.RoleBinding~new("B1","BOB","ADMIN","TENANT:T1",earlier,.nil,"SERVICE")~seal),"admin role"
ceiling=.ScopeCeiling~new("STORAGE.ADMIN")~allow("STORAGEZONEADMINSURFACE","*")~allow("STORAGEPEEROBJECTSURFACE","*")~seal
roles=.RoleAuthority~new(catalogue,bindings,.array~of(ceiling))
map=.ActionMap~new
map~add("mcp","classify","ZONE","APPLYCLASSIFICATION")~add("mcp","attest","ZONE","APPLYENDPOINT")~add("mcp","revoke","ZONE","REVOKEENDPOINT")
do op over .array~of("HELLO","HAVE","STAT","READ")
  map~add("storage-peer",op,"PEER",op)
end
map~seal
policy=.AccessControlPolicy~new("ENTRY","1","DENY",earlier,.nil,"SERVICE","SERVICE")
do principal over .array~of("ALICE","BOB")
  rule=.AccessControlRule~new(principal||":STORAGE.ADMIN",100,"ALLOW",principal,"STORAGE.ADMIN","FRONT_DOOR")
  rule~requireAttribute("ACCOUNT_STATE","ACTIVE")
  policy~addRule(rule~seal)
end
policy~seal
gateway=.Package~new("GatewayFixture",.array~of("::class Gateway public","::method bad","use strict arg target","return target~applyClassification('tighten')"))
dispatcher=.SessionDispatcher~new("STORAGE.ADMIN",.FixtureIdentity~new,roles,map,.FixtureFactory~new(reg),.FixtureResolverFactory~new,ring,policy,accessAuthority,permissionAuthority,.array~of(gateway))
call check .GatewayGuard~secureGateway(gateway),"gateway manager installed"
call gatewayDenied gateway~findClass("Gateway")~new,adminSurface
call check inbox~stage("tighten","CLASSIFY",.StorageZonePolicy~new(ref~objectId,ref~digest,"GB","verified"),1,expiry),"stage exact verified classification"
out=dispatcher~dispatch("alice","mcp","classify",.array~of("tighten"))
call check out~code=="METHOD_DENIED","reader cannot alter classification"
call check snapshot~revision=1,"denial leaves revision unchanged"
out=dispatcher~dispatch("bob","mcp","classify",.array~of("tighten"))
if \out~ok then say "DISPATCH" out~code
else say "CLASSIFY" out~value
call check out~ok & out~value=="CLASSIFICATION_COMMITTED","authorized administrator commits"
call check snapshot~revision=2 & authorityStore~load~zones~policy(ref)~countries=="GB","classification persisted"
call check dispatcher~dispatch("bob","mcp","classify",.array~of("tighten"))~value=="EVIDENCE_DENIED","evidence replay denied"
call check inbox~stage("widen","CLASSIFY",.StorageZonePolicy~new(ref~objectId,ref~digest,"GLOBAL","verified"),2,expiry),"stage proposed widening"
call check dispatcher~dispatch("bob","mcp","classify",.array~of("widen"))~value=="ZONE_WIDENING_DENIED","admin cannot widen"
call check inbox~stage("wrong","CLASSIFY",.StorageZonePolicy~new(ref~objectId,"wrong","GB","verified"),2,expiry),"stage mismatched digest"
call check dispatcher~dispatch("bob","mcp","classify",.array~of("wrong"))~value=="OBJECT_IDENTITY_DENIED","digest mismatch denied"
call check \inbox~stage("expired","ATTEST",.StorageZoneEndpoint~new("PROVIDER:source","GB","expired"),2,expiry),"non-expiring evidence refused"
ingress=.StoragePeerSecuredIngress~new(dispatcher,"A","alice","B")
request=.StoragePeerCodec~newRequest("1","A","B","READ",ref,0,8)
out=ingress~handleFrom("A",request)
call check out["status"]=="OK" & out["payload"]["data_hex"]==c2x("01234567"),"permission plus zone admit peer bytes"
call check ingress~handleFrom("C",request)["code"]=="PEER_IDENTITY_MISMATCH","forged peer denied"
wrongPeer=.StoragePeerCodec~newRequest("bad-bind","C","B","READ",ref,0,8)
call check .StoragePeerSecuredIngress~new(dispatcher,"C","alice","B")~handleFrom("C",wrongPeer)["code"]=="SECURED_RESPONSE_MISMATCH","misbound host peer projection denied"
out=.StoragePeerSecuredIngress~new(dispatcher,"A","bob","B")~handleFrom("A",request)
call check out["code"]=="METHOD_DENIED","zone admin not a peer reader"
other=.StoragePeerCodec~newRequest("2","A","B","READ",.StorageRef~new("another",ref~digest),0,8)
call check ingress~handleFrom("A",other)["code"]=="RESOURCE_MISMATCH","resource substitution denied"
call check inbox~stage("stale","CLASSIFY",.StorageZonePolicy~new(ref~objectId,ref~digest,"GB","stale"),1,expiry),"stage stale revision"
call check dispatcher~dispatch("bob","mcp","classify",.array~of("stale"))~value=="EVIDENCE_DENIED","stale authority revision denied"
call check inbox~stage("US","ATTEST",.StorageZoneEndpoint~new("PROVIDER:source","US","attested",expiry),2,expiry),"stage provider move"
call check dispatcher~dispatch("bob","mcp","attest",.array~of("US"))~value=="ENDPOINT_COMMITTED","attestation committed"
call check ingress~handleFrom("A",request)["code"]=="ZONE_FORBIDDEN","authorized reader cannot read US backing source"
call check authorityStore~load~zones~endpoint("PROVIDER:source")~expiresAt=expiry,"expiry persisted"
call check inbox~stage("revoke","REVOKE_ENDPOINT","PROVIDER:source",3,expiry),"revocation staged"
call check dispatcher~dispatch("bob","mcp","revoke",.array~of("revoke"))~value=="ENDPOINT_REVOKED","endpoint revoked"
call check ingress~handleFrom("A",request)["code"]=="ZONE_ENDPOINT_UNKNOWN","live route invalidated"
call check bindings~revoke("B1",.DateTime~new,"SERVICE"),"admin role revoked"
call check dispatcher~dispatch("bob","mcp","revoke",.array~of("revoke"))~code=="METHOD_DENIED","revoked role denied"
staleSnapshot=authorityStore~load
call check authorityStore~beginZoneUpdate(snapshot,4),"pending update starts"
call check snapshot~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_AUTHORITY_SUSPENDED","live guard fenced"
call check authorityStore~load~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_POLICY_MISSING","interrupted update restart fails closed"
call check snapshot~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_AUTHORITY_SUSPENDED","live fence survives recovery probe"
call check \authorityStore~beginZoneUpdate(staleSnapshot,4),"second writer refused while pending"
call check staleSnapshot~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_POLICY_MISSING","stale object guard quarantined"
call SysFileDelete tmp
say "PASS secured zoning end-to-end"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS" label
  return
gatewayDenied: procedure
  use strict arg g,target
  signal on syntax name caught
  result=g~bad(target)
  signal off syntax
  raise syntax 88.900 array("FAIL direct gateway reached target")
caught:
  if condition("O")["CODE"]\=="98.948" then raise propagate
  say "PASS direct gateway blocked"
  return
::class FixtureIdentity
::method init
  expose suspended
  suspended = .directory~new
::method suspend
  expose suspended
  use strict arg p
  suspended[p] = .true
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
  if suspended~hasIndex(credential~upper) then attrs["ACCOUNT_STATE"] = "SUSPENDED"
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

::requires "StorageZoneSecured.cls"
::requires "SecuredDispatch.cls"
::requires "AlchemyObject.cls"
