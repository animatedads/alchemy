/* Test actual secure dispatcher and actual NotNotes app with a trusted fixture
 * authenticator, no live LDAP or network. No application writes exposed. */
parse arg dbroot
if dbroot = "" then dbroot = value("MININOTES_DB_ROOT",,"ENVIRONMENT")
if dbroot = "" then raise syntax 93.900 array("isolated test root required")
app = .MiniNotesApp~new(dbroot)
app~seedFive
now = .DateTime~new
earlier = now - .TimeSpan~new(0,0,0,0,2)
ring = .CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing = .CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority = .PermissionAuthority~new
surface = .NotNotesReadSurface~new(app,.AlchemyMacSealer~new(ring),.AlchemyCapabilityAuthority~new(ring))
reg = .SecuredSurfaceRegistry~new
reg~admit("DOCUMENTS",surface,"STORE:TEST",.Array~of("READPAGE","READDOCUMENT"))~seal
catalogue = .RoleCatalogue~new("NOTNOTES","1")
reader = .RoleDefinition~new("READER","1","list and read")
reader~addGrant(.RoleGrant~new("LIST",100,"ALLOW","NOTNOTESREADSURFACE","READPAGE","STORE:TEST")~seal)
reader~addGrant(.RoleGrant~new("READ",100,"ALLOW","NOTNOTESREADSURFACE","READDOCUMENT","STORE:TEST")~seal)
catalogue~addRole(reader~seal)~seal
store = .RoleBindingStore~new
call check store~bind(.RoleBinding~new("A1","ALICE","READER","STORE:TEST",earlier,.nil,"SERVICE")~seal),"reader binding"
ceiling = .ScopeCeiling~new("NOTNOTES.WEB")~allow("NOTNOTESREADSURFACE","READPAGE")~allow("NOTNOTESREADSURFACE","READDOCUMENT")~seal
roles = .RoleAuthority~new(catalogue,store,.Array~of(ceiling))
map = .ActionMap~new
map~add("wire","LIST","DOCUMENTS","READPAGE")~add("wire","READ","DOCUMENTS","READDOCUMENT")~seal
policy = .AccessControlPolicy~new("ENTRY","1","DENY",earlier,.nil,"SERVICE","SERVICE")
do principal over .Array~of("ALICE","BOB")
  rule = .AccessControlRule~new(principal,100,"ALLOW",principal,"NOTNOTES.WEB","FRONT_DOOR")
  rule~requireAttribute("ACCOUNT_STATE","ACTIVE")
  policy~addRule(rule~seal)
end
policy~seal
identities = .FixtureIdentity~new
gatewayPackage = .Package~new("NotNotesGatewayFixture",.Array~of("::class Gateway public","::method bad"," use strict arg target"," return target~readDocument('PR-1001')"))
dispatcher = .SessionDispatcher~new("NOTNOTES.WEB",identities,roles,map,.FixtureFactory~new(reg),.FixtureResolverFactory~new,ring,policy,accessAuthority,permissionAuthority,.Array~of(gatewayPackage))
outcome = dispatcher~dispatch("alice","wire","LIST",.Array~of("0","2"))
if \outcome~ok then say "LIST_DENIED" outcome~code
call check outcome~ok,"authorized list"
call check outcome~value["ROWS"]~items == 2,"bounded projection"
outcome = dispatcher~dispatch("alice","wire","READ",.Array~of("PR-1001"))
call check outcome~ok,"authorized read"
call check outcome~value["KEY"] == "PR-1001","actual NotNotes result"
call check \dispatcher~dispatch("bob","wire","READ",.Array~of("PR-1001"))~ok,"authenticated but no role denied"
call check \dispatcher~dispatch("invalid","wire","READ",.Array~of("PR-1001"))~ok,"invalid session denied"
call check \dispatcher~dispatch("alice","wire","APPROVE",.Array~of("PR-1001"))~ok,"mutation not mapped"
call check \dispatcher~dispatch("alice","wire","READPAGE",.Array~of("0","2"))~ok,"method name not an action"
mi = .SecuredIngress~new(dispatcher,"bob","wire")~bind("READ",.array~of("key"))~seal
detail = .table~new
detail["key"] = "PR-1001"
detail["principal"] = "ALICE"
detail["roles"] = "READER"
payload = .table~new
payload["detail"] = detail
call check \mi~invoke("READ",detail)~ok,"forged principal and role denied"
identities~suspend("ALICE")
call check \dispatcher~dispatch("alice","wire","READ",.Array~of("PR-1001"))~ok,"suspended session refused"
identities~resume("ALICE")
call check store~revoke("A1",.DateTime~new,"SERVICE"),"role revoked"
call check \dispatcher~dispatch("alice","wire","READ",.Array~of("PR-1001"))~ok,"role revocation effective on next invocation"
call directDenied gatewayPackage~findPublicClass("Gateway")~new,surface
say "NOTNOTES_SECURED_READ_PASS"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
directDenied: procedure
  use strict arg gateway,target
  signal on syntax name denied
  r = gateway~bad(target)
  signal off syntax
  raise syntax 88.900 array("FAIL direct gateway reached protected read")
denied:
  if condition("O")["CODE"] \== "98.948" then raise propagate
  say "PASS direct gateway denied"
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

::requires "SecuredDispatch.cls"
::requires "SecuredAdapters.cls"
::requires "NotNotesReadSurface.cls"
::requires "MiniNotesApp.cls"
