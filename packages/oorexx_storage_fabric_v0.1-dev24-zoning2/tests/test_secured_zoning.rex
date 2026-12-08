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
commitHost=.FixtureCommitHost~new
commitGate=.StorageZoneCommitGate~new(commitHost,permissionAuthority)
adminSurface=.StorageZoneAdminSurface~new(sealer,capAuthority,snapshot,authorityStore,inbox,commitGate)
tmp=SysTempFileName("/tmp/storage-zoning-bytes-??????")
call charout tmp,"01234567"; call stream tmp,"c","close"
exports=.StoragePeerExportRegistry~new
exports~publish(.StoragePeerExport~new(ref,8,.StoragePeerLocalFileSourceFactory~new(tmp),"application/octet-stream","AVAILABLE",.array~of("PROVIDER:source")))
routes=.table~new; routes["A"]=.array~of("ROUTE:AB")
peerService=.StoragePeerService~new("B",exports,8,snapshot~zones,routes)
peerSurface=.StoragePeerObjectSurface~new(sealer,capAuthority,peerService,"A",ref)
peerService~configureCatalogue(.FixtureCatalogueSource~new(snapshot),.array~of("A"),.nil,.array~of("PROVIDER:source"))
catalogueSurface=.StoragePeerCatalogueSurface~new(sealer,capAuthority,peerService,"A")
reg=.SecuredSurfaceRegistry~new
reg~admit("ZONE",adminSurface,"TENANT:T1",.array~of("APPLYCLASSIFICATION","APPLYENDPOINT","REVOKEENDPOINT"))
reg~admit("PEER",peerSurface,"TENANT:T1",.array~of("HELLO","HAVE","STAT","READ"))
reg~admit("CATALOGUE",catalogueSurface,"TENANT:T1",.array~of("CATALOGUELIST","CATALOGUELOCATE"))
reg~seal
config=.AuthorizationConfiguration~new("STORAGE","2","SERVICE","SERVICE",earlier)
config~defineDomain("STORAGE.ADMIN")
do className over .array~of("STORAGEZONEADMINSURFACE","STORAGEPEEROBJECTSURFACE","STORAGEPEERCATALOGUESURFACE")
  config~allowSurface("STORAGE.ADMIN",className,"*")
end
config~defineRole("READER","1","peer only")
config~grant("READER","PEER",100,"ALLOW","STORAGEPEEROBJECTSURFACE","*","TENANT:{TENANT}")
config~grant("READER","CATALOGUE",100,"ALLOW","STORAGEPEERCATALOGUESURFACE","*","TENANT:{TENANT}")
config~defineRole("ADMIN","1","zone admin")
config~grant("ADMIN","ZONE",100,"ALLOW","STORAGEZONEADMINSURFACE","*","TENANT:{TENANT}")
config~entryRule("STORAGE.ADMIN","ACTIVE",100,"ALLOW")
config~action("STORAGE.ADMIN","mcp","classify","ZONE","APPLYCLASSIFICATION",.array~of("evidence_id"))
config~action("STORAGE.ADMIN","mcp","attest","ZONE","APPLYENDPOINT",.array~of("evidence_id"))
config~action("STORAGE.ADMIN","mcp","revoke","ZONE","REVOKEENDPOINT",.array~of("evidence_id"))
config~action("STORAGE.ADMIN","storage-peer","HELLO","PEER","HELLO",.array~of("request_id"))
do op over .array~of("HAVE","STAT")
  config~action("STORAGE.ADMIN","storage-peer",op,"PEER",op,.array~of("request_id","object_id","digest"))
