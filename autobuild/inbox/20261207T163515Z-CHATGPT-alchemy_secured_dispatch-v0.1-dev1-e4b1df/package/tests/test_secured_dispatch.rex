parse arg mode
tracking = .nil
nativeCrypto = .nil
if mode == "accelerated" then do
  tracking = .BenchmarkEvidenceBroker~new
  nativeCrypto = .CryptoForeignRuntimeInstaller~install(,tracking)
  call check .SHA256~new("abc")~digest == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","accelerated SHA256 vector"
  call check tracking~lastEvidence~providerId == "foreign.openssl.crypto" & tracking~lastEvidence~outcomeCode == "COMPLETED","actual foreign SHA256 result"
  call check .HMACSHA512~digest("0b"~copies(20),"Hi There") == "87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cde" || "daa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854","accelerated HMAC vector"
  call check tracking~lastEvidence~providerId == "foreign.openssl.crypto" & tracking~lastEvidence~outcomeCode == "COMPLETED","actual foreign HMAC result"
end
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
catalogue = .RoleCatalogue~new("CORNERMAN","1")
reader = .RoleDefinition~new("READER","1","read only")
reader~addGrant(.RoleGrant~new("READ",100,"ALLOW","TENANTSURFACE","READ","TENANT:{TENANT}")~seal)
catalogue~addRole(reader~seal)
admin = .RoleDefinition~new("ADMIN","1","tenant admin")
admin~addGrant(.RoleGrant~new("TENANT",100,"ALLOW","TENANTSURFACE","*","TENANT:{TENANT}")~seal)
admin~addGrant(.RoleGrant~new("USER",100,"ALLOW","USERSURFACE","*","TENANT:{TENANT}")~seal)
catalogue~addRole(admin~seal)
catalogue~seal
store = .RoleBindingStore~new
call check store~bind(.RoleBinding~new("A1","ALICE","READER","TENANT:T1",earlier,.nil,"SERVICE")~seal),"reader binding"
call check store~bind(.RoleBinding~new("B1","BOB","ADMIN","TENANT:T1",earlier,.nil,"SERVICE")~seal),"admin binding"
mcp = .ScopeCeiling~new("CORNERMAN.MCP")~allow("TENANTSURFACE","*")~seal
web = .ScopeCeiling~new("CORNERMAN.WEB")~allow("TENANTSURFACE","*")~allow("USERSURFACE","*")~seal
roles = .RoleAuthority~new(catalogue,store,.array~of(mcp,web))
alice = .AccessPrincipal~new("ALICE","attribution")~seal
comp = roles~compile(alice,"CORNERMAN.MCP",now,reg~surfaces)
if \comp~ok then say "COMPILE" comp~code
call check comp~ok,"compiled actual sealed PermissionPolicy"
c1 = comp~value
c2 = roles~compile(alice,"CORNERMAN.MCP",now,reg~surfaces)~value
call check c1~policyIdentity == c2~policyIdentity,"RB16 deterministic policy identity"
call check c1~policy~rules~items == 1,"exact tenant/method expansion"
rule = c1~policy~rules[1]
call check rule~subjectPattern == "ALICE" & rule~methodPattern == "READ","exact subject and method"
call check rule~objectPattern == tenant~alchemyObjectId~upper,"actual object identity"
map = .ActionMap~new
map~add("wire","READ","TENANT","READ")~add("wire","DROP","TENANT","DROP")
map~add("mcp","read","TENANT","READ")~add("mcp","drop","TENANT","DROP")
map~add("mcp","other","OTHER","DROP")~add("mcp","confirm","USER","CONFIRM")
map~add("wire","CONFIRM","USER","CONFIRM")
map~seal
policy = .AccessControlPolicy~new("ENTRY","1","DENY",earlier,.nil,"SERVICE","SERVICE")
do p over .array~of("ALICE","BOB")
  do d over .array~of("CORNERMAN.MCP","CORNERMAN.WEB")
    rule = .AccessControlRule~new(p||":"||d,100,"ALLOW",p,d,"FRONT_DOOR")
    rule~requireAttribute("ACCOUNT_STATE","ACTIVE")
    policy~addRule(rule~seal)
  end
