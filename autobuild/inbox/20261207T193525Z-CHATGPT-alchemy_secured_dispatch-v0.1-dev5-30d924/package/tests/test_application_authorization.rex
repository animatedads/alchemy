call check .GatewayGuard~probe,"RB07 package-level gateway manager observed"
now = .DateTime~new
earlier = now - .TimeSpan~new(0,0,0,0,2)
ring = .CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing = .CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority = .PermissionAuthority~new
sealer = .AlchemyMacSealer~new(ring)
capAuthority = .AlchemyCapabilityAuthority~new(ring)
state = .directory~new
state["DROPS"] = 0
state["CONFIRMS"] = 0
tenant = .TenantSurface~new(sealer,capAuthority,state)
other = .TenantSurface~new(sealer,capAuthority,.directory~new)
userSurface = .UserSurface~new(sealer,capAuthority,state)
reg = .SecuredSurfaceRegistry~new
reg~admit("TENANT",tenant,"TENANT:T1",.array~of("READ","DROP"))
reg~admit("OTHER",other,"TENANT:T2",.array~of("READ","DROP"))
reg~admit("USER",userSurface,"TENANT:T1",.array~of("CONFIRM"))
reg~requireCapability("USER","CONFIRM","CONFIRM_USER")
reg~seal
config = .AuthorizationConfiguration~new("CORNERMAN","2","SERVICE","SERVICE",earlier,.nil,.nil,.nil,.true)
config~defineDomain("CORNERMAN.MCP")~allowSurface("CORNERMAN.MCP","TENANTSURFACE","*")
config~defineDomain("CORNERMAN.WEB")~allowSurface("CORNERMAN.WEB","TENANTSURFACE","*")~allowSurface("CORNERMAN.WEB","USERSURFACE","*")
config~defineDomain("CORNERMAN.SMTP")~allowSurface("CORNERMAN.SMTP","TENANTSURFACE","READ")
config~defineRole("READER","1","read only")~grant("READER","READ",100,"ALLOW","TENANTSURFACE","READ","TENANT:{TENANT}")
config~defineRole("ADMIN","1","tenant admin")~grant("ADMIN","TENANT",100,"ALLOW","TENANTSURFACE","*","TENANT:{TENANT}")~grant("ADMIN","USER",100,"ALLOW","USERSURFACE","*","TENANT:{TENANT}")
config~defineRole("LIMITED","1","explicit deny")~grant("LIMITED","DENY",999,"DENY","TENANTSURFACE","DROP","*")
do d over .array~of("CORNERMAN.MCP","CORNERMAN.WEB","CORNERMAN.SMTP")
  config~entryRule(d,d||":ACTIVE",100,"ALLOW")