end
config~action("STORAGE.ADMIN","storage-peer","READ","PEER","READ",.array~of("request_id","object_id","digest","offset","max_bytes"))
config~action("STORAGE.ADMIN","storage-peer","CATALOGUE_LIST","CATALOGUE","CATALOGUELIST",.array~of("request_id","query","offset","limit","expected_revision","expected_zone_revision"))
config~action("STORAGE.ADMIN","storage-peer","CATALOGUE_LOCATE","CATALOGUE","CATALOGUELOCATE",.array~of("request_id","query"))
config~seal
call check config~bindRole("A1","ALICE","READER","TENANT:T1",earlier,.nil,"SERVICE"),"reader role"
call check config~bindRole("B1","BOB","ADMIN","TENANT:T1",earlier,.nil,"SERVICE"),"admin role"
gateway=.Package~new("GatewayFixture",.array~of("::class Gateway public","::method bad","use strict arg target","return target~applyClassification('tighten')"))
authService=config~start("STORAGE.ADMIN",.FixtureIdentity~new,.FixtureFactory~new(reg),.FixtureResolverFactory~new(commitHost),ring,accessAuthority,permissionAuthority,.array~of(gateway))
aliceAdmin=authService~session("alice","mcp")
bobAdmin=authService~session("bob","mcp")
alicePeer=authService~session("alice","storage-peer")
bobPeer=authService~session("bob","storage-peer")
call check .GatewayGuard~secureGateway(gateway),"gateway manager installed"
call gatewayDenied gateway~findClass("Gateway")~new,adminSurface
call check inbox~stage("tighten","CLASSIFY",.StorageZonePolicy~new(ref~objectId,ref~digest,"GB","verified"),1,expiry),"stage exact verified classification"
call check \aliceAdmin~available("classify",evidenceDetail("tighten")),"shared advisory denies reader"
call check bobAdmin~available("classify",evidenceDetail("tighten")),"shared advisory permits administrator"
out=aliceAdmin~invoke("classify",evidenceDetail("tighten"))
call check out~code=="METHOD_DENIED","reader cannot alter classification"
call check snapshot~revision=1,"denial leaves revision unchanged"
out=bobAdmin~invoke("classify",evidenceDetail("tighten"))
if \out~ok then say "DISPATCH" out~code
else say "CLASSIFY" out~value
call check out~ok & out~value=="CLASSIFICATION_COMMITTED","authorized administrator commits"
call check snapshot~revision=2 & authorityStore~load~zones~policy(ref)~countries=="GB","classification persisted"
call check commitHost~prepared>0,"actual Security continuation and Permission commit prepared"
noGate=.StorageZoneAdminSurface~new(sealer,capAuthority,snapshot,authorityStore,inbox)
call check noGate~applyClassification("none")=="COMMIT_AUTHORITY_REQUIRED","unconfigured commit authority denies"
testState=.StorageAuthoritySnapshot~new(2)
testState~zones~suspend; staged=testState~zones~canonicalState
oid=adminSurface~alchemyObjectId
commitHost~mode="DENY"
call check commitHost~capture("BOB",oid,"APPLYCLASSIFICATION","deny-proof")~ok,"synthetic origin ALLOW for commit permission test"
call check \commitGate~allowCommit(testState,oid,"APPLYCLASSIFICATION","deny-proof",staged),"current Permission deny blocks despite Security ALLOW"
commitHost~mode="BAD_STATE"
call check commitHost~capture("BOB",oid,"APPLYCLASSIFICATION","bad-state")~ok,"synthetic origin for state mismatch"
call check \commitGate~allowCommit(testState,oid,"APPLYCLASSIFICATION","bad-state",staged),"commit evidence mismatched state denied"
commitHost~mode="ALLOW"
call check commitHost~capture("BOB",oid,"APPLYCLASSIFICATION","fresh-proof")~ok,"synthetic origin for one-use commit"
call check commitGate~allowCommit(testState,oid,"APPLYCLASSIFICATION","fresh-proof",staged),"fresh exact synthetic commit approved"
call check \commitGate~allowCommit(testState,oid,"APPLYCLASSIFICATION","fresh-proof",staged),"commit continuation replay denied"
call check bobAdmin~invoke("classify",evidenceDetail("tighten"))~value=="EVIDENCE_DENIED","evidence replay denied"
call check inbox~stage("widen","CLASSIFY",.StorageZonePolicy~new(ref~objectId,ref~digest,"GLOBAL","verified"),2,expiry),"stage proposed widening"
call check bobAdmin~invoke("classify",evidenceDetail("widen"))~value=="ZONE_WIDENING_DENIED","admin cannot widen"
call check inbox~stage("wrong","CLASSIFY",.StorageZonePolicy~new(ref~objectId,"wrong","GB","verified"),2,expiry),"stage mismatched digest"
call check bobAdmin~invoke("classify",evidenceDetail("wrong"))~value=="OBJECT_IDENTITY_DENIED","digest mismatch denied"
call check \inbox~stage("expired","ATTEST",.StorageZoneEndpoint~new("PROVIDER:source","GB","expired"),2,expiry),"non-expiring evidence refused"
ingress=.StoragePeerSecuredIngress~new(alicePeer,"A","B")
request=.StoragePeerCodec~newRequest("1","A","B","READ",ref,0,8)
out=ingress~handleFrom("A",request)
call check out["status"]=="OK" & out["payload"]["data_hex"]==c2x("01234567"),"permission plus zone admit peer bytes"
catalogReq=.StoragePeerCodec~newRequest("catalog","A","B","CATALOGUE_LIST")
catalogAnswer=ingress~handleFrom("A",catalogReq)
call check catalogAnswer["status"]=="OK" & catalogAnswer["payload"]["items"]~items=1,"secured catalogue projection"
call check catalogAnswer["payload"]["items"][1]["id"]==ref~objectId,"catalogue projected exact ref"
call check .StoragePeerSecuredIngress~new(bobPeer,"A","B")~handleFrom("A",catalogReq)["code"]=="METHOD_DENIED","admin scope cannot read catalogue"
legacy=request~copy; legacy["schema"]="storage.fabric.peer.request/1"
call check ingress~handleFrom("A",legacy)["code"]=="CONTRACT_MISMATCH","legacy wire downgrade denied"
call check ingress~handleFrom("C",request)["code"]=="PEER_IDENTITY_MISMATCH","forged peer denied"
wrongPeer=.StoragePeerCodec~newRequest("bad-bind","C","B","READ",ref,0,8)
call check .StoragePeerSecuredIngress~new(alicePeer,"C","B")~handleFrom("C",wrongPeer)["code"]=="SECURED_RESPONSE_MISMATCH","misbound host peer projection denied"
out=.StoragePeerSecuredIngress~new(bobPeer,"A","B")~handleFrom("A",request)
call check out["code"]=="METHOD_DENIED","zone admin not a peer reader"
other=.StoragePeerCodec~newRequest("2","A","B","READ",.StorageRef~new("another",ref~digest),0,8)
call check ingress~handleFrom("A",other)["code"]=="RESOURCE_MISMATCH","resource substitution denied"
call check inbox~stage("stale","CLASSIFY",.StorageZonePolicy~new(ref~objectId,ref~digest,"GB","stale"),1,expiry),"stage stale revision"
call check bobAdmin~invoke("classify",evidenceDetail("stale"))~value=="EVIDENCE_DENIED","stale authority revision denied"
call check inbox~stage("US","ATTEST",.StorageZoneEndpoint~new("PROVIDER:source","US","attested",expiry),2,expiry),"stage provider move"
call check bobAdmin~invoke("attest",evidenceDetail("US"))~value=="ENDPOINT_COMMITTED","attestation committed"
call check ingress~handleFrom("A",request)["code"]=="ZONE_FORBIDDEN","authorized reader cannot read US backing source"
call check authorityStore~load~zones~endpoint("PROVIDER:source")~expiresAt=expiry,"expiry persisted"
catalogAnswer=ingress~handleFrom("A",catalogReq)
call check catalogAnswer["status"]=="OK" & catalogAnswer["payload"]["items"]~items=0,"US catalogue backing source cannot leak metadata"
call check inbox~stage("revoke","REVOKE_ENDPOINT","PROVIDER:source",3,expiry),"revocation staged"
call check bobAdmin~invoke("revoke",evidenceDetail("revoke"))~value=="ENDPOINT_REVOKED","endpoint revoked"
call check ingress~handleFrom("A",request)["code"]=="ZONE_ENDPOINT_UNKNOWN","live route invalidated"
call check config~revokeRole("B1",.DateTime~new,"SERVICE"),"admin role revoked"
call check bobAdmin~invoke("revoke",evidenceDetail("revoke"))~code=="METHOD_DENIED","revoked role denied"
call check config~bindRole("B2","BOB","ADMIN","TENANT:T1",earlier,.nil,"SERVICE"),"restore fixture admin for fresh commit test"
staleSnapshot=authorityStore~load
commitHost~mode="HOLD"
call check inbox~stage("held","ATTEST",.StorageZoneEndpoint~new("PROVIDER:source","GB","verified",expiry),4,expiry),"stage new valid endpoint"
call check bobAdmin~invoke("attest",evidenceDetail("held"))~value=="COMMIT_REVALIDATION_DENIED","fresh Security HOLD blocks irreversible commit after invocation ALLOW"
call check authorityStore~hasPending,"failed commit leaves pending fence"
call check snapshot~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_POLICY_MISSING","live guard quarantined"
call check snapshot~revision=4,"no commit publication on HOLD"
call check authorityStore~load~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_POLICY_MISSING","interrupted update restart fails closed"
call check snapshot~zones~check(ref,.array~of("NODE:A"))~code=="ZONE_POLICY_MISSING","live fence survives recovery probe"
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
::routine evidenceDetail
  use strict arg id
  d=.directory~new; d["evidence_id"]=id
  return d
