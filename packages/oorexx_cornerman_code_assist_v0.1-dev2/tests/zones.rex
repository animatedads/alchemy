/* Executable contract: real ApplicationAuthorization and shared zone book.
 * Synthetic trusted identities/routes, production gate, no live deployment.
 * Identity/effect adapter shape follows Secured Dispatch dev6 test_zonal_authorization.
 * Architecture: Tom Dyer; Code: ChatGPT. */
call check .GatewayGuard~probe,"Z02 security manager observed"
sh=.CaSlamRegistry~scan("tests/precision","Fixture","Fixture-line",1,"fixture:sealed-REQ-00008455")
raw=sh~asText
idx=.CaTenantIndex~new("T1","G1",.array~of(raw))
idx2=.CaTenantIndex~new("T1","G2",.array~of(raw))
idx3=.CaTenantIndex~new("T2","G1",.array~of(raw))
changed=.CaTenantIndex~new("T1","G1",.array~of(raw~changestr("fixture:sealed-REQ-00008455","fixture:changed")))
call check idx~digest~length==64 & idx~digest\==idx2~digest & idx~digest\==idx3~digest & idx~digest\==changed~digest,"Z01 digest binds tenant, generation and exact bytes"

now=.DateTime~new; earlier=now-.TimeSpan~new(0,0,0,2)
ring=.CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing=.CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permAuth=.PermissionAuthority~new
sealer=.AlchemyMacSealer~new(ring)
capAuth=.AlchemyCapabilityAuthority~new(ring)
surface=.CaQuerySurface~new(sealer,capAuth,idx)
reg=.SecuredSurfaceRegistry~new
reg~admit("INDEX",surface,"TENANT:T1",.CaQuerySurface~SURFACEMETHODS)
reg~seal
zone=.CaTestZone~new(idx,surface)
cfg=.AuthorizationConfiguration~new("CODEASSIST","1","SERVICE","APPROVER",earlier,.nil,.nil,zone)
cfg~defineDomain("CODEASSIST.MCP","GLOBAL")
.CaQueryRoutes~install(cfg,"CODEASSIST.MCP","mcp","INDEX")
cfg~defineRole("READER","1","Code reader","GLOBAL")~grant("READER","READ",100,"ALLOW","CAQUERYSURFACE","*")
cfg~entryRule("CODEASSIST.MCP","ENTRY",100,"ALLOW")
cfg~seal
call check cfg~bindRole("B1","ALICE","READER","TENANT:T1",earlier,.nil,"SERVICE","GLOBAL"),"Z02 tenant-scoped authorization"
call check cfg~bindRole("B2","BOB","READER","TENANT:T2",earlier,.nil,"SERVICE","GLOBAL"),"Z06 other-tenant binding"
gatewayPackage=.Package~new("CaGatewayTest",.array~of("::class Gateway public","::method bad"," use strict arg target"," return target~stats"))
service=cfg~start("CODEASSIST.MCP",.CaTestIdentity~new,.CaTestFactory~new(reg),.CaTestResolverFactory~new,ring,accessAuthority,permAuth,.array~of(gatewayPackage))
alice=service~session("alice","mcp"); bob=service~session("bob","mcp"); bad=service~session("invalid","mcp")
detail=.directory~new
detail["selector"]="Fixture.Target.dispatch"; detail["limit"]="2"; detail["depth"]="1"
detail["country"]="US"; detail["tenant"]="T2"; detail["digest"]=copies("0",64)
r=alice~invoke("codeassist.impact",detail)
call check r~ok,"Z03 existing ApplicationAuthorization accepted the pinned GB index"
v=r~value
call check v["PROVEN"]==2 & v["ROWS"]~items==2 & v["ROWS"][1]["EVIDENCE"]=="PROVEN_SOURCE_PATH","Z03 same two proof-tier findings, not caller-supplied tenant/digest"
call check alice~invoke("codeassist.stats",.table~new)~ok,"Z02 distinct STATS action"
call check alice~invoke("codeassist.lookup",detail)~ok,"Z02 distinct LOOKUP action"
call check alice~invoke("codeassist.outbound",detail)~ok,"Z02 distinct OUTBOUND action"
detail["component"]="Fixture"
call check alice~invoke("codeassist.entrypoints",detail)~ok,"Z02 distinct ENTRYPOINTS action"
call check alice~invoke("codeassist.dependencies",detail)~ok,"Z02 distinct DEPENDENCIES action"
zone~route("US")
r=alice~invoke("codeassist.impact",detail)
call check \r~ok & r~code=="ZONE_DENIED","Z04 US route denied without query result"
zone~route("GB")
zone~dataMode("BAD")
r=alice~invoke("codeassist.impact",detail)
call check \r~ok & r~code=="ZONE_DENIED","Z05 digest mismatch denied"
zone~dataMode("MISSING")
r=alice~invoke("codeassist.stats",.table~new)
call check \r~ok & r~code=="ZONE_DENIED","Z05 missing data record denies even STATS"
zone~dataMode("GOOD")
call check \bob~invoke("codeassist.impact",detail)~ok,"Z06 other tenant cannot query"
call check bad~invoke("codeassist.impact",detail)~code=="AUTHENTICATION_REQUIRED","Z06 invalid credential denied"
g=gatewayPackage~findClass("Gateway")~new
call directDenied g,surface
say "PASS Code-Assist zone authorization"
exit 0
check:
  use arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return