end
oidFields = .array~of("oid")
config~action("CORNERMAN.WEB","wire","READ","TENANT","READ",oidFields)
config~action("CORNERMAN.WEB","wire","DROP","TENANT","DROP",oidFields)
config~action("CORNERMAN.MCP","mcp","read","TENANT","READ",oidFields)
config~action("CORNERMAN.MCP","mcp","drop","TENANT","DROP",oidFields)
config~action("CORNERMAN.MCP","mcp","other","OTHER","DROP",oidFields)
config~action("CORNERMAN.MCP","mcp","confirm","USER","CONFIRM",.array~of("ticket"))
config~action("CORNERMAN.WEB","wire","CONFIRM","USER","CONFIRM",.array~of("ticket"))
config~action("CORNERMAN.SMTP","smtp","READ","TENANT","READ",oidFields)
oidFields[1] = "mutated"
call rejectDuplicate config
call rejectUnknownDomain config
call rejectEntryState config
config~seal
call rejectMutation config
call check config~bindRole("A1","ALICE","READER","TENANT:T1",earlier,.nil,"SERVICE"),"reader binding via configuration"
call check config~bindRole("B1","BOB","ADMIN","TENANT:T1",earlier,.nil,"SERVICE"),"admin binding via configuration"
call check \config~bindRole("BAD","ALICE","UNKNOWN","TENANT:T1",earlier,.nil,"SERVICE"),"unknown role rejected centrally"
call check \config~bindRole("A1","ALICE","ADMIN","TENANT:T1",earlier,.nil,"SERVICE"),"duplicate binding rejected centrally"
identities = .FixtureIdentity~new
factory = .FixtureFactory~new(reg)
resolverFactory = .FixtureResolverFactory~new
gatewayPackage = .Package~new("GatewayFixture",.array~of("::class Gateway public","::method bad"," use strict arg target"," return target~drop('12345')","::method approved"," use strict arg dispatcher"," return dispatcher~dispatch('alice','mcp','read',.array~of('12345'))"))
broker = .CapabilityTicketBroker~new(capAuthority)
mcpService = config~start("CORNERMAN.MCP",identities,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
webService = config~start("CORNERMAN.WEB",identities,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
smtpService = config~start("CORNERMAN.SMTP",identities,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
mi = mcpService~session("alice","mcp")
wi = webService~session("alice","wire")
mb = mcpService~session("bob","mcp")
wb = webService~session("bob","wire")
si = smtpService~session("bob","smtp")
ii = mcpService~session("invalid","mcp")
call rejectDoor mcpService
call rejectIngressMutation mi
detail = .table~new
detail["oid"] = "12345"
detail["principal"] = "BOB"
detail["roles"] = "ADMIN"
detail["method"] = "DROP"
detail["domain"] = "CORNERMAN.WEB"
detail["scope"] = "TENANT:T2"
payload = .table~new
payload["detail"] = detail
wv = .WireUIView~new("V","root")
wp = .WireUIProjection~new
wa = .WireUISecuredApplication~new("app","sid","ap",wv,wp,wi)
visibility = .WireSecuredVisibilityPolicy~new(wi)
payload["action"] = "READ"
call check visibility~allows(wa,payload),"Wire visibility calls central query"
payload["action"] = "DROP"
call check \visibility~allows(wa,payload),"Wire visibility denied by central query"
out = mi~query("read",detail)
call check out~ok & out~code == "ADVISORY_ALLOW","structured allow via same authority"
call check mi~available("read",detail),"boolean projection of central query"
call check mi~toolsCall("read",detail)~value == "record:12345","MCP shared route and argument mapping; original field map copied"
call check wa~dispatchSemanticAction("READ",payload)~ok,"Wire shared route and argument mapping"
call check mi~query("drop",detail)~code == "ADVISORY_DENY","structured deny despite forged principal, role and method"
call check mi~toolsCall("drop",detail)~code == "METHOD_DENIED","MCP execution independently enforced"
call check wa~dispatchSemanticAction("DROP",payload)~code == "METHOD_DENIED","Wire execution independently enforced"
call check state["DROPS"] == 0,"query and denied execution never enter drop"
call check mi~query("DROP",detail)~code == "UNKNOWN_ACTION","raw method not route"
call check mi~query("read",.table~new)~code == "INVALID_DETAIL","missing field denies query"
call check mi~invoke("read",.table~new)~code == "INVALID_DETAIL","missing field denies invocation"
call check ii~query("read",detail)~code == "AUTHENTICATION_REQUIRED","structured auth rejection"
call check mb~query("other",detail)~code == "ADVISORY_DENY","cross-tenant query rejected"
call check mb~invoke("other",detail)~code == "METHOD_DENIED","cross-tenant invoke rejected"
call check si~query("READ",detail)~ok & si~invoke("READ",detail)~ok,"same API for additional protocol"
call check si~query("DROP",detail)~code == "UNKNOWN_ACTION","protocol cannot select unconfigured method"
ticket = broker~issue("BOB",userSurface~alchemyObjectId,"CONFIRM","CONFIRM_USER")
capDetail = .table~new
capDetail["ticket"] = ticket
call check mb~query("confirm",capDetail)~code == "ADVISORY_DENY","domain ceiling enforced in query"
call check mb~invoke("confirm",capDetail)~code == "METHOD_DENIED","domain ceiling enforced at METHOD checkpoint"
call check wb~query("CONFIRM",.table~new)~code == "INVALID_DETAIL","missing capability field refused"
call check wi~query("CONFIRM",capDetail)~code == "CAPABILITY_REQUIRED","cross-subject capability query rejected"
call check wb~query("CONFIRM",capDetail)~ok & wb~query("CONFIRM",capDetail)~ok,"query doesn't consume capability"
call check state["CONFIRMS"] == 0,"query no sensitive body"
call check wb~invoke("CONFIRM",capDetail)~ok,"authorized capability accepted"
call check wb~query("CONFIRM",capDetail)~code == "CAPABILITY_REQUIRED","consumed ticket rejected by query"
call check wb~invoke("CONFIRM",capDetail)~code == "CAPABILITY_REQUIRED","consumed ticket rejected by invoke"
call check state["CONFIRMS"] == 1,"sensitive body exactly once"
call check mb~query("drop",detail)~ok,"admin initially allowed"
call check config~bindRole("B2","BOB","LIMITED","TENANT:T1",earlier,.nil,"SERVICE"),"deny role assigned"
call check mb~query("drop",detail)~code == "ADVISORY_DENY","higher priority DENY via existing permissions"
call check mb~invoke("drop",detail)~code == "METHOD_DENIED","same DENY enforced"
call check config~revokeRole("B2",.DateTime~new,"SERVICE"),"deny role revoked"
call check mb~query("drop",detail)~ok,"live revocation changes query"
call check mb~invoke("drop",detail)~ok,"live revocation changes actual method access"
call check state["DROPS"] == 1,"authorized body exactly once"
identities~suspend("BOB")
call check mb~query("drop",detail)~code == "ACCESS_DENIED","suspended account denied centrally"
call check mb~invoke("drop",detail)~code == "ACCESS_DENIED","suspended account cannot execute"
identities~omitAccountState("BOB")
call check mb~query("drop",detail)~code == "ACCESS_DENIED","missing account state denies query"
call check mb~invoke("drop",detail)~code == "ACCESS_DENIED","missing account state denies invocation"
identities~resume("BOB")
call check mb~query("drop",detail)~ok,"resumed account query"
call check config~revokeRole("B1",.DateTime~new,"SERVICE"),"admin revoked via configuration"
call check mb~invoke("drop",detail)~code == "METHOD_DENIED","previous allow query not reusable after revocation"
call check mb~query("drop",detail)~code == "ADVISORY_DENY","revocation reflected immediately in new query"
call check state["DROPS"] == 1,"no revoked/suspended body execution"
call check config~bindRole("B3","BOB","ADMIN","TENANT:T1",earlier,now,"SERVICE"),"expired grant stored"
call check mb~query("drop",detail)~code == "ADVISORY_DENY","expired role denied"
snapshot = config~bindingSnapshot
call check snapshot["BINDINGS"]~items == 4,"canonical role store snapshot"
snapshot["BINDINGS"][1]["ROLE"] = "ADMIN"
call check config~bindingSnapshot["BINDINGS"][1]["ROLE"] == "READER","snapshot detached"
events = mcpService~auditEvents
call check events~items > 0,"host audit available"
e = events[1]
call check e["PRINCIPAL"] == "ALICE" & e["DOMAIN"] == "CORNERMAN.MCP" & e["METHOD"] == "READ","audit subject/domain/method"
call check \e~hasIndex("ARGUMENTS"),"audit no raw args"
g = gatewayPackage~findClass("Gateway")~new
call gatewayDenied g,tenant
call check state["DROPS"] == 1,"gateway cannot bypass approved path"
call rejectPublic .BadSurface~new(sealer,capAuthority)
say "PASS test_application_authorization"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
gatewayDenied: procedure
  use strict arg g,target
  signal on syntax name gatewayCaught
  r = g~bad(target)
  signal off syntax
  raise syntax 88.900 array("FAIL direct gateway reached target")
gatewayCaught:
  if condition("O")["CODE"] \== "98.948" then raise propagate
  say "PASS RB07 direct gateway 98.948"
  return
rejectPublic: procedure
  use strict arg target
  signal on syntax name publicCaught
  r = .SecuredSurfaceRegistry~new~admit("BAD",target,"TENANT:T1",.array~of("GOOD"))
  signal off syntax
  raise syntax 88.900 array("FAIL public business surface admitted")
publicCaught:
  if condition("O")["CODE"] \== "98.948" then raise propagate
  say "PASS RB05 public business method rejected"
  return

rejectDuplicate: procedure
  use strict arg config
  signal on syntax name rejectDuplicateCaught
  config~action("CORNERMAN.WEB","wire","READ","TENANT","DROP")
  signal off syntax
  raise syntax 88.900 array("FAIL duplicate action")
rejectDuplicateCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  if condition("O")["MESSAGE"]~pos("Duplicate action") == 0 then raise propagate
  say "PASS duplicate action rejected"
  return
rejectUnknownDomain: procedure
  use strict arg config
  signal on syntax name rejectUnknownDomainCaught
  config~action("UNKNOWN","wire","X","TENANT","READ")
  signal off syntax
  raise syntax 88.900 array("FAIL unknown domain")
rejectUnknownDomainCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  if condition("O")["MESSAGE"]~pos("Unknown authorization domain") == 0 then raise propagate
  say "PASS unknown domain rejected"
  return
rejectEntryState: procedure
  use strict arg config
  signal on syntax name rejectEntryStateCaught
  attrs = .directory~new
  attrs["ACCOUNT_STATE"] = "*"
  config~entryRule("CORNERMAN.WEB","BAD",999,"ALLOW","*",attrs)
  signal off syntax
  raise syntax 88.900 array("FAIL weakened account state")
rejectEntryStateCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  if condition("O")["MESSAGE"]~pos("ALLOW requires ACTIVE account state") == 0 then raise propagate
  say "PASS weakened account state rejected"
  return
rejectMutation: procedure
  use strict arg config
  signal on syntax name rejectMutationCaught
  config~grant("ADMIN","BAD",999,"ALLOW","*","*")
  signal off syntax
  raise syntax 88.900 array("FAIL sealed rules altered")
rejectMutationCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  if condition("O")["MESSAGE"]~pos("Authorization configuration sealed") == 0 then raise propagate
  say "PASS sealed configuration immutable"
  return
rejectDoor: procedure
  use strict arg service
  signal on syntax name rejectDoorCaught
  s = service~session("alice","wire")
  signal off syntax
  raise syntax 88.900 array("FAIL cross-domain front door")
rejectDoorCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  if condition("O")["MESSAGE"]~pos("Front door not configured for this domain") == 0 then raise propagate
  say "PASS domain-bound transport rejected"
  return
rejectIngressMutation: procedure
  use strict arg ingress
  signal on syntax name rejectIngressMutationCaught
  ingress~bind("drop",.array~of("method"))
  signal off syntax
  raise syntax 88.900 array("FAIL ingress mapping changed")
rejectIngressMutationCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  if condition("O")["MESSAGE"]~pos("Ingress bindings immutable or duplicate") == 0 then raise propagate
  say "PASS sealed session mapping cannot change"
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

::routine metadata
  d = .directory~new
  d["PURPOSE"] = "test surface"
  d["PACKAGE_VERSION"] = "1"
  d["AUTHORSHIP"] = .array~of("CHATGPT")
  d["STANDARDS"] = .array~of("TEST")
  d["DESIGN_LIMITATIONS"] = .array~new
  return d
::class TenantSurface subclass AlchemyObject
::method init
  expose state
  use strict arg sealer,authority,state
  self~init:super(metadata(),sealer,authority)
::method read protected
  use strict arg oid
  return "record:"oid
::method drop protected
  expose state
  use strict arg oid
  state["DROPS"] += 1
  return "deleted:"oid
::class UserSurface subclass AlchemyObject
::method init
  expose state capAuth
  use strict arg sealer,authority,state
  capAuth = authority
  self~init:super(metadata(),sealer,authority)
::method confirm protected
  expose state capAuth
  use strict arg capability
  if \capAuth~verify(capability,self~alchemyObjectId,"CONFIRM","CONFIRM_USER",.true) then raise syntax 98.948 array("Capability consumption failed")
  state["CONFIRMS"] += 1
  return "confirmed"
::class BadSurface subclass AlchemyObject
::method init
  use strict arg sealer,authority
  self~init:super(metadata(),sealer,authority)
::method good protected
  return "ok"
::method unsafe
  return "unsafe"
::requires "ApplicationAuthorization.cls"
::requires "WireUIAll.cls"
::requires "AlchemyObject.cls"
