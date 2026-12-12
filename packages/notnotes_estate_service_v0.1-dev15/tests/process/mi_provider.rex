/* MI-NOTES resident service: real ooRexx process, native Queue Fabric
 * control transport and centrally guarded NotNotes application.
 * Credentials and zoning are trusted fixtures provisioned by the harness,
 * NOT production LDAP or attested per-peer XTP keys.
 */
use strict arg name,proxy,work
if name \== "MI-NOTES" then return 2
app=.MiniNotesApp~new(work||"/store")
app~seedFive
now=.DateTime~new
earlier=now - .TimeSpan~new(0,0,0,0,2)
ring=.CryptoMacKeyRing~new
ring~addKey("auth","00112233445566778899aabbccddeeff")
proof=.CryptoMacKeyRing~new
proof~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proof,"access"),.AuthenticationVerifier~new(ring))
perms=.PermissionAuthority~new
zone=.NotesTestZoneAuthority~new
config=.NotNotesEstateService~configuration(zone,"STORE:UK1","GB")
if \config~bindRole("A1","ALICE","READER","STORE:UK1",earlier,.nil,"SECURITY","GB") then return 3
gateway=.Package~new("MI-NOTES-GATEWAY",.Array~of("::class Gateway public","::method direct"," use strict arg target"," return target~readDocument('PR-1001')"))
/* Real estate RFAuth session/role authority, with a deliberately
 * fixture-only bind verifier until the MI has LDAP/SecretBroker attestation. */
directory=.IdentityDirectory~new("NOTNOTES-MI")
do principal over .Array~of("ALICE","BOB")
  ignore=directory~createPrincipal(principal,"uid="||principal||",dc=test","USER")
end
ignore=directory~createGroup("READERS","cn=readers,dc=test")
ignore=directory~addGroupMember("READERS","ALICE")
roleSource=.RFDirectoryRoles~new(directory,"NOTNOTES.MI")
roleSource~bindRole("READER","READERS")
authenticator=.RFAuthentication~new(.NotesProcessAuthVerifier~new,roleSource,"NOTNOTES.MI")
aliceCredential=authenticator~login("ALICE","fixture")
bobCredential=authenticator~login("BOB","fixture")
if aliceCredential==.nil | bobCredential==.nil then return 4
service=.NotNotesEstateService~start(config,app,"STORE:UK1",authenticator,.NotesTestResolverFactory~new,ring,accessAuthority,perms,.Array~of(gateway))
credentials=.Table~new
credentials["MI-ALICE"]=aliceCredential
credentials["MI-BOB"]=bobCredential
credentials["MI-US"]=aliceCredential
host=.NotNotesGridServiceHost~new(proxy,name,service,credentials)
call lineout work||"/server.ready","READY"
call lineout work||"/server.ready"
say "NOTNOTES_PROCESS_RESIDENT_NATIVE_READY" name
do forever
  reply=host~poll
  if reply == .nil then do
    call SysSleep 0.02
    iterate
  end
  say "NOTNOTES_PROCESS_REPLY" reply["requestId"] reply["ok"] reply["code"]
end
return 0
::requires "NotNotesEstateService.cls"
::requires "NotNotesGridServiceHost.cls"
::requires "NotesEstateTestFixtures.cls"
::requires "MiniNotesApp.cls"

::class NotesProcessAuthVerifier
::method bind
  use strict arg name,credential
  if credential \== "fixture" then return .nil
  return .NotesProcessBind~new(.true,name)
::class NotesProcessBind
::attribute ok get
::attribute principalId get
::method init
  expose ok principalId
  use strict arg ok,principalId
::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