end
policy~seal
identities = .FixtureIdentity~new
factory = .FixtureFactory~new(reg)
resolverFactory = .FixtureResolverFactory~new
gatewayPackage = .Package~new("GatewayFixture",.array~of("::class Gateway public","::method bad"," use strict arg target"," return target~drop('12345')","::method approved"," use strict arg dispatcher"," return dispatcher~dispatch('alice','mcp','read',.array~of('12345'))"))
broker = .CapabilityTicketBroker~new(capAuthority)
mcpDispatch = .SessionDispatcher~new("CORNERMAN.MCP",identities,roles,map,factory,resolverFactory,ring,policy,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
webDispatch = .SessionDispatcher~new("CORNERMAN.WEB",identities,roles,map,factory,resolverFactory,ring,policy,accessAuthority,permissionAuthority,.array~of(gatewayPackage),broker)
out = mcpDispatch~dispatch("alice","mcp","read",.array~of("12345"))
if \out~ok then say "OUT" out~code
call check out~ok & out~value == "record:12345","reader allowed via real PermissionAuthority"
call check mcpDispatch~dispatch("alice","mcp","drop",.array~of("12345"))~code == "METHOD_DENIED","RB01 MCP denied at checkpoint"
call check webDispatch~dispatch("alice","wire","DROP",.array~of("12345"))~code == "METHOD_DENIED","RB01 Wire denied at checkpoint"
call check state["DROPS"] == 0,"denied method body never ran"

call check mcpDispatch~wouldAllow("alice","mcp","read",.array~of("12345")),"RB11 permitted action advisory"
call check \mcpDispatch~wouldAllow("alice","mcp","drop",.array~of("12345")),"RB11 forbidden action advisory"
call check state["DROPS"] == 0,"advisory never executes"
mi = .McpSecuredAdapter~new(mcpDispatch,"alice")~bind("read",.array~of("oid"))~bind("drop",.array~of("oid"))~seal
wi = .SecuredIngress~new(webDispatch,"alice","wire")~bind("READ",.array~of("oid"))~bind("DROP",.array~of("oid"))~seal
wv = .WireUIView~new("V","root")
wp = .WireUIProjection~new
wa = .WireUISecuredApplication~new("app","sid","ap",wv,wp,wi)
payload = .table~new
detail = .table~new
detail["oid"] = "12345"
detail["principal"] = "BOB"
detail["roles"] = "ADMIN"
payload["detail"] = detail
call check mi~toolsCall("read",detail)~ok,"real MCP adapter"
call check mi~toolsCall("drop",detail)~code == "METHOD_DENIED","MCP ignores forged identity"
call check wa~dispatchSemanticAction("READ",payload)~ok,"real Wire application subclass"
call check wa~dispatchSemanticAction("DROP",payload)~code == "METHOD_DENIED","Wire ignores forged identity"
call check state["DROPS"] == 0,"adapters no denied side effects"

call check mcpDispatch~dispatch("bob","mcp","other",.array~of("12345"))~code == "METHOD_DENIED","RB03 other tenant object denied"
ticket = broker~issue("BOB",userSurface~alchemyObjectId,"CONFIRM","CONFIRM_USER")
call check mcpDispatch~dispatch("bob","mcp","confirm",.array~of(ticket))~code == "METHOD_DENIED","RB04 scope ceiling forbids user method"
call check state["CONFIRMS"] == 0,"ceiling denial no body"
call check webDispatch~dispatch("bob","wire","CONFIRM")~code == "CAPABILITY_REQUIRED","RB09 missing capability refused"
call check webDispatch~dispatch("alice","wire","CONFIRM",.array~of(ticket))~code == "CAPABILITY_REQUIRED","RB09 ticket subject bound"
call check webDispatch~dispatch("bob","wire","CONFIRM",.array~of(ticket))~ok,"web scope and capability allow user method"
call check webDispatch~dispatch("bob","wire","CONFIRM",.array~of(ticket))~code == "CAPABILITY_REQUIRED","RB09 ticket replay denied"
call check state["CONFIRMS"] == 1,"web body once"
call check mcpDispatch~dispatch("bob","mcp","drop",.array~of("12345"))~ok,"RB02 authorized drop"
call check state["DROPS"] == 1,"authorized body once"
call check mcpDispatch~dispatch("alice","mcp","DROP",.array~of("12345"))~code == "UNKNOWN_ACTION","raw method name is not route"
call check mcpDispatch~dispatch("invalid","mcp","drop",.array~of("12345"))~code == "AUTHENTICATION_REQUIRED","invalid credential refused"
identities~suspend("BOB")
call check mcpDispatch~dispatch("bob","mcp","drop",.array~of("12345"))~code == "ACCESS_DENIED","RB10 account state blocks entry"
identities~resume("BOB")
call check store~revoke("B1",.DateTime~new,"SERVICE"),"binding revoked"
call check mcpDispatch~dispatch("bob","mcp","drop",.array~of("12345"))~code == "METHOD_DENIED","RB02 revoked role next request denied"
call check state["DROPS"] == 1,"revocation no body"
events = mcpDispatch~auditEvents
call check events~items > 0,"RB14 retained decisions"
e = events[1]
call check e["PRINCIPAL"] == "ALICE" & e["DOMAIN"] == "CORNERMAN.MCP" & e["METHOD"] == "READ","audit attribution"
call check e["POLICY"]~length == 64 & e~hasIndex("EPOCH") & \e~hasIndex("ARGUMENTS"),"audit policy identity and no raw arguments"

/* R4: even if a gateway inadvertently receives the target, its package
 * manager denies direct protected calls; approved dispatcher remains usable. */
g = gatewayPackage~findClass("Gateway")~new
call check .GatewayGuard~secureGateway(gatewayPackage),"gateway locked"
call check g~approved(mcpDispatch)~ok,"gateway reaches only secured dispatcher"
call gatewayDenied g,tenant
call check state["DROPS"] == 1,"direct gateway side effect blocked"
call rejectPublic .BadSurface~new(sealer,capAuthority)
if mode == "accelerated" | value("RF_BENCH",,"ENVIRONMENT") == "1" then do
  numeric digits 20
  n = 5
  if mode == "accelerated" then n = 100
  signed = .PermissionAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"))
  signedDispatch = .SessionDispatcher~new("CORNERMAN.MCP",identities,roles,map,factory,resolverFactory,ring,policy,accessAuthority,signed,.array~of(gatewayPackage),broker)
  do bench over .array~of(mcpDispatch,signedDispatch)
    dummy = bench~dispatch("alice","mcp","read",.array~of("12345"))
    call check dummy~ok,"benchmark warmup"
    if tracking \== .nil then tracking~resetCounts
    dummy = time("R")
    do i = 1 to n
      outcome = bench~dispatch("alice","mcp","read",.array~of("12345"))
      if \outcome~ok then raise syntax 88.900 array("Benchmark failed")
    end
    elapsed = time("E")
    if tracking \== .nil then do
      say "PROVIDER" tracking~summary
      call check tracking~failed == 0 & tracking~completed > 0,"no provider fallback during measured calls"
      call check tracking~siphashCalls > 0,"actual SipHash provider invoked"
    end
    if bench == mcpDispatch then mode = "no per-permission MAC"
    else mode = "per-permission MAC"
    say "BENCH" mode n "calls;" format(elapsed*1000/n,,3) "ms/call full request"
  end
end
say "PASS test_secured_dispatch"
if nativeCrypto \== .nil then nativeCrypto["target"]~close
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
::requires "SecuredAdapters.cls"
::requires "WireUIAll.cls"
::requires "AlchemyObject.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::class BenchmarkEvidenceBroker subclass RuntimeImplementationBroker
::attribute failed get
::attribute completed get
::method init
  expose failed completed operations
  self~init:super
  self~resetCounts
::method resetCounts
  expose failed completed operations
  failed = 0
  completed = 0
  operations = .directory~new
::method recordEvidence
  expose failed completed operations
  use strict arg evidence
  if evidence~providerId == "foreign.openssl.crypto" & evidence~outcomeCode == "COMPLETED" then completed += 1
  else failed += 1
  key = evidence~operationId
  n = operations[key]
  if n == .nil then n = 0
  operations[key] = n+1
  return self~recordEvidence:super(evidence)
::method summary
  expose failed completed operations
  line = "completed="completed "failed="failed
  do key over operations~allIndexes
    line ||= " "key"="operations[key]
  end
  return line

::method siphashCalls
  expose operations
  n = operations["crypto.siphash128.mac/1"]
  if n == .nil then return 0
  return n