::class FixtureCatalogueSource
::attribute snapshot get
::method init
  expose snapshot
  use strict arg snapshot
::method refresh
  return .true
::method objects
  expose snapshot
  return snapshot~catalogue~all
::method lookup
  expose snapshot
  use strict arg id
  d=.directory~new; d["object"]=snapshot~catalogue~get(id)
  d["ok"]=(d["object"]<>.nil); d["code"]="NOT_FOUND"
  return d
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
::method init
  expose host
  use strict arg host
::method forPrincipal
  expose host
  use strict arg p,d
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new("SNAP",p,now)~seal
  framework = .SecurityPolicyFramework~new("SECURITY","1",now - .TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  return .FixtureResolver~new(p,snapshot,framework,host)
::class FixtureResolver
::method init
  expose p snapshot framework host
  use strict arg p,snapshot,framework,host
::method assessmentFor
  expose p snapshot framework host
  use strict arg principal,obj,methodName,args,info
  if p \== principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  if obj~class~id~upper=="STORAGEZONEADMINSURFACE" then return host~capture(p,obj~alchemyObjectId,methodName,args[1])
  action = .SecurityActionSurface~new("INVOKE",p,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",obj~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)

/* Synthetic host evidence resolver for qualification. Origin comes from
 * the actual invocation's Security Effect resolver; commit facts use a new
 * Security snapshot and actual PermissionPolicy. No fixture accesses live
 * estate roles or physical geography. */
::class FixtureCommitHost
::attribute mode
::attribute prepared get
::method init
  expose mode prepared origins counter invPolicy contPolicy
  mode="ALLOW"; prepared=0; counter=0; origins=.table~new
  invPolicy=.SecurityInvocationPolicy~new("STORAGE-METHOD","1",30,5,.true,.true,.true,"SECURITY","RISK")~seal
  contPolicy=.SecurityContinuationPolicy~new("STORAGE-COMMIT","1",300,10,5,.true,.true,.true,"SECURITY","RISK")~seal
::method framework private
  use strict arg now
  p=.SecurityPolicyFramework~new("STORAGE-COMMIT","1",now-.SecurityCanonical~timeSpanSeconds(60),.nil,"SECURITY","RISK")
  hold=.SecurityPolicyRule~new("HOLD-COMMIT",100,"METHOD_INVOCATION","HOLD","new security evidence blocks commit")
  hold~addCriterion("SECURITY_PHASE","EQ","COMMIT")
  hold~requireFinding("ACCOUNT_TAKEOVER_CONFIRMED")
  p~addRule(hold~seal)
  return p~seal
::method capture
  expose origins counter invPolicy
  use strict arg principal,objectId,methodName,evidenceId
  now=.DateTime~new; counter+=1
  argId=.StorageZoneCommitGate~argumentIdentity(methodName,evidenceId)
  context="SESSION:"||principal||":STORAGE.ADMIN"
  iv=.SecurityInvocationEvidence~new("START:"||counter,argId,context,now)~seal
  action=.SecurityMethodActionFactory~createInvocation("START:"||counter,principal,objectId,"STORAGEZONEADMINSURFACE",methodName,iv,now,"HIGH")~value~seal
  assessmentResult=.SecurityEffectEngine~new~evaluate(action,.SecuritySnapshot~new("ORIGIN:"||counter,principal,now)~seal,self~framework(now))
  if \assessmentResult~ok then return assessmentResult
  bound=.SecurityPermissionBindingFactory~fromInvocationAssessment(assessmentResult~value)~value
  validation=.SecurityInvocationGuard~new~validate(bound,iv,invPolicy,now)
  if \validation~ok then return validation
  origins[objectId||":"||methodName||":"||evidenceId]=validation~value
  return assessmentResult
::method commitFacts
  expose origins counter invPolicy contPolicy mode prepared
  use strict arg objectId,methodName,evidenceId,operation,intent,state
  origin=origins~remove(objectId||":"||methodName||":"||evidenceId)
  if origin==.nil then return .nil
  binding=origin~binding; context=binding~contextIdentity
  now=.DateTime~new
  cont=.SecurityContinuationFactory~open(origin,"CONT:"||counter,"EXECUTION:"||counter,operation,intent,context,now)~value
  ceState=state; if mode=="BAD_STATE" then ceState="mismatched"
  ce=.SecurityCommitEvidence~new("CE:"||counter,cont~semanticIdentity,operation,ceState,context,now)~seal
  ci=.SecurityInvocationEvidence~new("COMMIT:"||counter,state,context,now)~seal
  ca=.SecurityCommitActionFactory~createInvocation("COMMIT:"||counter,cont,ce,objectId,"STORAGEZONEADMINSURFACE","COMMITZONING",ci,now,"HIGH")~value~seal
  snap=.SecuritySnapshot~new("COMMIT:"||counter,binding~subjectId,now)
  if mode=="HOLD" then snap~addFinding(.SecurityFinding~new("TAKEOVER:"||counter,"ACCOUNT_TAKEOVER_CONFIRMED","CONCERN",binding~subjectId,100,now-.SecurityCanonical~timeSpanSeconds(1),now+.SecurityCanonical~timeSpanSeconds(120),"fixture","SECURITY_EFFECT")~seal)
  ass=.SecurityEffectEngine~new~evaluate(ca,snap~seal,self~framework(now))~value
  policy=.PermissionPolicy~new("STORAGE-COMMIT","1","DENY",now-.SecurityCanonical~timeSpanSeconds(60),.nil,"SECURITY","RISK")
  if mode\=="DENY" & binding~subjectId=="BOB" then policy~addRule(.PermissionRule~new("COMMIT",100,"ALLOW",binding~subjectId,objectId,"STORAGEZONEADMINSURFACE","COMMITZONING","ALLOW","*","")~seal)
  f=.directory~new
  f["origin_binding"]=binding; f["continuation"]=cont; f["commit_evidence"]=ce; f["assessment"]=ass; f["invocation"]=ci
  f["invocation_policy"]=invPolicy; f["continuation_policy"]=contPolicy; f["context"]=context; f["permission_policy"]=policy~seal
  prepared+=1
  return f
::requires "StorageZoneSecured.cls"
::requires "ApplicationAuthorization.cls"
::requires "AlchemyObject.cls"
