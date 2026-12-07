/* Architecture Tom Dyer; coding ChatGPT. Synthetic bytes and endpoint evidence. */
numeric digits 30
ref=.StorageRef~new("restricted","sha256:"||copies("a",64))
book=.StorageZoneBook~new
p=.StorageZonePolicy~new(ref~objectId,ref~digest,.StorageZoneCountries~euUk,"authority-001")
book~putPolicy(p)
book~putEndpoint(.StorageZoneEndpoint~new("NODE:uk","GB","attest-uk",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("NODE:eu","DE","attest-eu",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("NODE:us","US","attest-us",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:euuk","GB DE","attest-route",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("ROUTE:via-us","GB US DE","attest-route-us",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:uk","GB","provider-uk",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:eu","DE","provider-eu",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:us","US","provider-us",(.DateTime~new~ticks+3600)))
book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:multiregion","GB US","provider-multi",(.DateTime~new~ticks+3600)))
call expect book~check(ref,.array~of("NODE:uk","NODE:eu","ROUTE:euuk"))~allowed,"UK-EU permitted"
call expect book~check(ref,.array~of("NODE:us"))~code="ZONE_FORBIDDEN","US node denied"
call expect book~check(ref,.array~of("ROUTE:via-us"))~code="ZONE_FORBIDDEN","US transit denied"
call expect book~check(ref,.array~of("PROVIDER:multiregion"))~code="ZONE_FORBIDDEN","mixed-region provider denied"
call expect book~check(ref,.array~of("NODE:unknown"))~code="ZONE_ENDPOINT_UNKNOWN","unknown endpoint denied"
call expect book~check(ref,.array~new)~code="ZONE_ROUTE_MISSING","empty route denied"
call expect book~check(.StorageRef~new("unknown",ref~digest),.array~of("NODE:uk"))~code="ZONE_POLICY_MISSING","unclassified denied"
call expect book~check(.StorageRef~new(ref~objectId,"mismatch"),.array~of("NODE:uk"))~code="ZONE_POLICY_MISSING","substituted digest denied"
ukPolicy=.StorageZonePolicy~new("uk",ref~digest,"GB","uk-only")
derived=.StorageZonePolicy~derive("output",ref~digest,.array~of(p,ukPolicy),"derived")
call expect derived~countries="GB","derived output inherits strongest restriction"
book~putPolicy(derived)
call expect book~check(.StorageRef~new("output",ref~digest),.array~of("NODE:eu"))~code="ZONE_FORBIDDEN","derived output cannot escape"
globalPolicy=.StorageZonePolicy~new("global",ref~digest,"GLOBAL","explicit-global")
book~putPolicy(globalPolicy)
call expect book~check(.StorageRef~new("global",ref~digest),.array~of("NODE:us"))~allowed,"explicit global allowed"
call expect book~check(.StorageRef~new("global",ref~digest),.array~of("NODE:missing"))~code="ZONE_ENDPOINT_UNKNOWN","global still requires evidence"
book~putEndpoint(.StorageZoneEndpoint~new("NODE:expired","GB","expired",1))
book~putEndpoint(.StorageZoneEndpoint~new("NODE:legacy","GB","legacy"))
call expect book~check(ref,.array~of("NODE:expired"))~code="ZONE_ENDPOINT_EXPIRED","expired attestation denied"
call expect book~check(ref,.array~of("NODE:legacy"))~code="ZONE_ENDPOINT_EXPIRED","legacy undated endpoint denied"
/* The persisted policy/attestation book is an authority snapshot, not an EA. */
root=SysTempFileName("/tmp/storage-zones-??????")
call SysMkDir root
snap=.StorageAuthoritySnapshot~new
do policy over book~allPolicies
  snap~zones~putPolicy(policy)
end
do endpoint over book~allEndpoints
  snap~zones~putEndpoint(endpoint)
end
store=.StorageAuthorityStore~new(root)
call expect store~save(snap)=1,"persist authority"
restored=store~load
call expect restored~zones~check(ref,.array~of("NODE:uk","NODE:eu"))~allowed,"restart allows known compliant endpoints"
call expect restored~zones~check(ref,.array~of("NODE:us"))~code="ZONE_FORBIDDEN","restart preserves prohibition"
book=restored~zones
obj=.StorageObject~new(ref,"test",10)
uk=.StorageLocation~new("uk","uk-path","","AVAILABLE","",.true,"verified","SAFE","STABLE","uk","vendor1","site1","domain1")
us=.StorageLocation~new("us","us-path","","AVAILABLE","",.true,"verified","SAFE","STABLE","us","vendor2","site2","domain2")
obj~addLocation(uk)
obj~addLocation(us)
replica=.StorageReplicaPolicy~new(book)
call expect replica~durableReplicaCount(obj)=1,"forbidden copy not counted"
call expect \replica~safeToEvict(obj,uk),"forbidden copy cannot license eviction of compliant replica"
call expect \replica~assess(obj,.StorageReplicaRequirement~new(2,2))~satisfied,"wrong zone cannot satisfy diversity"
/* Source/target exact identities checked, revocation before resume or commit. */
guard=.StorageZoneTransferGuard~new(book,ref,.array~of("PROVIDER:uk","NODE:uk","PROVIDER:eu","ROUTE:euuk"))
transfer=.StorageTransfer~new("transfer",ref,uk,"eu","dest",10,guard)
call expect transfer~zoneDecision~allowed,"complete transfer route"
bad=.StorageTransfer~new("bad",ref,uk,"us","dest",10,guard)
call expect bad~zoneDecision~code="ZONE_TARGET_MISMATCH","guard cannot be used with different destination"
call expect transfer~begin,"governed transfer begins"
call expect transfer~progress(10),"copy progress"
call expect transfer~copied,"copied"
call expect transfer~verify("verified"),"verified"
book~removeEndpoint("ROUTE:euuk")
call expect \transfer~commit,"revoked route blocks commit"
/* Authenticated peer denies data and metadata before any source is opened. */
routes=.table~new
routes["us"]=.array~of("ROUTE:via-us")
routes["eu"]=.array~of("ROUTE:euuk")
svc=.StoragePeerService~new("uk",.nil,128,book,routes)
req=.StoragePeerCodec~newRequest("r1","us","uk",.StoragePeerOperation~STAT,ref)
r=svc~handleFrom("us",req)
call expect r["code"]="ZONE_FORBIDDEN","authenticated US peer denied"
call expect svc~handleFrom("eu",req)["code"]="PEER_IDENTITY_MISMATCH","forged peer identity rejected"
req=.StoragePeerCodec~newRequest("r2","eu","uk",.StoragePeerOperation~READ,ref)
call expect svc~handleFrom("eu",req)["code"]="ZONE_ENDPOINT_UNKNOWN","revoked route blocks peer read"
unguarded=.StoragePeerService~new("uk")
call expect unguarded~handleFrom("eu",req)["code"]="ZONE_AUTHORITY_REQUIRED","missing authority fails closed"
/* Placement: even abundant capacity may not overcome legal eligibility. */
wm=.StorageWorkspaceManager~new
wm~registerPool(.StoragePool~new("uspool","us","/tmp","usd",.StoragePoolMode~WORKSPACE,0,"us"))
wm~observeCapacity(.StorageCapacityObservation~new("usd",10000,10000))
book~putEndpoint(.StorageZoneEndpoint~new("WORKSPACE:uspool","US","test",(.DateTime~new~ticks+3600)))
placed=.StoragePlacementAdvisor~new(book)~assessCandidate("us",.array~of(obj),1,0,0,wm)
call expect \placed~feasible,"US placement denied despite sufficient space"
wm~registerPool(.StoragePool~new("ukpool","uk","/tmp","ukd",.StoragePoolMode~WORKSPACE,0,"uk"))
wm~observeCapacity(.StorageCapacityObservation~new("ukd",10000,10000))
book~putEndpoint(.StorageZoneEndpoint~new("WORKSPACE:ukpool","GB","test",(.DateTime~new~ticks+3600)))
placed=.StoragePlacementAdvisor~new(book)~assessCandidate("uk",.array~of(obj),1,0,0,wm)
call expect placed~feasible,"UK placement allowed with admitted pool"
/* Revoked checkpoint is rejected before source/sink are contacted. */
engine=.StorageResumableTransferEngine~new(2)
pending=.StorageTransfer~new("pending",ref,uk,"eu","dest",10,guard)
run=engine~copy(pending,.Object~new,.Object~new)
call expect run~status="FAILED","revoked transfer fails before byte source is queried"
ungoverned=.StorageTransfer~new("ungoverned",ref,uk,"eu","dest",10)
call expect \ungoverned~begin,"unguarded transfer begin denied"
run=engine~copy(ungoverned,.Object~new,.Object~new)
call expect run~failure="ZONE_AUTHORITY_REQUIRED","unguarded streaming denied before any I/O"
/* A torn newer authority must not resurrect earlier residency rights. */
call expect store~save(restored)=2,"second authority revision"
call SysFileDelete root||"/authority.a"
fallback=store~load
call expect fallback<>.nil,"previous catalogue remains recoverable"
call expect fallback~zones~check(ref,.array~of("NODE:uk"))~code="ZONE_POLICY_MISSING","fallback quarantines old zoning rights"
/* Clean synthetic local fixture only. */
call SysFileDelete root||"/CURRENT"
call SysFileDelete root||"/authority.a"
call SysFileDelete root||"/catalogue.a"
call SysFileDelete root||"/authority.b"
call SysFileDelete root||"/catalogue.b"
call SysRmDir root
say "PASS data zoning: persistence, inheritance, routes, replica safety, revocation, peer admission"
exit 0
expect: procedure
  use strict arg truth,label
  if \truth then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return
::requires "StorageFabric.cls"
::requires "StorageAuthority.cls"
::requires "StoragePeer.cls"
::requires "StorageStreaming.cls"
