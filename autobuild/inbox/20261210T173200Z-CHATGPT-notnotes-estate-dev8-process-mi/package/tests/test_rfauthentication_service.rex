/* Native test of the real Rasen Falcon session authority feeding
 * ApplicationAuthorization v6 and the interpreter SecurityManager.
 * Directory is an in-memory fixture, NOT a production LDAP wire server.
 */
root=value("MININOTES_DB_ROOT",,"ENVIRONMENT")
if root == "" then raise syntax 88.900 array("isolated store root required")
app=.MiniNotesApp~new(root)
app~seedFive
dir=.IdentityDirectory~new("NOTNOTES-MI")
call check dir~createPrincipal("ALICE","uid=ALICE,dc=test","USER")~ok,"directory Alice"
call check dir~createPrincipal("BOB","uid=BOB,dc=test","USER")~ok,"directory Bob"
call check dir~createGroup("READERS","cn=readers,dc=test")~ok,"directory readers"
call check dir~addGroupMember("READERS","ALICE")~ok,"LDAP role group Alice"
roleSource=.RFDirectoryRoles~new(dir,"NOTNOTES.MI")
roleSource~bindRole("READER","READERS")
auth=.RFAuthentication~new(.NotesTestBindVerifier~new,roleSource,"NOTNOTES.MI")
alice=auth~login("ALICE","fixture")
bob=auth~login("BOB","fixture")
call check alice \== .nil & bob \== .nil & alice \== bob,"distinct real RFAuth session tokens"
call check auth~resolve(alice,"NOTNOTES.MI") \== .nil,"verified audience and active directory"
call check auth~resolve(alice,"OTHER") == .nil,"cross-service session denied"
now=.DateTime~new
earlier=now-.TimeSpan~new(0,0,0,0,2)
authRing=.CryptoMacKeyRing~new
authRing~addKey("session","00112233445566778899aabbccddeeff")
proofRing=.CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(authRing))
permissionAuthority=.PermissionAuthority~new
zone=.NotesTestZoneAuthority~new
cfg=.NotNotesEstateService~configuration(zone,"STORE:UK1","GB")
call check cfg~bindRole("ROLE-A1","ALICE","READER","STORE:UK1",earlier,.nil,"SECURITY","GB"),"central role store explicit UK grant"
gateway=.Package~new("NotNotesRFAuthGateway",.Array~of("::class Gateway public","::method direct"," use strict arg target"," return target~readDocument('PR-1001')"))
svc=.NotNotesEstateService~start(cfg,app,"STORE:UK1",auth,.NotesTestResolverFactory~new,authRing,accessAuthority,permissionAuthority,.Array~of(gateway))
a=svc~session(alice,"mi")
b=svc~session(bob,"mi")
bad=svc~session(copies("x",64),"mi")
d=.table~new; d["key"]="PR-1001"
answer=a~invoke("read",d)
if \answer~ok then say "AUTH_READ_DENIED" answer~code
call check answer~ok & answer~value["KEY"]=="PR-1001","authenticated RFAuth actor executes protected NotNotes read"
call check \b~invoke("read",d)~ok,"active but ungranted directory principal denied"
call check bad~invoke("read",d)~code=="AUTHENTICATION_REQUIRED","unknown RFAuth session refused"
call check a~invoke("approve",d)~code=="UNKNOWN_ACTION","no approval capability exposed"
d["role"]="ADMIN";d["principal"]="BOB";d["method"]="REJECT"
call check a~invoke("read",d)~ok,"caller role/method spoof ignored"
zone~route("US")
call check a~invoke("read",d)~code=="ZONE_DENIED","UK data refused to foreign execution footprint"
zone~route("GB")
call check dir~setEntityState("ALICE","SUSPENDED")~ok,"directory Alice suspended"
call check a~invoke("read",d)~code=="AUTHENTICATION_REQUIRED","RFAuth session revoked on suspension"
call check dir~setEntityState("ALICE","ACTIVE")~ok,"directory Alice reinstated"
call check a~invoke("read",d)~code=="AUTHENTICATION_REQUIRED","stale session stays denied after reinstatement"
alice2=auth~login("ALICE","fixture")
call check alice2 \== .nil & alice2 \== alice,"fresh active session after directory recovery"
a2=svc~session(alice2,"mi")
call check a2~invoke("read",d)~ok,"new RFAuth session admitted with current role"
call check cfg~revokeRole("ROLE-A1",.DateTime~new,"SECURITY"),"admin revokes live role binding"
call check a2~invoke("read",d)~code=="METHOD_DENIED","SecurityManager revocation effective next invocation"
call check svc~auditEvents~items>0,"detached authorization audit retained"
say "NOTNOTES_RF_AUTHENTICATION_NATIVE_PASS"
exit 0

check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "||label)
  say "PASS "||label
  return
::class NotesTestBindVerifier
::method bind
  use strict arg name,credential
  if credential \== "fixture" then return .nil
  return .NotesTestBind~new(.true,name)
::class NotesTestBind
::attribute ok get
::attribute principalId get
::method init
  expose ok principalId
  use strict arg ok,principalId
::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "NotesEstateTestFixtures.cls"
::requires "NotNotesEstateService.cls"
::requires "MiniNotesApp.cls"