directDenied: procedure
  use arg g,surface
  signal on syntax name caught
  r=g~bad(surface)
  signal off syntax
  say "FAIL direct protected send"
  exit 1
caught:
  if condition("O")["CODE"]\=="98.948" then raise propagate
  say "PASS Z06 direct gateway protected query denied"
  return

::class CaTestIdentity
::method resolve
  use strict arg credential,domain
  if credential\=="alice" & credential\=="bob" then return .nil
  d=.directory~new; d["PRINCIPAL"]=credential~upper; d["APPLICATION"]=domain
  attrs=.directory~new; attrs["ACCOUNT_STATE"]="ACTIVE"; d["ATTRIBUTES"]=attrs
  return d
::class CaTestFactory
::method init
  expose reg
  use strict arg reg
::method forPrincipal
  expose reg
  use strict arg p,d
  return reg
::class CaTestResolverFactory
::method forPrincipal
  use strict arg p,d
  now=.DateTime~new
  snapshot=.SecuritySnapshot~new("SNAP",p,now)~seal
  framework=.SecurityPolicyFramework~new("SECURITY","1",now-.TimeSpan~new(0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  return .CaTestResolver~new(p,snapshot,framework)
::class CaTestResolver
::method init
  expose p snapshot framework
  use strict arg p,snapshot,framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal,obj,methodName,args,info
  if p\==principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action=.SecurityActionSurface~new("INVOKE",p,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",obj~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)

::class CaTestZone
::method init
  expose book idx surface routeCountry mode
  use strict arg idx,surface
  book=.StorageZoneBook~new
  numeric digits 30
  expiry=.DateTime~new~ticks+600
  do country over .array~of("GB","US")
    do kind over .array~of("NODE","ROUTE","PROVIDER","WORKSPACE","RECIPIENT")
      book~putEndpoint(.StorageZoneEndpoint~new(kind||":"||country,country,"fixture:"||kind||":"||country,expiry))
    end
  end
  idx~register(book,"GB","FIXTURE:CODEASSIST")
  routeCountry="GB"; mode="GOOD"
::method zoneBook
  expose book
  return book
::method route
  expose routeCountry
  use strict arg routeCountry
::method dataMode
  expose mode
  use strict arg mode
::method contextFor
  expose idx surface routeCountry mode
  use strict arg credential,principal,domain,door,action,target,methodName,args
  if target\==surface then return .nil
  e=.directory~new; now=.DateTime~new
  e["VERIFIED"]=.true; e["FROM"]=now-.TimeSpan~new(0,0,0,5); e["UNTIL"]=now+.TimeSpan~new(0,0,0,5)
  e["PRINCIPAL"]=principal; e["DOMAIN"]=domain; e["FRONT_DOOR"]=door; e["ACTION"]=action
  e["OBJECT_ID"]=target~alchemyObjectId; e["METHOD"]=methodName
  e["REVISION"]="FIXTURE:1"; e["WORKGROUP"]="WORKGROUP:CODEASSIST"; e["PROFILE"]="PROFILE:FIXTURE"
  ingress="RECIPIENT:"||routeCountry; node="NODE:"||routeCountry; route="ROUTE:"||routeCountry
  e["INGRESS_ENDPOINT"]=ingress; e["EXECUTION_ENDPOINT"]=node
  e["INGRESS_FOOTPRINT"]=.array~of(ingress)
  e["EXECUTION_FOOTPRINT"]=.array~of(node,"PROVIDER:"||routeCountry,"WORKSPACE:"||routeCountry)
  e["FORWARD_ROUTE"]=.array~of(ingress,route,node); e["REVERSE_ROUTE"]=.array~of(node,route,ingress)
  e["DATA"]=.array~new
  if mode=="MISSING" then return e
  ref=idx~dataRef
  if mode=="BAD" then ref=.CaIndexRef~new(ref~objectId,copies("0",64))
  d=.directory~new; d["REF"]=ref; d["SOURCE_ENDPOINT"]=node
  d["SOURCE_FOOTPRINT"]=e["EXECUTION_FOOTPRINT"]~copy
  d["FORWARD_ROUTE"]=.array~of(node); d["REVERSE_ROUTE"]=.array~of(node)
  e["DATA"]~append(d)
  return e
::requires "CodeAssistAuthorization.cls"
